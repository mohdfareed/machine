#!/usr/bin/env pwsh
using namespace Microsoft.PowerShell

# profile.ps1 loads this file once per shell. The setup below registers the
# completers that supply suggestions and the keys that open each picker.
#
# On Tab, PowerShell finds the matches, help.ps1 adds searchable
# descriptions, and fzf returns the number of the chosen match. PSReadLine
# then inserts the original completion into the command you're editing.

# ═════════════════════════════════════════════════════════════════════════════
# MARK: Environment
# ═════════════════════════════════════════════════════════════════════════════

# Let Carapace use other shells' completers when available. Ask it to put
# descriptions in ToolTip so the picker can show them beside the names.
$env:CARAPACE_BRIDGES = 'zsh,fish,bash,inshellisense'
$env:CARAPACE_TOOLTIP = '1'

# Alt+C needs directories to enter. Ctrl+T can insert any path.
$env:FZF_ALT_C_COMMAND = 'fd --type directory --color=never'
$env:FZF_CTRL_T_COMMAND = 'fd --color=never'

# The ~ lets fzf size each picker to its input. Short lists stay compact,
# while long lists can use the full terminal height and scroll earlier output up.
$env:FZF_DEFAULT_OPTS = '--ansi --layout=reverse --height=~100% --preview-window=right:50%'
$env:FZF_ALT_C_OPTS = '--preview "ls --color=always -TL=2 -- {}"'

# For Ctrl+T, fzf writes the selected path to a temporary file named by {f}.
# Read it literally so spaces and quotes survive. The profile's ls and cat
# functions show a directory tree or the contents of the selected file.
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

# PSReadLine edits the command line. Its inline suggestion comes from
# history, independently of the completion menu that opens on Tab.
Import-Module PSReadLine
Set-PSReadLineOption -PredictionSource History -PredictionViewStyle InlineView
Set-PSReadLineKeyHandler -Key Alt+k -Function ShowKeyBindings

# macOS converts Zed's startup carriage returns to LF (Ctrl+Enter) before raw mode.
if ($IsMacOS -and $env:ZED_TERM -eq 'true') {
    Set-PSReadLineKeyHandler -Chord Ctrl+Enter -Function AcceptLine
}

# PSFzf handles the file, directory and history shortcuts. Ctrl+R searches
# whole commands, while Alt+A picks a single argument from a past command.
Import-Module PSFzf
Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t'
Set-PsFzfOption -PSReadlineChordSetLocation 'Alt+c'
Set-PsFzfOption -PSReadlineChordReverseHistory 'Ctrl+r'
Set-PsFzfOption -PSReadlineChordReverseHistoryArgs 'Alt+a'

# Carapace generates PowerShell code that registers argument completers for
# the CLIs it supports. TabExpansion2 will call them as needed.
carapace _carapace powershell | Out-String | Invoke-Expression

# Load tool-specific registrations last so they can override Carapace.
# For example, the generated mc.ps1 asks the installed mc for suggestions.
Get-ChildItem "$ConfigHome/completions/*.ps1" -ErrorAction Ignore |
ForEach-Object { . $_.FullName }

# ═════════════════════════════════════════════════════════════════════════════
# MARK: Tab completion
# ═════════════════════════════════════════════════════════════════════════════

# Bind last because generated completers can also assign Tab. Shift+Tab at
# the prompt keeps PowerShell's built-in menu available as a fallback.
Set-PSReadLineKeyHandler -Key Shift+Tab -Function MenuComplete
Set-PSReadLineKeyHandler -Key Tab -BriefDescription 'Search completions and help' -ScriptBlock {
    # The cursor can be in the middle of a pipeline or a partially typed word.
    # TabExpansion2 tells us both what fits here and which characters to replace.
    $line = $null
    $cursor = 0
    [PSConsoleReadLine]::GetBufferState([ref]$line, [ref]$cursor)
    $result = TabExpansion2 $line $cursor
    $items = $result.CompletionMatches
    if (!$items.Count) { return }

    # A single match goes straight to insertion. Only multiple matches need
    # help lookups, a search prompt and a choice from the user.
    $index = 0
    if ($items.Count -gt 1) {
        # Only the selected row reaches the preview. fzf replaces {f} with
        # a temporary filename, so completion text stays out of the command.
        $scriptPath = "$PSScriptRoot/preview.ps1".Replace("'", "''")
        $preview = "& '$scriptPath' {f}"

        # Measure the actual input rows, including wrapped lines. Start fzf
        # below the entire command even if Tab was pressed in the middle.
        [PSConsoleReadLine]::SetCursorPosition(0)
        $start = [Console]::CursorTop
        [PSConsoleReadLine]::SetCursorPosition($line.Length)
        $end = [Console]::CursorTop
        $promptRows = $end - $start + (Get-PSReadLineOption).ExtraPromptLineCount

        # Use the empty rows below the command even for a short match list,
        # since the preview shares its height. If the prompt is near the
        # bottom, make room for up to three matches plus search and separator.
        # Three matches the built-in Shift+Tab behavior.
        $available = [Console]::WindowHeight - ($end - [Console]::WindowTop) - 1
        $minimum = [Math]::Min(3, $items.Count) + 2
        $height = [Math]::Max($available, $minimum)
        $options = @(
            "--height=$height", '--no-mouse', '--layout=reverse', '--info=inline-right'
            '--prompt=', '--ghost=Ctrl+/  Toggle detailed help panel    Ctrl+U/D  Scroll'

            # Search the first two fields. The preview can still read the whole
            # row. {n} returns its zero-based input index even after reordering.
            '--delimiter=\t', '--with-nth=1,2', '--tabstop=22', '--accept-nth={n}'

            # Inside fzf, Tab and Shift+Tab move down and up. Ctrl+/ opens
            # the right pane without taking rows away from the match list.
            '--bind=tab:down,btab:up,ctrl-/:toggle-preview', '--no-multi', '--no-hscroll'

            # Scroll the preview independently of selection. Ctrl+U/D also
            # work on laptop keyboards without dedicated Page Up/Down keys.
            '--bind=ctrl-u:preview-half-page-up,ctrl-d:preview-half-page-down'
            '--bind=pgup:preview-page-up,pgdn:preview-page-down'
            '--with-shell=pwsh -NoProfile -NonInteractive -Command'
            "--preview=$preview", '--preview-window=right,55%,wrap,hidden'
        )

        # fzf returns to the input row, which may have scrolled up. Redrawing
        # at PSReadLine's old row would duplicate the prompt after a blank gap.
        # Esc is a normal cancellation, so keep the last command's exit code.
        $lastStatus = $global:LASTEXITCODE
        $index = & "$PSScriptRoot/help.ps1" $result $line | fzf @options
        $global:LASTEXITCODE = $lastStatus
        $row = [Console]::CursorTop
        if ($row -ne $end) {
            [PSConsoleReadLine]::InvokePrompt($null, [Math]::Max(0, $row - $promptRows))
        }
        [PSConsoleReadLine]::SetCursorPosition($cursor)
        if ($null -eq $index -or $index -notmatch '^\d+$') { return }
    }

    # The visible label can differ from the text to insert. For example,
    # PowerShell displays Recurse but supplies -Recurse for the command line.
    $item = $items[[int]$index]
    $text = $item.CompletionText

    # A directory can be the start of a longer path. Add the platform's
    # separator inside any closing quote, unless one is already present.
    $insideQuote = $false
    if ($item.ResultType -eq 'ProviderContainer') {
        $insideQuote = $text.EndsWith("'") -or $text.EndsWith('"')
        $end = $text.Length - [int]$insideQuote
        if ($text[$end - 1] -notin '/', '\') {
            $text = $text.Insert($end, [IO.Path]::DirectorySeparatorChar)
        }
    }

    # Replace only the span PowerShell identified. For a quoted directory,
    # move back inside the quote so the next Tab completes its children.
    [PSConsoleReadLine]::Replace($result.ReplacementIndex, $result.ReplacementLength, $text)
    if ($insideQuote) { [PSConsoleReadLine]::BackwardChar() }
}
