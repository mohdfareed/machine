#!/usr/bin/env pwsh
# fzf passes the selected row in a file. Treat every field as data, never
# a shell expression. Expensive lookups run only while the pane is visible.
param([Parameter(Mandatory)][string]$RowFile)

$PSStyle.OutputRendering = 'Ansi'
$label, $summary, $json = (Get-Content -LiteralPath $RowFile -TotalCount 1) -split "`t", 3
$preview = ConvertFrom-Json -InputObject $json
$width = [Math]::Max(30, [int]$env:FZF_PREVIEW_COLUMNS - 2)

# PowerShell help and man pages share headings and option syntax.
function _ShowManual($text) {
    if (Get-Command bat -CommandType Application -ErrorAction Ignore) {
        $text | bat --no-config --paging=never --color=always --style=plain --language=man
    } else { $text }
}

function _ShowPath($entry) {
    if ($entry.PSIsContainer) {
        # Change only the child process's directory. A short root leaves
        # room for the children in a small preview.
        Set-Location -LiteralPath $entry.FullName -ErrorAction Stop
        eza --tree --level=1 --group-directories-first --git --icons=always --color=always -- .
        return
    }

    # Links, hidden files, large files and unfamiliar formats get metadata
    # only. Limit the amount read even for a recognized text file.
    "$($entry.Name)    $($entry.Length) bytes    $($entry.LastWriteTime)"
    if ($entry.LinkType -or $entry.Length -gt 1MB -or $entry.FullName -match '[/\\]\.' -or
        $entry.Name -match 'secret|password|credential|token|private') { return }
    if ($entry.Extension -in '.md', '.rst', '.txt', '.ps1', '.py', '.rs', '.go', '.js', '.ts', '.css') {
        bat --no-config --paging=never --color=always --style=plain --line-range=:150 -- $entry.FullName
    }
}

function _ShowNativeHelp {
    $tool = $preview.Tool -replace '\.exe$', ''
    if ($tool -notmatch '^[\w][\w.+-]*$') { return }
    $arg = $preview.Argument
    $sub = $preview.Subcommand ?? $arg
    if ($sub -notmatch '^[\w][\w-]*$') { $sub = $null }

    # Public mc pages describe other programs. Delegate to the machine CLI
    # only after verifying the uv launcher. Never run a suggested executable.
    if ($tool -eq 'mc') {
        $launcher = if ($IsWindows) { "$HOME/.local/bin/mc.exe" } else { "$HOME/.local/bin/mc" }
        $mc = Get-Item -LiteralPath $launcher -ErrorAction Ignore
        if ($mc.ResolvedTarget -notmatch '[/\\]tools[/\\]machine[/\\](bin|Scripts)[/\\]mc(\.exe)?$') {
            return 'Use mc --help for the installed machine CLI.'
        }
        $env:COLUMNS = "$width"
        $env:FORCE_COLOR = '1'
        if ($sub) { & $launcher $sub --help 2>$null; if (!$LASTEXITCODE) { return } }
        & $launcher --help
        return
    }

    # Try the subcommand before the tool. For flags, start at the matching
    # manual entry when available. Never download pages during completion.
    $pages = @(if ($sub) { "$tool-$sub" }; $tool)
    $hasExamples = Get-Command tldr -CommandType Application -ErrorAction Ignore
    $hasManual = !$IsWindows -and (Get-Command man -CommandType Application -ErrorAction Ignore)
    $env:MANPAGER = 'cat'
    $env:MANWIDTH = "$width"
    foreach ($page in $pages) {
        $manual = $null
        if ($hasManual -and $arg -match '^--?[\w-]+=?$') {
            $manual = @(man $page 2>$null) -replace '.\x08', ''
            $flag = [regex]::Escape($arg.TrimEnd('='))
            $hit = $manual | Select-String -CaseSensitive "^\s*(?:-\S+[, ]+\s*)?$flag(?![\w-])" |
                Select-Object -First 1
            if ($hit) { _ShowManual $manual[($hit.LineNumber - 1)..($manual.Count - 1)]; return }
        }
        if ($hasExamples) {
            $examples = tldr --no-auto-update --color always -- $page 2>$null
            if (!$LASTEXITCODE -and $examples) { return $examples }
        }
        if ($hasManual) {
            $manual ??= @(man $page 2>$null) -replace '.\x08', ''
            if ($manual) { _ShowManual $manual; return }
        }
    }
    "No local examples or manual found for $tool."
}

# Specific providers take precedence over generic CLI help. A path supplied
# by Carapace can also be an ordinary argument, so verify it first.
if ($preview.Path) {
    $entry = Get-Item -LiteralPath $preview.Path -Force -ErrorAction Ignore
    if ($entry -is [IO.FileSystemInfo]) { _ShowPath $entry; return }
}
if ($preview.Command) {
    $help = Get-Help -Name $preview.Command -Full -ErrorAction Ignore
    if ($help) { _ShowManual ($help | Out-String -Width $width); return }
}

# Other result types (members, types, keywords, etc.) keep their provider's
# tooltip instead of loading assemblies or guessing a documentation topic.
"$($PSStyle.Foreground.BrightCyan)$label$($PSStyle.Reset)"
if ($preview.Text) { _ShowManual $preview.Text; return }
if ($summary -and (!$preview.Tool -or $preview.Argument)) { $summary }
if ($preview.Tool) { _ShowNativeHelp }
