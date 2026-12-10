<#
.SYNOPSIS
    Installe et autorise le serveur DHCP sur SRV-DC2.

.DESCRIPTION
    Installe le rôle DHCP, crée les groupes de sécurité et autorise le serveur
    dans Active Directory. Aucune étendue n'est créée ici : le basculement du
    script 15 copiera celle de SRV-DC1.

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : script 13 exécuté.
#>
#Requires -RunAsAdministrator

# Variable autorisée : identifiants Administrateur du domaine (mot de passe saisi, jamais écrit en clair)
$cred = Get-Credential -UserName "FORM-IT\Administrateur" -Message "Mot de passe Administrateur du domaine"

# Installer le rôle DHCP avec ses outils d'administration sur SRV-DC2
Invoke-Command -VMName "SRV-DC2" -Credential $cred -ScriptBlock {
    Install-WindowsFeature -Name DHCP -IncludeManagementTools | Out-Null
}

# Créer les groupes de sécurité DHCP et redémarrer le service DHCP
Invoke-Command -VMName "SRV-DC2" -Credential $cred -ScriptBlock {
    Add-DhcpServerSecurityGroup
    Restart-Service DHCPServer
}

# Autoriser le serveur DHCP SRV-DC2 dans Active Directory
Invoke-Command -VMName "SRV-DC2" -Credential $cred -ScriptBlock {
    Add-DhcpServerInDC -DnsName "SRV-DC2.form-it.loc" -IPAddress 192.168.100.241
}

# Indiquer à Windows que la configuration du DHCP est terminée
Invoke-Command -VMName "SRV-DC2" -Credential $cred -ScriptBlock {
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\ServerManager\Roles\12" -Name "ConfigurationState" -Value 2
}

# Vérifier les serveurs DHCP autorisés dans Active Directory
Invoke-Command -VMName "SRV-DC2" -Credential $cred -ScriptBlock {
    Get-DhcpServerInDC | Select-Object IPAddress, DnsName | Format-Table
}
