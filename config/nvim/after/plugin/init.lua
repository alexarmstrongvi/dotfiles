--------------------------------------------------------------------------------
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
telescope.setup{
    pickers = {
        find_files = {
            find_command = {
                "rg",
                "--files",
                "--hidden",
                "--glob=!**/.git/*",
            },
        },
    },
}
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
