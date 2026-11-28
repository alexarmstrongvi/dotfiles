" Load Vim configuration
" See https://neovim.io/doc/user/nvim.html#nvim-from-vim
if empty($XDG_CONFIG_HOME)
    let $XDG_CONFIG_HOME = $HOME."/.config"
endif
set runtimepath^=$XDG_CONFIG_HOME/vim
set runtimepath+=$XDG_CONFIG_HOME/vim/after
" NOTE: lazy.nvim resets 'packpath' to just $VIMRUNTIME when it starts
" (performance.reset_packpath), so Vim's pack/myplugins/* plugins are NOT
" loaded in Neovim even with this line. See :help lazy.nvim-configuration
let &packpath=&runtimepath
source $XDG_CONFIG_HOME/vim/vimrc

" Load Neovim configuration
source $XDG_CONFIG_HOME/nvim/init_from_vim.lua
