<#
.SYNOPSIS
    Configure la passerelle et le NAT du réseau interne 192.168.100.0/24.

.DESCRIPTION
    Attribue l'adresse 192.168.100.254/24 à la carte virtuelle de l'hôte reliée
    au commutateur "Interne" (elle devient la passerelle des VM), puis crée le
    NAT (Network Address Translation) qui donne accès à Internet aux VM.

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : script 03 exécuté.
    Limite    : Windows n'admet qu'un seul NAT à la fois sur l'hôte.
#>
#Requires -RunAsAdministrator

# Attribuer l'adresse de passerelle à la carte virtuelle du commutateur interne
New-NetIPAddress -InterfaceAlias "vEthernet (Interne)" -IPAddress 192.168.100.254 -PrefixLength 24 | Out-Null

# Créer le NAT pour le réseau interne des VM
New-NetNat -Name "NAT-Form-IT" -InternalIPInterfaceAddressPrefix 192.168.100.0/24 | Out-Null

# Vérifier l'adresse IP de la carte interne
Get-NetIPAddress -InterfaceAlias "vEthernet (Interne)" -AddressFamily IPv4 | Select-Object InterfaceAlias, IPAddress, PrefixLength | Format-Table

# Vérifier le NAT
Get-NetNat | Select-Object Name, InternalIPInterfaceAddressPrefix | Format-Table
