################################################################################
# Setup for my Divergent work desktop (Windows, no admin rights)
#
# Run through the main install script from the repo root:
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 -Machine divergent_desktop
# Assumes a clean setup (Vim/Neovim not yet run). Safe to re-run.
################################################################################

# Set an environment variable for this user account. 'User' scope needs no
# admin and is saved permanently, but only programs started afterwards see it,
# so close all terminals (including Windows Terminal itself) afterwards.
# On this machine each Get/SetEnvironmentVariable call takes 10-30s, so log
# progress and timings
function Set-UserEnvVar {
    param (
        [Parameter(Mandatory=$true)]
        [string]$Name,

        [Parameter(Mandatory=$true)]
        [string]$Value
    )
    $timer = [System.Diagnostics.Stopwatch]::StartNew()
    Write-Host "Reading user env var $Name (can take 10-30s)..."
    $current = [Environment]::GetEnvironmentVariable($Name, 'User')
    Write-Host "    done in $([int]$timer.Elapsed.TotalSeconds)s"
    if ($current -eq $Value) {
        Write-Host "    already set to $Value"
        return
    }
    if ($current) {
        Write-Host "    WARNING: Not changing $Name. Already set to: $current"
        return
    }
    $timer.Restart()
    Write-Host "Setting user env var $Name = $Value (can take 10-30s)..."
    [Environment]::SetEnvironmentVariable($Name, $Value, 'User')
    Write-Host "    done in $([int]$timer.Elapsed.TotalSeconds)s (close all terminals to use it)"
}

#-------------------------------------------------------------------------------
# Home folder
#-------------------------------------------------------------------------------
# Vim, Neovim, Git and Git Bash use %HOME% as the home folder if it is set,
# otherwise %HOMEDRIVE%%HOMEPATH% (see :help $HOME-windows). On this machine
# that is U:\, a slow network drive. Set HOME to the local profile folder
# (C:\Users\<me>, the same folder PowerShell's $HOME uses) so their files stay
# local, e.g. Vim's .vimrc, viminfo and vimfiles folder, ~\.gitconfig, ~\.ssh
# for Git's ssh, Git Bash's .bashrc and history.
# Python, pip and conda use %USERPROFILE% (already C:\Users\<me>), not HOME.
$newHome = $env:USERPROFILE  # C:\Users\<me>
Set-UserEnvVar -Name HOME -Value $newHome

#-------------------------------------------------------------------------------
# XDG data/state/cache folders
#-------------------------------------------------------------------------------
# With HOME set, the vimrc would default these to the same folders anyway, but
# only once it runs. Without them, Neovim puts its swap, undo and shada files in
# %LOCALAPPDATA%\nvim-data at startup, then its plugins, Mason servers and
# backups under ~\.local after the vimrc sets them (stdpath() follows these
# variables). Setting them beforehand keeps all of Neovim's files under ~\.local
# XDG_CONFIG_HOME is not set here: the PowerShell profile sets it for
# PowerShell sessions only (windows\Microsoft.Powershell_profile.ps1)
Set-UserEnvVar -Name XDG_DATA_HOME  -Value "$newHome\.local\share"
Set-UserEnvVar -Name XDG_STATE_HOME -Value "$newHome\.local\state"
Set-UserEnvVar -Name XDG_CACHE_HOME -Value "$newHome\.cache"

#-------------------------------------------------------------------------------
# Check Vim will read the .vimrc that install.ps1 wrote to ~\.vimrc
#-------------------------------------------------------------------------------
# Vim uses the first of: $VIMINIT, <home>\_vimrc, <home>\.vimrc,
# <home>\vimfiles\vimrc, $VIM\_vimrc (see :help vimrc), so only VIMINIT or a
# _vimrc in the home folder can hide <home>\.vimrc
$vimrc = Join-Path $newHome ".vimrc"
if (-Not (Test-Path $vimrc)) {
    Write-Host "WARNING: $vimrc not found. Re-run install.ps1"
}
if ($env:VIMINIT) {
    Write-Host "WARNING: VIMINIT is set, so Vim will ignore $vimrc. VIMINIT = $env:VIMINIT"
}
$underscoreVimrc = Join-Path $newHome "_vimrc"
if (Test-Path $underscoreVimrc) {
    Write-Host "WARNING: Vim will read $underscoreVimrc instead of $vimrc. Rename it to use these dotfiles"
}
