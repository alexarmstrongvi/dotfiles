################################################################################
# Windows dotfiles install. Run from the repo root:
#   powershell -ExecutionPolicy Bypass -File .\install.ps1 [-Machine <name>]
################################################################################
param (
    # Optional machine-specific setup script to run at the end:
    # machine\<name>.ps1 (e.g. -Machine divergent_desktop). This is the Windows
    # equivalent of symlinking a machine\*_bashrc.sh file on Linux/macOS
    [string]$Machine
)

function New-HardLinkChecked {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory=$true)]
        [string]$Path,

        [Parameter(Mandatory=$true)]
        [string]$Target
    )
    if ((Test-Path $Path) -And (Get-Item $Path).PSIsContainer) {
        # Directory target provided so assume caller wants to use target filename
        $Path = Join-Path -Path $Path -ChildPath (Split-Path -Path $Target -Leaf)
    }
    $drive1 = ([System.IO.Path]::GetPathRoot($Path)).ToUpper()
    $drive2 = ([System.IO.Path]::GetPathRoot($Target)).ToUpper()
    if ($drive1 -ne $drive2) {
        Write-Host "WARNING: Paths are on different drives: $drive1 and $drive2"
    # } else {
    #     Write-Host "DEBUG: Paths are both on drive $drive1"
    }
    if (Test-Path $Path) {
        Write-Host "Target path already exists. Consider renaming: $Path"
        return
    }
    $parent = Split-Path -Path $Path -Parent
    if (-Not (Test-Path $parent -PathType Container)) {
        Write-Host "Target path parent directory does not exist: $parent"
        return
    }
    # Write-Host "Creating hard link from $Target to $Path"
    cmd /c mklink /H "$Path" "$Target"
}

# Junctions are folder links that, unlike symlinks, don't need admin rights
function New-JunctionChecked {
    param (
        [Parameter(Mandatory=$true)]
        [string]$Path,

        [Parameter(Mandatory=$true)]
        [string]$Target
    )
    if (Test-Path $Path) {
        $existing = Get-Item $Path -Force
        Write-Host "Target path already exists. Skipping: $Path ($($existing.LinkType) -> $($existing.Target))"
        return
    }
    New-Item -ItemType Junction -Path $Path -Target $Target | Out-Null
    Write-Host "Created junction $Path -> $Target"
}

# XDG env vars not supported on windows so do text replace on all files with
# these variables
$xdgConfig = (Join-Path $PWD "config") -replace '\\', '/'
$settingsFile = Join-Path $PWD "config\vscode\settings.json"
(Get-Content $settingsFile -Raw) `
  -replace '\$XDG_CONFIG_HOME', $xdgConfig |
  Set-Content $settingsFile -Encoding utf8


# Powershell dotfiles
$tgtPath = (Get-Item ".\windows\Microsoft.PowerShell_profile.ps1").FullName
# NB: $PROFILE may not exist yet if VS Code is not installed
$dstDir = [System.IO.Path]::GetDirectoryName([System.IO.Path]::GetDirectoryName($PROFILE))

$dstPath = Join-Path -Path $dstDir -ChildPath "PowerShell/Microsoft.PowerShell_profile.ps1"
New-HardLinkChecked -Path $dstPath -Target $tgtPath
$dstPath = Join-Path -Path $dstDir -ChildPath "PowerShell/Microsoft.VSCode_profile.ps1"
New-HardLinkChecked -Path $dstPath -Target $tgtPath
$dstPath = Join-Path -Path $dstDir -ChildPath "WindowsPowerShell/Microsoft.PowerShell_profile.ps1"
New-HardLinkChecked -Path $dstPath -Target $tgtPath
$dstPath = Join-Path -Path $dstDir -ChildPath "WindowsPowerShell/Microsoft.VSCode_profile.ps1"
New-HardLinkChecked -Path $dstPath -Target $tgtPath

# VSCode dotfiles
$tgtPath = (Get-Item ".\config\vscode\keybindings.json").FullName
$dstDir = "$env:APPDATA\Code\User"
New-HardLinkChecked -Path $dstDir -Target $tgtPath

$tgtPath = (Get-Item ".\config\vscode\settings.json").FullName
$dstDir = "$env:APPDATA\Code\User"
New-HardLinkChecked -Path $dstDir -Target $tgtPath

Write-Host "Installing VSCode extensions"
$tgtPath = (Get-Item ".\config\vscode\install_extensions.sh").FullName
$dstPath  = Join-Path $PWD "config\vscode\install_extensions.ps1"
Copy-Item -Destination $dstPath -Path $tgtPath
& "$dstPath"

# Vim (cannot use hard links)
$dotfiles = Join-Path $HOME "dotfiles"
$vimPath = ($dotfiles -replace '\\', '/') + "/config/vim"

$bootstrap = @"
let s:dotvim = '$vimPath'

execute 'set runtimepath^=' . fnameescape(s:dotvim)
execute 'set runtimepath+=' . fnameescape(s:dotvim . '/after')

execute 'source ' . fnameescape(s:dotvim . '/vimrc')
"@

Set-Content "$HOME\.vimrc" $bootstrap -Encoding utf8
# Git Bash on Windows looks in U:\ drive
if (Test-Path "U:\") {
    Set-Content "U:\.vimrc" $bootstrap -Encoding utf8
}

# Neovim
# Neovim reads its config from %LOCALAPPDATA%\nvim on Windows (see
# :help base-directories) unless XDG_CONFIG_HOME is set (the PowerShell profile
# sets it, but only for PowerShell sessions). init.vim finds the shared Vim
# config in the 'vim' folder next to its own folder, hence the second junction
New-JunctionChecked -Path "$env:LOCALAPPDATA\nvim" -Target (Get-Item ".\config\nvim").FullName
New-JunctionChecked -Path "$env:LOCALAPPDATA\vim"  -Target (Get-Item ".\config\vim").FullName

# Machine specific setup
if ($Machine) {
    $machineScript = Join-Path $PSScriptRoot "machine\$Machine.ps1"
    if (Test-Path $machineScript) {
        Write-Host "Running machine setup: $machineScript"
        & $machineScript
    } else {
        Write-Host "ERROR: Machine setup script not found: $machineScript"
    }
}
