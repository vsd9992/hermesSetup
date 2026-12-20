<#
.SYNOPSIS
Save an assignment draft for an owner to review before local dispatch.
.DESCRIPTION
Evidence is the text available to the specialist. Include relevant excerpts
explicitly because local specialists receive only the assignment text.
The command returns the assignment path for New-LocalSpecialistApproval.ps1.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^T-[A-Za-z0-9]+$')][string]$TaskId,
    [Parameter(Mandatory)][ValidateSet('architect','developer','reviewer','researcher','strategist','writer')][string]$Role,
    [Parameter(Mandatory)][string]$Workspace,
    [Parameter(Mandatory)][string]$Objective,
    [Parameter(Mandatory)][string]$Evidence,
    [Parameter(Mandatory)][string]$Deliverable,
    [Parameter(Mandatory)][string]$AcceptanceCheck
)

$ErrorActionPreference = 'Stop'
$project = Get-Item -LiteralPath $Workspace
if ($project -isnot [IO.DirectoryInfo]) { throw 'Supply a project directory.' }
$taskRecord = Join-Path $project.FullName ".ai\tasks\active\$TaskId.md"
if (!(Test-Path -LiteralPath $taskRecord -PathType Leaf)) {
    throw "Active task $TaskId was not found in the selected workspace."
}
foreach ($value in $Objective, $Evidence, $Deliverable, $AcceptanceCheck) {
    if ([string]::IsNullOrWhiteSpace($value)) { throw 'Complete all assignment fields.' }
}

$body = @"
# Local specialist assignment

Task: $TaskId
Role: $($Role.ToLowerInvariant())
Workspace: $($project.FullName)

## Objective
$($Objective.Trim())

## Scope
Use the supplied evidence to produce the requested text. Project file references are pointers for the owner. Distinguish supplied statements from verified findings and report missing evidence.

## Evidence supplied
$($Evidence.Trim())

## Deliverable
$($Deliverable.Trim())

## Acceptance check
$($AcceptanceCheck.Trim())
"@
$utf8 = [Text.UTF8Encoding]::new($false)
if ($utf8.GetByteCount($body) -gt 65536) { throw 'The draft exceeds the local dispatch limit of 64 KiB.' }

$directory = Join-Path $PSScriptRoot 'hermes-home\delegation\assignments'
New-Item -ItemType Directory -Force $directory | Out-Null
$path = Join-Path $directory "$TaskId-$($Role.ToLowerInvariant())-$([Guid]::NewGuid().ToString('N')).md"
$temp = Join-Path $directory ([IO.Path]::GetRandomFileName())
try {
    [IO.File]::WriteAllText($temp, $body, $utf8)
    [IO.File]::Move($temp, $path)
} finally { if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) } }
$path
