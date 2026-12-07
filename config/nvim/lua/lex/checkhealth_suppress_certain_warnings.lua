-- Hide :checkhealth warnings/errors that I have reviewed and accepted.
--
-- Each entry is the *start* of the message text (after "WARNING"/"ERROR"),
-- compared as plain text, not a pattern. Only top-level report items can match.
-- When one does, the item is removed together with the indented lines
-- beneath it (ADVICE, stack traces, sub-bullets).
-- Section headers still show the original warning counts.
local ignored_health_messages = {
  -- No way to fix these while using tmux
  "Graphics protocol: not supported by this terminal",
  "tmux is detected. Images may not display correctly",

  -- Requires packages to update. Waiting until nvim 0.15 deprecates them.
  "vim.F.if_nil is deprecated. Feature will be removed in Nvim 0.15",

  -- lspconfig lists compound filetypes that only exist if a plugin defines them.
  -- Plain `c`, `cpp` and `yaml` buffers still attach clangd and yamlls.
  "Unknown filetype 'c.doxygen'",
  "Unknown filetype 'cpp.doxygen'",
  "Unknown filetype 'yaml.docker-compose'",
  "Unknown filetype 'yaml.gitlab'",
  "Unknown filetype 'yaml.helm-values'",

  -- Hard-coded informational note that blink.cmp always reports as a warning
  'Some providers may show up as "disabled" but are enabled dynamically',

  -- Mason toolchains for languages I don't use
  "luarocks: not available",
  "Composer: not available",
  "PHP: not available",
  "julia: not available",

  -- `gc` (operator) and `gcc` (line) are Neovim's built-in comment mappings
  "In mode `n`, <gc> overlaps with <gcc>:",
}

-- Returns the message of a top-level "- ... WARNING msg" / "- ... ERROR msg"
-- line, or nil for anything else (OK lines, indented lines, headers).
local function report_message(line)
  for _, level in ipairs({ "WARNING", "ERROR" }) do
    local _, finish = line:find("^%- [^%w]*" .. level .. " ")
    if finish then
      return line:sub(finish + 1)
    end
  end
end

local function is_ignored(message)
  for _, ignored in ipairs(ignored_health_messages) do
    if vim.startswith(message, ignored) then
      return true
    end
  end
  return false
end

vim.api.nvim_create_autocmd("FileType", {
  pattern = "checkhealth",
  callback = function(args)
    local buf = args.buf
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
    local kept = {}
    local skipping = false

    for _, line in ipairs(lines) do
      if line:match("^%s+%S") then
        -- Indented: belongs to the item above, so it goes if that item did.
        if not skipping then
          table.insert(kept, line)
        end
      else
        -- Blank line, section header or new top-level item ends any block.
        local message = report_message(line)
        skipping = message ~= nil and is_ignored(message)
        if not skipping then
          table.insert(kept, line)
        end
      end
    end

    if #kept ~= #lines then
      vim.bo[buf].modifiable = true
      vim.api.nvim_buf_set_lines(buf, 0, -1, false, kept)
      vim.bo[buf].modified = false
    end
  end,
})
