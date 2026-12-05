$ErrorActionPreference = "Stop"

Write-Output "BLACKOUT_ENDPOINT_SIMULATION"

[PSCustomObject]@{
    Test       = "Credential Access Simulation"
    Target     = "LSASS"
    Timestamp  = Get-Date
    Status     = "Simulation Only"
    MemoryRead = $false
} | Format-List
