# ---- Parameters (call these when running) ----
# Uninstall Command: powershell.exe -executionpolicy bypass -file .\PrinterUninstall.ps1 -PrinterName "SURSYDPRT1" -PortName "IP_192.168.67.11"

param(
    [Parameter(Mandatory=$true)]
    [string]$PrinterName,

    [Parameter(Mandatory=$true)]
    [string]$PortName
)

# Ensure log folder exists
New-Item -Path "C:\Temp" -ItemType Directory -Force | Out-Null

# Start Script Logging
Start-Transcript -Path C:\Temp\PrinterUninstall.log -Append

Write-Output "=== BEGIN: Printer Uninstall for '$PrinterName' ==="

# 1) Restart spooler
try {
    Restart-Service -Name Spooler -Force -ErrorAction Stop
    Write-Output "Spooler restarted (pre-uninstall)."
} catch {
    Write-Warning "Failed to restart Spooler (pre): $($_.Exception.Message)"
}

# 2) Remove printer if present
$printer = $null
try {
    $printer = Get-Printer -Name $PrinterName -ErrorAction Stop
} catch {
    Write-Output "Printer not found: '$PrinterName' (nothing to remove)."
}

if ($printer) {
    Write-Output "Removing printer '$PrinterName'..."
    try {
        $printer | Remove-Printer -ErrorAction Stop
        Write-Output "Removed printer '$PrinterName'."
    } catch {
        Write-Warning "Failed to remove printer '$PrinterName': $($_.Exception.Message)"
    }
}

# 3) Remove port if present
$port = $null
try {
    $port = Get-PrinterPort -Name $PortName -ErrorAction Stop
} catch {
    Write-Output "Port not found: '$PortName' (nothing to remove)."
}

if ($port) {
    Write-Output "Removing port '$PortName'..."
    try {
        Remove-PrinterPort -Name $PortName -ErrorAction Stop
        Write-Output "Removed port '$PortName'."
    } catch {
        Write-Warning "Failed to remove port '$PortName': $($_.Exception.Message)"
    }
}

# 4) Restart spooler
try {
    Restart-Service -Name Spooler -Force -ErrorAction Stop
    Write-Output "Spooler restarted (post-uninstall)."
} catch {
    Write-Warning "Failed to restart Spooler (post): $($_.Exception.Message)"
}

Write-Output "=== END: Printer Uninstall for '$PrinterName' ==="

# Stop Script Logging
Stop-Transcript
