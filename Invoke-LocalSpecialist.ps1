<#
.SYNOPSIS
Send one approved, text-only specialist assignment to the local llama.cpp server.
.DESCRIPTION
Run this command as the owner. Create the approval file described by
Test-DelegationApproval.ps1 before dispatch. The response is saved under
hermes-home/delegation/attempts. An attempt with a receipt can never be reused.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$ApprovalId,
    [Parameter(Mandatory)][string]$TaskId,
    [Parameter(Mandatory)][ValidateSet('architect','developer','reviewer','researcher','strategist','writer')][string]$Role,
    [Parameter(Mandatory)][string]$Workspace,
    [Parameter(Mandatory)][string]$AssignmentPath,
    [ValidateRange(1,2147483647)][int]$Attempt = 1,
    [switch]$AsJson,
    [switch]$PrepareNative
)

$ErrorActionPreference = 'Stop'
$approvalCheck = Join-Path $PSScriptRoot 'Test-DelegationApproval.ps1'
$approvalArgs = @{
    ApprovalId = $ApprovalId
    TaskId = $TaskId
    Role = $Role
    Provider = 'local-llama'
    Model = 'local-ai'
    Workspace = $Workspace
    AssignmentPath = $AssignmentPath
    Attempt = $Attempt
}
$approval = & $approvalCheck @approvalArgs
$taskRecord = Join-Path $approval.Workspace ".ai\tasks\active\$TaskId.md"
if (!(Test-Path -LiteralPath $taskRecord -PathType Leaf)) {
    throw "Active task $TaskId was not found in the approved workspace."
}

$assignment = Get-Item -LiteralPath $AssignmentPath
$stream = [IO.File]::Open($assignment.FullName, 'Open', 'Read', 'Read')
try {
    if ($stream.Length -eq 0 -or $stream.Length -gt 65536) {
        throw 'Supply a nonempty UTF-8 assignment of at most 64 KiB.'
    }
    $sha = [Security.Cryptography.SHA256]::Create()
    try { $hash = [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-', '') }
    finally { $sha.Dispose() }
    if ($hash -ne $approval.AssignmentSha256) { throw 'The assignment changed after validation.' }
    $stream.Position = 0
    $reader = [IO.StreamReader]::new($stream, [Text.UTF8Encoding]::new($false, $true))
    try { $prompt = $reader.ReadToEnd() } finally { $reader.Dispose() }
} finally { $stream.Dispose() }
if ([string]::IsNullOrWhiteSpace($prompt)) { throw 'The assignment contains no instructions.' }

$profileRoot = Join-Path $PSScriptRoot "hermes-home\profiles\$($Role.ToLowerInvariant())"
$instructions = [IO.File]::ReadAllText((Join-Path $profileRoot 'SOUL.md'))
$body = @{
    model = 'local-ai'
    messages = @(
        @{role = 'system'; content = $instructions},
        @{role = 'user'; content = $prompt}
    )
    temperature = 0
    max_tokens = 1024
    chat_template_kwargs = @{enable_thinking = $false}
} | ConvertTo-Json -Depth 6

$attemptDirectory = Join-Path $PSScriptRoot "hermes-home\delegation\attempts\$ApprovalId"
New-Item -ItemType Directory -Force $attemptDirectory | Out-Null
$receiptPath = Join-Path $attemptDirectory "$Attempt.started.json"
$resultPath = Join-Path $attemptDirectory "$Attempt.result.json"
$receipt = @{
    task_id = $TaskId
    role = $Role
    workspace = $approval.Workspace
    assignment_sha256 = $hash
    started_at = [DateTimeOffset]::UtcNow.ToString('o')
} | ConvertTo-Json

Add-Type -AssemblyName System.Net.Http
$handler = [Net.Http.HttpClientHandler]::new()
$handler.UseProxy = $false
$handler.AllowAutoRedirect = $false
$client = [Net.Http.HttpClient]::new($handler)
$client.Timeout = [TimeSpan]::FromMinutes(2)
$content = [Net.Http.StringContent]::new($body, [Text.Encoding]::UTF8, 'application/json')
try {
    $currentApproval = & $approvalCheck @approvalArgs
    if ($currentApproval.AssignmentSha256 -ne $hash) { throw 'The approved assignment changed before dispatch.' }
    try { $receiptStream = [IO.File]::Open($receiptPath, 'CreateNew', 'Write', 'None') }
    catch [IO.IOException] {
        if ([IO.File]::Exists($receiptPath)) {
            throw "Attempt $Attempt already started. Reconcile its receipt before requesting another attempt."
        }
        throw
    }
    try {
        $bytes = [Text.Encoding]::UTF8.GetBytes($receipt)
        $receiptStream.Write($bytes, 0, $bytes.Length)
        $receiptStream.Flush($true)
    } finally { $receiptStream.Dispose() }

    & (Join-Path $PSScriptRoot 'Project-Memory.ps1') -Action RecordDispatch -ProjectPath $approval.Workspace `
        -TaskId $TaskId -DispatchApprovalId $ApprovalId -DispatchAttempt $Attempt
    $currentApproval = & $approvalCheck @approvalArgs
    if ($currentApproval.AssignmentSha256 -ne $hash) { throw 'The approved assignment changed before dispatch.' }

    if ($PrepareNative) {
        [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
        @{
            approval_id = $ApprovalId
            task_id = $TaskId
            role = $Role.ToLowerInvariant()
            workspace = $approval.Workspace
            attempt = $Attempt
            assignment_path = $assignment.FullName
        } | ConvertTo-Json -Compress
        return
    }

    $response = $client.PostAsync('http://127.0.0.1:18080/v1/chat/completions', $content).GetAwaiter().GetResult()
    try {
        [void]$response.EnsureSuccessStatusCode()
        $reply = $response.Content.ReadAsStringAsync().GetAwaiter().GetResult() | ConvertFrom-Json
    } finally { $response.Dispose() }
    $choice = $reply.choices[0]
    if ($choice.finish_reason -ne 'stop' -or $choice.message.tool_calls -or
        [string]::IsNullOrWhiteSpace($choice.message.content)) {
        throw 'The specialist did not return a complete text result. Reconcile this attempt before retrying.'
    }
    $result = [ordered]@{
        approval_id = $ApprovalId
        task_id = $TaskId
        attempt = $Attempt
        role = $Role
        model = 'local-ai'
        status = 'awaiting_verification'
        finished_at = [DateTimeOffset]::UtcNow.ToString('o')
        reply = $choice.message.content
    }
    $temp = Join-Path $attemptDirectory ([IO.Path]::GetRandomFileName())
    try {
        [IO.File]::WriteAllText($temp, ($result | ConvertTo-Json), [Text.UTF8Encoding]::new($false))
        [IO.File]::Move($temp, $resultPath)
    } finally { if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) } }
    try {
        & (Join-Path $PSScriptRoot 'Project-Memory.ps1') -Action RecordResult -ProjectPath $approval.Workspace `
            -TaskId $TaskId -DispatchApprovalId $ApprovalId -DispatchAttempt $Attempt
        $result['project_result_checkpoint'] = 'saved'
    } catch {
        $result['project_result_checkpoint'] = 'pending'
        Write-Verbose $_.Exception.Message
    }
    if ($AsJson) {
        [Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)
        $result | ConvertTo-Json -Compress
    } else {
        [pscustomobject]$result
    }
} finally {
    $content.Dispose()
    $client.Dispose()
}
