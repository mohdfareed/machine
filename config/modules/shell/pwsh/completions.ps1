#!/usr/bin/env pwsh

# ═════════════════════════════════════════════════════════════════════════════
# MARK: Environment
# ═════════════════════════════════════════════════════════════════════════════

# Configure completions.
$env:CARAPACE_BRIDGES = 'zsh,fish,bash,inshellisense'
$env:CARAPACE_TOOLTIP = '1'

# Configure fuzzy search.
$env:FZF_ALT_C_COMMAND = 'fd --type directory --color=never'
$env:FZF_CTRL_T_COMMAND = 'fd --color=never'

# Configure file and directory previews.
$env:FZF_DEFAULT_OPTS = '--ansi --layout=reverse --height=40% --preview-window=right:50%'
$env:FZF_ALT_C_OPTS = '--preview "ls --color=always -TL=2 -- {}"'
$env:FZF_CTRL_T_OPTS = @(
    '--with-shell "pwsh -NonInteractive -Command"'
    '--preview "$p = Get-Content -LiteralPath {f} -TotalCount 1;'
    'if (Test-Path -LiteralPath $p -PathType Container) {'
    'ls --color=always -TL=2 -- $p'
    '} else { cat --color=always -- $p }"'
) -join ' '

# ═════════════════════════════════════════════════════════════════════════════
# MARK: Completions
# ═════════════════════════════════════════════════════════════════════════════

# Enable history and completion.
Import-Module PSReadLine
Set-PSReadLineOption -PredictionSource History -PredictionViewStyle InlineView
Set-PSReadLineKeyHandler -Key Alt+k -Function ShowKeyBindings

# macOS converts Zed's startup carriage returns to LF (Ctrl+Enter) before raw mode.
if ($IsMacOS -and $env:ZED_TERM -eq 'true') {
    Set-PSReadLineKeyHandler -Chord Ctrl+Enter -Function AcceptLine
}

# Enable fuzzy search (150ms).
Import-Module PSFzf
Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t'
Set-PsFzfOption -PSReadlineChordSetLocation 'Alt+c'
Set-PsFzfOption -PSReadlineChordReverseHistory 'Ctrl+r'
Set-PsFzfOption -PSReadlineChordReverseHistoryArgs 'Alt+a'

# Load carapace completions (150ms).
carapace _carapace powershell | Out-String | Invoke-Expression

# Load user completions.
Get-ChildItem "$ConfigHome/Completions/*.ps1" -ErrorAction Ignore |
ForEach-Object { . $_.FullName }

# Enable tab completions (50ms).
Import-Module PSCompletions

# ═════════════════════════════════════════════════════════════════════════════
# MARK: TabExpansion2 wrapper
# ═════════════════════════════════════════════════════════════════════════════

# Preserve the original once, including across profile reloads.
if (-not (Test-Path Function:OriginalTabExpansion2)) {
    Copy-Item Function:TabExpansion2 Function:global:OriginalTabExpansion2
}

& {
    $original = Get-Command OriginalTabExpansion2
    $metadata = [System.Management.Automation.CommandMetadata]::new($original)
    $proxy = [System.Management.Automation.ProxyCommand]
    $binding = $proxy::GetCmdletBindingAttribute($metadata)
    $parameters = $proxy::GetParamBlock($metadata)

    $completionHelp = (Get-Command "$PSScriptRoot/completion-help.ps1").ScriptBlock
    $body = {
        $result = & $original @PSBoundParameters
        & $completionHelp $result $inputScript $ast
    }

    $wrapper = [scriptblock]::Create(
        "$binding`nparam($parameters)`n$body"
    ).GetNewClosure()

    Set-Item Function:global:TabExpansion2 $wrapper
}
