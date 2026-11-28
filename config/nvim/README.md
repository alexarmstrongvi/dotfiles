Neovim Configuration
====================

Setup procedure
* `init.vim`
    * Automatically found and used to initialize Neovim instead of init.lua
    * Basic path setup and then sources `vim/vimrc` and `init_from_vim.lua`
    * -> `init_from_vim.lua`
        * -> `lua/lex/init.lua`
            * -> `lua/lex/plugin_manager_bootstrap.lua` - installs lazy.nvim
            * -> `lua/lex/install_plugins.lua` - lazy.nvim plugin specs
                * -> `lua/lex/plugins/lspconfig.lua`
            * -> `lua/lex/remap.lua`
* `after/` - Configuration of plugins after they have been setup
    * `after/plugin/init.lua`
