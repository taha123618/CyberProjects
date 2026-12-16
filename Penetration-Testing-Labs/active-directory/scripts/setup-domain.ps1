$ErrorActionPreference = "Stop"

Install-WindowsFeature AD-Domain-Services, DNS -IncludeManagementTools

$domainPassword = $env:LAB_DOMAIN_ADMIN_PASSWORD
if ([string]::IsNullOrWhiteSpace($domainPassword)) {
  throw "LAB_DOMAIN_ADMIN_PASSWORD must be set by the Vagrant environment."
}
$securePassword = ConvertTo-SecureString $domainPassword -AsPlainText -Force
Install-ADDSForest `
  -DomainName "lab.invalid" `
  -DomainNetbiosName "LAB" `
  -SafeModeAdministratorPassword $securePassword `
  -InstallDns `
  -Force
