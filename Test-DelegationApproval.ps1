<#
.SYNOPSIS
Checks a local approval against a proposed specialist invocation.
.DESCRIPTION
Read an owner-created JSON record from hermes-home/delegation/approvals/<id>.json.
Required fields are id, state, task_id, role, provider, model, workspace,
assignment_sha256, expires_at (ISO 8601 with offset), and max_attempts.
The assignment file is the exact package approved by the owner, including its
objective, permitted actions, disclosure scope, and expected result.
This command validates a request. It does not launch a provider or reserve an attempt.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^AUTH-[A-Za-z0-9-]{1,64}$')][string]$ApprovalId,
    [Parameter(Mandatory)][ValidatePattern('^T-[A-Za-z0-9]+$')][string]$TaskId,
    [Parameter(Mandatory)][ValidateSet('architect','developer','reviewer','researcher','strategist','writer')][string]$Role,
    [Parameter(Mandatory)][string]$Provider,
    [Parameter(Mandatory)][string]$Model,
    [Parameter(Mandatory)][string]$Workspace,
    [Parameter(Mandatory)][string]$AssignmentPath,
    [ValidateRange(1,2147483647)][int]$Attempt = 1
)

$ErrorActionPreference = 'Stop'
$approvalDirectory = Join-Path $PSScriptRoot 'hermes-home\delegation\approvals'
$approvalPath = Join-Path $approvalDirectory "$ApprovalId.json"

function Assert-LocalPath([System.IO.FileSystemInfo]$Item) {
    $entry = $Item
    while ($entry) {
        if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "Delegation paths must be direct paths. Found a link at $($entry.FullName)."
        }
        $entry = if ($entry -is [IO.FileInfo]) { $entry.Directory } else { $entry.Parent }
    }
}

if (!(Test-Path -LiteralPath $approvalPath -PathType Leaf)) {
    throw "Approval $ApprovalId is missing."
}
$approvalFile = Get-Item -LiteralPath $approvalPath
Assert-LocalPath $approvalFile
if ($approvalFile.Length -gt 16384) { throw 'Approval record is too large.' }
$approval = [IO.File]::ReadAllText($approvalFile.FullName) | ConvertFrom-Json
if ($approval -isnot [PSCustomObject] -or $approval.id -cne $ApprovalId -or
    $approval.state -cne 'approved') {
    throw "Approval $ApprovalId is invalid, revoked, or not approved."
}

$expiration = [DateTimeOffset]::MinValue
if ($approval.expires_at -isnot [string] -or
    $approval.expires_at -notmatch '^\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|[+-]\d{2}:\d{2})$' -or
    ![DateTimeOffset]::TryParse($approval.expires_at, [Globalization.CultureInfo]::InvariantCulture,
        [Globalization.DateTimeStyles]::None, [ref]$expiration)) {
    throw "Approval $ApprovalId has an invalid expiration."
}
if ($expiration -le [DateTimeOffset]::UtcNow) { throw "Approval $ApprovalId has expired." }
if (($approval.max_attempts -isnot [int] -and $approval.max_attempts -isnot [long]) -or
    $Attempt -gt $approval.max_attempts) {
    throw "Attempt $Attempt is outside approval $ApprovalId."
}

$directory = Get-Item -LiteralPath $Workspace
$assignment = Get-Item -LiteralPath $AssignmentPath
if ($directory -isnot [IO.DirectoryInfo] -or $assignment -isnot [IO.FileInfo]) {
    throw 'Supply a workspace directory and an assignment file.'
}
Assert-LocalPath $directory
Assert-LocalPath $assignment

$expected = @{
    task_id = $TaskId
    role = $Role.ToLowerInvariant()
    provider = $Provider
    model = $Model
}
foreach ($field in $expected.Keys) {
    if ($approval.$field -isnot [string] -or $approval.$field -cne $expected[$field]) {
        throw "Approval $ApprovalId does not match the requested $field."
    }
}
if ($approval.workspace -isnot [string] -or $approval.workspace -ne $directory.FullName) {
    throw "Approval $ApprovalId does not match the requested workspace."
}
$hash = (Get-FileHash -LiteralPath $assignment.FullName -Algorithm SHA256).Hash
if ($approval.assignment_sha256 -isnot [string] -or $approval.assignment_sha256 -ne $hash) {
    throw "The assignment does not match the approved content."
}

[pscustomobject]@{
    ApprovalId = $ApprovalId
    TaskId = $TaskId
    Role = $Role
    Provider = $Provider
    Model = $Model
    Workspace = $directory.FullName
    AssignmentSha256 = $hash
    Attempt = $Attempt
    ExpiresAt = $expiration
}
