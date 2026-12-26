#!/usr/bin/env pwsh
using namespace System.Management.Automation.Language

# TabExpansion2 owns insertion. Emit exactly one row per result, in order,
# so fzf's selected index always refers to the original completion.
param($result, $line)

# The innermost command owns the argument, even in a pipeline or subexpression.
# Insert a placeholder for an empty argument because the parser excludes
# trailing spaces from command extents. Never evaluate the input.
function _FindCommand {
    $start = $result.ReplacementIndex
    if (!$result.ReplacementLength) { $line = $line.Insert($start, 'x') }
    $tree = [Parser]::ParseInput($line, [ref]$null, [ref]$null)
    $tree.FindAll({
        param($node)
        $node -is [CommandAst] -and $node.Extent.StartOffset -le $start -and
            $node.Extent.EndOffset -ge $start + $result.ReplacementLength
    }, $true) | Select-Object -Last 1
}

# Only public values may enter fzf's input, even with the pane closed.
# Other variables retain their tooltip. Never expand a provider expression.
function _VariableHelp($reference) {
    if ($reference -match '^\$env:(PATH|PSModulePath|GOPATH|HOME|USERPROFILE|EDITOR|VISUAL|SHELL|TERM)$') {
        $text = [Environment]::GetEnvironmentVariable($Matches[1])
        if ($Matches[1] -in 'PATH', 'PSModulePath') { $text = $text -replace [IO.Path]::PathSeparator, "`n" }
        return "System.String`n$text"
    }
    if ($reference -eq '$PSVersionTable') { return ($PSVersionTable | Out-String -Width 70) }
    if ($reference -eq '$PWD') { return $PWD.Path }
    if ($reference -match '^\$(HOME|PSHOME|PROFILE|PID|ShellId|PSEdition|IsWindows|IsLinux|IsMacOS|IsCoreCLR|true|false)$') {
        $public = Get-Variable -Scope Global -Name $Matches[1] -ValueOnly
        return "$($public.GetType().FullName)`n$public"
    }
    'Value hidden'
}

# These profile functions forward to native programs. Other functions use
# their own help instead of trying to interpret arbitrary wrapper code.
$tools = @{ cat = 'bat'; ls = 'eza'; ll = 'eza'; lls = 'eza'; lt = 'eza'; llt = 'eza'; llts = 'eza' }
$items = $result.CompletionMatches
$owner = $null
if ($items.ResultType -contains 'ParameterName' -or $items.ResultType -contains 'ParameterValue') {
    $syntax = _FindCommand
    if ($syntax -and ($target = $syntax.GetCommandName())) {
        $owner = Get-Command -Name ([WildcardPattern]::Escape($target)) -ErrorAction Ignore
        if ($owner.CommandType -eq 'Alias') { $owner = $owner.ResolvedCommand }
    }
    # Fetch descriptions once for the entire menu. PowerShell resolves short
    # parameter aliases such as -ad when we look up individual rows below.
    if ($owner -and $items.ResultType -contains 'ParameterName') {
        $parameters = @(Get-Help $owner.Name -Parameter '*' -ErrorAction Ignore)
    }
}

# Index loaded commands once. Importing modules for every possible match
# would slow broad searches such as Get- before the menu even opens.
$commands = @{}
if ($items.ResultType -contains 'Command') {
    foreach ($cmd in (Get-Command -ListImported -CommandType Alias, Cmdlet, Function, Filter)) {
        $commands[$cmd.Name] = $cmd
    }
}

foreach ($item in $items) {
    $label = $item.ListItemText
    $summary = $item.ToolTip.Trim()
    $value = $item.CompletionText
    $preview = @{}

    switch ($item.ResultType) {
        'Command' {
            $cmd = $commands[$value]
            if ($cmd.CommandType -eq 'Alias') { $cmd = $cmd.ResolvedCommand }
            if ($tools[$value]) { $preview.Tool = $tools[$value] }
            elseif ($cmd.CommandType -eq 'Application') { $preview.Tool = $cmd.Name }
            elseif (!$cmd -and [IO.Path]::IsPathRooted($summary)) {
                $preview.Tool = [IO.Path]::GetFileName($summary)
            } elseif ($cmd.ScriptBlock -and !$cmd.ModuleName) {
                # The profile-free preview cannot see a session function.
                $help = $cmd.ScriptBlock.Ast.GetHelpContent()
                if ($help.Synopsis) { $summary = $help.Synopsis }
                $preview.Text = @($help.Synopsis; $item.ToolTip; $help.Description; $help.Examples) -join "`n"
            } elseif ($cmd.ModuleName) { $preview.Command = "$($cmd.ModuleName)\$($cmd.Name)" }
            elseif ($value -match '^(?:[\w.-]+\\)?\w+-[\w-]+$') { $preview.Command = $value }
        }
        'ParameterName' {
            if (!$owner) { break }
            $key = $value.TrimStart('-').TrimEnd(':')
            try { $key = $owner.ResolveParameter($key).Name } catch { break }
            # Selecting from the original array preserves PowerShell's
            # parameter help formatting, including required and default values.
            $entry = $parameters.Where({ $_.Name -eq $key }, 'First')[0]
            if ($entry) {
                $paragraphs = @($entry.Description.Text) -notmatch '^\s*>'
                if ($paragraphs[0]) { $summary = $paragraphs[0] -replace '\*\*', '' }
                $preview.Text = $entry | Out-String -Width 80
            }
        }
        'ParameterValue' {
            if (!$owner) { break }
            # Carapace returns both CLI arguments and quoted paths here.
            # Only the preview checks the highlighted path on disk.
            $arg = $value.TrimEnd().Trim("'`"").Replace("''", "'")
            $preview.Tool = if ($owner.CommandType -eq 'Application') { $owner.Name } else { $tools[$owner.Name] }
            if ($preview.Tool) {
                if (!$summary -or $arg -match '[/\\]$') { $preview.Path = $arg }
                $preview.Argument = $arg
                $first = $syntax.CommandElements[1]
                if ($first -and $first.Extent.StartOffset -lt $result.ReplacementIndex) {
                    $preview.Subcommand = $first.Extent.Text
                }
            }
        }
        'ProviderContainer' { $preview.Path = $item.ToolTip }
        'ProviderItem' { $preview.Path = $item.ToolTip }
        'Variable' { $preview.Text = _VariableHelp $value }
        'History' { $preview.Text = $value }
    }

    # fzf searches only the first two fields. Keep ANSI styles intact but
    # flatten control characters that could split a row. JSON carries the
    # selected preview's literal data, including multiline text, as one field.
    if ($summary -eq $label) { $summary = '' }
    $fields = ($label, $summary) -creplace '(?!\e\[[0-9;:]*m)\p{Cc}', ' ' -replace ' +', ' '
    $fields += ConvertTo-Json -InputObject $preview -Compress
    $fields -join "`t"
}
