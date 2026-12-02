$PrinterName = "SURSYDPRT1"
$ExpectedDriver = "Canon Generic Plus PCL6"

$printer = Get-Printer -Name $PrinterName -ErrorAction SilentlyContinue

if ($printer -and ($printer.DriverName -match $ExpectedDriver)) {
    Write-Output "Installed"
    exit 0
} else {
    exit 1
}