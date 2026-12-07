# Probably need to run the following manually first
# Set-ExecutionPolicy -Scope CurrentUser RemoteSigned

# Environment configuration
$Env:XDG_CONFIG_HOME = (Get-Item "$HOME\dotfiles\config").FullName

# Command line configuration
Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
Set-PSReadLineKeyHandler -Key 'Ctrl+u' -Function BackwardKillLine
Set-PSReadLineKeyHandler -Key 'Ctrl+k' -Function KillLine

# Interactive syntax highlighting
if (Get-Command Set-PSReadLineOption -ErrorAction SilentlyContinue) {
    Set-PSReadLineOption -Colors @{
        Default            = 'White'
        Command            = 'Cyan'
        Parameter          = 'Gray'
        String             = 'Green'
        Variable           = 'Yellow'
        Operator           = 'Gray'
        Keyword            = 'Magenta'
        Number             = 'White'
        Type               = 'Cyan'
        Member             = 'White'
        Comment            = 'DarkGray'
        Error              = 'Red'
        Emphasis           = 'Cyan'
        ContinuationPrompt = 'Gray'
    }
}

# PowerShell 7.2+ output formatting
if ($PSVersionTable.PSVersion -ge [version]'7.2') {
    $PSStyle.FileInfo.Directory    = $PSStyle.Foreground.BrightCyan
    $PSStyle.FileInfo.SymbolicLink = $PSStyle.Foreground.BrightMagenta
    $PSStyle.FileInfo.Executable   = $PSStyle.Foreground.BrightGreen
}

function prompt {
    "[$(Get-Date -Format 'HH:mm:ss')] $(Get-Location)`r`n> "
}

function Remove-TrailingWhitespace {
    param (
        [Parameter(Mandatory = $true)]
        [string]$Path
    )

    Get-ChildItem -Path $Path -Recurse -File |
    ForEach-Object {
        $content = Get-Content -LiteralPath $_.FullName -Raw
        $newContent = $content -replace '[ \t]+(?=\r?\n|$)', ''
        if ($content -ne $newContent) {
            [System.IO.File]::WriteAllText($_.FullName, $newContent)
        }
    }
}
