<#
.SYNOPSIS
    Configure les redirecteurs DNS et la zone de recherche inversée.

.DESCRIPTION
    - Redirecteurs 8.8.8.8 et 1.1.1.1 : les noms inconnus du domaine
      (Internet) sont transmis à ces serveurs publics.
    - Zone de recherche inversée 100.168.192.in-addr.arpa : traduit une adresse
      IP en nom, intégrée à Active Directory et répliquée entre les contrôleurs.

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : script 10 exécuté (domaine opérationnel).
#>
#Requires -RunAsAdministrator

# Variable autorisée : identifiants Administrateur du domaine (mot de passe saisi, jamais écrit en clair)
$cred = Get-Credential -UserName "FORM-IT\Administrateur" -Message "Mot de passe Administrateur du domaine"

# Configurer les redirecteurs DNS sur SRV-DC1
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Add-DnsServerForwarder -IPAddress 8.8.8.8, 1.1.1.1
}

# Créer la zone de recherche inversée du réseau 192.168.100.0/24, intégrée à Active Directory
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Add-DnsServerPrimaryZone -NetworkId "192.168.100.0/24" -ReplicationScope "Domain" -DynamicUpdate Secure
}

# Vérifier les redirecteurs DNS
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Get-DnsServerForwarder | Select-Object IPAddress | Format-List
}

# Vérifier les zones DNS
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Get-DnsServerZone | Select-Object ZoneName, ZoneType, IsReverseLookupZone, DynamicUpdate | Format-Table
}
