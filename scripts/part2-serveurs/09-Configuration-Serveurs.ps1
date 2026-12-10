<#
.SYNOPSIS
    Renomme les trois serveurs et configure leur réseau, puis les redémarre.

.DESCRIPTION
    Via PowerShell Direct (Invoke-Command -VMName), configure dans chaque VM :
    adresse IP, masque /24, passerelle 192.168.100.254, DNS 192.168.100.240 et
    nouveau nom. Les trois VM sont ensuite redémarrées depuis l'hôte et la
    configuration est vérifiée.

        SRV-DC1 : 192.168.100.240   SRV-DC2 : 192.168.100.241   SRV-WDS : 192.168.100.242

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : script 08 exécuté, trois serveurs à l'écran de connexion ou au bureau,
                même mot de passe Administrateur sur les trois.
    PowerShell Direct fonctionne sans réseau : il passe par le bus Hyper-V.
#>
#Requires -RunAsAdministrator

# Variable autorisée : identifiants Administrateur (mot de passe saisi, jamais écrit en clair)
$cred = Get-Credential -UserName "Administrateur" -Message "Mot de passe Administrateur des serveurs"

# ===== SRV-DC1 =====
# Configurer l'IP, la passerelle, le DNS et le nom dans la VM
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.100.240 -PrefixLength 24 -DefaultGateway 192.168.100.254 | Out-Null
    Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses 192.168.100.240
    Rename-Computer -NewName "SRV-DC1" -Force
}

# ===== SRV-DC2 =====
# Configurer l'IP, la passerelle, le DNS et le nom dans la VM
Invoke-Command -VMName "SRV-DC2" -Credential $cred -ScriptBlock {
    New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.100.241 -PrefixLength 24 -DefaultGateway 192.168.100.254 | Out-Null
    Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses 192.168.100.240
    Rename-Computer -NewName "SRV-DC2" -Force
}

# ===== SRV-WDS =====
# Configurer l'IP, la passerelle, le DNS et le nom dans la VM
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    New-NetIPAddress -InterfaceAlias "Ethernet" -IPAddress 192.168.100.242 -PrefixLength 24 -DefaultGateway 192.168.100.254 | Out-Null
    Set-DnsClientServerAddress -InterfaceAlias "Ethernet" -ServerAddresses 192.168.100.240
    Rename-Computer -NewName "SRV-WDS" -Force
}

# ===== Redémarrage =====
# Redémarrer les trois serveurs pour appliquer le nouveau nom
Restart-VM -Name "SRV-DC1", "SRV-DC2", "SRV-WDS" -Force

# Attendre l'arrêt puis le redémarrage complet des serveurs
Start-Sleep -Seconds 40
Wait-VM -Name "SRV-DC1", "SRV-DC2", "SRV-WDS" -For Heartbeat
Start-Sleep -Seconds 40

# ===== Vérifications =====
# Vérifier le nom et la configuration réseau de SRV-DC1
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock { hostname; Get-NetIPConfiguration -InterfaceAlias "Ethernet" }

# Vérifier le nom et la configuration réseau de SRV-DC2
Invoke-Command -VMName "SRV-DC2" -Credential $cred -ScriptBlock { hostname; Get-NetIPConfiguration -InterfaceAlias "Ethernet" }

# Vérifier le nom et la configuration réseau de SRV-WDS
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock { hostname; Get-NetIPConfiguration -InterfaceAlias "Ethernet" }
