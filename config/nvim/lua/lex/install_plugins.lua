--------------------------------------------------------------------------------
-- Declare plugins to install with minimal configuration
-- Preferred that configuration be moved to it's own file
local lazy = require('lazy')

-- Shared Vim config folder. Set in init.vim
local vimdir = vim.g.vimdir
local vim_start_plugins = vimdir .. "/pack/myplugins/start"
local vim_opt_plugins = vimdir .. "/pack/myplugins/opt"

local specs = {
    -- Language Server Protocol (LSP) configuration and plugins
    require("lex.plugins.lspconfig"),

    -- Highlight, edit, and navigate code
    {
        'nvim-treesitter/nvim-treesitter',
        branch = 'main',
        lazy = false,
        build = ':TSUpdate',
    },

    -- Autocompletion
    {
        'saghen/blink.cmp',
        version = '1.*',
        dependencies = {
            'rafamadriz/friendly-snippets'
        },
    },

    -- Autoformatting
    'stevearc/conform.nvim',

    -- Force me to use good vim habits
    {
        "m4xshen/hardtime.nvim",
        lazy = false,
        dependencies = { "MunifTanjim/nui.nvim" },
    },

    ----------------------------------------------------------------------------
    --- UI
    ----------------------------------------------------------------------------
    -- Colorschemes
    'Mofiqul/vscode.nvim',

    -- Statusline (See `:help lualine.txt`)
    {
        'nvim-lualine/lualine.nvim',
        dependencies = { 'nvim-mini/mini.icons' },
    },
    -- Icons for telescope, which-key, etc. Mocks nvim-web-devicons (see
    -- after/plugin/init.lua) so plugins that expect it keep working
    { 'nvim-mini/mini.icons', version = '*', enabled = vim.g.have_nerd_font },
    -- Add indentation guides (i.e. vertical lines identifying code blocks)
    -- See `:help ibl`
    'lukas-reineke/indent-blankline.nvim',
    -- Add status line with code context (e.g. what function is my cursor in)
    'SmiteshP/nvim-navic',
    -- Add indicators for git status of specific lines (i.e. whether they are
    -- new or modified)
    'lewis6991/gitsigns.nvim',
    -- Highlight todo, notes, etc in comments
    {
        'folke/todo-comments.nvim',
        dependencies = { 'nvim-lua/plenary.nvim' },
    },
    -- Render markdown in the buffer (headings, checkboxes, bold, etc.)
    {
        'MeanderingProgrammer/render-markdown.nvim',
        dependencies = { 'nvim-treesitter/nvim-treesitter', 'nvim-mini/mini.icons' },
    },
    -- Show pending keybinds
    { 'folke/which-key.nvim', event = 'VimEnter' },

    ----------------------------------------------------------------------------
    --- Editing
    ----------------------------------------------------------------------------
    -- Detect tabstop and shiftwidth automatically
    'NMAC427/guess-indent.nvim',
    -- auto-align
    { 'nvim-mini/mini.align', version = '*' }, -- Stable branch
    -- Add, change, and delete surrounding objects
    {
        "kylechui/nvim-surround",
        version = "^4.0.0", -- Use for stability; omit to use `main` branch for the latest features
    },
    -- Text objects shared with Vim, loaded from the git submodules in
    -- config/vim/pack/myplugins/start. lazy.nvim resets 'packpath' so Vim's
    -- pack/ folder isn't used in Neovim; `dir` loads a local plugin instead.
    -- Lazy doesn't update these; update the submodules with git.
    -- See :help lazy.nvim-plugin-spec (Spec Source: dir)
    { dir = vim_start_plugins .. "/vim-indent-object" },
    { dir = vim_start_plugins .. "/vim-textobj-line",
        dependencies = { dir = vim_start_plugins .. "/vim-textobj-user" } },

    -- Undo Tree
    -- 'mbbill/undotree',

    -- Git integration (:Git, :GBrowse). Loaded from the same submodules Vim
    -- uses (pack/myplugins/opt) so both editors share one copy; see the note
    -- above on `dir` plugins. Update the submodules with git, not lazy.
    { dir = vim_opt_plugins .. "/vim-fugitive" },
    { dir = vim_opt_plugins .. "/vim-rhubarb",
        dependencies = { dir = vim_opt_plugins .. "/vim-fugitive" } },

    -- Fuzzy finder
    { 'nvim-telescope/telescope.nvim',
        version = '*',
        dependencies = {
            'nvim-lua/plenary.nvim',
            { 'nvim-mini/mini.icons', enabled = vim.g.have_nerd_font },
            -- Fuzzy Finder Algorithm which requires local dependencies to be built.
            {
                'nvim-telescope/telescope-fzf-native.nvim',
                build = 'cmake -S. -Bbuild -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release --target install',
                cond = function()
                    return vim.fn.executable 'cmake' == 1
                end,
            },
        },
    },
}

local opts = {
    rocks = { enabled = false },
    performance = {
        rtp = {
            paths = {
                vimdir,
                vimdir .. "/after"
            }
        }
    },
}

lazy.setup(specs, opts)
