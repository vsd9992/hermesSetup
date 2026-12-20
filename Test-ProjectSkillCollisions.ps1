[CmdletBinding()]
param([Parameter(Mandatory)][string]$ProjectPath)

$ErrorActionPreference = 'Stop'
$workspace = Get-Item -LiteralPath $ProjectPath
if ($workspace -isnot [IO.DirectoryInfo]) { throw 'Supply a project directory.' }

$launcher = Join-Path $PSScriptRoot 'hermes-home\bin\hermes.exe'
$runtimeJson = & $launcher --print-runtime-command
if ($LASTEXITCODE -ne 0 -or !$runtimeJson) {
    throw 'Hermes could not resolve its managed Python runtime for the project skill check.'
}
$runtime = ConvertFrom-Json -InputObject ($runtimeJson -join [Environment]::NewLine)
$python = $runtime[0]
$checker = Join-Path $PSScriptRoot 'bin\check_project_skills.py'
$result = & $python -I -B -X utf8 $checker $workspace.FullName
if ($LASTEXITCODE -ne 0) {
    if ($result) { throw ($result -join [Environment]::NewLine) }
    throw 'Hermes could not check the workspace for protected skill names.'
}
