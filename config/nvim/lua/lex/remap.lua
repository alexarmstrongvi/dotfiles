-- Workaround for issue with :Texplore in NeoVim
-- Opening a file from :Tabexplore gives the following error:
    -- Error detected while processing function <SNR>55_NetrwBrowseChgDir:
    -- line  172:
    -- E471: Argument required: keepj keepalt 2wincmd 1
-- vim.keymap.set('n', '<leader>te', ':tabnew<CR>:Lexplore<CR>')

-- Diagnostic keymaps
vim.keymap.set('n', '<leader>?', vim.diagnostic.open_float, { desc = 'Open floating diagnostic message' })
vim.keymap.set('n', '<leader>dq', vim.diagnostic.setloclist, { desc = 'Open diagnostics list' })

-- Todo list: open ~/todo.md in a new tab (close with :q to go back)
vim.api.nvim_create_user_command('Todo', 'tabedit ~/todo.md', { desc = 'Open todo list in a tab' })
vim.keymap.set('n', '<leader>td', '<Cmd>Todo<CR>', { desc = 'Open todo list' })
