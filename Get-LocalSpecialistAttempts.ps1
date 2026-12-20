[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Workspace,
    [ValidatePattern('^T-[A-Za-z0-9]+$')][string]$TaskId,
    [switch]$IncludeVerified,
    [switch]$IncludeReconciled
)

$ErrorActionPreference = 'Stop'
$project = Get-Item -LiteralPath $Workspace
if ($project -isnot [IO.DirectoryInfo]) { throw 'Supply a project directory.' }
$root = Join-Path $PSScriptRoot 'hermes-home\delegation\attempts'
if (!(Test-Path -LiteralPath $root -PathType Container)) { return }
$reviewCommand = Join-Path $PSScriptRoot 'Review-LocalSpecialistAttempt.ps1'

foreach ($approval in (Get-ChildItem -LiteralPath $root -Directory | Sort-Object Name)) {
    if ($approval.Name -notmatch '^AUTH-[A-Za-z0-9-]{1,64}$') { continue }
    foreach ($file in (Get-ChildItem -LiteralPath $approval.FullName -File -Filter '*.started.json')) {
        if ($file.Name -notmatch '^([1-9]\d{0,9})\.started\.json$') { continue }
        $attempt = 0
        if (![int]::TryParse($Matches[1], [ref]$attempt)) { continue }
        try { $receipt = [IO.File]::ReadAllText($file.FullName) | ConvertFrom-Json }
        catch {
            Write-Warning "Unreadable receipt for $($approval.Name), attempt $attempt. Its workspace could not be determined."
            continue
        }
        if ($receipt.workspace -ne $project.FullName -or ($TaskId -and $receipt.task_id -cne $TaskId)) {
            continue
        }
        $problem = $null
        try {
            $review = & $reviewCommand -ApprovalId $approval.Name -Attempt $attempt
            $status = $review.Status
        } catch {
            $status = 'record_error'
            $problem = $_.Exception.Message
        }
        if ($status -eq 'verified' -and !$IncludeVerified) { continue }
        if ($status -eq 'reconciled_no_result' -and !$IncludeReconciled) { continue }
        [pscustomobject]@{
            TaskId = $receipt.task_id
            Role = $receipt.role
            Status = $status
            ApprovalId = $approval.Name
            Attempt = $attempt
            StartedAt = $receipt.started_at
            Problem = $problem
        }
    }
}
