-- Make backup dir location similar to undo and swap directory. The default
-- (".,$XDG_STATE_HOME/nvim/backup//") would write backups next to the file.
vim.opt.backupdir = vim.fn.stdpath('state') .. "/backup//"

-- Neovim auto-creates the 'directory' (swap) and 'undodir' folders, but in
-- testing (0.12) not a custom 'backupdir', so create it here
vim.fn.mkdir(vim.opt.backupdir:get()[1], "p")

-- Python setup
local venv = vim.fn.stdpath('data') .. "/pyvenv"
local python_rel_path = vim.fn.has('win32') == 1 and "/Scripts/python.exe" or "/bin/python"
vim.g.python3_host_prog = venv .. python_rel_path
-- Nerd fonts
vim.g.have_nerd_font = true

-- require('lex.options') -- Set with vimrc config
-- require('lex.keymaps')
require('lex.plugin_manager_bootstrap')
require('lex.install_plugins')
require('lex.remap')
require('lex.checkhealth_suppress_certain_warnings')
