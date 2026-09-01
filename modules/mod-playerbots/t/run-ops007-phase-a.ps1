param(
    [Parameter(Mandatory = $true)][string]$MariaDbRoot,
    [Parameter(Mandatory = $true)][string]$TestExecutable,
    [Parameter(Mandatory = $true)][string]$AceRuntimeDirectory,
    [Parameter(Mandatory = $true)][string]$MySqlRuntimeDirectory,
    [Parameter(Mandatory = $true)][string]$EvidenceDirectory,
    [Parameter(Mandatory = $true)][string]$DisposableRoot,
    [Parameter(Mandatory = $true)][string]$ForbiddenDataDirectory,
    [int]$Port = 33307
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

function Resolve-ExistingFile([string]$Path) {
    $resolved = (Resolve-Path -LiteralPath $Path -ErrorAction Stop).Path
    if (!(Test-Path -LiteralPath $resolved -PathType Leaf)) {
        throw "Required file is missing: $Path"
    }
    return $resolved
}

function Get-ListeningOwnerPids([int]$CheckedPort) {
    # The state name is localized by netstat.exe (for example LISTENING or
    # ABHOEREN). Match the local endpoint and numeric owner rather than a
    # language-specific state token.
    $pattern = '^\s*TCP\s+\S+:' + [regex]::Escape([string]$CheckedPort) + '\s+\S+\s+\S+\s+(\d+)\s*$'
    return @(& "$env:SystemRoot\System32\netstat.exe" -ano -p TCP | ForEach-Object {
        if ($_ -match $pattern) {
            [int]$matches[1]
        }
    } | Sort-Object -Unique)
}

function Assert-PortClosed([int]$CheckedPort) {
    $owners = @(Get-ListeningOwnerPids $CheckedPort)
    if (@($owners).Count -ne 0) {
        throw "TCP port is already listening: $CheckedPort"
    }
}

function Assert-NoServerProcess {
    $processes = @(Get-Process -Name mysqld, mariadbd, mangosd, realmd -ErrorAction SilentlyContinue)
    if (@($processes).Count -ne 0) {
        $summary = ($processes | ForEach-Object { "$($_.ProcessName):$($_.Id)" }) -join ','
        throw "A server process already exists: $summary"
    }
}

function Quote-NativeArgument([string]$Value) {
    if ($Value -notmatch '[\s"]') {
        return $Value
    }
    return '"' + ($Value -replace '(\\*)"', '$1$1\"' -replace '(\\+)$', '$1$1') + '"'
}

function Invoke-CapturedNative(
    [string]$File,
    [string[]]$Arguments,
    [string]$StdoutPath,
    [string]$StderrPath,
    [hashtable]$Environment = @{}
) {
    $startInfo = [Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $File
    $startInfo.UseShellExecute = $false
    $startInfo.CreateNoWindow = $true
    $startInfo.RedirectStandardOutput = $true
    $startInfo.RedirectStandardError = $true
    $startInfo.Arguments = (($Arguments | ForEach-Object { Quote-NativeArgument $_ }) -join ' ')
    foreach ($entry in $Environment.GetEnumerator()) {
        $startInfo.EnvironmentVariables[[string]$entry.Key] = [string]$entry.Value
    }
    $process = [Diagnostics.Process]::Start($startInfo)
    $stdoutTask = $process.StandardOutput.ReadToEndAsync()
    $stderrTask = $process.StandardError.ReadToEndAsync()
    $process.WaitForExit()
    $stdout = $stdoutTask.GetAwaiter().GetResult()
    $stderr = $stderrTask.GetAwaiter().GetResult()
    $exitCode = $process.ExitCode
    $process.Dispose()
    [IO.File]::WriteAllText($StdoutPath, $stdout, [Text.UTF8Encoding]::new($false))
    [IO.File]::WriteAllText($StderrPath, $stderr, [Text.UTF8Encoding]::new($false))
    return [pscustomobject]@{ ExitCode = $exitCode; Stdout = $stdout; Stderr = $stderr }
}

function Invoke-MariaDbClient(
    [string]$Client,
    [string]$Password,
    [string]$Sql,
    [string]$StdoutPath,
    [string]$StderrPath
) {
    return Invoke-CapturedNative -File $Client -Arguments @(
        '--protocol=tcp',
        '--host=127.0.0.1',
        "--port=$Port",
        '--user=root',
        '--disable-ssl',
        '--batch',
        '--skip-column-names',
        "--execute=$Sql"
    ) -StdoutPath $StdoutPath -StderrPath $StderrPath -Environment @{ MYSQL_PWD = $Password }
}

if ($Port -eq 3307) {
    throw 'Production port 3307 is forbidden.'
}
if ($Port -lt 1024 -or $Port -gt 65535) {
    throw "Disposable port is outside the allowed range: $Port"
}

$mariaRoot = (Resolve-Path -LiteralPath $MariaDbRoot -ErrorAction Stop).Path
$installer = Resolve-ExistingFile (Join-Path $mariaRoot 'bin\mariadb-install-db.exe')
$server = Resolve-ExistingFile (Join-Path $mariaRoot 'bin\mariadbd.exe')
$client = Resolve-ExistingFile (Join-Path $mariaRoot 'bin\mariadb.exe')
$admin = Resolve-ExistingFile (Join-Path $mariaRoot 'bin\mariadb-admin.exe')
$testExe = Resolve-ExistingFile $TestExecutable
$aceRuntime = (Resolve-Path -LiteralPath $AceRuntimeDirectory -ErrorAction Stop).Path
$mysqlRuntime = (Resolve-Path -LiteralPath $MySqlRuntimeDirectory -ErrorAction Stop).Path
$forbiddenData = (Resolve-Path -LiteralPath $ForbiddenDataDirectory -ErrorAction Stop).Path

$evidence = [IO.Path]::GetFullPath($EvidenceDirectory)
$disposable = [IO.Path]::GetFullPath($DisposableRoot)
if (Test-Path -LiteralPath $evidence) {
    throw "Evidence directory already exists: $evidence"
}
if (Test-Path -LiteralPath $disposable) {
    throw "Disposable directory already exists: $disposable"
}
if ($disposable.Equals($forbiddenData, [StringComparison]::OrdinalIgnoreCase) -or
    $disposable.StartsWith($forbiddenData + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Disposable data directory resolves inside the production data directory.'
}

Assert-NoServerProcess
Assert-PortClosed 3307
Assert-PortClosed $Port

[void](New-Item -ItemType Directory -Path $evidence)
[void](New-Item -ItemType Directory -Path $disposable)
$dataDirectory = Join-Path $disposable 'data'
$password = [Guid]::NewGuid().ToString('N')
$databaseProcess = $null
$databaseOwned = $false
$ownedDatabasePid = 0
$testExitCode = -1
$cleanupErrors = [Collections.Generic.List[string]]::new()
$startedUtc = [DateTime]::UtcNow

try {
    $install = Invoke-CapturedNative -File $installer -Arguments @(
        "--datadir=$dataDirectory",
        "--password=$password",
        "--port=$Port",
        '--allow-remote-root-access'
    ) -StdoutPath (Join-Path $evidence 'mariadb-install.stdout.log') `
      -StderrPath (Join-Path $evidence 'mariadb-install.stderr.log')
    if ($install.ExitCode -ne 0) {
        throw "Disposable MariaDB initialization failed with exit code $($install.ExitCode)."
    }

    $serverStdout = Join-Path $evidence 'mariadb-server.stdout.log'
    $serverStderr = Join-Path $evidence 'mariadb-server.stderr.log'
    $generalLog = Join-Path $evidence 'mariadb-general.log'
    $errorLog = Join-Path $evidence 'mariadb-error.log'
    $pidFile = Join-Path $disposable 'mariadb.pid'
    $serverArguments = @(
        '--no-defaults',
        "--basedir=$mariaRoot",
        "--datadir=$dataDirectory",
        "--port=$Port",
        '--bind-address=127.0.0.1',
        '--skip-name-resolve',
        '--console',
        '--innodb-print-all-deadlocks=ON',
        '--general-log=ON',
        "--general-log-file=$generalLog",
        "--log-error=$errorLog",
        "--pid-file=$pidFile"
    )
    $databaseProcess = Start-Process -FilePath $server -ArgumentList $serverArguments `
        -RedirectStandardOutput $serverStdout -RedirectStandardError $serverStderr `
        -WindowStyle Hidden -PassThru
    $databaseOwned = $true

    for ($attempt = 1; $attempt -le 40 -and !(Test-Path -LiteralPath $pidFile -PathType Leaf); $attempt++) {
        if ($databaseProcess.HasExited) {
            throw "Disposable MariaDB exited before writing its PID file with code $($databaseProcess.ExitCode)."
        }
        Start-Sleep -Milliseconds 250
    }
    if (!(Test-Path -LiteralPath $pidFile -PathType Leaf)) {
        throw 'Disposable MariaDB did not create its PID file.'
    }
    $ownedDatabasePid = [int](Get-Content -LiteralPath $pidFile -Raw)
    $ownedProcess = Get-Process -Id $ownedDatabasePid -ErrorAction Stop
    if ($ownedProcess.Path -ne $server) {
        throw "Disposable MariaDB executable mismatch for PID $ownedDatabasePid."
    }

    $lastProbe = ''
    $ready = $false
    for ($attempt = 1; $attempt -le 60; $attempt++) {
        if ($databaseProcess.HasExited) {
            throw "Disposable MariaDB exited during readiness with code $($databaseProcess.ExitCode)."
        }
        $probe = Invoke-MariaDbClient -Client $client -Password $password -Sql 'SELECT 1' `
            -StdoutPath (Join-Path $evidence 'readiness.stdout.log') `
            -StderrPath (Join-Path $evidence 'readiness.stderr.log')
        $lastProbe = $probe.Stderr.Trim()
        if ($probe.ExitCode -eq 0 -and $probe.Stdout.Trim() -eq '1') {
            $ready = $true
            break
        }
        Start-Sleep -Milliseconds 250
    }
    if (!$ready) {
        throw "Disposable MariaDB readiness timed out. Last probe: $lastProbe"
    }

    $owners = @(Get-ListeningOwnerPids $Port)
    if (@($owners).Count -ne 1 -or $owners[0] -ne $ownedDatabasePid) {
        throw "Disposable port ownership mismatch. Expected PID $ownedDatabasePid."
    }

    $create = Invoke-MariaDbClient -Client $client -Password $password `
        -Sql 'CREATE DATABASE `ops007_phase_a` CHARACTER SET utf8mb3 COLLATE utf8mb3_general_ci' `
        -StdoutPath (Join-Path $evidence 'create-database.stdout.log') `
        -StderrPath (Join-Path $evidence 'create-database.stderr.log')
    if ($create.ExitCode -ne 0) {
        throw "Disposable database creation failed with exit code $($create.ExitCode): $($create.Stderr.Trim())"
    }

    $runtimePath = (Join-Path $mariaRoot 'bin') + ';' + $aceRuntime + ';' +
        $mysqlRuntime + ';' + $env:Path
    $connectionString = "127.0.0.1;$Port;root;$password;ops007_phase_a"
    $test = Invoke-CapturedNative -File $testExe -Arguments @($connectionString) `
        -StdoutPath (Join-Path $evidence 'ops007-test.stdout.log') `
        -StderrPath (Join-Path $evidence 'ops007-test.stderr.log') `
        -Environment @{ Path = $runtimePath }
    $testExitCode = $test.ExitCode
    if ($test.ExitCode -ne 0) {
        throw "OPS-007 phase-A test failed with exit code $($test.ExitCode)."
    }
}
finally {
    $ownedProcessStillRunning = $ownedDatabasePid -and
        (@(Get-Process -Id $ownedDatabasePid -ErrorAction SilentlyContinue)).Count -eq 1
    if ($databaseOwned -and $ownedProcessStillRunning) {
        try {
            $shutdown = Invoke-CapturedNative -File $admin -Arguments @(
                '--protocol=tcp', '--host=127.0.0.1', "--port=$Port", '--user=root', '--disable-ssl', 'shutdown'
            ) -StdoutPath (Join-Path $evidence 'mariadb-shutdown.stdout.log') `
              -StderrPath (Join-Path $evidence 'mariadb-shutdown.stderr.log') `
              -Environment @{ MYSQL_PWD = $password }
            if ($shutdown.ExitCode -ne 0) {
                $cleanupErrors.Add("mariadb-admin exit code $($shutdown.ExitCode): $($shutdown.Stderr.Trim())")
            }
            $ownedProcess = Get-Process -Id $ownedDatabasePid -ErrorAction SilentlyContinue
            if ($ownedProcess -and !$ownedProcess.WaitForExit(30000)) {
                $cleanupErrors.Add('Owned disposable MariaDB did not stop within 30 seconds.')
            }
        }
        catch {
            $cleanupErrors.Add($_.Exception.Message)
        }
    }

    $remaining = if ($ownedDatabasePid) {
        @(Get-Process -Id $ownedDatabasePid -ErrorAction SilentlyContinue)
    }
    else {
        @()
    }
    $remainingListeners = @(Get-ListeningOwnerPids $Port)
    if (@($remaining).Count -ne 0 -or @($remainingListeners).Count -ne 0) {
        $cleanupErrors.Add('Owned disposable MariaDB process or listener remains active.')
    }

    $result = [ordered]@{
        schema_version = 1
        task = 'OPS-007 phase A'
        source_commit = 'a82415e7e21143a75e7527f9b4767dec9e156375'
        host = '127.0.0.1'
        port = $Port
        database = 'ops007_phase_a'
        production_port_used = $false
        worldserver_started = $false
        realmserver_started = $false
        database_pid = $ownedDatabasePid
        test_exit_code = $testExitCode
        cleanup_errors = @($cleanupErrors)
        started_utc = $startedUtc.ToString('o')
        finished_utc = [DateTime]::UtcNow.ToString('o')
    }
    [IO.File]::WriteAllText((Join-Path $evidence 'result.json'),
        ($result | ConvertTo-Json -Depth 5), [Text.UTF8Encoding]::new($false))

    $manifestLines = Get-ChildItem -LiteralPath $evidence -File |
        Where-Object Name -ne 'SHA256SUMS.txt' |
        Sort-Object Name |
        ForEach-Object { "{0}  {1}" -f (Get-FileHash -Algorithm SHA256 -LiteralPath $_.FullName).Hash, $_.Name }
    [IO.File]::WriteAllLines((Join-Path $evidence 'SHA256SUMS.txt'), $manifestLines,
        [Text.UTF8Encoding]::new($false))
}

if (@($cleanupErrors).Count -ne 0) {
    throw "Disposable cleanup failed: $($cleanupErrors -join '; ')"
}

Write-Output "OPS007_PHASE_A_RUNNER_RESULT=PASS"
Write-Output "EVIDENCE_DIRECTORY=$evidence"
