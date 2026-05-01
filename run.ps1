param(
    [Parameter(Position = 0)]
    [ValidateSet(
        "up","up-minimal","down","destroy","status",
        "scan-discovery","scan-ports","scan-vuln",
        "parse","report","help"
    )]
    [string]$Action = "help",

    [Parameter(Position = 1)]
    [string[]]$Hosts
)

$ErrorActionPreference = "Stop"

$NETWORK   = "192.168.56.0/24"
$BASE_DIR  = "results"
$RESULTS   = "$BASE_DIR/nmap"
$TIMESTAMP = Get-Date -Format "yyyyMMdd_HHmmss"

# -------------------------
# Utils
# -------------------------

function Require-Command($name) {
    if (-not (Get-Command $name -ErrorAction SilentlyContinue)) {
        throw "Command '$name' not found in PATH"
    }
}

function Log($msg) {
    Write-Host "[*] $msg"
}

function Log-Error($msg) {
    Write-Host "[!] $msg" -ForegroundColor Red
}

function Get-TargetSpec {
    param([string[]]$Hosts)

    if (-not $Hosts -or $Hosts.Count -eq 0) {
        return $NETWORK
    }

    $targets = @()

    foreach ($h in $Hosts) {
        if (-not [string]::IsNullOrWhiteSpace($h)) {
            $targets += ($h -split "," | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        }
    }

    if ($targets.Count -eq 0) {
        return $NETWORK
    }

    return ($targets -join " ")
}

# -------------------------
# Core
# -------------------------

function Show-Help {
    Write-Host "Available commands:"
    Write-Host "  up                - start all VMs"
    Write-Host "  up-minimal        - attacker + ubuntu only"
    Write-Host "  down              - stop all VMs"
    Write-Host "  destroy           - destroy all VMs"
    Write-Host "  status            - status + ping check"
    Write-Host "  scan-discovery    - host discovery"
    Write-Host "  scan-ports        - port scan"
    Write-Host "  scan-vuln         - NSE vuln scan"
    Write-Host "  parse             - parse nmap results"
    Write-Host "  report            - generate report"
    Write-Host ""
    Write-Host "Examples:"
    Write-Host "  .\script.ps1 scan-ports"
    Write-Host "  .\script.ps1 scan-ports 192.168.56.20"
    Write-Host "  .\script.ps1 scan-ports 192.168.56.20,192.168.56.30"
    Write-Host "  .\script.ps1 scan-vuln 192.168.56.30"
}

function Invoke-Attacker {
    param([string]$Cmd)

    Log "attacker`$ $Cmd"

    $escapedCmd = $Cmd -replace "'", "'\''"
    vagrant ssh attacker -c "bash -lc '$escapedCmd'"

    if ($LASTEXITCODE -ne 0) {
        throw "Command error: $Cmd"
    }
}

function Ensure-ResultsDir {
    if (-not (Test-Path $RESULTS)) {
        New-Item -ItemType Directory -Path $RESULTS -Force | Out-Null
        Log "Created dir $RESULTS"
    }
}

# -------------------------
# Actions
# -------------------------

function Up {
    Require-Command "vagrant"

    vagrant up
    if ($LASTEXITCODE -ne 0) { throw "vagrant up failed" }

    Log "Start waiting..."
    Start-Sleep -Seconds 20

    Status
}

function UpMinimal {
    Require-Command "vagrant"

    vagrant up attacker ms3_ubuntu
    if ($LASTEXITCODE -ne 0) { throw "vagrant up minimal failed" }
}

function Down {
    Require-Command "vagrant"
    vagrant halt
}

function Destroy {
    Require-Command "vagrant"
    vagrant destroy -f
}

function Status {
    Require-Command "vagrant"
    vagrant status

    Write-Host "`n=== Network Checking ==="

    $hosts = @("192.168.56.20", "192.168.56.30")

    foreach ($h in $hosts) {
        try {
            Invoke-Attacker "ping -c 1 -W 3 $h"
            Log "$h OK"
        } catch {
            Log-Error "$h FAIL"
        }
    }
}

function Scan-Discovery {
    Ensure-ResultsDir

    $xml = "/vagrant/$RESULTS/discovery_$TIMESTAMP.xml"
    $txt = "/vagrant/$RESULTS/discovery_$TIMESTAMP.txt"

    Invoke-Attacker "sudo nmap -sn $NETWORK -oX $xml -oN $txt"
    Log "Результаты: $RESULTS/discovery_$TIMESTAMP.*"
}

function Scan-Ports {
    param([string[]]$Hosts)

    Ensure-ResultsDir

    $targetSpec = Get-TargetSpec -Hosts $Hosts
    $xml = "/vagrant/$RESULTS/ports_$TIMESTAMP.xml"
    $txt = "/vagrant/$RESULTS/ports_$TIMESTAMP.txt"

    Log "Targets: $targetSpec"
    Invoke-Attacker "sudo nmap -sS -p- -T4 $targetSpec -oX $xml -oN $txt"
    Log "Результаты: $RESULTS/ports_$TIMESTAMP.*"
}

function Scan-Vuln {
    param([string[]]$Hosts)

    Ensure-ResultsDir

    $targetSpec = Get-TargetSpec -Hosts $Hosts
    $xml = "/vagrant/$RESULTS/vuln_$TIMESTAMP.xml"
    $txt = "/vagrant/$RESULTS/vuln_$TIMESTAMP.txt"

    Log "Targets: $targetSpec"
    Invoke-Attacker "sudo nmap --script=vuln -sV $targetSpec -oX $xml -oN $txt"
    Log "Результаты: $RESULTS/vuln_$TIMESTAMP.*"
}

function Parse {
    Require-Command "python"
    $scriptPath = Join-Path $PSScriptRoot "scripts/parse_nmap.py"

    if (-not (Test-Path $scriptPath)) {
        throw "Script not found: $scriptPath"
    }

    python $scriptPath
}

function Report {
    Require-Command "python"
    $scriptPath = Join-Path $PSScriptRoot "scripts/generate_report.py"

    if (-not (Test-Path $scriptPath)) {
        throw "Script not found: $scriptPath"
    }

    python $scriptPath
}

# -------------------------
# Entry point
# -------------------------

try {
    switch ($Action) {
        "up"             { Up }
        "up-minimal"     { UpMinimal }
        "down"           { Down }
        "destroy"        { Destroy }
        "status"         { Status }
        "scan-discovery" { Scan-Discovery }
        "scan-ports"     { Scan-Ports -Hosts $Hosts }
        "scan-vuln"      { Scan-Vuln -Hosts $Hosts }
        "parse"          { Parse }
        "report"         { Report }
        default          { Show-Help }
    }
}
catch {
    Log-Error $_
    exit 1
}