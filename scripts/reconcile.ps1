$ErrorActionPreference = "Stop"

$AppPath = "C:\Users\demo\Project-Blackout\nexora-payment"

Write-Output "=== NEXORA PAYMENT DIAGNOSTICS ==="

Write-Output "=== System Information ==="
hostname
Get-Date

Write-Output "=== Application Validation ==="
Test-Path $AppPath

Write-Output "=== Payment Health Check ==="

Push-Location $AppPath

try {
    node .\healthcheck.js
}
finally {
    Pop-Location
}

Write-Output "=== Diagnostics Complete ==="
