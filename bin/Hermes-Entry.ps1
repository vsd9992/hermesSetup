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
$startChat = $cliArgs.Count -eq 0 -or $continue -or
    ($cliArgs.Count -eq 1 -and $cliArgs[0] -eq 'chat')
if (!$startChat) {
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
& (Join-Path $installRoot 'Start-Hermes.ps1') @options
