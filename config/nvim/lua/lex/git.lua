--------------------------------------------------------------------------------
-- Git workflow helpers and the <leader>g keymaps
--
-- Division of labour:
--   * vim-fugitive: repo level (status, diff, commit, push, conflicts)
--   * gitsigns: only what fugitive can't do inside a normal buffer (gutter,
--     hunk navigation, stage/reset hunks from the file itself, blame line)
--   * Telescope: branch / stash / log / PR pickers
--   * This module: stash-wrapped pull and branch switch (with stale TMP stash
--     warnings), PR-vs-HEAD review modes, confirm prompts for risky commands
--
-- See config/nvim/README.md for the key table.
--------------------------------------------------------------------------------
local M = {}

local levels = vim.log.levels

local function notify(msg, level)
    vim.notify(msg, level or levels.INFO, { title = "git" })
end

local function trim(s)
    return ((s or ""):gsub("%s+$", ""))
end

local function confirm(msg)
    return vim.fn.confirm(msg, "&Yes\n&No", 2) == 1
end

--- Run git synchronously in `root`. Returns ok, stdout, stderr
local function git(root, args)
    local res = vim.system(vim.list_extend({ "git", "-C", root }, args), { text = true }):wait()
    return res.code == 0, trim(res.stdout), trim(res.stderr)
end

--- Run a command asynchronously; `cb` runs on the main loop with the result
local function run_async(cmd, root, cb)
    vim.system(cmd, { cwd = root, text = true }, vim.schedule_wrap(cb))
end

--- Top level of the repo/worktree containing Neovim's CWD. The vimrc keeps the
--- CWD fixed to the project root, and I run one Neovim per worktree
function M.root()
    local ok, out = git(vim.fn.getcwd(), { "rev-parse", "--show-toplevel" })
    if not ok then
        notify("Not in a git repository", levels.WARN)
        return nil
    end
    return out
end

local function current_branch(root)
    local ok, out = git(root, { "branch", "--show-current" })
    return (ok and out ~= "") and out or "detached"
end

--------------------------------------------------------------------------------
-- TMP stashes
--
-- Stashes are shared by every worktree of a repo, so the stash message records
-- which worktree and branch made it: "TMP <op> <worktree>@<branch>"
--------------------------------------------------------------------------------
local TMP_PATTERN = "TMP (%S+) (.+)$"

local function tmp_stashes(root)
    local list = {}
    local ok, out = git(root, { "stash", "list", "--format=%gd%x09%H%x09%gs" })
    if not ok then
        return list
    end
    for line in vim.gsplit(out, "\n", { plain = true, trimempty = true }) do
        local ref, sha, subject = line:match("^(.-)\t(.-)\t(.*)$")
        local op, where = (subject or ""):match(TMP_PATTERN)
        if ref and op then
            table.insert(list, { ref = ref, sha = sha, op = op, where = where })
        end
    end
    return list
end

local function stash_ref_for_sha(root, sha)
    local ok, out = git(root, { "stash", "list", "--format=%gd%x09%H" })
    if not ok then
        return nil
    end
    for line in vim.gsplit(out, "\n", { plain = true, trimempty = true }) do
        local ref, h = line:match("^(.-)\t(.*)$")
        if h == sha then
            return ref
        end
    end
end

--- Warn about leftover TMP stashes. Returns true if OK to continue
local function confirm_stale_stashes(root, what)
    local stale = tmp_stashes(root)
    if #stale == 0 then
        return true
    end
    local lines = {}
    for _, s in ipairs(stale) do
        table.insert(lines, ("  %s  %s  (%s)"):format(s.ref, s.where, s.op))
    end
    local msg = ("%d stale TMP stash(es):\n%s\n\nOK to continue with %s?"):format(
        #stale, table.concat(lines, "\n"), what
    )
    local choice = vim.fn.confirm(msg, "&Yes\n&No\n&Review stashes", 2)
    if choice == 3 then
        M.stash_picker()
    end
    return choice == 1
end

--------------------------------------------------------------------------------
-- Statusline marker
--------------------------------------------------------------------------------
local stash_count = 0

function M.refresh_statusline()
    vim.system(
        { "git", "-C", vim.fn.getcwd(), "stash", "list", "--format=%gs" },
        { text = true },
        function(res)
            local n = 0
            if res.code == 0 then
                for line in vim.gsplit(res.stdout or "", "\n", { plain = true, trimempty = true }) do
                    if line:find("TMP %S+ ") then
                        n = n + 1
                    end
                end
            end
            vim.schedule(function()
                if n ~= stash_count then
                    stash_count = n
                    vim.cmd.redrawstatus()
                end
            end)
        end
    )
end

--- lualine component
function M.statusline()
    return stash_count > 0 and ("stash: TMP x" .. stash_count) or ""
end

--------------------------------------------------------------------------------
-- Conflicts and stash pop
--------------------------------------------------------------------------------
local function conflicted_files(root)
    local ok, out = git(root, { "diff", "--name-only", "--diff-filter=U" })
    return ok and vim.split(out, "\n", { trimempty = true }) or {}
end

--- Put conflicted files in the quickfix list and open fugitive's status
--- window. Returns true if there were conflicts
local function show_conflicts(root)
    local files = conflicted_files(root)
    if #files == 0 then
        return false
    end
    local items = {}
    for _, f in ipairs(files) do
        table.insert(items, { filename = root .. "/" .. f, lnum = 1, text = "merge conflict" })
    end
    vim.fn.setqflist({}, " ", { title = "Merge conflicts", items = items })
    vim.cmd("Git")
    return true
end

--- Pop a stash. On conflicts git keeps the stash; say so
local function pop_stash(root, ref, op)
    local ok, _, err = git(root, { "stash", "pop", ref })
    vim.cmd("checktime")
    M.refresh_statusline()
    if ok then
        notify(("%s: local changes restored"):format(op))
        return true
    end
    local had_conflicts = show_conflicts(root)
    notify(
        ("Stash pop %s:\n%s\nThe stash %s was KEPT. Drop it from <leader>gz once resolved."):format(
            had_conflicts and "hit conflicts" or "failed", err, ref
        ),
        levels.WARN
    )
    return false
end

--------------------------------------------------------------------------------
-- Safe pull / safe branch switch
--
-- stash tracked changes -> run command -> pop. Untracked and ignored files
-- stay in place. A leftover stash is OK (it is flagged in the statusline and
-- warned about on the next safe operation)
--------------------------------------------------------------------------------
function M.safe_run(op, cmd)
    local root = M.root()
    if not root or not confirm_stale_stashes(root, op) then
        return
    end

    local stash_sha
    local _, status = git(root, { "status", "--porcelain", "--untracked-files=no" })
    if status ~= "" then
        local label = ("%s@%s"):format(vim.fs.basename(root), current_branch(root))
        local ok, _, err = git(root, { "stash", "push", "-m", ("TMP %s %s"):format(op, label) })
        if not ok then
            notify("Could not stash local changes:\n" .. err, levels.ERROR)
            return
        end
        local _, sha = git(root, { "rev-parse", "stash@{0}" })
        stash_sha = sha
        M.refresh_statusline()
    end

    notify(table.concat(cmd, " "))
    run_async(cmd, root, function(res)
        local conflicted = #conflicted_files(root) > 0
        if res.code ~= 0 and not conflicted then
            -- Failed without touching the tree (offline, branch checked out in
            -- another worktree, ...): put local changes back
            local msg = trim(res.stderr ~= "" and res.stderr or res.stdout)
            notify(("%s failed:\n%s"):format(op, msg), levels.ERROR)
            local ref = stash_sha and stash_ref_for_sha(root, stash_sha)
            if ref then
                pop_stash(root, ref, op)
            end
            return
        end
        if res.code ~= 0 then
            show_conflicts(root)
            notify(
                ("%s stopped with merge conflicts.%s"):format(
                    op, stash_sha and " Local changes remain in the TMP stash; pop it from <leader>gz after resolving." or ""
                ),
                levels.WARN
            )
            M.refresh_statusline()
            return
        end
        vim.cmd("checktime")
        local ref = stash_sha and stash_ref_for_sha(root, stash_sha)
        if ref then
            pop_stash(root, ref, op)
        else
            notify(op .. " done")
        end
    end)
end

function M.safe_pull()
    M.safe_run("pull", { "git", "pull", "--no-edit" })
end

--- Switch to a local branch, or create a tracking branch for a remote one
function M.safe_switch(name)
    local root = M.root()
    if not root then
        return
    end
    local function exists(ref)
        return (git(root, { "show-ref", "--verify", "--quiet", ref }))
    end
    local cmd = { "git", "switch", name }
    if not exists("refs/heads/" .. name) and exists("refs/remotes/" .. name) then
        local short = name:gsub("^[^/]+/", "")
        cmd = exists("refs/heads/" .. short) and { "git", "switch", short }
            or { "git", "switch", "--track", name }
    end
    M.safe_run("switch", cmd)
end

--------------------------------------------------------------------------------
-- Pickers (Telescope)
--------------------------------------------------------------------------------
function M.branch_picker()
    local root = M.root()
    if not root then
        return
    end
    local actions = require("telescope.actions")
    local state = require("telescope.actions.state")
    -- Built-in mappings kept: <C-t> track, <C-r> rebase, <C-a> create,
    -- <C-d> delete (asks first), <C-y> merge
    require("telescope.builtin").git_branches({
        cwd = root,
        prompt_title = "Switch branch (stash-wrapped)",
        attach_mappings = function(bufnr)
            actions.select_default:replace(function()
                local entry = state.get_selected_entry()
                if not entry then
                    return
                end
                actions.close(bufnr)
                M.safe_switch(entry.value)
            end)
            return true
        end,
    })
end

function M.stash_picker()
    local root = M.root()
    if not root then
        return
    end
    local actions = require("telescope.actions")
    local state = require("telescope.actions.state")
    require("telescope.builtin").git_stash({
        cwd = root,
        prompt_title = "Stashes: <CR> diff, <C-p> pop, <C-d> drop",
        attach_mappings = function(bufnr, picker_map)
            local function selected()
                local entry = state.get_selected_entry()
                return entry and entry.value
            end
            actions.select_default:replace(function()
                local ref = selected()
                if ref then
                    actions.close(bufnr)
                    vim.cmd("Git! stash show -p " .. ref)
                end
            end)
            picker_map({ "i", "n" }, "<C-p>", function()
                local ref = selected()
                if ref then
                    actions.close(bufnr)
                    pop_stash(root, ref, "pop")
                end
            end)
            picker_map({ "i", "n" }, "<C-d>", function()
                local ref = selected()
                if not ref then
                    return
                end
                actions.close(bufnr)
                if confirm(("Drop %s?\nThis cannot be undone."):format(ref)) then
                    local ok, _, err = git(root, { "stash", "drop", ref })
                    notify(ok and ("Dropped " .. ref) or err, ok and levels.INFO or levels.ERROR)
                    M.refresh_statusline()
                end
                vim.schedule(M.stash_picker)
            end)
            return true
        end,
    })
end

--- Commit log picker. <CR> opens the commit in fugitive (Telescope's default
--- checks it out, detached). <C-r>h (hard reset, no prompt) is disabled in
--- favour of :GitResetHard
function M.log_picker(current_file_only)
    local root = M.root()
    if not root then
        return
    end
    local actions = require("telescope.actions")
    local state = require("telescope.actions.state")
    local builtin = require("telescope.builtin")
    local picker = current_file_only and builtin.git_bcommits or builtin.git_commits
    picker({
        cwd = root,
        attach_mappings = function(bufnr, picker_map)
            actions.select_default:replace(function()
                local entry = state.get_selected_entry()
                if entry then
                    actions.close(bufnr)
                    vim.cmd("Gedit " .. entry.value)
                end
            end)
            picker_map({ "i", "n" }, "<C-r>h", function()
                notify("Hard reset is disabled here; use :GitResetHard", levels.WARN)
            end)
            return true
        end,
    })
end

function M.pr_picker()
    local root = M.root()
    if not root then
        return
    end
    if vim.fn.executable("gh") ~= 1 then
        notify("gh CLI not found", levels.ERROR)
        return
    end
    notify("Loading pull requests...")
    local fields = "number,title,headRefName,author,body,isDraft"
    run_async({ "gh", "pr", "list", "--limit", "100", "--json", fields }, root, function(res)
        local ok, prs = pcall(vim.json.decode, res.stdout)
        if res.code ~= 0 or not ok then
            notify("gh pr list failed:\n" .. trim(res.stderr), levels.ERROR)
            return
        end
        local pickers = require("telescope.pickers")
        local finders = require("telescope.finders")
        local previewers = require("telescope.previewers")
        local conf = require("telescope.config").values
        local actions = require("telescope.actions")
        local state = require("telescope.actions.state")
        pickers.new({}, {
            prompt_title = "Pull requests: <CR> checkout (stash-wrapped), <C-o> browser",
            finder = finders.new_table({
                results = prs,
                entry_maker = function(pr)
                    local author = type(pr.author) == "table" and pr.author.login or ""
                    return {
                        value = pr,
                        display = ("#%d %s%s  [%s] @%s"):format(
                            pr.number, pr.isDraft and "(draft) " or "", pr.title, pr.headRefName, author
                        ),
                        ordinal = ("%d %s %s %s"):format(pr.number, pr.title, pr.headRefName, author),
                    }
                end,
            }),
            sorter = conf.generic_sorter({}),
            previewer = previewers.new_buffer_previewer({
                title = "Description",
                define_preview = function(self, entry)
                    local body = (entry.value.body or ""):gsub("\r", "")
                    vim.api.nvim_buf_set_lines(self.state.bufnr, 0, -1, false, vim.split(body, "\n"))
                    vim.bo[self.state.bufnr].filetype = "markdown"
                end,
            }),
            attach_mappings = function(bufnr, picker_map)
                actions.select_default:replace(function()
                    local entry = state.get_selected_entry()
                    if not entry then
                        return
                    end
                    actions.close(bufnr)
                    M.safe_run("pr", { "gh", "pr", "checkout", tostring(entry.value.number) })
                end)
                picker_map({ "i", "n" }, "<C-o>", function()
                    local entry = state.get_selected_entry()
                    if entry then
                        vim.system({ "gh", "pr", "view", tostring(entry.value.number), "--web" }, { cwd = root })
                    end
                end)
                return true
            end,
        }):find()
    end)
end

--------------------------------------------------------------------------------
-- Review modes
--   Staging view (index vs worktree):   :Git diff          <leader>gD
--   Everything since HEAD:              :Git diff HEAD      <leader>gH
--   PR view (merge-base of PR target):  :Git diff <base>... <leader>gM
--------------------------------------------------------------------------------

--- Find the PR's target branch (via gh), else ask. Calls cb("origin/<branch>")
local function pr_base(cb)
    local root = M.root()
    if not root then
        return
    end
    local function ask()
        local actions = require("telescope.actions")
        local state = require("telescope.actions.state")
        require("telescope.builtin").git_branches({
            cwd = root,
            prompt_title = "Select the PR base branch",
            attach_mappings = function(bufnr)
                actions.select_default:replace(function()
                    local entry = state.get_selected_entry()
                    actions.close(bufnr)
                    if entry then
                        cb(entry.value)
                    end
                end)
                return true
            end,
        })
    end
    if vim.fn.executable("gh") ~= 1 then
        return ask()
    end
    run_async({ "gh", "pr", "view", "--json", "baseRefName", "-q", ".baseRefName" }, root, function(res)
        local base = trim(res.stdout)
        if res.code == 0 and base ~= "" then
            cb("origin/" .. base)
        else
            ask()
        end
    end)
end

function M.diff_pr()
    pr_base(function(base)
        vim.cmd(("Git diff %s..."):format(base))
    end)
end

local pr_mode = false

--- Toggle the gitsigns gutter/hunk base between the index and the PR's
--- merge-base (so ]h, <leader>gq, etc. walk the whole PR)
function M.toggle_pr_base()
    local gitsigns = require("gitsigns")
    if pr_mode then
        pr_mode = false
        gitsigns.change_base(nil, true)
        notify("Gutter base: index (local changes)")
        return
    end
    pr_base(function(base)
        local root = M.root()
        local ok, merge_base, err = git(root, { "merge-base", "HEAD", base })
        if not ok then
            notify("merge-base failed:\n" .. err, levels.ERROR)
            return
        end
        pr_mode = true
        gitsigns.change_base(merge_base, true)
        notify(("Gutter base: merge-base with %s (PR view)"):format(base))
    end)
end

--------------------------------------------------------------------------------
-- Everyday commands, with confirms for hard-to-reverse ones
--------------------------------------------------------------------------------
function M.fetch()
    local root = M.root()
    if not root then
        return
    end
    notify("git fetch --all --prune ...")
    run_async({ "git", "fetch", "--all", "--prune" }, root, function(res)
        if res.code == 0 then
            notify("Fetch complete")
        else
            notify("Fetch failed:\n" .. trim(res.stderr), levels.ERROR)
        end
    end)
end

function M.amend()
    local root = M.root()
    if not root then
        return
    end
    local ok, out = git(root, { "branch", "-r", "--contains", "HEAD" })
    if ok and out ~= "" and not confirm(
        "HEAD is already on a remote branch.\nAmending rewrites it and needs a force push. Continue?"
    ) then
        return
    end
    vim.cmd("Git commit --amend")
end

function M.push_force()
    if confirm("Force push (--force-with-lease) the current branch?") then
        vim.cmd("Git push --force-with-lease")
    end
end

function M.reset_buffer()
    if confirm("Discard ALL unstaged changes in this file?") then
        require("gitsigns").reset_buffer()
    end
end

vim.api.nvim_create_user_command("GitResetHard", function(o)
    local target = o.args ~= "" and o.args or "HEAD"
    if confirm(("git reset --hard %s\nDiscards all tracked changes and moves the branch. Continue?"):format(target)) then
        vim.cmd("Git reset --hard " .. target)
    end
end, { nargs = "?", desc = "git reset --hard [target] (asks first)" })

--------------------------------------------------------------------------------
-- Keymaps
--------------------------------------------------------------------------------
--- Buffer-local hunk maps; called from gitsigns' on_attach
function M.on_attach(bufnr)
    local gs = require("gitsigns")
    local function map(mode, lhs, rhs, desc)
        vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, desc = desc })
    end
    local function range()
        return { vim.fn.line("."), vim.fn.line("v") }
    end

    map("n", "]h", function() gs.nav_hunk("next") end, "Next hunk")
    map("n", "[h", function() gs.nav_hunk("prev") end, "Previous hunk")

    map("n", "<leader>gs", gs.stage_hunk, "Stage/unstage hunk")
    map("v", "<leader>gs", function() gs.stage_hunk(range()) end, "Stage/unstage selection")
    -- Resetting a hunk is undoable with `u` until the buffer is written, so no
    -- confirm prompt
    map("n", "<leader>gr", gs.reset_hunk, "Reset hunk")
    map("v", "<leader>gr", function() gs.reset_hunk(range()) end, "Reset selection")
    map("n", "<leader>gS", gs.stage_buffer, "Stage buffer")
    map("n", "<leader>gR", M.reset_buffer, "Reset buffer (confirm)")
    map("n", "<leader>gh", gs.preview_hunk, "Preview hunk")
    map("n", "<leader>gB", function() gs.blame_line({ full = true }) end, "Blame line")
    map("n", "<leader>gq", function() gs.setqflist("all", { open = true }) end, "All hunks to quickfix")
end

function M.setup()
    local function map(lhs, rhs, desc, mode)
        vim.keymap.set(mode or "n", lhs, rhs, { desc = desc })
    end

    -- Repo level (fugitive)
    map("<leader>gg", "<Cmd>Git<CR>", "Status")
    map("<leader>gd", "<Cmd>Gvdiffsplit<CR>", "Diff file vs index (side by side)")
    map("<leader>gD", "<Cmd>Git diff<CR>", "Diff: unstaged changes")
    map("<leader>gH", "<Cmd>Git diff HEAD<CR>", "Diff: all changes since HEAD")
    map("<leader>gM", M.diff_pr, "Diff: PR (merge-base with target)")
    map("<leader>gm", M.toggle_pr_base, "Toggle gutter base: PR / local")
    map("<leader>gc", "<Cmd>Git commit<CR>", "Commit")
    map("<leader>gC", M.amend, "Amend commit")
    map("<leader>gf", M.fetch, "Fetch --all --prune")
    map("<leader>gp", M.safe_pull, "Pull (stash-wrapped)")
    map("<leader>gP", "<Cmd>Git push<CR>", "Push")
    map("<leader>gF", M.push_force, "Force push (confirm)")
    map("<leader>go", "<Cmd>GBrowse<CR>", "Open on GitHub")
    map("<leader>go", ":GBrowse<CR>", "Open selection on GitHub", "x")

    -- Pickers (Telescope)
    map("<leader>gb", M.branch_picker, "Switch branch (stash-wrapped)")
    map("<leader>gz", M.stash_picker, "Stashes")
    map("<leader>gl", function() M.log_picker(false) end, "Log")
    map("<leader>gL", function() M.log_picker(true) end, "Log: this file")
    map("<leader>gv", M.pr_picker, "Pull requests (gh)")

    pcall(function()
        require("which-key").add({ { "<leader>g", group = "git" } })
    end)

    -- Fugitive's X (discard change under cursor) -> ask first
    vim.api.nvim_create_autocmd("User", {
        group = vim.api.nvim_create_augroup("lex-git-confirm-discard", { clear = true }),
        pattern = { "FugitiveIndex", "FugitiveObject" },
        callback = function(ev)
            if vim.fn.maparg("<Plug>fugitive:X", "n") == "" then
                return
            end
            for _, mode in ipairs({ "n", "x" }) do
                vim.keymap.set(mode, "X", function()
                    local count = vim.v.count > 0 and tostring(vim.v.count) or ""
                    if confirm("Discard the change under the cursor?") then
                        vim.api.nvim_feedkeys(count .. vim.keycode("<Plug>fugitive:X"), "m", false)
                    end
                end, { buffer = ev.buf, nowait = true, silent = true, desc = "Discard change (confirm)" })
            end
        end,
    })

    -- Keep the TMP stash marker in the statusline fresh
    vim.api.nvim_create_autocmd({ "VimEnter", "FocusGained", "DirChanged" }, {
        group = vim.api.nvim_create_augroup("lex-git-stash-status", { clear = true }),
        callback = M.refresh_statusline,
    })
    vim.api.nvim_create_autocmd("User", {
        group = "lex-git-stash-status",
        pattern = "FugitiveChanged",
        callback = M.refresh_statusline,
    })
    M.refresh_statusline()
end

return M
