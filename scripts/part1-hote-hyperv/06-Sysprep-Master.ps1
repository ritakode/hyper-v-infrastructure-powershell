<#
.SYNOPSIS
    Généralise le système du Master avec Sysprep, puis l'éteint.

.DESCRIPTION
    Sysprep supprime l'identité propre à la machine (nom, identifiant de sécurité)
    pour que chaque serveur cloné reçoive la sienne au premier démarrage.
    /generalize : généralise le système.
    /oobe       : affiche l'écran de première configuration au prochain démarrage.
    /shutdown   : éteint la machine à la fin.

.NOTES
    ATTENTION : ce script s'exécute DANS la VM Master, JAMAIS sur l'hôte.
    Transfert depuis l'hôte (une fois la VM démarrée) :
        Copy-VMFile -Name "Master" -SourcePath "C:\Scripts\06-Sysprep-Master.ps1" `
                    -DestinationPath "C:\Scripts\06-Sysprep-Master.ps1" `
                    -CreateFullPath -FileSource Host
    Puis, dans la VM, PowerShell administrateur : cd C:\Scripts ; .\06-Sysprep-Master.ps1
    Après l'arrêt, NE PLUS JAMAIS démarrer le Master : un démarrage annulerait
    la généralisation. Contrôle depuis l'hôte : Get-VM "Master" (état Off).
#>

# Garde-fou : le service vmms (gestion Hyper-V) n'existe que sur l'hôte
if (Get-Service -Name vmms -ErrorAction SilentlyContinue) {
    Write-Warning "Ce script doit être exécuté DANS la VM Master, pas sur l'hôte Hyper-V. Arrêt."
    return
}

# Généraliser le système avec Sysprep, passer en mode OOBE puis éteindre la machine
C:\Windows\System32\Sysprep\sysprep.exe /generalize /oobe /shutdown
