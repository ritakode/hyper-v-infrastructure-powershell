<#
.SYNOPSIS
    Contrôle de bout en bout de l'infrastructure (aucune modification).

.DESCRIPTION
    Affiche, section par section : Active Directory, réplication, DNS, DHCP,
    basculement DHCP et WDS.

    Résultats attendus :
      - AD       : domaine form-it.loc, deux contrôleurs, trois ordinateurs.
      - Réplic.  : 0 échec dans repadmin /replsummary.
      - DNS      : zones form-it.loc, _msdcs.form-it.loc et zone inverse ;
                   redirecteurs 8.8.8.8 et 1.1.1.1 ; noms résolus.
      - DHCP     : deux serveurs autorisés, étendue active sur DC1 et DC2.
      - Basculem.: état Normal, mode LoadBalance, 50 %.
      - WDS      : service Running, image de démarrage et images d'installation.

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : scripts 01 à 20 exécutés, trois serveurs démarrés.
#>
#Requires -RunAsAdministrator

# Variable autorisée : identifiants Administrateur du domaine (mot de passe saisi, jamais écrit en clair)
$cred = Get-Credential -UserName "FORM-IT\Administrateur" -Message "Mot de passe Administrateur du domaine"

# ===== ACTIVE DIRECTORY =====
Write-Host "===== ACTIVE DIRECTORY =====" -ForegroundColor Cyan

# Vérifier le domaine et la forêt
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Get-ADDomain | Select-Object Name, DNSRoot, Forest, DomainMode | Format-List
}

# Vérifier les contrôleurs de domaine
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Get-ADDomainController -Filter * | Select-Object Name, IPv4Address, IsGlobalCatalog | Format-Table
}

# Vérifier les ordinateurs du domaine
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Get-ADComputer -Filter * | Select-Object Name, DNSHostName | Format-Table
}

# ===== REPLICATION =====
Write-Host "===== REPLICATION =====" -ForegroundColor Cyan

# Vérifier la réplication entre SRV-DC1 et SRV-DC2
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    repadmin /replsummary
}

# ===== DNS =====
Write-Host "===== DNS =====" -ForegroundColor Cyan

# Vérifier les zones DNS et les redirecteurs de SRV-DC1
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Get-DnsServerZone | Select-Object ZoneName, ZoneType, IsReverseLookupZone | Format-Table
    Get-DnsServerForwarder | Select-Object IPAddress | Format-List
}

# Vérifier la résolution de noms sur SRV-DC1
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Resolve-DnsName srv-wds.form-it.loc -Server 192.168.100.240 -Type A | Select-Object Name, IPAddress | Format-Table
}

# Vérifier la résolution de noms sur SRV-DC2
Invoke-Command -VMName "SRV-DC2" -Credential $cred -ScriptBlock {
    Resolve-DnsName srv-dc1.form-it.loc -Server 192.168.100.241 -Type A | Select-Object Name, IPAddress | Format-Table
}

# ===== DHCP =====
Write-Host "===== DHCP =====" -ForegroundColor Cyan

# Vérifier les serveurs DHCP autorisés
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Get-DhcpServerInDC | Select-Object IPAddress, DnsName | Format-Table
}

# Vérifier l'étendue DHCP sur SRV-DC1
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Get-DhcpServerv4Scope | Select-Object ScopeId, Name, StartRange, EndRange, State | Format-Table
}

# Vérifier l'étendue DHCP sur SRV-DC2
Invoke-Command -VMName "SRV-DC2" -Credential $cred -ScriptBlock {
    Get-DhcpServerv4Scope | Select-Object ScopeId, Name, StartRange, EndRange, State | Format-Table
}

# Vérifier les options DHCP
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Get-DhcpServerv4OptionValue -ScopeId 192.168.100.0 | Select-Object Name, Value | Format-Table
}

# ===== BASCULEMENT DHCP =====
Write-Host "===== BASCULEMENT DHCP =====" -ForegroundColor Cyan

# Vérifier la relation de basculement
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Get-DhcpServerv4Failover | Select-Object Name, PrimaryServerName, SecondaryServerName, Mode, LoadBalancePercent, State | Format-List
}

# ===== WDS =====
Write-Host "===== WDS =====" -ForegroundColor Cyan

# Vérifier le service WDS
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    Get-Service WDSServer | Select-Object Name, Status, StartType | Format-Table
}

# Vérifier l'image de démarrage et les images d'installation
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    Get-WdsBootImage | Select-Object ImageName, Architecture | Format-Table
    Get-WdsInstallImage | Select-Object ImageName, ImageGroup, Architecture | Format-Table
}
