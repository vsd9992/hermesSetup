$ErrorActionPreference = 'Stop'
$installRoot = Split-Path -Parent $PSScriptRoot
$env:HERMES_HOME = Join-Path $installRoot 'hermes-home'
$native = Join-Path $env:HERMES_HOME 'bin\hermes.exe'
$cliArgs = @($args)
$profileArgs = @()
$profile = 'default'
if ($cliArgs.Count -ge 2 -and $cliArgs[0] -in '-p','--profile') {
    $profile = $cliArgs[1]
    $profileArgs = @('--profile', $profile)
    $cliArgs = @($cliArgs | Select-Object -Skip 2)
}

$continue = $cliArgs.Count -eq 1 -and $cliArgs[0] -in '-c','--continue'
$handoff = $cliArgs.Count -eq 1 -and $cliArgs[0] -eq 'handoff'
$startChat = $cliArgs.Count -eq 0 -or $continue -or $handoff -or
    ($cliArgs.Count -eq 1 -and $cliArgs[0] -eq 'chat')
if (!$startChat) {
    if ($cliArgs[0] -match '^(?:chat$|-[crz]$|--(?:continue|resume|query|in|tui)(?:=|$))') {
        $workspace = (Get-Location -PSProvider FileSystem).Path
        for ($index = 0; $index -lt $cliArgs.Count; $index++) {
            if ($cliArgs[$index] -eq '--') { break }
            if ($cliArgs[$index] -eq '--in' -and $index + 1 -lt $cliArgs.Count) {
                $workspace = $cliArgs[++$index]
            } elseif ($cliArgs[$index] -match '^--in=(.+)$') {
                $workspace = $Matches[1]
            }
        }
        & (Join-Path $installRoot 'Test-ProjectSkillCollisions.ps1') -ProjectPath $workspace
    }
    & $native @profileArgs @cliArgs
    exit $LASTEXITCODE
}

$options = @{ Profile = $profile; UseRunningServer = $true }
if ($continue) { $options.Continue = $true }
$current = Get-Item -LiteralPath (Get-Location -PSProvider FileSystem).Path
$project = $current
for ($candidate = $current; $candidate; $candidate = $candidate.Parent) {
    if (Test-Path -LiteralPath (Join-Path $candidate.FullName '.ai') -PathType Container) {
        $project = $candidate
        break
    }
    if (Test-Path -LiteralPath (Join-Path $candidate.FullName '.git')) {
        $project = $candidate
        break
    }
}
if ($project.FullName -notin @($project.PSDrive.Root, $env:USERPROFILE, $installRoot) -and
    !$project.FullName.StartsWith("$env:HERMES_HOME\", [StringComparison]::OrdinalIgnoreCase) -and
    $project.FullName -ne $env:HERMES_HOME) {
    $options.ProjectPath = $project.FullName
}
if ($handoff) {
    if (!$options.ProjectPath) { throw 'Start the handoff from the project directory.' }
    if ($profile -ne 'default') { throw 'Use the default manager profile for a project handoff.' }
    & (Join-Path $installRoot 'Test-ProjectSkillCollisions.ps1') -ProjectPath $options.ProjectPath
    $taskId = Read-Host 'Active task ID'
    if ($taskId -notmatch '^T-[A-Za-z0-9]+$') { throw 'Supply a valid active task ID.' }
    $taskPath = Join-Path $options.ProjectPath ".ai\tasks\active\$taskId.md"
    if (!(Test-Path -LiteralPath $taskPath -PathType Leaf)) {
        throw "Active task $taskId was not found in this project."
    }
    $progress = Read-Host 'Verified progress and evidence'
    $nextAction = Read-Host 'Next action'
    & (Join-Path $installRoot 'Project-Memory.ps1') -ProjectPath $options.ProjectPath `
        -Action Checkpoint -TaskId $taskId -Progress $progress -NextAction $nextAction | Out-Null
    Write-Host "Checkpoint saved for $taskId. Opening a fresh Hermes session."
    $options.TaskId = $taskId
}
& (Join-Path $installRoot 'Start-Hermes.ps1') @options
