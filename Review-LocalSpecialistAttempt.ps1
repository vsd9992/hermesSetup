[CmdletBinding()]
param(
    [Parameter(Mandatory)][ValidatePattern('^AUTH-[A-Za-z0-9-]{1,64}$')][string]$ApprovalId,
    [ValidateRange(1,2147483647)][int]$Attempt = 1,
    [ValidateSet('Verified','NeedsWork')][string]$Decision,
    [string]$Notes
)

$ErrorActionPreference = 'Stop'
$directory = Join-Path $PSScriptRoot "hermes-home\delegation\attempts\$ApprovalId"
$receiptPath = Join-Path $directory "$Attempt.started.json"
$resultPath = Join-Path $directory "$Attempt.result.json"
$reviewPath = Join-Path $directory "$Attempt.review.json"
if (!(Test-Path -LiteralPath $receiptPath -PathType Leaf)) {
    throw "Attempt $Attempt has no dispatch receipt for $ApprovalId."
}
$receipt = [IO.File]::ReadAllText($receiptPath) | ConvertFrom-Json
if (!$receipt.task_id -or !$receipt.role) { throw 'The dispatch receipt is incomplete.' }

$result = $null
$review = $null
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
    $temp = Join-Path $directory ([IO.Path]::GetRandomFileName())
    try {
        [IO.File]::WriteAllText($temp, ($entry | ConvertTo-Json), [Text.UTF8Encoding]::new($false))
        try { [IO.File]::Move($temp, $reviewPath) }
        catch [IO.IOException] {
            if ([IO.File]::Exists($reviewPath)) { throw 'This attempt already has a recorded review.' }
            throw
        }
    } finally { if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) } }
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
}
