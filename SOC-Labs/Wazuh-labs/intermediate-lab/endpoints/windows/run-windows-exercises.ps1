# Harmless Windows intermediate SOC exercises. Run only on a lab Windows endpoint you own.
param(
  [switch]$Cleanup
)

$ErrorActionPreference = "Stop"
$regPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
$regName = "WazuhIntermLabTest"

if ($Cleanup) {
  if (Get-ItemProperty -Path $regPath -Name $regName -ErrorAction SilentlyContinue) {
    Remove-ItemProperty -Path $regPath -Name $regName
  }
  Write-Host "Cleaned up Windows intermediate lab test registry entry."
  exit 0
}

if ($env:WAZUH_INTERM_AUTHORIZED -ne "I_OWN_THIS_LAB") {
  throw "Set `$env:WAZUH_INTERM_AUTHORIZED = 'I_OWN_THIS_LAB' before running these exercises."
}

Write-Host "[1/3] Encoded PowerShell execution (rule 100230)"
$cmd = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes("Write-Output 'Wazuh Intermediate Lab Windows Test'"))
powershell.exe -NoProfile -EncodedCommand $cmd | Out-Null

Write-Host "[2/3] Registry Run-key persistence test (rule 100231)"
New-ItemProperty -Path $regPath -Name $regName -Value "cmd.exe /c echo ok" -PropertyType String -Force | Out-Null

Write-Host "[3/3] Outbound Sysmon connection to CDB test IP 198.51.100.42 (rule 100232)"
try {
  Invoke-WebRequest -Uri "http://198.51.100.42/" -TimeoutSec 2 -UseBasicParsing | Out-Null
} catch {
  # Expected timeout on RFC 5737 documentation IP
}

Write-Host "Exercises complete. Clean up with: .\run-windows-exercises.ps1 -Cleanup"
