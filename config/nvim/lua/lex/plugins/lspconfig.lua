-- LSP plugin setup
return {
    -- `lazydev` configures Lua LSP for your Neovim config, runtime and plugins
    -- used for completion, annotations and signatures of Neovim apis
    { 'folke/lazydev.nvim',
        ft = 'lua',
        opts = {
            library = {
                -- Load luvit types when the `vim.uv` word is found
                { path = '${3rd}/luv/library', words = { 'vim%.uv' } },
            },
        },
    },

    -- Main LSP configuration
    { 'neovim/nvim-lspconfig',
        dependencies = {
            -- Automatically install LSPs to stdpath for neovim
            { 'mason-org/mason.nvim', opts = {} },
            'mason-org/mason-lspconfig.nvim',
            'WhoIsSethDaniel/mason-tool-installer.nvim',

            -- Completion engine.
            'saghen/blink.cmp',

            -- Useful status updates for LSP
            -- { 'j-hui/fidget.nvim', opts = {} },
        },
        config = function()
            vim.api.nvim_create_autocmd('LspAttach', {
                group = vim.api.nvim_create_augroup('lsp-attach', { clear = true }),
                callback = function(event)
                    -- define mappings specific for LSP related items. It sets the
                    -- mode, buffer and description for us each time.
                    local map = function(keys, func, desc, mode)
                        mode = mode or 'n'
                        vim.keymap.set(mode, keys, func, { buf = event.buf, desc = 'LSP: ' .. desc })
                    end

                    -- Find references for the word under your cursor.
                    map('grr', require('telescope.builtin').lsp_references, '[G]oto [R]eferences')

                    -- Jump to the implementation of the word under your cursor.
                    map('gri', require('telescope.builtin').lsp_implementations, '[G]oto [I]mplementation')
                    -- Jump to the definition of the word under your cursor.
                    map('gd', require('telescope.builtin').lsp_definitions, '[G]oto [D]efinition')
                    map('gD', vim.lsp.buf.declaration, '[G]oto [D]eclaration')

                    -- Fuzzy find all the symbols in your current document.
                    --  Symbols are things like variables, functions, types, etc.
                    map('gO', require('telescope.builtin').lsp_document_symbols, 'Open Document Symbols')

                    -- Fuzzy find all the symbols in your current workspace.
                    --  Similar to document symbols, except searches over your entire project.
                    map('gW', require('telescope.builtin').lsp_dynamic_workspace_symbols, 'Open Workspace Symbols')

                    -- Jump to the type of the word under your cursor.
                    --  Useful when you're not sure what type a variable is and you want to see
                    --  the definition of its *type*, not where it was *defined*.
                    map('grt', require('telescope.builtin').lsp_type_definitions, '[G]oto [T]ype Definition')

                    -- The following two autocommands are used to highlight references of the
                    -- word under your cursor when your cursor rests there for a little while.
                    --    See `:help CursorHold` for information about when this is executed
                    -- When you move your cursor, the highlights will be cleared (the second autocommand).
                    local client = vim.lsp.get_client_by_id(event.data.client_id)
                    if client and client:supports_method('textDocument/documentHighlight', event.buf) then
                        local highlight_augroup = vim.api.nvim_create_augroup('kickstart-lsp-highlight', { clear = false })
                        vim.api.nvim_create_autocmd({ 'CursorHold', 'CursorHoldI' }, {
                            buf = event.buf,
                            group = highlight_augroup,
                            callback = vim.lsp.buf.document_highlight,
                        })

                        vim.api.nvim_create_autocmd({ 'CursorMoved', 'CursorMovedI' }, {
                            buf = event.buf,
                            group = highlight_augroup,
                            callback = vim.lsp.buf.clear_references,
                        })

                        vim.api.nvim_create_autocmd('LspDetach', {
                            group = vim.api.nvim_create_augroup('kickstart-lsp-detach', { clear = true }),
                            callback = function(event2)
                                vim.lsp.buf.clear_references()
                                vim.api.nvim_clear_autocmds { group = 'kickstart-lsp-highlight', buf = event2.buf }
                            end,
                        })
                    end

                    -- The following code creates a keymap to toggle inlay hints in your
                    -- code, if the language server you are using supports them
                    --
                    -- This may be unwanted, since they displace some of your code
                    if client and client:supports_method('textDocument/inlayHint', event.buf) then
                      map('<leader>th', function()
                        vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled { bufnr = event.buf })
                      end, '[T]oggle Inlay [H]ints')
                    end

                    if client and client.name == 'clangd' then
                        map(
                            "<M-o>",
                            "<cmd>LspClangdSwitchSourceHeader<CR>",
                            "Toggle between C/C++ source and header files"
                        )
                    end
                end,
            })
            -- Diagnostic Config
            -- See :help vim.diagnostic.Opts
            vim.diagnostic.config {
                severity_sort = true,
                float = { border = 'rounded', source = 'if_many' },
                underline = { severity = vim.diagnostic.severity.ERROR },
                signs = vim.g.have_nerd_font and {
                    text = {
                        [vim.diagnostic.severity.ERROR] = '󰅚 ',
                        [vim.diagnostic.severity.WARN]  = '󰀪 ',
                        [vim.diagnostic.severity.INFO]  = '󰋽 ',
                        [vim.diagnostic.severity.HINT]  = '󰌶 ',
                    },
                } or {},
                virtual_text = {
                    source = 'if_many',
                    spacing = 2,
                },
                jump = {
                    on_jump = function(_, bufnr)
                        vim.diagnostic.open_float({
                            bufnr = bufnr,
                            scope = 'cursor',
                            focus = false,
                        })
                    end
                }
            }

            local servers = {
                -- For a list of valid Neovim LSP server names, enter
                -- :help lspconfig-all
                -- Langauage server installations are managed by mason
                -- :Mason
                'vimls', -- Vim (a.k.a. vim-language-server)
                ---- Python ----
                -- pyright,
                'ruff',
                -- ty,
                'pyrefly',
                -----------------
                'bashls',        -- Bash (a.k.a. bash-language-server)
                'clangd',        -- C, C++
                'neocmake',      -- CMake (a.k.a. neocmakelsp). Prebuilt binary,
                                 -- unlike cmake-language-server which needs Python
                'yamlls',        -- YAML (a.k.a yaml-language-server)
                'rust_analyzer', -- Rust
                'lua_ls',        -- Lua (a.k.a. lua-language-server, sumneko_lua)
            }

            require('mason-tool-installer').setup {
                ensure_installed = vim.list_extend(
                    {
                        'stylua', -- Used to format Lua code
                    },
                    servers
                )
            }

            vim.lsp.config('clangd', {
                -- cmd = { "clangd", "--clang-tidy"},
                cmd = {'clangd', '--background-index', '--clang-tidy'},
                init_options = {
                    fallbackFlags = { '-std=c++23' },
                },
            })

            vim.lsp.config('lua_ls', {
                settings = {
                    Lua = {
                        completion = {
                            callSnippet = 'Replace',
                        }
                    }
                }
            })

            vim.lsp.enable(servers)

        end,
    },
}
