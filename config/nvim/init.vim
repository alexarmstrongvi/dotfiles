" Load Vim configuration
" See https://neovim.io/doc/user/nvim.html#nvim-from-vim

" Shared Vim config folder: the 'vim' folder next to this 'nvim' folder. Found
" relative to this file instead of via $XDG_CONFIG_HOME so it also works on
" Windows, where Neovim reads its config from %LOCALAPPDATA%\nvim (a junction to
" config/nvim) and ~/.config doesn't exist. Also used by
" lua/lex/install_plugins.lua
let s:nvimdir = expand('<sfile>:p:h')
let g:vimdir = fnamemodify(s:nvimdir, ':h') . '/vim'

" 'execute' + fnameescape() is needed because the paths are in variables and
" may contain spaces
execute 'set runtimepath^=' . fnameescape(g:vimdir)
execute 'set runtimepath+=' . fnameescape(g:vimdir . '/after')
" NOTE: lazy.nvim resets 'packpath' to just $VIMRUNTIME when it starts
" (performance.reset_packpath), so Vim's pack/myplugins/* plugins are NOT
" loaded in Neovim even with this line. See :help lazy.nvim-configuration
let &packpath=&runtimepath
execute 'source ' . fnameescape(g:vimdir . '/vimrc')

" Load Neovim configuration
execute 'source ' . fnameescape(s:nvimdir . '/init_from_vim.lua')
