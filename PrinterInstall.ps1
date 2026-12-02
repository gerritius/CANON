# ---- Parameters (call these when running) ----
# Install command: powershell.exe -executionpolicy bypass -file .\PrinterInstall.ps1 -PortName "IP_192.168.67.11" -PrinterIP "192.168.67.11" -PrinterName "SURSYDPRT1" -DriverName "Canon Generic Plus PCL6" -INFFile ".\Driver\CNP60MA64.INF" -Location "LEVEL 14, 141 WALKER STREET"

param(
    [Parameter(Mandatory=$true)]
    [string]$PrinterName,

    [Parameter(Mandatory=$true)]
    [string]$PrinterIP,

    [Parameter(Mandatory=$true)]
    [string]$DriverName,

    [Parameter(Mandatory=$true)]
    [string]$INFFile,

    [Parameter(Mandatory=$true)]
    [string]$PortName,

    [Parameter(Mandatory=$true)]
    [string]$Location
)


# Ensure log folder exists
New-Item -Path "C:\Temp" -ItemType Directory -Force | Out-Null

# Start Script Logging
Start-Transcript -Path C:\Temp\PrinterInstall.log -Append

$Comment  = "Printer IP = $PrinterIP"
# For consistency, the $DriverINF variable is mapped from the $INFFile parameter.
$DriverINF = $INFFile


Write-Output "=== BEGIN: Printer Install for '$PrinterName' ($PrinterIP) ==="

# 1) Driver install


try {
    $driver = Get-PrinterDriver -Name $DriverName -ErrorAction Stop
    Write-Output "Driver already present: '$DriverName'"
} catch {
    Write-Output "Driver '$DriverName' not found. Installing from: $DriverINF"
    if (-not (Test-Path -Path $DriverINF)) {
        Write-Warning "Driver INF not found: $DriverINF"
    } else {
        try {
            # Use pnputil (64-bit) and check exit code
            & "$env:WINDIR\Sysnative\pnputil.exe" /add-driver "`"$DriverINF`"" /install | Out-Null
            $code = $LASTEXITCODE
            if ($code -eq 0) {
                Write-Output "pnputil reported success."
            } else {
                Write-Warning "pnputil returned exit code $code. Driver may or may not be installed."
            }

            # Ensure the print subsystem sees the driver
            try {
                Add-PrinterDriver -Name $DriverName -ErrorAction Stop
                Write-Output "Add-PrinterDriver completed: '$DriverName'"
            } catch {
                Write-Output "Add-PrinterDriver not needed or failed: $($_.Exception.Message)"
            }
        } catch {
            Write-Warning "Driver install failed: $($_.Exception.Message)"
        }
    }
}

# 2) Port create

try {
    if (Get-PrinterPort -Name $PortName -ErrorAction Stop) {
        Write-Output "Port exists: '$PortName'"
    }
} catch {
    Write-Output "Creating port '$PortName' -> $PrinterIP"
    try {
        Add-PrinterPort -Name $PortName -PrinterHostAddress $PrinterIP -ErrorAction Stop
        Write-Output "Port created: '$PortName'"
    } catch {
        Write-Warning "Failed to create port '$PortName': $($_.Exception.Message)"
    }
}

# 3) Printer add or update

try {
    $existingPrinter = Get-Printer -Name $PrinterName -ErrorAction Stop
    Write-Output "Printer exists: '$PrinterName'."
    
    # Check if the existing printer is using the new driver
    if ($existingPrinter.DriverName -ne $DriverName) {
        Write-Output "Current driver is '$($existingPrinter.DriverName)'. Updating to '$DriverName'..."
        try {
            Set-Printer -Name $PrinterName -DriverName $DriverName -ErrorAction Stop
            Write-Output "Driver swapped successfully."
        } catch {
            Write-Warning "Failed to update driver for '$PrinterName': $($_.Exception.Message)"
        }
    } else {
        Write-Output "Printer already has the correct driver ('$DriverName')."
    }
} catch {
    # Printer does not exist, create it net-new
    Write-Output "Creating printer '$PrinterName' (Driver='$DriverName', Port='$PortName')"
    try {
        Add-Printer -Name $PrinterName -DriverName $DriverName -PortName $PortName -ErrorAction Stop
        Write-Output "Printer created: '$PrinterName'"
    } catch {
        Write-Warning "Failed to create printer '$PrinterName': $($_.Exception.Message)"
    }
}

# 4) Configure printer

try {
    Set-Printer -Name $PrinterName -Location $Location -Comment $Comment -ErrorAction Stop
    Write-Output "Printer configured: Location='$Location', Comment='$Comment'"
} catch {
    Write-Output "Set-Printer failed (non-fatal): $($_.Exception.Message)"
}

Write-Output "=== END: Printer Install for '$PrinterName' ==="

# Stop Script Logging
Stop-Transcript
