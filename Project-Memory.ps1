[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$ProjectPath,
    [ValidateSet('Resume','Checkpoint','RecordDispatch','RecordResult','Close')][string]$Action = 'Resume',
    [ValidatePattern('^T-[a-zA-Z0-9]+$')][string]$TaskId,
    [string]$Objective,
    [string]$Progress,
    [string]$NextAction,
    [string]$ClosureNotes,
    [ValidatePattern('^AUTH-[A-Za-z0-9-]{1,64}$')][string]$ReviewedApprovalId,
    [ValidateRange(1,2147483647)][int]$ReviewedAttempt = 1,
    [ValidatePattern('^AUTH-[A-Za-z0-9-]{1,64}$')][string]$DispatchApprovalId,
    [ValidateRange(1,2147483647)][int]$DispatchAttempt = 1
)

$ErrorActionPreference = 'Stop'
$project = Get-Item -LiteralPath $ProjectPath
if (!$project.PSIsContainer -or $project.PSProvider.Name -ne 'FileSystem' -or
    $project.FullName -in @($env:USERPROFILE, $project.PSDrive.Root)) {
    throw 'Select a specific project directory.'
}
$root = $project.FullName
if ($Action -in 'RecordDispatch','RecordResult' -and (!$TaskId -or !$DispatchApprovalId)) {
    throw 'A dispatch record requires a task ID and approval ID.'
}
if ($Action -eq 'Close' -and (!$TaskId -or !$ReviewedApprovalId -or [string]::IsNullOrWhiteSpace($ClosureNotes))) {
    throw 'Closing a task requires its ID, a reviewed approval ID, and closure notes.'
}
if ($ReviewedApprovalId) {
    if ($Action -notin 'Checkpoint','Close' -or !$TaskId) {
        throw 'A reviewed attempt can be linked when checkpointing or closing an existing task.'
    }
    if ($Action -eq 'Checkpoint' -and
        ([string]::IsNullOrWhiteSpace($Progress) -or [string]::IsNullOrWhiteSpace($NextAction))) {
        throw 'Supply progress and a next action for the checkpoint.'
    }
    $evidence = & (Join-Path $PSScriptRoot 'Review-LocalSpecialistAttempt.ps1') `
        -ApprovalId $ReviewedApprovalId -Attempt $ReviewedAttempt
    if ($evidence.Status -ne 'verified' -or $evidence.TaskId -cne $TaskId -or $evidence.Workspace -ne $root) {
        throw 'The attempt must be verified and belong to this task and workspace.'
    }
    $verifiedReference = "Verified specialist evidence: $ReviewedApprovalId, attempt $ReviewedAttempt ($($evidence.Role))."
    if ($Action -eq 'Checkpoint') { $Progress += "`n`n$verifiedReference" }
} elseif ($PSBoundParameters.ContainsKey('ReviewedAttempt')) {
    throw 'Specify ReviewedApprovalId when selecting a reviewed attempt.'
}
$ai = Join-Path $root '.ai'
$tasks = Join-Path $ai 'tasks'
$active = Join-Path $tasks 'active'
$archive = Join-Path $tasks 'archive'
$closurePattern = '(?m)^## Task closed \(AUTH-[A-Za-z0-9-]+/[1-9]\d*\)\r?$'

function Assert-PlainPath([string]$Path) {
    if ((Test-Path -LiteralPath $Path) -and
        ((Get-Item -LiteralPath $Path -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
        throw "Project memory path is a link: $Path"
    }
}

function Write-Record([string]$Path, [string]$Content, [switch]$Replace) {
    Assert-PlainPath $Path
    if (!$Replace -and (Test-Path -LiteralPath $Path)) { return }
    $temp = Join-Path (Split-Path $Path) ([IO.Path]::GetRandomFileName())
    try {
        [IO.File]::WriteAllText($temp, $Content, [Text.UTF8Encoding]::new($false))
        if (Test-Path -LiteralPath $Path) {
            if ($Replace) { [IO.File]::Replace($temp, $Path, [NullString]::Value) }
        } else {
            [IO.File]::Move($temp, $Path)
        }
    } finally {
        if ([IO.File]::Exists($temp)) { [IO.File]::Delete($temp) }
    }
}

function Find-Record([string]$Default, [string]$Pattern) {
    $path = Join-Path $ai $Default
    if (!(Test-Path -LiteralPath $path)) {
        $legacy = @(Get-ChildItem -LiteralPath $ai -File -Filter '*.md' |
            Where-Object { $_.Name -match $Pattern })
        if ($legacy.Count -gt 1) { throw "Multiple records match $Default. Resolve the canonical path first." }
        if ($legacy.Count -eq 1) { $path = $legacy[0].FullName }
    }
    Assert-PlainPath $path
    $path
}

function Read-Bounded([string]$Path, [int]$Limit) {
    Assert-PlainPath $Path
    $reader = [IO.File]::OpenText($Path)
    try {
        $buffer = New-Object char[] ($Limit + 1)
        $count = $reader.ReadBlock($buffer, 0, $buffer.Length)
        $body = [string]::new($buffer, 0, [Math]::Min($count, $Limit))
        if ($count -gt $Limit) { $body += "`n[Excerpt. See the file for the full record.]" }
        $body
    } finally { $reader.Dispose() }
}

function Read-TaskSummary([string]$Path) {
    Assert-PlainPath $Path
    $limit = 1500
    $fields = @{ Objective = ''; Progress = ''; NextAction = '' }
    $field = $null
    $checkpoint = $null
    $reader = [IO.File]::OpenText($Path)
    try {
        while ($null -ne ($line = $reader.ReadLine())) {
            if ($line -match $closurePattern) {
                return "Task $([IO.Path]::GetFileNameWithoutExtension($Path)) has a recorded closure and is awaiting archival."
            } elseif ($line -match '^## Checkpoint \((.+)\)\s*$') {
                $checkpoint = $Matches[1]
                $fields.Progress = ''
                $fields.NextAction = ''
                $field = 'Progress'
            } elseif ($line -match '^## Objective\s*$' -and !$checkpoint) {
                $field = 'Objective'
            } elseif ($line -match '^## Next action\s*$' -and $checkpoint) {
                $field = 'NextAction'
            } elseif ($line -match '^#{1,2}\s') {
                $field = $null
            } elseif ($field -and $fields[$field].Length -lt $limit) {
                $remaining = $limit - $fields[$field].Length
                $fragment = "$line`n"
                $fields[$field] += $fragment.Substring(0, [Math]::Min($remaining, $fragment.Length))
            }
        }
    } finally { $reader.Dispose() }

    if (!$checkpoint) {
        return "Active task (legacy format):`n$(Read-Bounded $Path 3000)"
    }
    $parts = @("Active task: $([IO.Path]::GetFileNameWithoutExtension($Path))",
        "Record: .ai/tasks/active/$([IO.Path]::GetFileName($Path))")
    if ($fields.Objective.Trim()) { $parts += "Objective: $($fields.Objective.Trim())" }
    $parts += "Latest checkpoint ($checkpoint):`n$($fields.Progress.Trim())"
    if ($fields.NextAction.Trim()) {
        $parts += "Next action: $($fields.NextAction.Trim())"
    } else {
        $parts += 'The latest checkpoint has no recorded next action. Check the task record before continuing.'
    }
    if ($fields.Values | Where-Object Length -eq $limit) {
        $parts += '[Some fields are excerpts. See the task record for details.]'
    }
    return ($parts -join "`n")
}

Assert-PlainPath $root
foreach ($directory in @($ai, $tasks, $active, $archive, (Join-Path $ai 'decisions'))) {
    Assert-PlainPath $directory
    [void][IO.Directory]::CreateDirectory($directory)
}

# A named mutex serializes cooperating processes without adding a project record.
$sha = [Security.Cryptography.SHA256]::Create()
try { $hash = [BitConverter]::ToString($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($root.ToUpperInvariant()))).Replace('-', '') }
finally { $sha.Dispose() }
$mutex = [Threading.Mutex]::new($false, "Local\HermesMemory-$hash")
$locked = $false
try {
    try { $locked = $mutex.WaitOne(5000) }
    catch [Threading.AbandonedMutexException] { $locked = $true }
    if (!$locked) { throw 'Project memory is busy. Retry after the other operation completes.' }

    if ($Action -eq 'Close') {
        $taskPath = Join-Path $active "$TaskId.md"
        $archivePath = Join-Path $archive "$TaskId.md"
        Assert-PlainPath $taskPath
        Assert-PlainPath $archivePath
        $heading = "## Task closed ($ReviewedApprovalId/$ReviewedAttempt)"
        $expectedClosure = '(?m)^' + [regex]::Escape($heading) + '\r?$'
        if (Test-Path -LiteralPath $archivePath) {
            if (!(Test-Path -LiteralPath $taskPath) -and [IO.File]::ReadAllText($archivePath) -match $expectedClosure) {
                return $TaskId
            }
            throw "The archive already contains a record for $TaskId."
        }
        $existing = [IO.File]::ReadAllText($taskPath)
        if ($existing -match $closurePattern -and $existing -notmatch $expectedClosure) {
            throw 'This task has a different pending closure. Review that record before archiving.'
        }
        if ($existing -notmatch $expectedClosure) {
            $date = [DateTime]::UtcNow.ToString('u')
            Write-Record $taskPath "$existing`n$heading`nClosed at $date`n$($ClosureNotes.Trim())`n`n$verifiedReference`n" -Replace
        }
        [IO.File]::Move($taskPath, $archivePath)
        return $TaskId
    }

    if ($Action -in 'RecordDispatch','RecordResult') {
        $taskPath = Join-Path $active "$TaskId.md"
        Assert-PlainPath $taskPath
        $receiptPath = Join-Path $PSScriptRoot "hermes-home\delegation\attempts\$DispatchApprovalId\$DispatchAttempt.started.json"
        $receipt = [IO.File]::ReadAllText($receiptPath) | ConvertFrom-Json
        if ($receipt.task_id -cne $TaskId -or $receipt.workspace -ne $root) {
            throw 'The dispatch receipt does not belong to this task and workspace.'
        }
        $existing = [IO.File]::ReadAllText($taskPath)
        if ($existing -match $closurePattern) { throw 'The task has a recorded closure. Finish archiving before continuing.' }
        $heading = "## Specialist attempt $DispatchApprovalId/$DispatchAttempt"
        $note = 'Dispatch recorded. See the local attempt receipt and result for execution status.'
        if ($Action -eq 'RecordResult') {
            if ($existing -notmatch ('(?m)^' + [regex]::Escape($heading) + '\r?$')) {
                throw 'The project task has no matching dispatch record.'
            }
            $evidence = & (Join-Path $PSScriptRoot 'Review-LocalSpecialistAttempt.ps1') `
                -ApprovalId $DispatchApprovalId -Attempt $DispatchAttempt
            if ([string]::IsNullOrWhiteSpace($evidence.Reply)) { throw 'There is no saved specialist result to record.' }
            $heading = "## Specialist result $DispatchApprovalId/$DispatchAttempt"
            $note = 'Text result saved for owner review. See the local attempt record for the current review status.'
        }
        if ($existing -notmatch ('(?m)^' + [regex]::Escape($heading) + '\r?$')) {
            Write-Record $taskPath "$existing`n$heading`n$note`n" -Replace
        }
        return
    }

    $index = Find-Record '00-index.md' '^(?:\d+-)?(?:project-)?index\.md$'
    $brief = Find-Record 'project-brief.md' '^(?:\d+-)?(?:project-)?brief\.md$'
    $status = Find-Record 'project-status.md' '^(?:\d+-)?(?:project-)?status\.md$'
    $risks = Find-Record 'risks.md' '^(?:\d+-)?(?:project-)?risks\.md$'
    $instructions = Join-Path $root 'AGENTS.md'
    $indexLink = '.ai/' + (Split-Path $index -Leaf)
    Write-Record $instructions "# Project instructions`n`nRead [$indexLink]($indexLink) before substantial work. Preserve approved scope and verify changes against project evidence.`n"
    Write-Record $brief "# Project brief`n`nObjective, scope and acceptance criteria await the owner's project brief.`n"
    Write-Record $status "# Project status`n`nNo project status has been recorded yet. See [active tasks](tasks/active/) for checkpoints.`n"
    Write-Record $risks "# Risks`n`nNo risks have been recorded yet.`n"
    Write-Record $index "# Project memory`n`nProject: $($project.Name)`n`n- [Instructions](../AGENTS.md)`n- [Brief]($(Split-Path $brief -Leaf))`n- [Status]($(Split-Path $status -Leaf))`n- [Risks]($(Split-Path $risks -Leaf))`n- [Active tasks](tasks/active/)`n- [Archived tasks](tasks/archive/)`n- [Decisions](decisions/)`n"

    if ($Action -eq 'Checkpoint') {
        if ([string]::IsNullOrWhiteSpace($Progress) -or [string]::IsNullOrWhiteSpace($NextAction)) {
            throw 'Supply progress and a next action for the checkpoint.'
        }
        $date = [DateTime]::UtcNow.ToString('u')
        if (!$TaskId) {
            if ([string]::IsNullOrWhiteSpace($Objective)) { throw 'Supply an objective for a new task.' }
            $TaskId = 'T-' + [Guid]::NewGuid().ToString('N').Substring(0, 12)
            $taskPath = Join-Path $active "$TaskId.md"
            Write-Record $taskPath "# $TaskId`n`n## Objective`n$Objective`n`n## Checkpoint ($date)`n$Progress`n`n## Next action`n$NextAction`n"
        } else {
            $taskPath = Join-Path $active "$TaskId.md"
            Assert-PlainPath $taskPath
            $existing = [IO.File]::ReadAllText($taskPath)
            if ($existing -match $closurePattern) { throw 'The task has a recorded closure. Finish archiving before continuing.' }
            Write-Record $taskPath "$existing`n## Checkpoint ($date)`n$Progress`n`n## Next action`n$NextAction`n" -Replace
        }
        $TaskId
        return
    }

    $records = @(Get-ChildItem -LiteralPath $active -File -Filter 'T-*.md' | Sort-Object Name)
    $selected = if ($TaskId) { $records | Where-Object BaseName -eq $TaskId }
        elseif ($records.Count -eq 1) { $records[0] }
    if ($TaskId -and !$selected) {
        if (Test-Path -LiteralPath (Join-Path $archive "$TaskId.md") -PathType Leaf) {
            throw "Task $TaskId is archived. Select an active task to continue."
        }
        throw "Active task $TaskId was not found."
    }
    $parts = @("Workspace: $root", "Project index:`n$(Read-Bounded $index 3000)",
        "Project status:`n$(Read-Bounded $status 4000)")
    if ($selected) {
        $parts += Read-TaskSummary $selected.FullName
        if ($selected.BaseName -match '^T-[A-Za-z0-9]+$') {
            $attemptCommand = Join-Path $PSScriptRoot 'Get-LocalSpecialistAttempts.ps1'
            $pending = @(& $attemptCommand -Workspace $root -TaskId $selected.BaseName |
                Sort-Object StartedAt -Descending)
            if ($pending.Count) {
                $labels = @{
                    awaiting_verification = 'result available for owner review'
                    result_missing = 'no saved result; reconcile before retrying'
                    needswork = 'owner review recorded further work'
                    record_error = 'attempt record needs inspection'
                }
                $lines = foreach ($attempt in ($pending | Select-Object -First 5)) {
                    "- $($attempt.ApprovalId), attempt $($attempt.Attempt): $($labels[$attempt.Status])"
                }
                if ($pending.Count -gt 5) {
                    $lines += '- More attempts are available in Get-LocalSpecialistAttempts.ps1.'
                }
                $parts += "Unresolved specialist attempts for this task (status only):`n$($lines -join "`n")"
            }
        }
    } elseif ($records.Count) {
        $parts += 'Multiple active tasks. Select the relevant one before continuing: ' +
            (($records | Select-Object -First 20 -ExpandProperty BaseName) -join ', ')
    }
    $parts -join "`n`n"
} finally {
    if ($locked) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}
