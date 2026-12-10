<#
.SYNOPSIS
    Installe ADDS sur SRV-DC1 et crée la forêt form-it.loc.

.DESCRIPTION
    1. Installe le rôle AD DS (Active Directory Domain Services).
    2. Promeut SRV-DC1 premier contrôleur de domaine de la forêt form-it.loc
       (NetBIOS FORM-IT) avec le rôle DNS, sans redémarrage automatique.
    3. Redémarre SRV-DC1 depuis l'hôte et attend le démarrage des services AD.
    4. Corrige deux anomalies constatées au déploiement :
         - le service ADWS (Active Directory Web Services) restait désactivé ;
         - les zones DNS form-it.loc et _msdcs.form-it.loc n'étaient pas créées
           (le DNS avait démarré avant la fin de la synchronisation d'AD).
       Chaque correction est conditionnelle et sans effet si tout est normal.
    5. Vérifie le domaine, le contrôleur et la zone DNS.

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : script 09 exécuté.
    Mots de passe demandés : Administrateur des serveurs, puis DSRM (Directory
    Services Restore Mode, mode de restauration de l'annuaire).
    Après la promotion, le compte Administrateur devient celui du domaine :
    FORM-IT\Administrateur (même mot de passe).
#>
#Requires -RunAsAdministrator

# Variables autorisées : identifiants et mot de passe DSRM (saisis, jamais écrits en clair)
$cred = Get-Credential -UserName "Administrateur" -Message "Mot de passe Administrateur des serveurs"
$dsrm = Read-Host "Mot de passe DSRM (mode de restauration)" -AsSecureString

# Installer le rôle ADDS avec ses outils d'administration sur SRV-DC1
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ScriptBlock {
    Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools | Out-Null
}

# Promouvoir SRV-DC1 en contrôleur de domaine de la nouvelle forêt form-it.loc (avec DNS), sans redémarrage automatique
Invoke-Command -VMName "SRV-DC1" -Credential $cred -ArgumentList $dsrm -ScriptBlock {
    param($mdpDsrm)
    Install-ADDSForest -DomainName "form-it.loc" -DomainNetbiosName "FORM-IT" -InstallDns -SafeModeAdministratorPassword $mdpDsrm -NoRebootOnCompletion -Force | Out-Null
}

# Redémarrer SRV-DC1 pour terminer la promotion
Restart-VM -Name "SRV-DC1" -Force

# Attendre le redémarrage et le démarrage des services Active Directory
Start-Sleep -Seconds 60
Wait-VM -Name "SRV-DC1" -For Heartbeat
Start-Sleep -Seconds 120

# Nouveaux identifiants : le compte Administrateur est désormais celui du domaine (même mot de passe)
$credDom = New-Object System.Management.Automation.PSCredential("FORM-IT\Administrateur", $cred.Password)

# Remettre le service ADWS en démarrage automatique puis le démarrer
Invoke-Command -VMName "SRV-DC1" -Credential $credDom -ScriptBlock {
    Set-Service ADWS -StartupType Automatic
    Start-Service ADWS
}

# Créer la zone DNS du domaine si elle est absente
Invoke-Command -VMName "SRV-DC1" -Credential $credDom -ScriptBlock {
    if (-not (Get-DnsServerZone -Name "form-it.loc" -ErrorAction SilentlyContinue)) {
        Add-DnsServerPrimaryZone -Name "form-it.loc" -ReplicationScope "Domain" -DynamicUpdate Secure
    }
}

# Créer la zone DNS _msdcs si elle est absente
Invoke-Command -VMName "SRV-DC1" -Credential $credDom -ScriptBlock {
    if (-not (Get-DnsServerZone -Name "_msdcs.form-it.loc" -ErrorAction SilentlyContinue)) {
        Add-DnsServerPrimaryZone -Name "_msdcs.form-it.loc" -ReplicationScope "Forest" -DynamicUpdate Secure
    }
}

# Réenregistrer dans le DNS les enregistrements du contrôleur de domaine
Invoke-Command -VMName "SRV-DC1" -Credential $credDom -ScriptBlock {
    Restart-Service Netlogon
    Start-Sleep -Seconds 10
    nltest /dsregdns
    ipconfig /registerdns | Out-Null
    Start-Sleep -Seconds 20
}

# Vérifier le domaine et la forêt
Invoke-Command -VMName "SRV-DC1" -Credential $credDom -ScriptBlock {
    Get-ADDomain | Select-Object Name, DNSRoot, Forest, DomainMode | Format-List
}

# Vérifier le contrôleur de domaine
Invoke-Command -VMName "SRV-DC1" -Credential $credDom -ScriptBlock {
    Get-ADDomainController | Select-Object Name, Domain, IPv4Address, IsGlobalCatalog | Format-List
}

# Vérifier la résolution DNS du domaine
Invoke-Command -VMName "SRV-DC1" -Credential $credDom -ScriptBlock {
    Resolve-DnsName form-it.loc -Server 192.168.100.240 -Type A | Select-Object Name, IPAddress | Format-Table
}
