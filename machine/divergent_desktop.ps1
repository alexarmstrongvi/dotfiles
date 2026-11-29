################################################################################
# Setup for my Divergent work desktop (Windows, no admin rights)
#
# Run through the main install script from the repo root:
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -Machine divergent_desktop
# Safe to re-run.
################################################################################

# On this machine HOME is unset and HOMEDRIVE+HOMEPATH is U:\ (a network
# drive), so Vim and Neovim treat U:\ as home (see :help $HOME-windows), while
# PowerShell's $HOME is the local C:\Users\<me>.
$vimHome = "$env:HOMEDRIVE$env:HOMEPATH"
Write-Host "Vim/Neovim home folder: $vimHome"

#-------------------------------------------------------------------------------
# XDG data/state/cache folders
#-------------------------------------------------------------------------------
# If these are unset, the vimrc defaults them to <home>\.local\... (U:\), which
# would put Vim's swap/undo/backup files on the network drive. Neovim's
# stdpath() also follows them, so its plugins (lazy.nvim) and language servers
# (Mason) would go there too. Point them at the local user profile instead.
# XDG_CONFIG_HOME is not set here: the PowerShell profile sets it for
# PowerShell sessions only (windows\Microsoft.Powershell_profile.ps1)
$xdgVars = [ordered]@{
    XDG_DATA_HOME  = "$env:USERPROFILE\.local\share"
    XDG_STATE_HOME = "$env:USERPROFILE\.local\state"
    XDG_CACHE_HOME = "$env:USERPROFILE\.cache"
}
foreach ($name in $xdgVars.Keys) {
    $value   = $xdgVars[$name]
    $current = [Environment]::GetEnvironmentVariable($name, 'User')
    if ($current -eq $value) {
        continue
    }
    if ($current) {
        Write-Host "WARNING: Not changing user env var $name. Already set to: $current"
        continue
    }
    # 'User' scope is saved for this account (no admin needed) and applies to
    # programs started after this, so open a new terminal afterwards
    [Environment]::SetEnvironmentVariable($name, $value, 'User')
    Write-Host "Set user env var $name = $value (open a new terminal to use it)"
}

#-------------------------------------------------------------------------------
# Check Vim will read the .vimrc that install.ps1 wrote to U:\
#-------------------------------------------------------------------------------
# Vim uses the first of: $VIMINIT, <home>\_vimrc, <home>\.vimrc,
# <home>\vimfiles\vimrc, $VIM\_vimrc (see :help vimrc), so only VIMINIT or a
# _vimrc in the home folder can hide <home>\.vimrc
$vimrc = Join-Path $vimHome ".vimrc"
if (-Not (Test-Path $vimrc)) {
    Write-Host "WARNING: $vimrc not found. Copy it from $HOME\.vimrc"
}
if ($env:VIMINIT) {
    Write-Host "WARNING: VIMINIT is set, so Vim will ignore $vimrc. VIMINIT = $env:VIMINIT"
}
$underscoreVimrc = Join-Path $vimHome "_vimrc"
if (Test-Path $underscoreVimrc) {
    Write-Host "WARNING: Vim will read $underscoreVimrc instead of $vimrc. Rename it to use these dotfiles"
}
