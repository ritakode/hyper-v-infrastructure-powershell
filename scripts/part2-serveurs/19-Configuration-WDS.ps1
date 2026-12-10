<#
.SYNOPSIS
    Initialise WDS en mode intégré à Active Directory et active le démarrage PXE.

.DESCRIPTION
    - Crée le dossier de stockage C:\RemoteInstall.
    - Initialise le serveur WDS (mode intégré à AD : il s'enregistre dans l'annuaire).
    - Fait répondre WDS à tous les clients PXE (Preboot eXecution Environment)
      et supprime l'invite "Appuyez sur F12".
    WDS (SRV-WDS) et DHCP (SRV-DC1/DC2) étant sur des machines différentes,
    aucune option DHCP n'est requise : WDS répond directement aux clients PXE.

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : script 18 exécuté.
#>
#Requires -RunAsAdministrator

# Variable autorisée : identifiants Administrateur du domaine (mot de passe saisi, jamais écrit en clair)
$cred = Get-Credential -UserName "FORM-IT\Administrateur" -Message "Mot de passe Administrateur du domaine"

# Créer le dossier de stockage de WDS sur SRV-WDS
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    New-Item -Path "C:\RemoteInstall" -ItemType Directory -Force | Out-Null
}

# Initialiser le serveur WDS en mode intégré à Active Directory
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    wdsutil /Initialize-Server /Server:SRV-WDS /RemInst:C:\RemoteInstall
}

# Répondre à tous les clients qui démarrent en PXE
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    wdsutil /Set-Server /Server:SRV-WDS /AnswerClients:All
}

# Désactiver l'invite "Appuyez sur F12" au démarrage PXE
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    wdsutil /Set-Server /Server:SRV-WDS /PxePromptPolicy /Known:NoPrompt /New:NoPrompt
}

# Vérifier l'état du service WDS
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    Get-Service WDSServer | Select-Object Name, Status, StartType | Format-Table
}

# Vérifier la configuration du serveur WDS
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    wdsutil /Get-Server /Server:SRV-WDS /Show:Config
}
