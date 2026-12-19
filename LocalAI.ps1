[CmdletBinding()]
param(
    [ValidateSet('Menu','Start','Stop','Restart','Status')]
    [string]$Action = 'Menu',
    [ValidateSet(128,256)]
    [int]$Context
)

$ErrorActionPreference = 'Stop'
$port = 18080
$base = "http://127.0.0.1:$port"
$mcpConfig = Join-Path $PSScriptRoot 'mcp.json'
$exe = Join-Path $PSScriptRoot 'llama\llama-server.exe'
$model = Join-Path $PSScriptRoot 'models\Qwen3.5-2B-Q8_0.gguf'
$logs = Join-Path $PSScriptRoot 'logs'
New-Item -ItemType Directory -Force $logs | Out-Null
$stateFile = Join-Path $logs 'server.json'
$contextFile = Join-Path $logs 'context.txt'
$stderr = Join-Path $logs 'server.log'
$stdout = Join-Path $logs 'stdout.log'
if (!$Context) {
    $Context = 128
    if ((Test-Path $contextFile) -and (Get-Content $contextFile -Raw).Trim() -eq '256') {
        $Context = 256
    }
}

function Get-ServerProcess {
    $state = $null
    if (Test-Path -LiteralPath $stateFile) {
        try { $state = Get-Content -LiteralPath $stateFile -Raw | ConvertFrom-Json }
        catch { Write-Verbose 'The saved process record could not be read.' }
    }

    $listenerId = Get-ListenerId
    if ($listenerId) {
        $process = Get-Process -Id $listenerId -ErrorAction SilentlyContinue
        if ($process -and $process.Path -eq $exe) { return $process }
    }

    if ($state.Id -and (!$listenerId -or $state.Id -eq $listenerId)) {
        $process = Get-Process -Id $state.Id -ErrorAction SilentlyContinue
        if ($process -and $process.ProcessName -eq 'llama-server' -and
            (!$process.Path -or $process.Path -eq $exe) -and
            [string]$process.StartTime.ToUniversalTime().Ticks -eq $state.StartTicks) {
            return $process
        }
    }
}

function Get-ListenerId {
    foreach ($line in (netstat.exe -ano -p tcp)) {
        if ($line -match "^\s*TCP\s+127\.0\.0\.1:$port\s+0\.0\.0\.0:0\s+\S+\s+(\d+)\s*$") {
            return [int]$Matches[1]
        }
    }
}

function Get-LocalJson([string]$Path) {
    $response = curl.exe --noproxy '*' -fs --max-time 2 "$base$Path"
    if ($LASTEXITCODE -eq 0) { $response | ConvertFrom-Json }
}

function Show-Status {
    $process = Get-ServerProcess
    $health = Get-LocalJson '/health'
    if (!$process) {
        if ($health.status -eq 'ok') {
            Write-Host "API ready at $base. This menu could not verify the server process."
        } else {
            Write-Host 'No verified managed server. The API did not report ready.'
        }
        return
    }
    $tokens = (Get-LocalJson '/props').default_generation_settings.n_ctx
    $details = if ($tokens) { " | Context $($tokens / 1024)K" } else { '' }
    Write-Host "PID $($process.Id)$details | $base"
    if ($health.status -eq 'ok') {
        Write-Host 'API ready.'
        (Get-LocalJson '/v1/models').data | Select-Object -ExpandProperty id
    } else {
        Write-Host "API unavailable. See $stderr"
    }
}

function Watch-ServerLog {
    if (!(Test-Path -LiteralPath $stderr)) { throw 'Start the server to create the log.' }
    Get-Content -LiteralPath $stderr -Tail 30
    Write-Host 'Press Esc to return to the menu.'
    $stream = [IO.File]::Open($stderr, 'Open', 'Read', 'ReadWrite')
    $reader = New-Object IO.StreamReader($stream)
    try {
        [void]$stream.Seek(0, 'End')
        while ($true) {
            if ([Console]::KeyAvailable -and [Console]::ReadKey($true).Key -eq 'Escape') { return }
            while (!$reader.EndOfStream) { Write-Host $reader.ReadLine() }
            Start-Sleep -Milliseconds 150
        }
    } finally {
        $reader.Dispose()
    }
}

function Stop-Server {
    $process = Get-ServerProcess
    if ($process) {
        try { Stop-Process -InputObject $process }
        catch {
            if ($_.Exception.GetBaseException() -is [ComponentModel.Win32Exception] -and
                $_.Exception.GetBaseException().NativeErrorCode -eq 5) {
                throw "Windows denied access to stop PID $($process.Id). Open LocalAI.cmd as administrator once to stop this instance."
            }
            throw
        }
        if (!$process.WaitForExit(10000)) { throw 'Server did not exit.' }
        Write-Host 'Server stopped.'
    } elseif (Get-ListenerId) {
        throw "Port $port is in use. This menu could not verify the process. If you started llama.cpp as administrator, reopen LocalAI.cmd as administrator."
    }
    if (Test-Path $stateFile) { Remove-Item -LiteralPath $stateFile }
}

function Start-Server {
    if (Get-ServerProcess) { Show-Status; return }
    if ((Get-LocalJson '/health').status -eq 'ok') { Show-Status; return }
    if (!(Test-Path $exe) -or !(Test-Path $model)) {
        throw "Expected executable at $exe and model at $model."
    }
    $listener = New-Object System.Net.Sockets.TcpListener ([System.Net.IPAddress]::Loopback, $port)
    try { $listener.Start() } catch {
        $cause = $_.Exception.GetBaseException()
        if ($cause -is [Net.Sockets.SocketException] -and $cause.SocketErrorCode -eq 'AddressAlreadyInUse') {
            throw "Port $port is already occupied. Check API status or wait if the server is still loading."
        }
        throw
    } finally { $listener.Stop() }
    $cache = 'q8_0'
    $arguments = @(
        '--model', ('"' + $model + '"'), '--alias', 'local-ai',
        '--host', '127.0.0.1', '--port', $port, '--parallel', '1', '--webui',
        '--ui-mcp-proxy',
        '--cors-origins', 'localhost',
        '--ctx-size', ($Context * 1024), '--n-gpu-layers', 'all',
        '--device', 'CUDA0', '--fit', 'off', '--flash-attn', 'on',
        '--cache-type-k', $cache, '--cache-type-v', $cache,
        '--batch-size', '512', '--ubatch-size', '128', '--verbosity', '5'
    )
    if (Test-Path -LiteralPath $mcpConfig -PathType Leaf) {
        $arguments += @('--mcp-servers-config', ('"' + $mcpConfig + '"'))
    }
    $process = Start-Process -FilePath $exe -ArgumentList $arguments -WorkingDirectory (Split-Path $exe) `
        -WindowStyle Hidden -RedirectStandardError $stderr -RedirectStandardOutput $stdout -PassThru
    try {
        @{
            Id = $process.Id
            StartTicks = [string]$process.StartTime.ToUniversalTime().Ticks
            Context = $Context
        } | ConvertTo-Json | Set-Content -LiteralPath $stateFile
        for ($attempt = 0; $attempt -lt 240; $attempt++) {
            if ($process.HasExited) { break }
            if ((Get-LocalJson '/health').status -eq 'ok') {
                $offload = Select-String -LiteralPath $stderr -Pattern 'offloaded (\d+)/(\d+) layers to GPU' | Select-Object -Last 1
                if (!$offload -or $offload.Matches[0].Groups[1].Value -ne $offload.Matches[0].Groups[2].Value) {
                    throw 'The startup log could not confirm full GPU layer offload.'
                }
                Set-Content -LiteralPath $contextFile -Value $Context
                Show-Status
                return
            }
            Start-Sleep -Milliseconds 500
        }
        throw "Server failed to become ready. See $stderr"
    } catch {
        if (!$process.HasExited) { Stop-Process -InputObject $process }
        throw
    }
}

switch ($Action) {
    'Start' { Start-Server; return }
    'Stop' { Stop-Server; return }
    'Restart' { Stop-Server; Start-Server; return }
    'Status' { Show-Status; return }
}

while ($true) {
    Write-Host "`nLocal AI (${Context}K selected) | $base"
    Write-Host '1 Start   2 Stop   3 Restart   4 API status   5 Choose context'
    Write-Host '6 View log   7 Follow log   8 Open browser UI   Q Quit menu'
    try {
        switch (Read-Host 'Select') {
            '1' { Start-Server }
            '2' { Stop-Server }
            '3' { Stop-Server; Start-Server }
            '4' { Show-Status }
            '5' {
                $choice = Read-Host 'Enter 128 or 256'
                if ($choice -notin '128','256') { throw 'Choose 128 or 256.' }
                $Context = [int]$choice
                Set-Content -LiteralPath $contextFile -Value $Context
                if (Get-ServerProcess) {
                    if ((Read-Host 'Restart now to apply? [y/N]') -eq 'y') {
                        Stop-Server
                        Start-Server
                    }
                }
            }
            '6' { Get-Content -LiteralPath $stderr -Tail 80 }
            '7' { Watch-ServerLog }
            '8' { Start-Process $base }
            'q' { return }
        }
    } catch {
        Write-Host $_.Exception.Message -ForegroundColor Red
    }
}
