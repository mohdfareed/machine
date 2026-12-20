#!/usr/bin/env pwsh
using namespace System.Management.Automation
using namespace System.Management.Automation.Language

# Add help to TabExpansion2 results from either source text or a parsed syntax tree.
param($result, $inputScript, $ast)

function _UpdateCompletionHelp($completion, $source, $syntax) {
    $matchesToUpdate = $completion.CompletionMatches

    # All parameter candidates at the cursor belong to the same command.
    $owner = $null
    if ($matchesToUpdate.ResultType -contains 'ParameterName') {
        try {
            $owner = _FindParameterOwner $completion $source $syntax
        } catch {
            # Incomplete input can still have useful command completions.
            $owner = $null
        }
    }

    # CompletionResult is immutable. Replace only entries with a usable tooltip.
    for ($i = 0; $i -lt $matchesToUpdate.Count; $i++) {
        $item = $matchesToUpdate[$i]
        try {
            $help = _GetCompletionHelp $item $owner
            if (-not $help) { continue }

            $tip = ($help | Out-String -Width 80).TrimEnd()
            $matchesToUpdate[$i] = [CompletionResult]::new(
                $item.CompletionText, $item.ListItemText, $item.ResultType, $tip
            )
        } catch {
            # Keep this item's original tooltip if lookup or formatting fails.
            continue
        }
    }

    return $completion
}

function _ResolveCommand($name) {
    $command = Get-Command $name -ErrorAction Stop
    if ($command.CommandType -eq 'Alias') {
        return $command.ResolvedCommand
    }
    return $command
}

function _FindParameterOwner($completion, $source, $syntax) {
    # Reuse the caller's syntax tree when PowerShell already parsed the input.
    if (-not $syntax) {
        $syntax = [Parser]::ParseInput($source, [ref]$null, [ref]$null)
    }

    # In nested expressions, the smallest enclosing command owns the parameter.
    $start = $completion.ReplacementIndex
    $end = $start + $completion.ReplacementLength
    $commands = $syntax.FindAll({
        param($node)
        $node -is [CommandAst] -and
            $node.Extent.StartOffset -le $start -and
            $node.Extent.EndOffset -ge $end
    }, $true)

    $owner = $commands |
        Sort-Object { $_.Extent.EndOffset - $_.Extent.StartOffset } |
        Select-Object -First 1

    # A dynamically invoked command may have no static name.
    if ($owner -and ($name = $owner.GetCommandName())) {
        return _ResolveCommand $name
    }
}

function _GetCompletionHelp($item, $owner) {
    # Leave native executables, paths and argument values to their own completers.
    switch ($item.ResultType) {
        'Command' {
            $command = _ResolveCommand $item.ListItemText
            if ($command.CommandType -notin 'Cmdlet', 'Function', 'Filter') { return }
        }
        'ParameterName' {
            if (-not $owner) { return }
            $command = $owner
        }
        default { return }
    }

    # Qualify the name so help comes from the module that supplied the command.
    $name = $command.Name
    if ($command.ModuleName) {
        $name = "$($command.ModuleName)\$name"
    }
    if ($item.ResultType -eq 'Command') {
        return Get-Help $name -ErrorAction Stop
    }

    # Resolve aliases such as -ea: to the full parameter name for Get-Help.
    $parameter = $item.CompletionText.TrimStart('-').TrimEnd(':')
    foreach ($entry in $command.Parameters.Values) {
        if ($entry.Name -eq $parameter -or $entry.Aliases -contains $parameter) {
            return Get-Help $name -Parameter $entry.Name -ErrorAction Stop
        }
    }
}

_UpdateCompletionHelp $result $inputScript $ast
