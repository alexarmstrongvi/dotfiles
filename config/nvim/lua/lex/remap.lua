-- Workaround for issue with :Texplore in NeoVim
-- Opening a file from :Tabexplore gives the following error:
    -- Error detected while processing function <SNR>55_NetrwBrowseChgDir:
    -- line  172:
    -- E471: Argument required: keepj keepalt 2wincmd 1
-- vim.keymap.set('n', '<leader>te', ':tabnew<CR>:Lexplore<CR>')

-- Diagnostic keymaps
vim.keymap.set('n', '<leader>?', vim.diagnostic.open_float, { desc = 'Open floating diagnostic message' })
vim.keymap.set('n', '<leader>dq', vim.diagnostic.setloclist, { desc = 'Open diagnostics list' })
