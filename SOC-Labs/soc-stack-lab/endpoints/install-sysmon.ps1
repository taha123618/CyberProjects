# Run as Administrator on a Windows endpoint that already has the Wazuh agent.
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

[xml]$config = Get-Content -Path $conf -Raw
$existing = $config.SelectSingleNode(
  "/ossec_config/localfile[location='Microsoft-Windows-Sysmon/Operational']"
)
if (-not $existing) {
  Copy-Item $conf "$conf.bak"
  $localfile = $config.CreateElement("localfile")
  $location = $config.CreateElement("location")
  $location.InnerText = "Microsoft-Windows-Sysmon/Operational"
  $logFormat = $config.CreateElement("log_format")
  $logFormat.InnerText = "eventchannel"
  [void]$localfile.AppendChild($location)
  [void]$localfile.AppendChild($logFormat)
  [void]$config.DocumentElement.AppendChild($localfile)
  $config.Save($conf)
}
Restart-Service WazuhSvc
# Note: the SwiftOnSecurity config logs little or no ProcessAccess (event 10).
# Add an lsass.exe TargetImage include rule for detection 100601 to fire.
