<#
.SYNOPSIS
    Installe le rôle Hyper-V et ses outils d'administration.

.DESCRIPTION
    Active la fonctionnalité Windows Microsoft-Hyper-V-All (hyperviseur, services
    de gestion, module PowerShell et console Hyper-V), puis contrôle son état.

.NOTES
    Exécution : hôte Hyper-V (Windows 10/11 Pro, Enterprise ou Éducation),
                PowerShell ouvert en administrateur.
    Prérequis : virtualisation activée dans le BIOS/UEFI.
    Après le script : redémarrer l'hôte (Restart-Computer) avant le script 02.
#>
#Requires -RunAsAdministrator

# Installer Hyper-V avec ses outils d'administration, sans redémarrage automatique
Enable-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V-All -NoRestart | Out-Null

# Vérifier que la fonctionnalité Hyper-V est activée
Get-WindowsOptionalFeature -Online -FeatureName Microsoft-Hyper-V | Select-Object FeatureName, State | Format-Table
