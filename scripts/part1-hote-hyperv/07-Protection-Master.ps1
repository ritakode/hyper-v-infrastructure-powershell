<#
.SYNOPSIS
    Met le disque virtuel parent du Master en lecture seule.

.DESCRIPTION
    Les disques des trois serveurs sont des disques de différenciation qui
    dépendent de Master.vhdx. Si le parent était modifié, tous les enfants
    seraient corrompus : l'attribut lecture seule l'interdit.

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : Master éteint après Sysprep (script 06).
#>
#Requires -RunAsAdministrator

# Mettre le disque virtuel parent du Master en lecture seule
Set-ItemProperty -Path "C:\Hyper-V\Master.vhdx" -Name IsReadOnly -Value $true

# Vérifier que le disque est bien en lecture seule
Get-ItemProperty -Path "C:\Hyper-V\Master.vhdx" | Select-Object Name, IsReadOnly | Format-Table
