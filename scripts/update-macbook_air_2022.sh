# Brew
brew update # sync base of available packages and versions
brew upgrade --greedy # install upgrades
brew cleanup --prune=1 -s
brew doctor

# UV
uv tool upgrade --all
uv cache prune

# NeoVim
nvim --headless "+Lazy! update" +qa

# macOS
softwareupdate --list

# Mac App Store
mas upgrade

# Git submodules
git -C ~/dotfiles submodule update --remote -- config/vim/pack
git -C ~/dotfiles diff --submodule=log -- config/vim/pack   # review, then commit

## Manual
# Open neovim and run...
# :Mason
#   C - Check for new versions (all packages) 
#   U - Update all outdated packages
# :checkhealth
