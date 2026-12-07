# Run as Administrator on a Windows endpoint that already has the Wazuh agent.
$ErrorActionPreference = "Stop"
$confItem = Get-Item "C:\Program Files (x86)\ossec-agent\ossec.conf", "C:\Program Files\ossec-agent\ossec.conf" -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $confItem) {
  throw "Wazuh agent configuration (ossec.conf) not found. Install the Wazuh agent first."
}
$conf = $confItem.FullName

[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
New-Item -ItemType Directory -Force -Path C:\Sysmon | Out-Null
Set-Location C:\Sysmon
Invoke-WebRequest "https://download.sysinternals.com/files/Sysmon.zip" -OutFile Sysmon.zip -UseBasicParsing
Expand-Archive Sysmon.zip -DestinationPath . -Force
Invoke-WebRequest "https://raw.githubusercontent.com/SwiftOnSecurity/sysmon-config/master/sysmonconfig-export.xml" -OutFile sysmonconfig.xml -UseBasicParsing
[xml]$sysmonCfg = Get-Content -Path sysmonconfig.xml -Raw
if (-not $sysmonCfg.Sysmon) {
  throw "Downloaded sysmonconfig.xml is not a valid Sysmon XML configuration."
}

$arch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
$sysmonExe = switch ($arch) {
  "ARM64" { ".\Sysmon64a.exe" }
  "AMD64" { ".\Sysmon64.exe" }
  default { ".\Sysmon.exe" }
}
$sig = Get-AuthenticodeSignature -FilePath $sysmonExe
if ($sig.Status -ne "Valid" -or $sig.SignerCertificate.Subject -notlike "*Microsoft*") {
  throw "Authenticode signature verification failed for $sysmonExe (status: $($sig.Status))."
}

$sysmonSvc = Get-Service -Name Sysmon64, Sysmon -ErrorAction SilentlyContinue | Select-Object -First 1
if ($sysmonSvc) {
  & $sysmonExe -c sysmonconfig.xml
} else {
  & $sysmonExe -accepteula -i sysmonconfig.xml
}
if ($LASTEXITCODE -ne 0) {
  throw "$sysmonExe failed with exit code $LASTEXITCODE."
}

$raw = Get-Content -Path $conf -Raw
$raw = [regex]::Replace($raw, '^\s*<\?xml[^>]*\?>\s*', '')
[xml]$wrapped = "<wazuh_root>`n$raw`n</wazuh_root>"
$blocks = $wrapped.SelectNodes("/wazuh_root/ossec_config")
if ($blocks.Count -eq 0) {
  throw "No <ossec_config> block found in $conf."
}

$existing = $wrapped.SelectSingleNode("/wazuh_root/ossec_config/localfile[location='Microsoft-Windows-Sysmon/Operational']")
if (-not $existing) {
  if (-not (Test-Path "$conf.bak")) {
    Copy-Item $conf "$conf.bak"
  }
  $targetBlock = $blocks[$blocks.Count - 1]
  $localfile = $wrapped.CreateElement("localfile")
  $location = $wrapped.CreateElement("location")
  $location.InnerText = "Microsoft-Windows-Sysmon/Operational"
  $logFormat = $wrapped.CreateElement("log_format")
  $logFormat.InnerText = "eventchannel"
  [void]$localfile.AppendChild($location)
  [void]$localfile.AppendChild($logFormat)
  [void]$targetBlock.AppendChild($localfile)

  $out = ($blocks | ForEach-Object { $_.OuterXml }) -join "`n`n"
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($conf, "$out`n", $utf8NoBom)
}
Restart-Service WazuhSvc
# Note: the SwiftOnSecurity config logs minimal ProcessAccess (Event ID 10);
# verify an lsass.exe TargetImage include rule is present for rule 100601 to fire.
