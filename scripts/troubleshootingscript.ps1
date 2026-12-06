 <#
.SYNOPSIS
    Test connectivity to nexora payment system
  
.DESCRIPTION
    Uses the native ping.exe (not Test-Connection) on purpose
  
.PARAMETER Domains
    One or more domains or IPs to ping. Default: gorodkoff.com (nexora payment domain)
  
.PARAMETER Count
    Echo requests per target (ping -n). Default 1.
  
.PARAMETER FlushDns
    Run ipconfig /flushdns before each ping so a fresh DNS query is always made.
  
.PARAMETER DelaySeconds
    Pause between targets. Default 2.
 
  
.EXAMPLE
    .\Test-DomainPing.ps1
  
.EXAMPLE
    .\Test-DomainPing.ps1 -Domains abcd.com,github.com -FlushDns
  
.EXAMPLE
    .\Test-DomainPing.ps1 -SkipTestDetection
  
.NOTES
    For lab / PoV hosts only. Only ping domains you are authorised to test.
#>
[CmdletBinding()]
param(
    [string[]]$Domains = @('gorodkoff.com'),
    [ValidateRange(1, 100)]
    [int]$Count = 1,
    [switch]$FlushDns,
    [ValidateRange(0, 300)]
    [int]$DelaySeconds = 2,
    [switch]$SkipTestDetection
)
  
$results = foreach ($domain in $Domains) {
    $domain = $domain.Trim()
    if ([string]::IsNullOrWhiteSpace($domain)) { continue }
  
    if ($FlushDns) {
        ipconfig /flushdns | Out-Null
    }
  
    $started = Get-Date
    Write-Host ("[{0}] ping -n {1} {2}" -f $started.ToString('yyyy-MM-dd HH:mm:ss'), $Count, $domain) -ForegroundColor Cyan
  
    $output   = & "$env:SystemRoot\System32\PING.EXE" -n $Count $domain 2>&1
    $exitCode = $LASTEXITCODE
    $output | ForEach-Object { Write-Host "    $_" }
  
    # Pull the resolved IP from ping output, e.g. "Pinging abcd.com [1.2.3.4] with 32 bytes"
    $resolvedIp = $null
    $match = ($output | Out-String) | Select-String -Pattern '\[([0-9a-fA-F\.:]+)\]'
    if ($match) { $resolvedIp = $match.Matches[0].Groups[1].Value }
  
    $status = if ($exitCode -eq 0) { 'Reply' }
              elseif ($resolvedIp)  { 'Resolved, no reply' }
              else                  { 'Not resolved' }
  
    [pscustomobject]@{
        TimeUtc    = $started.ToUniversalTime().ToString('yyyy-MM-dd HH:mm:ss')
        Target     = $domain
        ResolvedIP = $resolvedIp
        Status     = $status
        ExitCode   = $exitCode
    }
  
    if ($DelaySeconds -gt 0 -and $domain -ne $Domains[-1]) {
        Start-Sleep -Seconds $DelaySeconds
    }
}

# --- Nexora Payment API health check ---
Write-Host "`nChecking Nexora Payment API..." -ForegroundColor Cyan
$output = & curl.exe -X POST "http://gorodkoff.com/health" `
    -H "Content-Type: application/json" `
    -d '{"service":"nexora-payment","action":"health_check","test":true}' `
    --connect-timeout 5 `
    --max-time 10 2>&1

$exitCode = $LASTEXITCODE
$output | ForEach-Object { Write-Host "    $_" }

Write-Host "API check exit code: $exitCode"

if (-not $SkipTestDetection) {
    if ($DelaySeconds -gt 0) { Start-Sleep -Seconds $DelaySeconds }
  
    $started = Get-Date
    Write-Host ("`n[{0}] cmd /c crowdstrike_test_medium" -f $started.ToString('yyyy-MM-dd HH:mm:ss')) -ForegroundColor Cyan
  
    
    $output   = & "$env:SystemRoot\System32\cmd.exe" /c crowdstrike_test_medium 2>&1
    $exitCode = $LASTEXITCODE
    $output | ForEach-Object { Write-Host "    $_" }
  
    $results = @($results) + [pscustomobject]@{
        TimeUtc    = $started.ToUniversalTime().ToString('yyyy-MM-dd HH:mm:ss')
        Target     = 'cmd /c crowdstrike_test_medium'
        ResolvedIP = $null
        Status     = 'Executed (check console for detection)'
        ExitCode   = $exitCode
    }
}
  
Write-Host "`nSummary" -ForegroundColor Green
$results | Format-Table -AutoSize 

