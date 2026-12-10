<#
.SYNOPSIS
    Intègre SRV-WDS au domaine form-it.loc puis le redémarre.

.DESCRIPTION
    Joint SRV-WDS au domaine avec les identifiants du domaine, le redémarre
    depuis l'hôte, puis vérifie son appartenance au domaine et sa présence dans
    l'annuaire.

.NOTES
    Exécution : hôte Hyper-V, PowerShell administrateur.
    Prérequis : script 16 exécuté (SRV-WDS résout le domaine via les DC).
    On se connecte d'abord avec le compte local (SRV-WDS n'est pas encore membre).
#>
#Requires -RunAsAdministrator

# Variables autorisées : identifiants (mot de passe saisi, jamais écrit en clair)
$cred = Get-Credential -UserName "Administrateur" -Message "Mot de passe Administrateur des serveurs"
$credDom = New-Object System.Management.Automation.PSCredential("FORM-IT\Administrateur", $cred.Password)

# Intégrer SRV-WDS au domaine form-it.loc avec les identifiants du domaine
Invoke-Command -VMName "SRV-WDS" -Credential $cred -ArgumentList $credDom -ScriptBlock {
    param($identifiantsDomaine)
    Add-Computer -DomainName "form-it.loc" -Credential $identifiantsDomaine
}

# Redémarrer SRV-WDS pour finaliser l'intégration au domaine
Restart-VM -Name "SRV-WDS" -Force

# Attendre le redémarrage complet de SRV-WDS
Start-Sleep -Seconds 40
Wait-VM -Name "SRV-WDS" -For Heartbeat
Start-Sleep -Seconds 60

# Vérifier l'appartenance au domaine depuis SRV-WDS
Invoke-Command -VMName "SRV-WDS" -Credential $credDom -ScriptBlock {
    Get-CimInstance Win32_ComputerSystem | Select-Object Name, Domain, PartOfDomain | Format-Table
}

# Vérifier que SRV-WDS est présent dans Active Directory
Invoke-Command -VMName "SRV-DC1" -Credential $credDom -ScriptBlock {
    Get-ADComputer -Filter * | Select-Object Name, DNSHostName | Format-Table
}
