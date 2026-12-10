# Run as Administrator on a Windows endpoint with the Wazuh agent installed.
param(
  [string]$ExpectedSysmonZipSha256 = "",
  [string]$ExpectedConfigSha256 = "",
  [switch]$RequirePinnedHashes
)

$ErrorActionPreference = "Stop"
$identity = [Security.Principal.WindowsIdentity]::GetCurrent()
$principal = New-Object Security.Principal.WindowsPrincipal($identity)
if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
  throw "Run this script from an elevated Administrator PowerShell session."
}

$confItem = Get-Item "C:\Program Files (x86)\ossec-agent\ossec.conf", "C:\Program Files\ossec-agent\ossec.conf" -ErrorAction SilentlyContinue | Select-Object -First 1
if (-not $confItem) {
  throw "Wazuh agent configuration (ossec.conf) not found. Install the Wazuh agent first."
}
$conf = $confItem.FullName

if ($RequirePinnedHashes -and (-not $ExpectedSysmonZipSha256 -or -not $ExpectedConfigSha256)) {
  throw "-RequirePinnedHashes requires both -ExpectedSysmonZipSha256 and -ExpectedConfigSha256."
}
if (-not $ExpectedSysmonZipSha256 -or -not $ExpectedConfigSha256) {
  Write-Warning "Running without pinned SHA-256 hashes; supply -ExpectedSysmonZipSha256 and -ExpectedConfigSha256 in production."
}

[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
$stagingDir = Join-Path $env:ProgramData "SysmonLab"
if (Test-Path $stagingDir) {
  $dirItem = Get-Item -LiteralPath $stagingDir -Force
  if ($dirItem.Attributes -band [IO.FileAttributes]::ReparsePoint) {
    throw "Refusing to use reparse point staging path: $stagingDir"
  }
} else {
  New-Item -ItemType Directory -Force -Path $stagingDir | Out-Null
}
& icacls $stagingDir /inheritance:r /grant:r "*S-1-5-32-544:(OI)(CI)F" "*S-1-5-18:(OI)(CI)F" | Out-Null
if ($LASTEXITCODE -ne 0) {
  throw "Failed to lock down ACLs on $stagingDir."
}

Set-Location $stagingDir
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
if (-not $sysmonCfg.Sysmon -or -not $sysmonCfg.Sysmon.EventFiltering) {
  throw "Downloaded sysmonconfig.xml is missing <Sysmon><EventFiltering> configuration."
}

$arch = if ($env:PROCESSOR_ARCHITEW6432) { $env:PROCESSOR_ARCHITEW6432 } else { $env:PROCESSOR_ARCHITECTURE }
$sysmonExe = switch ($arch) {
  "ARM64" { ".\Sysmon64a.exe" }
  "AMD64" { ".\Sysmon64.exe" }
  default { ".\Sysmon.exe" }
}
$exePath = (Resolve-Path $sysmonExe).Path
$sig = Get-AuthenticodeSignature -FilePath $exePath
if (
  $sig.Status -ne "Valid" -or
  $sig.SignerCertificate.Subject -notlike "*CN=Microsoft Corporation*" -or
  $sig.SignerCertificate.Issuer -notlike "*Microsoft*"
) {
  throw "Authenticode signature verification failed for $exePath (status: $($sig.Status), subject: $($sig.SignerCertificate.Subject))."
}
$verInfo = (Get-Item -LiteralPath $exePath).VersionInfo
if ($verInfo.ProductName -notlike "*Sysinternals Sysmon*" -or $verInfo.OriginalFilename -notlike "Sysmon*.exe") {
  throw "Unexpected binary metadata on ${exePath}: ProductName=$($verInfo.ProductName) OriginalFilename=$($verInfo.OriginalFilename)"
}
if ([version]$verInfo.FileVersionRaw -lt [version]"15.0.0.0") {
  throw "Sysmon version $($verInfo.FileVersionRaw) is below minimum required 15.0.0.0."
}

$sysmonSvc = Get-Service -Name Sysmon64, Sysmon -ErrorAction SilentlyContinue | Select-Object -First 1
if ($sysmonSvc) {
  & $exePath -c sysmonconfig.xml
} else {
  & $exePath -accepteula -i sysmonconfig.xml
}
if ($LASTEXITCODE -ne 0) {
  throw "$exePath failed with exit code $LASTEXITCODE."
}

$text = Get-Content -Path $conf -Raw
$stripComments = {
  param([string]$s)
  return [regex]::Replace($s, '<!--[\s\S]*?-->', '')
}
if ((& $stripComments $text) -notmatch '<ossec_config\b[^>]*>[\s\S]*?</ossec_config>') {
  throw "No <ossec_config> block found in $conf."
}
$origText = $text

$channels = @(
  "Microsoft-Windows-Sysmon/Operational",
  "Security",
  "Microsoft-Windows-PowerShell/Operational"
)
$activeNoComments = & $stripComments $text
$missingLocalfiles = ""
foreach ($channel in $channels) {
  $escChan = [regex]::Escape($channel)
  if ($activeNoComments -notmatch "<localfile\b[^>]*>[\s\S]*?<location\b[^>]*>\s*$escChan\s*</location>[\s\S]*?</localfile>") {
    $xmlChan = [Security.SecurityElement]::Escape($channel)
    $missingLocalfiles += "`n  <localfile>`n    <location>$xmlChan</location>`n    <log_format>eventchannel</log_format>`n  </localfile>`n"
  }
}
if ($missingLocalfiles) {
  $closes = ([regex]'</ossec_config>').Matches($text)
  $lastClose = $closes[$closes.Count - 1]
  $text = $text.Insert($lastClose.Index, $missingLocalfiles)
}

if ($text -ne $origText) {
  if (-not (Test-Path "$conf.bak")) {
    Copy-Item $conf "$conf.bak"
  }
  $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
  [System.IO.File]::WriteAllText($conf, $text, $utf8NoBom)
}

Restart-Service WazuhSvc
Write-Host "Windows Sysmon and eventchannel collection configured."
