<#
.SYNOPSIS
    Configure le basculement DHCP entre SRV-DC1 et SRV-DC2 (équilibrage de charge).

.DESCRIPTION
    Crée la relation de basculement "Basculement-DC1-DC2" en mode LoadBalance
    50/50 : les deux serveurs se partagent la distribution des adresses, et si
    l'un tombe, l'autre prend le relais. L'étendue de SRV-DC1 est répliquée
    automatiquement sur SRV-DC2. Les serveurs s'authentifient avec un secret
    partagé, saisi à l'exécution.

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : scripts 12 et 14 exécutés.
#>
#Requires -RunAsAdministrator

# Variables autorisées : identifiants du domaine et secret partagé (saisis, jamais écrits en clair)
$cred = Get-Credential -UserName "FORM-IT\Administrateur" -Message "Mot de passe Administrateur du domaine"
$secret = Read-Host "Secret partage du basculement DHCP" -AsSecureString

# Créer le basculement DHCP en équilibrage de charge 50/50 entre SRV-DC1 et SRV-DC2
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ArgumentList $secret -ScriptBlock {
    param($secretSecurise)
    Add-DhcpServerv4Failover -ComputerName "SRV-DC1.form-it.loc" -PartnerServer "SRV-DC2.form-it.loc" -Name "Basculement-DC1-DC2" -ScopeId 192.168.100.0 -LoadBalancePercent 50 -AutoStateTransition $true -SharedSecret (New-Object System.Net.NetworkCredential("", $secretSecurise)).Password -Force
}

# Vérifier la relation de basculement vue depuis SRV-DC1
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Get-DhcpServerv4Failover | Select-Object Name, PrimaryServerName, SecondaryServerName, Mode, LoadBalancePercent, State | Format-List
}

# Vérifier que l'étendue a été répliquée sur SRV-DC2
Invoke-Command -VMName "SRV-DC2" -Credential $cred -ScriptBlock {
    Get-DhcpServerv4Scope | Select-Object ScopeId, Name, State | Format-Table
}
