<#
.SYNOPSIS
    Installe ADDS sur SRV-DC2 et le promeut contrôleur de domaine supplémentaire.

.DESCRIPTION
    1. Installe le rôle AD DS sur SRV-DC2.
    2. Le promeut contrôleur de domaine supplémentaire de form-it.loc (avec DNS),
       sans redémarrage automatique. L'annuaire est répliqué depuis SRV-DC1.
    3. Redémarre SRV-DC2 depuis l'hôte et attend le démarrage des services AD.
    4. Remet ADWS en démarrage automatique (service désactivé après promotion).
    5. Vérifie les contrôleurs du domaine et la réplication.

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : script 12 exécuté ; SRV-DC1 démarré et ses services AD prêts.
    Mots de passe demandés : Administrateur des serveurs, puis DSRM.
    Après la promotion, le compte local de SRV-DC2 n'existe plus : on se connecte
    avec le compte du domaine FORM-IT\Administrateur.
#>
#Requires -RunAsAdministrator

# Variables autorisées : identifiants et mot de passe DSRM (saisis, jamais écrits en clair)
$cred = Get-Credential -UserName "Administrateur" -Message "Mot de passe Administrateur des serveurs"
$dsrm = Read-Host "Mot de passe DSRM (mode de restauration)" -AsSecureString

# Identifiants du domaine : même mot de passe que l'Administrateur
$credDom = New-Object System.Management.Automation.PSCredential("FORM-IT\Administrateur", $cred.Password)

# Installer le rôle ADDS avec ses outils d'administration sur SRV-DC2
Invoke-Command -VMName "SRV-DC2" -Credential $cred -ScriptBlock {
    Install-WindowsFeature -Name AD-Domain-Services -IncludeManagementTools | Out-Null
}

# Promouvoir SRV-DC2 en contrôleur de domaine supplémentaire de form-it.loc (avec DNS), sans redémarrage automatique
Invoke-Command -VMName "SRV-DC2" -Credential $cred -ArgumentList $dsrm, $credDom -ScriptBlock {
    param($mdpDsrm, $identifiantsDomaine)
    Install-ADDSDomainController -DomainName "form-it.loc" -Credential $identifiantsDomaine -InstallDns -SafeModeAdministratorPassword $mdpDsrm -NoRebootOnCompletion -Force | Out-Null
}

# Redémarrer SRV-DC2 pour terminer la promotion
Restart-VM -Name "SRV-DC2" -Force

# Attendre le redémarrage et le démarrage des services Active Directory
Start-Sleep -Seconds 60
Wait-VM -Name "SRV-DC2" -For Heartbeat
Start-Sleep -Seconds 180

# Remettre ADWS en démarrage automatique puis le démarrer sur SRV-DC2
Invoke-Command -VMName "SRV-DC2" -Credential $credDom -ScriptBlock {
    Set-Service ADWS -StartupType Automatic
    Start-Service ADWS
}

# Vérifier les contrôleurs de domaine du domaine
Invoke-Command -VMName "SRV-DC1" -Credential $credDom -ScriptBlock {
    Get-ADDomainController -Filter * | Select-Object Name, Domain, IPv4Address, IsGlobalCatalog | Format-Table
}

# Vérifier la réplication entre les contrôleurs de domaine
Invoke-Command -VMName "SRV-DC1" -Credential $credDom -ScriptBlock {
    repadmin /replsummary
}
