<#
.SYNOPSIS
    Définit les emplacements de stockage par défaut d'Hyper-V.

.DESCRIPTION
    Crée le dossier C:\Hyper-V puis configure l'hôte pour y ranger, par défaut,
    les fichiers de configuration des machines virtuelles et leurs disques virtuels.

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : script 01 exécuté et hôte redémarré.
#>
#Requires -RunAsAdministrator

# Créer le dossier de stockage s'il n'existe pas
New-Item -Path "C:\Hyper-V" -ItemType Directory -Force | Out-Null

# Définir l'emplacement par défaut des VM et des disques virtuels
Set-VMHost -VirtualMachinePath "C:\Hyper-V" -VirtualHardDiskPath "C:\Hyper-V"

# Vérifier la configuration de l'hôte
Get-VMHost | Select-Object VirtualMachinePath, VirtualHardDiskPath | Format-Table
