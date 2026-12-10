<#
.SYNOPSIS
    Configure les DNS préféré et auxiliaire des trois serveurs.

.DESCRIPTION
    Chaque serveur reçoit deux serveurs DNS : si le préféré ne répond pas, le
    client utilise l'auxiliaire. La résolution de noms reste ainsi disponible
    si un contrôleur de domaine tombe.

        SRV-DC1 : préféré 192.168.100.240 (lui-même)  auxiliaire 192.168.100.241
        SRV-DC2 : préféré 192.168.100.241 (lui-même)  auxiliaire 192.168.100.240
        SRV-WDS : préféré 192.168.100.240             auxiliaire 192.168.100.241

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : script 15 exécuté.
    SRV-WDS n'est pas encore dans le domaine (script 17) : on utilise son compte local.
#>
#Requires -RunAsAdministrator

# Variables autorisées : identifiants (mot de passe saisi, jamais écrit en clair)
$cred = Get-Credential -UserName "Administrateur" -Message "Mot de passe Administrateur des serveurs"
$credDom = New-Object System.Management.Automation.PSCredential("FORM-IT\Administrateur", $cred.Password)

# SRV-DC1 : DNS préféré lui-même, DNS auxiliaire SRV-DC2
Invoke-Command -VMName "SRV-DC1" -Credential $credDom -ScriptBlock {
    Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses 192.168.100.240, 192.168.100.241
}

# SRV-DC2 : DNS préféré lui-même, DNS auxiliaire SRV-DC1
Invoke-Command -VMName "SRV-DC2" -Credential $credDom -ScriptBlock {
    Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses 192.168.100.241, 192.168.100.240
}

# SRV-WDS : DNS préféré SRV-DC1, DNS auxiliaire SRV-DC2 (compte local, pas encore dans le domaine)
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses 192.168.100.240, 192.168.100.241
}

# Vérifier les DNS de SRV-DC1
Invoke-Command -VMName "SRV-DC1" -Credential $credDom -ScriptBlock {
    hostname
    Get-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv4 | Select-Object InterfaceAlias, ServerAddresses | Format-Table
}

# Vérifier les DNS de SRV-DC2
Invoke-Command -VMName "SRV-DC2" -Credential $credDom -ScriptBlock {
    hostname
    Get-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv4 | Select-Object InterfaceAlias, ServerAddresses | Format-Table
}

# Vérifier les DNS de SRV-WDS
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    hostname
    Get-DnsClientServerAddress -InterfaceAlias "Ethernet" -AddressFamily IPv4 | Select-Object InterfaceAlias, ServerAddresses | Format-Table
}
