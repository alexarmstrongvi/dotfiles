--------------------------------------------------------------------------------init.lua
-- Neovim colorschemes
vim.cmd.colorscheme('vscode')
-- vim.cmd.colorscheme('tokyonight') -- Not Working
-- vim.cmd.colorscheme('rose-pine') -- Not Working
-- Vim colorschemes
-- vim.cmd.colorscheme("gruvbox")
-- vim.cmd.colorscheme("jellybeans")

-- vim.api.nvim_set_hl(0, "Normal", { bg = "none"})
-- vim.api.nvim_set_hl(0, "NormalFloat", { bg = "none"})

-- vscode = require('vscode')
-- vscode.setup({
--     italic_comments = true,
-- })
-- vscode.load()

--------------------------------------------------------------------------------
local treesitter = require('nvim-treesitter')
treesitter.install({
    -- Parsers Neovim already bundles. Installing them here keeps them in sync
    -- with nvim-treesitter's queries (bundled ones may be older)
    "c",
    "lua",
    "vim",
    "vimdoc",
    "query",
    -- User specific
    "python",
    "cpp",
    "bash",
    "cmake",
    "diff",
    "markdown",
    "markdown_inline",
    "git_rebase",
    "gitcommit",
    -- "gitignore",
    "make",
    "regex",
    "rust",
    "toml",
    "yaml",
})

vim.api.nvim_create_autocmd('FileType', {
    group = vim.api.nvim_create_augroup('lex-treesitter', {clear = true}),
    callback = function(ev)
        local lang = vim.treesitter.language.get_lang(ev.match)
        if not vim.list_contains(treesitter.get_available(), lang) then
            return
        end
        treesitter.install(lang):await(function()
            vim.schedule(function()
                if vim.api.nvim_buf_is_valid(ev.buf) then
                    pcall(vim.treesitter.start, ev.buf, lang)
                end
            end)
        end)
    end,
})

--------------------------------------------------------------------------------
require('blink.cmp').setup {
    -- NOTE: Copied from installation instructions (cmp.saghen.dev/installation#lazy-nvim)

    -- 'default' (recommended) for mappings similar to built-in completions (C-y to accept)
    -- 'super-tab' for mappings similar to vscode (tab to accept)
    -- 'enter' for enter to accept
    -- 'none' for no mappings
    --
    -- All presets have the following mappings:
    -- C-space: Open menu or open docs if already open
    -- C-n/C-p or Up/Down: Select next/previous item
    -- C-e: Hide menu
    -- C-k: Toggle signature help (if signature.enabled = true)
    --
    -- See :h blink-cmp-config-keymap for defining your own keymap
    keymap = { preset = 'enter' },

    appearance = {
      -- 'mono' (default) for 'Nerd Font Mono' or 'normal' for 'Nerd Font'
      -- Adjusts spacing to ensure icons are aligned
      nerd_font_variant = 'mono'
    },

    -- (Default) Only show the documentation popup when manually triggered
    completion = { documentation = { auto_show = false } },

    -- Use Neovim's built-in command-line completion (set by 'wildmode' in the
    -- vimrc: 1st Tab completes the common prefix, 2nd lists, 3rd+ cycles).
    -- blink's cmdline <Tab> instead accepts the first match immediately
    cmdline = { enabled = false },

    -- Default list of enabled providers defined so that you can extend it
    -- elsewhere in your config, without redefining it, due to `opts_extend`
    sources = {
      default = { 'lsp', 'path', 'snippets', 'buffer' },
    },

    -- Shows a signature help window while you type arguments for a function
    signature = { enabled = true },

    -- (Default) Rust fuzzy matcher for typo resistance and significantly better performance
    -- You may use a lua implementation instead by using `implementation = "lua"` or fallback to the lua implementation,
    -- when the Rust fuzzy matcher is not available, by using `implementation = "prefer_rust"`
    --
    -- See the fuzzy documentation for more information
    fuzzy = { implementation = "prefer_rust_with_warning" }
}

--------------------------------------------------------------------------------
local conform = require('conform')
conform.setup {
    formatters_by_ft = {
        lua = { "stylua" },
        -- Skipping ruff_format because sometimes I use non-complient formatting
        python = { "ruff_fix", "ruff_organize_imports" },
        rust = { "rustfmt", lsp_format = "fallback" },
    },
}
vim.keymap.set('n', "<leader>cf",
    function()
        conform.format({
            async = true,
            lsp_format = "fallback"
        })
    end,
    { desc = "Format" }
)

require("hardtime").setup()

--------------------------------------------------------------------------------
if vim.g.have_nerd_font then
    require("mini.icons").setup()
    MiniIcons.mock_nvim_web_devicons()
end

--------------------------------------------------------------------------------
local telescope = require("telescope")
local telescope_actions = require("telescope.actions")
local rg_args = {
    "--hidden",
    "--no-ignore",
    "--glob=!**/.git/**",
    "--glob=!build*/**",
}

telescope.setup {
    defaults = {
        path_display = { "truncate" },
        history = {
            limit = 100,
            cycle_wrap = true,
        },
        mappings = {
            i = {
                ["<C-Up>"] = telescope_actions.cycle_history_prev,
                ["<C-Down>"] = telescope_actions.cycle_history_next,
            },
        },
    },
    pickers = {
        find_files = {
            find_command = vim.list_extend(
                { "rg", "--files" },
                rg_args
            ),
        },
        live_grep = {
            additional_args = function()
                return vim.deepcopy(rg_args)
            end,
        },
    },
}

vim.api.nvim_create_autocmd("User", {
    pattern = "TelescopePreviewerLoaded",
    callback = function()
        vim.opt_local.foldenable = false
    end,
})
pcall(telescope.load_extension, 'fzf')
local builtin = require("telescope.builtin")
vim.keymap.set("n", "<leader>ff", builtin.find_files, { desc = "Telescope find files" })
vim.keymap.set("n", "<leader>fg", builtin.live_grep, { desc = "Telescope find string" })
vim.keymap.set("n", "<leader>fs", builtin.grep_string, { desc = "Telescope grep selection" })

--------------------------------------------------------------------------------
--- UI
--------------------------------------------------------------------------------
require('lualine').setup {
    options = {
        path = 1, -- relative path (to CWD)
        icons_enabled = false,
        theme = 'auto',
        component_separators = '|',
        section_separators = '',
    },
}
require("ibl").setup() -- a.k.a. indent-blankline.nvim
require("nvim-navic").setup {
    highlight = true,
    lsp = {
        auto_attach = true,
    },
}
vim.o.winbar = "%{%v:lua.require'nvim-navic'.get_location()%}"

require('gitsigns').setup {
    on_attach = function(bufnr)
        local gitsigns = require('gitsigns')

        local function map(mode, l, r, opts)
            opts = opts or {}
            opts.buffer = bufnr
            vim.keymap.set(mode, l, r, opts)
        end

        map('n', '<leader>hd', gitsigns.diffthis)
    end
}
-- Resize diff windows to fit contents of file tree buffer
vim.api.nvim_create_autocmd("FileType", {
    pattern = "gitsigns-diff",
    callback = function(args)
        vim.schedule(function()
            local win = vim.fn.bufwinid(args.buf)
            if win == -1 then
                return
            end

            local width = 0
            for _, line in ipairs(
                vim.api.nvim_buf_get_lines(args.buf, 0, -1, false)
            ) do
                width = math.max(width, vim.fn.strwidth(line))
            end

            vim.wo[win].wrap = false
            vim.api.nvim_win_set_width(win, width + 10)
            vim.wo[win].winfixwidth = true

            -- Equally split remaining window width between file diff views
            vim.api.nvim_win_call(win, function()
                vim.cmd("wincmd =")
            end)
        end)
    end,
})

require('todo-comments').setup {
    signs = false,
}

-- Defaults: rendered in normal mode, raw text on the cursor line / in insert
-- mode. Checkboxes, headings, bold, etc. need no extra setup
require('render-markdown').setup {
    html = { enabled = false },
    latex = { enabled = false },
}


--------------------------------------------------------------------------------
--- Editing
--------------------------------------------------------------------------------
require('guess-indent').setup()
require("mini.align").setup {
    -- mappings = {
    --    start = "ga", -- Keep default over LSP Goto Code Action
    -- },
}
require("nvim-surround").setup()

--------------------------------------------------------------------------------
-- Warning suppression
vim.g.loaded_node_provider = 0
vim.g.loaded_perl_provider = 0
vim.g.loaded_ruby_provider = 0
