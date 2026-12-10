<#
.SYNOPSIS
    Installe le rôle WDS et ses outils d'administration sur SRV-WDS.

.DESCRIPTION
    WDS (Windows Deployment Services) déploie Windows sur des machines via le
    réseau (démarrage PXE). Ce script installe uniquement le rôle ; son
    initialisation est faite au script 19.

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : script 17 exécuté (SRV-WDS membre du domaine).
    Si RestartNeeded vaut Yes : Restart-VM -Name "SRV-WDS" -Force, puis attendre.
#>
#Requires -RunAsAdministrator

# Variable autorisée : identifiants Administrateur du domaine (mot de passe saisi, jamais écrit en clair)
$cred = Get-Credential -UserName "FORM-IT\Administrateur" -Message "Mot de passe Administrateur du domaine"

# Installer le rôle WDS avec ses outils d'administration sur SRV-WDS
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    Install-WindowsFeature -Name WDS -IncludeManagementTools | Select-Object Success, RestartNeeded, ExitCode | Format-Table
}

# Vérifier l'installation du rôle WDS et de ses composants
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    Get-WindowsFeature -Name WDS, WDS-Deployment, WDS-Transport, WDS-AdminPack | Select-Object Name, InstallState | Format-Table
}
