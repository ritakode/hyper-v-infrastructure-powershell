<#
.SYNOPSIS
    Importe l'image de démarrage et les images d'installation dans WDS.

.DESCRIPTION
    L'ISO de Windows Server 2022 est attachée comme lecteur DVD de SRV-WDS, puis :
    - boot.wim est importé comme image de démarrage (mini-système lancé en PXE) ;
    - un groupe d'images "Windows Server 2022" est créé ;
    - install.wim est importé dans ce groupe avec wdsutil (toutes les éditions).

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : script 19 exécuté.
    À ADAPTER : le chemin de l'ISO (variable $iso).
    Pourquoi wdsutil et pas Import-WdsInstallImage : sur un install.wim à
    plusieurs éditions, la cmdlet exige un nom d'image que WDS ne reconnaissait
    pas (noms internes de type SERVERSTANDARD, différents de ceux affichés par
    Get-WindowsImage). wdsutil /Add-Image importe toutes les éditions sans nom.
    Durée : plusieurs minutes (copie d'environ 5 Go).
#>
#Requires -RunAsAdministrator

# Variables autorisées : identifiants du domaine (saisis, jamais écrits en clair) et ISO du lecteur DVD
$cred = Get-Credential -UserName "FORM-IT\Administrateur" -Message "Mot de passe Administrateur du domaine"
$iso = "C:\ISO\windows_server_2022.iso"

# Attacher l'ISO de Windows Server 2022 au lecteur DVD de SRV-WDS
Add-VMDvdDrive -VMName "SRV-WDS" -Path $iso
Start-Sleep -Seconds 15

# Importer l'image de démarrage depuis le DVD
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    $lecteur = (Get-Volume | Where-Object DriveType -eq "CD-ROM").DriveLetter
    Import-WdsBootImage -Path "${lecteur}:\sources\boot.wim" -NewImageName "Windows Server 2022 - Demarrage" | Out-Null
}

# Créer le groupe d'images d'installation
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    New-WdsInstallImageGroup -Name "Windows Server 2022" | Out-Null
}

# Importer les images d'installation dans le groupe avec wdsutil
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    $lecteur = (Get-Volume | Where-Object DriveType -eq "CD-ROM").DriveLetter
    wdsutil /Verbose /Progress /Add-Image /Server:SRV-WDS /ImageFile:"${lecteur}:\sources\install.wim" /ImageType:Install '/ImageGroup:Windows Server 2022'
}

# Vérifier l'image de démarrage
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    Get-WdsBootImage | Select-Object ImageName, Architecture | Format-Table
}

# Vérifier le groupe et les images d'installation
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ScriptBlock {
    Get-WdsInstallImage | Select-Object ImageName, ImageGroup, Architecture | Format-Table
}
