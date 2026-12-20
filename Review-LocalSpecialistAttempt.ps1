[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^AUTH-[A-Za-z0-9-]{1,64}$')][string]$ApprovalId,
    [ValidateRange(1,2147483647)][int]$Attempt = 1,
    [ValidateSet('Verified','NeedsWork')][string]$Decision,
    [switch]$ReconcileMissingResult,
    [string]$Notes
)

$ErrorActionPreference = 'Stop'
$directory = Join-Path $PSScriptRoot "hermes-home\delegation\attempts\$ApprovalId"
$receiptPath = Join-Path $directory "$Attempt.started.json"
$resultPath = Join-Path $directory "$Attempt.result.json"
$reviewPath = Join-Path $directory "$Attempt.review.json"
$reconciliationPath = Join-Path $directory "$Attempt.reconciled.json"

function Save-AttemptRecord([string]$Path, [System.Collections.IDictionary]$Entry, [string]$DuplicateMessage) {
    $temp = Join-Path $directory ([IO.Path]::GetRandomFileName())
    try {
        [IO.File]::WriteAllText($temp, ($Entry | ConvertTo-Json), [Text.UTF8Encoding]::new($false))
        try { [IO.File]::Move($temp, $Path) }
        catch [IO.IOException] {
            if ([IO.File]::Exists($Path)) { throw $DuplicateMessage }
            throw
        }
    } finally { if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) } }
}

if ($ReconcileMissingResult -and $Decision) { throw 'Choose reconciliation or result review for this invocation.' }
if (!(Test-Path -LiteralPath $receiptPath -PathType Leaf)) {
    throw "Attempt $Attempt has no dispatch receipt for $ApprovalId."
}
$receipt = [IO.File]::ReadAllText($receiptPath) | ConvertFrom-Json
if (!$receipt.task_id -or !$receipt.role) { throw 'The dispatch receipt is incomplete.' }

$result = $null
$review = $null
$reconciliation = $null
$status = 'result_missing'
if (Test-Path -LiteralPath $resultPath -PathType Leaf) {
    $result = [IO.File]::ReadAllText($resultPath) | ConvertFrom-Json
    if ($result.approval_id -cne $ApprovalId -or $result.attempt -ne $Attempt -or
        $result.task_id -cne $receipt.task_id -or $result.role -cne $receipt.role -or
        $result.status -cne 'awaiting_verification' -or [string]::IsNullOrWhiteSpace($result.reply)) {
        throw 'The specialist result does not match the completed attempt.'
    }
    $status = 'awaiting_verification'
}

if ($ReconcileMissingResult) {
    if ($result) { throw 'This attempt has a result. Record a review decision instead.' }
    if ([string]::IsNullOrWhiteSpace($Notes)) { throw 'Supply notes describing what you checked and what remains unknown.' }
    $entry = [ordered]@{
        approval_id = $ApprovalId
        task_id = $receipt.task_id
        attempt = $Attempt
        receipt_sha256 = (Get-FileHash -LiteralPath $receiptPath -Algorithm SHA256).Hash
        notes = $Notes.Trim()
        reconciled_at = [DateTimeOffset]::UtcNow.ToString('o')
    }
    Save-AttemptRecord $reconciliationPath $entry 'This attempt already has a reconciliation record.'
}

if ($Decision) {
    if (!$result) { throw 'This attempt has no completed result to review.' }
    if ([string]::IsNullOrWhiteSpace($Notes)) { throw 'Supply review notes describing the evidence or remaining work.' }
    $entry = [ordered]@{
        approval_id = $ApprovalId
        task_id = $receipt.task_id
        attempt = $Attempt
        result_sha256 = (Get-FileHash -LiteralPath $resultPath -Algorithm SHA256).Hash
        decision = $Decision.ToLowerInvariant()
        notes = $Notes.Trim()
        reviewed_at = [DateTimeOffset]::UtcNow.ToString('o')
    }
    Save-AttemptRecord $reviewPath $entry 'This attempt already has a recorded review.'
}

if (Test-Path -LiteralPath $reconciliationPath -PathType Leaf) {
    $reconciliation = [IO.File]::ReadAllText($reconciliationPath) | ConvertFrom-Json
    if ($reconciliation.approval_id -cne $ApprovalId -or $reconciliation.attempt -ne $Attempt -or
        $reconciliation.task_id -cne $receipt.task_id -or
        $reconciliation.receipt_sha256 -ne (Get-FileHash -LiteralPath $receiptPath -Algorithm SHA256).Hash) {
        throw 'The reconciliation no longer matches the dispatch receipt.'
    }
    if (!$result) { $status = 'reconciled_no_result' }
}

if (Test-Path -LiteralPath $reviewPath -PathType Leaf) {
    $review = [IO.File]::ReadAllText($reviewPath) | ConvertFrom-Json
    if (!$result -or $review.result_sha256 -ne (Get-FileHash -LiteralPath $resultPath -Algorithm SHA256).Hash) {
        throw 'The recorded review no longer matches the specialist result.'
    }
    $status = $review.decision
}

[pscustomobject]@{
    ApprovalId = $ApprovalId
    Attempt = $Attempt
    TaskId = $receipt.task_id
    Role = $receipt.role
    Workspace = $receipt.workspace
    Status = $status
    Reply = $result.reply
    ReviewNotes = $review.notes
    ReconciliationNotes = $reconciliation.notes
}
