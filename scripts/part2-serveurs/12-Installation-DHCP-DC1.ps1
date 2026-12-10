<#
.SYNOPSIS
    Installe, autorise et configure le serveur DHCP sur SRV-DC1.

.DESCRIPTION
    - Installe le rôle DHCP et crée les groupes de sécurité associés.
    - Autorise le serveur dans Active Directory (un DHCP de domaine non autorisé
      refuse de distribuer des adresses).
    - Crée l'étendue 192.168.100.100 - 192.168.100.200 (/24).
    - Configure les options : passerelle, serveurs DNS (DC1 puis DC2) et domaine.

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : script 11 exécuté.
    La plage d'adresses évite les serveurs (.240 à .242) et la passerelle (.254).
#>
#Requires -RunAsAdministrator

# Variable autorisée : identifiants Administrateur du domaine (mot de passe saisi, jamais écrit en clair)
$cred = Get-Credential -UserName "FORM-IT\Administrateur" -Message "Mot de passe Administrateur du domaine"

# Installer le rôle DHCP avec ses outils d'administration sur SRV-DC1
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Install-WindowsFeature -Name DHCP -IncludeManagementTools | Out-Null
}

# Créer les groupes de sécurité DHCP et redémarrer le service DHCP
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Add-DhcpServerSecurityGroup
    Restart-Service DHCPServer
}

# Autoriser le serveur DHCP dans Active Directory
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Add-DhcpServerInDC -DnsName "SRV-DC1.form-it.loc" -IPAddress 192.168.100.240
}

# Créer l'étendue DHCP du réseau 192.168.100.0/24
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Add-DhcpServerv4Scope -Name "Reseau-Form-IT" -StartRange 192.168.100.100 -EndRange 192.168.100.200 -SubnetMask 255.255.255.0 -State Active
}

# Configurer les options DHCP : passerelle, serveurs DNS et domaine
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Set-DhcpServerv4OptionValue -ScopeId 192.168.100.0 -Router 192.168.100.254 -DnsServer 192.168.100.240, 192.168.100.241 -DnsDomain "form-it.loc" -Force
}

# Indiquer à Windows que la configuration du DHCP est terminée
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Set-ItemProperty -Path "HKLM:\SOFTWARE\Microsoft\ServerManager\Roles\12" -Name "ConfigurationState" -Value 2
}

# Vérifier l'autorisation du serveur DHCP dans Active Directory
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Get-DhcpServerInDC | Select-Object IPAddress, DnsName | Format-Table
}

# Vérifier l'étendue DHCP
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Get-DhcpServerv4Scope | Select-Object ScopeId, Name, StartRange, EndRange, State | Format-Table
}

# Vérifier les options DHCP
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Get-DhcpServerv4OptionValue -ScopeId 192.168.100.0 | Select-Object Name, Value | Format-Table
}
