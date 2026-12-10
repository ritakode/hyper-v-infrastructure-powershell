<#
.SYNOPSIS
    Déploie les trois serveurs SRV-DC1, SRV-DC2 et SRV-WDS à partir du Master.

.DESCRIPTION
    Pour chaque serveur : création d'un disque de différenciation rattaché à
    Master.vhdx, création de la VM (génération 2, 4 Go de RAM statique,
    2 processeurs, commutateur "Interne"), activation des services d'intégration.
    Les trois serveurs sont ensuite démarrés et l'environnement Hyper-V est vérifié.

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : scripts 01 à 07 exécutés (Master généralisé, éteint, en lecture seule).
    Mémoire   : prévoir 12 Go de RAM libres pour les trois serveurs.
    Après le script : ouvrir la console de chaque serveur (vmconnect.exe localhost
                      "SRV-DC1", etc.), terminer la configuration initiale de
                      Windows et définir LE MÊME mot de passe Administrateur sur
                      les trois serveurs. Attendre l'écran de connexion avant le script 09.
    Ne pas exécuter deux fois : les VM et les disques existeraient déjà.
#>
#Requires -RunAsAdministrator

# ===== SRV-DC1 =====
# Créer le disque de différenciation rattaché au Master
New-VHD -Path "C:\Hyper-V\SRV-DC1.vhdx" -ParentPath "C:\Hyper-V\Master.vhdx" -Differencing | Out-Null

# Créer la VM en génération 2 avec 4 Go de RAM, sur le commutateur interne
New-VM -Name "SRV-DC1" -Generation 2 -MemoryStartupBytes 4GB -VHDPath "C:\Hyper-V\SRV-DC1.vhdx" -SwitchName "Interne" | Out-Null

# Fixer la mémoire à 4 Go (statique)
Set-VMMemory -VMName "SRV-DC1" -DynamicMemoryEnabled $false -StartupBytes 4GB

# Fixer le nombre de processeurs virtuels à 2
Set-VMProcessor -VMName "SRV-DC1" -Count 2

# Activer tous les services d'intégration
Get-VMIntegrationService -VMName "SRV-DC1" | Enable-VMIntegrationService

# ===== SRV-DC2 =====
# Créer le disque de différenciation rattaché au Master
New-VHD -Path "C:\Hyper-V\SRV-DC2.vhdx" -ParentPath "C:\Hyper-V\Master.vhdx" -Differencing | Out-Null

# Créer la VM en génération 2 avec 4 Go de RAM, sur le commutateur interne
New-VM -Name "SRV-DC2" -Generation 2 -MemoryStartupBytes 4GB -VHDPath "C:\Hyper-V\SRV-DC2.vhdx" -SwitchName "Interne" | Out-Null

# Fixer la mémoire à 4 Go (statique)
Set-VMMemory -VMName "SRV-DC2" -DynamicMemoryEnabled $false -StartupBytes 4GB

# Fixer le nombre de processeurs virtuels à 2
Set-VMProcessor -VMName "SRV-DC2" -Count 2

# Activer tous les services d'intégration
Get-VMIntegrationService -VMName "SRV-DC2" | Enable-VMIntegrationService

# ===== SRV-WDS =====
# Créer le disque de différenciation rattaché au Master
New-VHD -Path "C:\Hyper-V\SRV-WDS.vhdx" -ParentPath "C:\Hyper-V\Master.vhdx" -Differencing | Out-Null

# Créer la VM en génération 2 avec 4 Go de RAM, sur le commutateur interne
New-VM -Name "SRV-WDS" -Generation 2 -MemoryStartupBytes 4GB -VHDPath "C:\Hyper-V\SRV-WDS.vhdx" -SwitchName "Interne" | Out-Null

# Fixer la mémoire à 4 Go (statique)
Set-VMMemory -VMName "SRV-WDS" -DynamicMemoryEnabled $false -StartupBytes 4GB

# Fixer le nombre de processeurs virtuels à 2
Set-VMProcessor -VMName "SRV-WDS" -Count 2

# Activer tous les services d'intégration
Get-VMIntegrationService -VMName "SRV-WDS" | Enable-VMIntegrationService

# ===== Démarrage =====
# Démarrer les trois serveurs
Start-VM -Name "SRV-DC1", "SRV-DC2", "SRV-WDS"

# ===== Vérifications =====
# Vérifier l'emplacement par défaut de l'hôte Hyper-V
Get-VMHost | Select-Object VirtualMachinePath, VirtualHardDiskPath | Format-Table

# Vérifier les commutateurs virtuels
Get-VMSwitch | Select-Object Name, SwitchType | Format-Table

# Vérifier le NAT
Get-NetNat | Select-Object Name, InternalIPInterfaceAddressPrefix | Format-Table

# Vérifier les disques de différenciation et leur parent
Get-VHD -Path "C:\Hyper-V\SRV-DC1.vhdx", "C:\Hyper-V\SRV-DC2.vhdx", "C:\Hyper-V\SRV-WDS.vhdx" | Select-Object Path, VhdType, ParentPath | Format-Table

# Vérifier les trois VM
Get-VM -Name "SRV-DC1", "SRV-DC2", "SRV-WDS" | Select-Object Name, State, Generation, ProcessorCount, MemoryStartup | Format-Table
