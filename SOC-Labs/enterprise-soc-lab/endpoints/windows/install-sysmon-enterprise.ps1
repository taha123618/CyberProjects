# Run as Administrator on a Windows endpoint enrolled with the Wazuh agent.
param(
  [string]$ExpectedSysmonZipSha256 = "",
  [string]$ExpectedConfigSha256 = ""
)

$ErrorActionPreference = "Stop"
$confItem = Get-Item "C:\Program Files (x86)\ossec-agent\ossec.conf", "C:\Program Files\ossec-agent\ossec.conf" -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $confItem) {
  throw "Wazuh agent configuration (ossec.conf) not found. Install and enroll the Windows Wazuh agent first."
}
$conf = $confItem.FullName

[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
New-Item -ItemType Directory -Force -Path C:\Sysmon | Out-Null
Set-Location C:\Sysmon
Invoke-WebRequest "https://download.sysinternals.com/files/Sysmon.zip" -OutFile Sysmon.zip -UseBasicParsing
if ($ExpectedSysmonZipSha256) {
  $actualZipHash = (Get-FileHash -Path Sysmon.zip -Algorithm SHA256).Hash
  if ($actualZipHash -ne $ExpectedSysmonZipSha256.ToUpperInvariant()) {
    throw "Sysmon.zip SHA-256 mismatch: expected $ExpectedSysmonZipSha256, got $actualZipHash."
  }
}
Expand-Archive Sysmon.zip -DestinationPath . -Force
Invoke-WebRequest "https://raw.githubusercontent.com/SwiftOnSecurity/sysmon-config/master/sysmonconfig-export.xml" -OutFile sysmonconfig.xml -UseBasicParsing
if ($ExpectedConfigSha256) {
  $actualCfgHash = (Get-FileHash -Path sysmonconfig.xml -Algorithm SHA256).Hash
  if ($actualCfgHash -ne $ExpectedConfigSha256.ToUpperInvariant()) {
    throw "sysmonconfig.xml SHA-256 mismatch: expected $ExpectedConfigSha256, got $actualCfgHash."
  }
}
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

# Enable PowerShell Script Block Logging (Event ID 4104)
$psSblKey = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\PowerShell\ScriptBlockLogging"
New-Item -Path $psSblKey -Force | Out-Null
Set-ItemProperty -Path $psSblKey -Name "EnableScriptBlockLogging" -Value 1 -Type DWord

$raw = Get-Content -Path $conf -Raw
$raw = [regex]::Replace($raw, '^\s*<\?xml[^>]*\?>\s*', '')
[xml]$wrapped = "<wazuh_root>`n$raw`n</wazuh_root>"
$blocks = $wrapped.SelectNodes("/wazuh_root/ossec_config")
if ($blocks.Count -eq 0) {
  throw "No <ossec_config> block found in $conf."
}

$changed = $false
$syscheck = $wrapped.SelectSingleNode("/wazuh_root/ossec_config/syscheck")
if (-not $syscheck) {
  $syscheck = $wrapped.CreateElement("syscheck")
  [void]$blocks[0].AppendChild($syscheck)
  $changed = $true
}

$disabled = $syscheck.SelectSingleNode("disabled")
if (-not $disabled) {
  $disabled = $wrapped.CreateElement("disabled")
  $disabled.InnerText = "no"
  [void]$syscheck.AppendChild($disabled)
  $changed = $true
} elseif ($disabled.InnerText.Trim().ToLower() -eq "yes") {
  $disabled.InnerText = "no"
  $changed = $true
}

$tempDirs = @("C:\Windows\Temp")
$userTemps = Get-ChildItem "C:\Users\*\AppData\Local\Temp" -Directory -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
$tempDirs += $userTemps
$existingDirNodes = @($syscheck.SelectNodes("directories"))
foreach ($dir in ($tempDirs | Select-Object -Unique)) {
  $existingDir = $existingDirNodes | Where-Object { $_.InnerText.Trim().ToLower() -eq $dir.ToLower() } | Select-Object -First 1
  if (-not $existingDir) {
    $d = $wrapped.CreateElement("directories")
    $d.SetAttribute("check_all", "yes")
    $d.SetAttribute("realtime", "yes")
    $d.InnerText = $dir
    [void]$syscheck.AppendChild($d)
    $changed = $true
  } else {
    if ($existingDir.GetAttribute("check_all") -ne "yes") {
      $existingDir.SetAttribute("check_all", "yes")
      $changed = $true
    }
    if ($existingDir.GetAttribute("realtime") -ne "yes") {
      $existingDir.SetAttribute("realtime", "yes")
      $changed = $true
    }
  }
}

$channels = @(
  "Microsoft-Windows-Sysmon/Operational",
  "Security",
  "Microsoft-Windows-PowerShell/Operational"
)
$targetBlock = $blocks[$blocks.Count - 1]
foreach ($channel in $channels) {
  $existing = $wrapped.SelectSingleNode("/wazuh_root/ossec_config/localfile[location='$channel']")
  if (-not $existing) {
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
  if (-not (Test-Path "$conf.bak")) {
    Copy-Item $conf "$conf.bak"
  }
  $out = ($blocks | ForEach-Object { $_.OuterXml }) -join "`n`n"
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($conf, "$out`n", $utf8NoBom)
}

Restart-Service WazuhSvc
Write-Host "Enterprise Windows Sysmon, PowerShell ScriptBlockLogging, Temp FIM, and eventchannel configured."
