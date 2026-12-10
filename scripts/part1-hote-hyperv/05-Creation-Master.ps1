<#
.SYNOPSIS
    Crée et configure la machine virtuelle "Master" (système de référence).

.DESCRIPTION
    Crée un disque dynamique de 60 Go et une VM de génération 2 (4 Go de RAM
    statique, 2 processeurs virtuels) connectée au commutateur "Interne", avec
    l'ISO de Windows Server 2022 dans le lecteur DVD. Active les services
    d'intégration et désactive les points de contrôle (le Master sert de modèle).

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    À ADAPTER : le chemin de l'ISO (variable $iso).
    Ensuite   : démarrer la VM (Start-VM -Name "Master" puis vmconnect.exe localhost "Master"),
                installer Windows Server 2022 (édition Standard, Expérience de
                bureau) et définir le mot de passe Administrateur. Ne rien
                configurer d'autre dans le Master.
#>
#Requires -RunAsAdministrator

# Variable autorisée : chemin de l'ISO du lecteur DVD
$iso = "C:\ISO\windows_server_2022.iso"

# Créer le disque virtuel du Master (60 Go, taille dynamique)
New-VHD -Path "C:\Hyper-V\Master.vhdx" -SizeBytes 60GB -Dynamic | Out-Null

# Créer la VM Master en génération 2, connectée au commutateur interne
New-VM -Name "Master" -Generation 2 -MemoryStartupBytes 4GB -VHDPath "C:\Hyper-V\Master.vhdx" -SwitchName "Interne" | Out-Null

# Fixer la mémoire à 4 Go (statique)
Set-VMMemory -VMName "Master" -DynamicMemoryEnabled $false -StartupBytes 4GB

# Fixer le nombre de processeurs virtuels à 2
Set-VMProcessor -VMName "Master" -Count 2

# Ajouter le lecteur DVD avec l'ISO de Windows Server 2022
Add-VMDvdDrive -VMName "Master" -Path $iso

# Démarrer en priorité sur le DVD
Set-VMFirmware -VMName "Master" -FirstBootDevice (Get-VMDvdDrive -VMName "Master")

# Activer tous les services d'intégration
Get-VMIntegrationService -VMName "Master" | Enable-VMIntegrationService

# Désactiver les points de contrôle sur le Master
Set-VM -Name "Master" -CheckpointType Disabled

# Vérifier la configuration de la VM
Get-VM -Name "Master" | Select-Object Name, Generation, ProcessorCount, MemoryStartup, CheckpointType | Format-Table

# Vérifier le lecteur DVD
Get-VMDvdDrive -VMName "Master" | Select-Object VMName, Path | Format-Table
