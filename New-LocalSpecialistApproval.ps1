<#
.SYNOPSIS
Approve a reviewed assignment for a specialist running on the local model.
.DESCRIPTION
Run this command after reviewing the assignment file. The approval is bound to
the active project task, role, workspace, file hash, expiration, and attempt limit.
The command returns the approval ID. Pass it to Invoke-LocalSpecialist.ps1
with the same task, role, workspace and assignment file.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^T-[A-Za-z0-9]+$')][string]$TaskId,
    [Parameter(Mandatory)][ValidateSet('architect','developer','reviewer','researcher','strategist','writer')][string]$Role,
    [Parameter(Mandatory)][string]$Workspace,
    [Parameter(Mandatory)][string]$AssignmentPath,
    [Parameter(Mandatory)][ValidateRange(1,2147483647)][int]$ValidForMinutes,
    [ValidateRange(1,2147483647)][int]$MaxAttempts = 1
)

$ErrorActionPreference = 'Stop'
$project = Get-Item -LiteralPath $Workspace
$assignment = Get-Item -LiteralPath $AssignmentPath
if ($project -isnot [IO.DirectoryInfo] -or $assignment -isnot [IO.FileInfo]) {
    throw 'Supply a workspace directory and an assignment file.'
}
$taskRecord = Join-Path $project.FullName ".ai\tasks\active\$TaskId.md"
if (!(Test-Path -LiteralPath $taskRecord -PathType Leaf)) {
    throw "Active task $TaskId was not found in the selected workspace."
}
if ($assignment.Length -eq 0 -or $assignment.Length -gt 65536) {
    throw 'Supply a nonempty UTF-8 assignment of at most 64 KiB.'
}
$utf8 = [Text.UTF8Encoding]::new($false, $true)
$assignmentBytes = [IO.File]::ReadAllBytes($assignment.FullName)
if ([string]::IsNullOrWhiteSpace($utf8.GetString($assignmentBytes).TrimStart([char]0xFEFF))) {
    throw 'The assignment contains no instructions.'
}
$sha = [Security.Cryptography.SHA256]::Create()
try { $hash = [BitConverter]::ToString($sha.ComputeHash($assignmentBytes)).Replace('-', '') }
finally { $sha.Dispose() }

$id = 'AUTH-' + [Guid]::NewGuid().ToString('N')
$now = [DateTimeOffset]::UtcNow
$record = [ordered]@{
    id = $id
    state = 'approved'
    task_id = $TaskId
    role = $Role.ToLowerInvariant()
    provider = 'local-llama'
    model = 'local-ai'
    workspace = $project.FullName
    assignment_sha256 = $hash
    created_at = $now.ToString('o')
    expires_at = $now.AddMinutes($ValidForMinutes).ToString('o')
    max_attempts = $MaxAttempts
}
$directory = Join-Path $PSScriptRoot 'hermes-home\delegation\approvals'
New-Item -ItemType Directory -Force $directory | Out-Null
$path = Join-Path $directory "$id.json"
$temp = Join-Path $directory ([IO.Path]::GetRandomFileName())
try {
    [IO.File]::WriteAllText($temp, ($record | ConvertTo-Json), $utf8)
    [IO.File]::Move($temp, $path)
} finally { if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) } }
$id
