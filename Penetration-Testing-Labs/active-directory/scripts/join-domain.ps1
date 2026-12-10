$ErrorActionPreference = "Stop"

$domainPassword = $env:LAB_DOMAIN_ADMIN_PASSWORD
if ([string]::IsNullOrWhiteSpace($domainPassword)) {
  throw "LAB_DOMAIN_ADMIN_PASSWORD must be set by the Vagrant environment."
}
$labCredential = New-Object System.Management.Automation.PSCredential(
  "LAB\Administrator",
  (ConvertTo-SecureString $domainPassword -AsPlainText -Force)
)

Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses "192.168.56.10"
Add-Computer -DomainName "lab.invalid" -Credential $labCredential -Force
