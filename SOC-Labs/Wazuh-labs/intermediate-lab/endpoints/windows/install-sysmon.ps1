# Run as Administrator on a Windows endpoint with the Wazuh agent installed.
$ErrorActionPreference = "Stop"
$conf = "C:\Program Files (x86)\ossec-agent\ossec.conf"
if (-not (Test-Path $conf)) {
  throw "Wazuh agent configuration not found at $conf. Install the Wazuh agent first."
}

[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
New-Item -ItemType Directory -Force -Path C:\Sysmon | Out-Null
Set-Location C:\Sysmon
Invoke-WebRequest "https://download.sysinternals.com/files/Sysmon.zip" -OutFile Sysmon.zip -UseBasicParsing
Expand-Archive Sysmon.zip -DestinationPath . -Force
Invoke-WebRequest "https://raw.githubusercontent.com/SwiftOnSecurity/sysmon-config/master/sysmonconfig-export.xml" -OutFile sysmonconfig.xml -UseBasicParsing

if (Get-Service -Name Sysmon64 -ErrorAction SilentlyContinue) {
  .\Sysmon64.exe -c sysmonconfig.xml
} else {
  .\Sysmon64.exe -accepteula -i sysmonconfig.xml
}
if ($LASTEXITCODE -ne 0) {
  throw "Sysmon64.exe failed with exit code $LASTEXITCODE."
}

$raw = Get-Content -Path $conf -Raw
[xml]$wrapped = "<wazuh_root>`n$raw`n</wazuh_root>"
$blocks = $wrapped.SelectNodes("/wazuh_root/ossec_config")
if ($blocks.Count -eq 0) {
  throw "No <ossec_config> block found in $conf."
}

$channels = @(
  "Microsoft-Windows-Sysmon/Operational",
  "Security",
  "Microsoft-Windows-PowerShell/Operational"
)

$changed = $false
$targetBlock = $blocks[$blocks.Count - 1]
foreach ($channel in $channels) {
  $existing = $wrapped.SelectSingleNode("/wazuh_root/ossec_config/localfile[location='$channel']")
  if (-not $existing) {
    if (-not (Test-Path "$conf.bak")) {
      Copy-Item $conf "$conf.bak"
    }
    $localfile = $wrapped.CreateElement("localfile")
    $location = $wrapped.CreateElement("location")
    $location.InnerText = $channel
    $logFormat = $wrapped.CreateElement("log_format")
    $logFormat.InnerText = "eventchannel"
    [void]$localfile.AppendChild($location)
    [void]$localfile.AppendChild($logFormat)
    [void]$targetBlock.AppendChild($localfile)
    $changed = $true
  }
}

if ($changed) {
  $out = ($blocks | ForEach-Object { $_.OuterXml }) -join "`n`n"
  Set-Content -Path $conf -Value $out -Encoding UTF8
}

Restart-Service WazuhSvc
Write-Host "Windows Sysmon and eventchannel collection configured."
