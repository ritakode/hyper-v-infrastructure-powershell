<#
.SYNOPSIS
    Crée les trois commutateurs virtuels : privé, interne et externe.

.DESCRIPTION
    - Prive   : communication entre VM uniquement (ni hôte, ni Internet).
    - Interne : communication entre VM et hôte (réseau du laboratoire).
    - Externe : accès au réseau physique via une carte de l'hôte.

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    À ADAPTER : le nom de la carte physique ("Wi-Fi" ci-dessous). Le lister avec
                la commande Get-NetAdapter (colonne Name, statut Up).
    Remarque  : la création du commutateur externe peut couper la connexion
                réseau de l'hôte quelques secondes.
#>
#Requires -RunAsAdministrator

# Créer le commutateur privé : les VM communiquent entre elles uniquement
New-VMSwitch -Name "Prive" -SwitchType Private | Out-Null

# Créer le commutateur interne : les VM et l'hôte communiquent entre eux
New-VMSwitch -Name "Interne" -SwitchType Internal | Out-Null

# Créer le commutateur externe : les VM accèdent au réseau physique (adapter le nom de la carte)
New-VMSwitch -Name "Externe" -NetAdapterName "Wi-Fi" -AllowManagementOS $true | Out-Null

# Vérifier que les trois commutateurs existent
Get-VMSwitch | Select-Object Name, SwitchType | Format-Table
