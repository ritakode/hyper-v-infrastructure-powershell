# Dépannage

Problèmes rencontrés pendant la réalisation du laboratoire. Les causes marquées *probable* n'ont pas été confirmées formellement.

| # | Symptôme | Cause | Résolution |
|---|---|---|---|
| 1 | Sysprep affiche « n'a pas pu valider votre installation de Windows » | Sysprep lancé sur l'**hôte** au lieu de la VM Master | Aucun dommage : opération refusée. Lancer Sysprep **uniquement dans le Master** (`hostname` doit afficher le nom de la VM). Le script 06 contient un garde-fou. |
| 2 | `Set-ExecutionPolicy` ou « l'exécution de scripts est désactivée » | Stratégie d'exécution restrictive | `Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass` (limité à la fenêtre en cours). |
| 3 | Accents affichés `Ã©` | Script en UTF-8 sans BOM lu par PowerShell 5.1 | Enregistrer en UTF-8 **avec BOM** (les scripts du dépôt le sont). |
| 4 | Invite `>>` qui ne rend pas la main | Guillemet ou accolade non fermé | `Ctrl+C`, puis corriger la commande. |
| 5 | La VM n'a qu'une adresse `169.254.x.x` | Adresse APIPA (auto-attribuée sans DHCP) ; passerelle de l'hôte pas encore créée | Exécuter le script 04 (IP `.254` et NAT) et configurer l'IP statique (script 09). |
| 6 | `Get-AD*` : « services Web Active Directory » indisponibles | Service **ADWS** arrêté et désactivé après promotion | `Set-Service ADWS -StartupType Automatic; Start-Service ADWS` (intégré aux scripts 10 et 13). |
| 7 | Zones `form-it.loc` / `_msdcs.form-it.loc` absentes du DNS (événements DNS 4013 puis 708) | Le DNS a démarré avant la fin de la synchronisation d'AD (*probable*) | Création conditionnelle des zones, puis `Restart-Service Netlogon`, `nltest /dsregdns`, `ipconfig /registerdns` (script 10). |
| 8 | « Informations d'identification non valides » après promotion | Le compte local n'existe plus | Utiliser `FORM-IT\Administrateur` avec le même mot de passe. |
| 9 | `Import-WdsInstallImage` : erreurs `0xC111010E` / `0xC1110112` | Le nom d'image attendu est un nom interne (`SERVERSTANDARD`…), différent de celui affiché par `Get-WindowsImage` | Utiliser `wdsutil /Add-Image` (script 20), qui importe toutes les éditions. |
| 10 | `wdsutil` : erreur `0x3` | Chemin contenant un espace (par ex. `D: \sources`) ou groupe mal quoté | Chemin sans espace ; nom de groupe entre apostrophes. |
| 11 | Images WDS en double (4 éditions listées deux fois) | Import partiel d'une tentative précédente (*probable*) | Facultatif : supprimer les doublons avec `Remove-WdsInstallImage`, ou repartir d'un groupe vide. |
| 12 | Sortie de script mélangeant plusieurs formats | Objets de types différents envoyés au même affichage | `Format-Table` / `Out-Null` (déjà appliqué). |
| 13 | `Copy-VMFile` : commande inconnue | Mauvaise casse/syntaxe (`copy -vmfile`) | `Copy-VMFile -Name "Master" -SourcePath ... -DestinationPath ... -FileSource Host`. |

## Commandes de diagnostic utiles

```powershell
Get-VM                                    # état des machines virtuelles
Get-VMSwitch                              # commutateurs virtuels
Get-NetNat                                # règle de NAT de l'hôte
Get-WinEvent -LogName "DNS Server" -MaxEvents 20     # journal DNS (dans le serveur)
dcdiag                                    # santé d'un contrôleur de domaine (dans le serveur)
repadmin /replsummary                     # synthèse de réplication AD
```
