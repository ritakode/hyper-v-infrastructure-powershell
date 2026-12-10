# Infrastructure Windows Server 2022 sous Hyper-V, déployée 100 % en PowerShell

Déploiement automatisé, de l'hôte aux services, d'un laboratoire Windows Server 2022 :
deux contrôleurs de domaine (Active Directory, DNS, DHCP en basculement) et un serveur de déploiement (WDS),
créés à partir d'un système de référence généralisé. Tout est réalisé en ligne de commande, en 21 scripts exécutés dans l'ordre.

> **English summary** — A 21-script PowerShell lab that builds a complete Windows Server 2022 environment on Hyper-V:
> sysprepped parent image with differencing disks, NAT-ed internal network, two domain controllers (AD DS, DNS, DHCP load-balanced failover)
> and a WDS server integrated with Active Directory. Part 1 configures the Hyper-V host; part 2 configures the servers from the host
> through PowerShell Direct (`Invoke-Command -VMName`). No password is stored in the code. Documentation is in French.

---

## Sommaire

1. [Objectifs](#objectifs)
2. [Architecture](#architecture)
3. [Prérequis](#prérequis)
4. [Organisation du dépôt](#organisation-du-dépôt)
5. [Ordre d'exécution](#ordre-dexécution)
6. [Mise en œuvre](#mise-en-œuvre)
7. [Choix techniques](#choix-techniques)
8. [Conventions de code](#conventions-de-code)
9. [Sécurité](#sécurité)
10. [Validation](#validation)
11. [Limites et pistes d'amélioration](#limites-et-pistes-damélioration)
12. [Dépannage](#dépannage)
13. [Compétences mises en œuvre](#compétences-mises-en-œuvre)
14. [Auteure et licence](#auteure-et-licence)

---

## Objectifs

- Installer et configurer Hyper-V sur un poste Windows, sans interface graphique.
- Construire une image de référence (Master) généralisée avec Sysprep, puis la protéger.
- Déployer rapidement trois serveurs à partir de cette image grâce à des **disques de différenciation**.
- Configurer ces serveurs à distance, depuis l'hôte, avec **PowerShell Direct**.
- Mettre en place un domaine Active Directory **redondant** (deux contrôleurs, DNS et DHCP en haute disponibilité).
- Déployer un serveur **WDS** intégré à l'annuaire, prêt à installer des systèmes par le réseau (PXE).
- Contrôler l'ensemble par un script de vérification de bout en bout.

## Architecture

| Machine | Adresse IP | Rôles |
|---|---|---|
| Hôte Hyper-V (carte virtuelle `vEthernet (Interne)`) | 192.168.100.254/24 | Passerelle, NAT vers Internet |
| `SRV-DC1` | 192.168.100.240/24 | AD DS, DNS, DHCP |
| `SRV-DC2` | 192.168.100.241/24 | AD DS, DNS, DHCP |
| `SRV-WDS` | 192.168.100.242/24 | WDS (membre du domaine) |
| `Master` | — | Image de référence, jamais redémarrée après Sysprep |

Paramètres communs : domaine `form-it.loc` (NetBIOS `FORM-IT`), réseau `192.168.100.0/24`, Windows Server 2022,
machines virtuelles de génération 2 (4 Go de RAM statique, 2 processeurs virtuels), stockage dans `C:\Hyper-V\`.

```mermaid
flowchart TB
    NET(("Internet")) --- NAT
    subgraph HOTE["Hôte Hyper-V"]
        NAT["NAT - 192.168.100.254/24"]
        SW["Commutateur virtuel 'Interne'"]
        NAT --- SW
    end
    SW --- DC1["SRV-DC1 - 192.168.100.240<br/>AD DS / DNS / DHCP"]
    SW --- DC2["SRV-DC2 - 192.168.100.241<br/>AD DS / DNS / DHCP"]
    SW --- WDS["SRV-WDS - 192.168.100.242<br/>WDS"]
    DC1 <-->|"réplication AD<br/>basculement DHCP"| DC2
```

**Chaîne de disques** : les trois serveurs partagent un même disque parent en lecture seule.

```text
Master.vhdx            (parent, généralisé par Sysprep, lecture seule)
├── SRV-DC1.vhdx       (différenciation)
├── SRV-DC2.vhdx       (différenciation)
└── SRV-WDS.vhdx       (différenciation)
```

Détails complémentaires : [docs/architecture.md](docs/architecture.md).

## Prérequis

| Élément | Détail |
|---|---|
| Système de l'hôte | Windows 10 ou 11 **Pro, Enterprise ou Éducation** (Hyper-V n'existe pas sur l'édition Famille) |
| Processeur | Virtualisation activée dans le BIOS/UEFI |
| Mémoire | 16 Go minimum, 32 Go confortable (les trois serveurs réservent 12 Go) |
| Disque | Environ 100 Go libres |
| Logiciel | PowerShell 5.1 (inclus dans Windows), ouvert **en administrateur** |
| Média | ISO de Windows Server 2022 ([version d'évaluation gratuite](https://www.microsoft.com/evalcenter/) disponible) |

Deux valeurs sont à adapter à votre poste avant exécution :

- **Script 03** : le nom de la carte réseau physique (`"Wi-Fi"` par défaut) — à lire avec `Get-NetAdapter`.
- **Scripts 05 et 20** : le chemin de l'ISO (variable `$iso`, `C:\ISO\windows_server_2022.iso` par défaut).

## Organisation du dépôt

```text
.
├── README.md
├── LICENSE
├── scripts/
│   ├── part1-hote-hyperv/        # 01 à 08 : configuration de l'hôte, sans Invoke-Command
│   └── part2-serveurs/           # 09 à 21 : configuration des serveurs, avec Invoke-Command
└── docs/
    ├── architecture.md           # plan d'adressage, flux, dépendances
    └── troubleshooting.md        # problèmes rencontrés et résolutions
```

## Ordre d'exécution

Les scripts doivent être lancés **dans l'ordre de leur numéro**. Chacun est indépendant pour ses variables
et contient ses propres commandes de vérification.

### Partie 1 — Hôte Hyper-V

| N° | Script | Objectif | Vérification attendue |
|---|---|---|---|
| 01 | `01-Installation-HyperV.ps1` | Installer Hyper-V et ses outils | `State : Enabled` (puis redémarrer l'hôte) |
| 02 | `02-Configuration-HyperV.ps1` | Définir `C:\Hyper-V` comme stockage par défaut | Deux chemins affichés |
| 03 | `03-Commutateurs-Virtuels.ps1` | Créer les commutateurs privé, interne, externe | Trois commutateurs listés |
| 04 | `04-Configuration-NAT.ps1` | IP de passerelle `.254` et NAT | Adresse `.254` et NAT `192.168.100.0/24` |
| 05 | `05-Creation-Master.ps1` | Créer la VM Master (disque, RAM, CPU, DVD, services d'intégration) | VM génération 2, 2 CPU, 4 Go |
| 06 | `06-Sysprep-Master.ps1` | Généraliser le Master (**exécuté dans la VM**) puis l'éteindre | VM à l'état `Off` |
| 07 | `07-Protection-Master.ps1` | Passer le disque parent en lecture seule | `IsReadOnly : True` |
| 08 | `08-Deploiement-Infrastructure.ps1` | Créer disques et VM des trois serveurs, les démarrer | Trois VM `Running`, disques `Differencing` |

### Partie 2 — Serveurs (depuis l'hôte, via `Invoke-Command -VMName`)

| N° | Script | Objectif | Vérification attendue |
|---|---|---|---|
| 09 | `09-Configuration-Serveurs.ps1` | Renommer, adresser les serveurs, redémarrer | Noms, IP, passerelle, DNS corrects |
| 10 | `10-Installation-ADDS-DC1.ps1` | Créer la forêt `form-it.loc` sur SRV-DC1 | `Get-ADDomain` répond, zone DNS présente |
| 11 | `11-Configuration-DNS.ps1` | Redirecteurs DNS et zone inverse | Redirecteurs `8.8.8.8` / `1.1.1.1`, zone inverse |
| 12 | `12-Installation-DHCP-DC1.ps1` | DHCP sur SRV-DC1 : autorisation, étendue, options | Étendue `Active`, options présentes |
| 13 | `13-Installation-ADDS-DC2.ps1` | SRV-DC2 contrôleur supplémentaire | Deux contrôleurs, réplication sans échec |
| 14 | `14-Installation-DHCP-DC2.ps1` | DHCP sur SRV-DC2 : installation, autorisation | Deux serveurs DHCP autorisés |
| 15 | `15-Basculement-DHCP.ps1` | Basculement DHCP en équilibrage de charge 50/50 | `State : Normal`, étendue copiée sur DC2 |
| 16 | `16-Configuration-DNS-Redondance.ps1` | DNS préféré / auxiliaire des trois serveurs | Deux DNS par serveur |
| 17 | `17-Integration-Domaine-WDS.ps1` | Intégrer SRV-WDS au domaine, redémarrer | `PartOfDomain : True` |
| 18 | `18-Installation-WDS.ps1` | Installer le rôle WDS | Composants `Installed` |
| 19 | `19-Configuration-WDS.ps1` | Initialiser WDS (mode AD) et activer le PXE | Service `Running`, répond à tous les clients |
| 20 | `20-Importation-Images-WDS.ps1` | Importer image de démarrage et d'installation | Images listées dans le groupe |
| 21 | `21-Verification-Infrastructure.ps1` | Contrôle de bout en bout | Toutes les sections conformes |

### Étapes manuelles entre les scripts

Quelques actions ne sont pas scriptables ou relèvent d'un choix volontaire :

| Après le script | Action |
|---|---|
| 01 | Redémarrer l'hôte (`Restart-Computer`). |
| 05 | Démarrer le Master (`Start-VM -Name "Master"`, puis `vmconnect.exe localhost "Master"`) et installer Windows Server 2022, édition *Standard, Expérience de bureau*. Définir le mot de passe Administrateur. Ne rien configurer d'autre. |
| 05 → 06 | Copier le script 06 dans la VM avec `Copy-VMFile` (commande indiquée dans l'en-tête du script). |
| 08 | Ouvrir la console de chaque serveur (`vmconnect.exe localhost "SRV-DC1"`…), terminer la configuration initiale de Windows et définir **le même mot de passe Administrateur** sur les trois. |

## Mise en œuvre

1. Copier les scripts dans `C:\Scripts` sur l'hôte.
2. Ouvrir PowerShell **en administrateur** et autoriser les scripts pour cette fenêtre uniquement :

   ```powershell
   Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
   cd C:\Scripts
   ```

3. Lancer chaque script dans l'ordre, par exemple :

   ```powershell
   .\01-Installation-HyperV.ps1
   ```

4. Contrôler la sortie de la vérification en fin de script avant de passer au suivant.
5. Les mots de passe sont saisis à l'exécution (fenêtre `Get-Credential` ou invite masquée).

> **À ne pas faire :** relancer un script déjà exécuté (les VM, disques et rôles existent déjà), ni démarrer le Master après Sysprep.

Durées indicatives observées : environ 10 minutes pour la promotion du premier contrôleur (script 10),
12 minutes pour le second (script 13) et 10 minutes pour l'import des images WDS (script 20).

## Choix techniques

- **Disques de différenciation** : chaque serveur ne stocke que ses différences avec le Master. Le déploiement est rapide
  et l'occupation disque réduite. Le parent est en lecture seule, car sa modification corromprait tous les enfants.
- **Sysprep** : il efface l'identité de la machine (nom, SID) pour que chaque clone reçoive la sienne. Le script 06
  contient un **garde-fou** qui refuse de s'exécuter sur l'hôte Hyper-V.
- **PowerShell Direct** (`Invoke-Command -VMName`) : l'hôte pilote les VM par le bus Hyper-V, sans réseau, sans WinRM
  à configurer ni pare-feu à ouvrir. Il fonctionne même sur un serveur qui n'a pas encore d'adresse IP.
- **NAT sur commutateur interne** : les VM accèdent à Internet via l'hôte sans être exposées sur le réseau physique.
- **Haute disponibilité** : deux contrôleurs de domaine, zones DNS intégrées à Active Directory (répliquées), DNS préféré et
  auxiliaire sur chaque serveur, et basculement DHCP en équilibrage de charge.
- **WDS intégré à Active Directory** : le serveur s'enregistre dans l'annuaire. WDS et DHCP étant sur des machines
  différentes, aucune option DHCP spécifique n'est nécessaire pour le PXE.
- **Import des images avec `wdsutil`** : voir le commentaire du script 20 et le [guide de dépannage](docs/troubleshooting.md).

## Conventions de code

Le sujet imposait les règles suivantes, respectées dans tous les scripts :

- chaque script est **indépendant** pour ses variables ;
- seuls les **mots de passe, identifiants et lecteurs DVD** sont placés dans des variables ;
- **toutes les commandes sont commentées** ;
- **aucune boucle** ;
- **aucun mot de passe en clair** ;
- les **commandes de vérification** sont intégrées aux scripts ;
- les **redémarrages sont terminés** avant de rendre la main ;
- toute la partie 2 est pilotée **depuis l'hôte** avec `Invoke-Command`.

Chaque script commence par un bloc d'aide (`.SYNOPSIS`, `.DESCRIPTION`, `.NOTES`) qui indique son rôle, son lieu d'exécution et ses prérequis.
Les scripts sont enregistrés en UTF-8 avec BOM, pour un affichage correct des accents dans Windows PowerShell 5.1.

## Sécurité

- **Aucun secret dans le dépôt.** Les mots de passe sont demandés à l'exécution avec `Get-Credential` ou `Read-Host -AsSecureString`
  et ne sont jamais écrits dans un fichier.
- Les ISO, disques virtuels (`.vhdx`) et journaux sont exclus par le `.gitignore`.
- `Set-ExecutionPolicy -Scope Process` n'affecte que la fenêtre PowerShell en cours.
- Les adresses `192.168.100.x` sont privées et propres au laboratoire.
- Ce projet est un **laboratoire**. En production, on préférerait des comptes d'administration nominatifs, une gestion des mots de passe locaux
  (LAPS), un durcissement des contrôleurs de domaine et une stratégie de sauvegarde d'Active Directory.

## Validation

Le script `21-Verification-Infrastructure.ps1` contrôle, section par section :

- **Active Directory** : domaine `form-it.loc`, deux contrôleurs, trois ordinateurs ;
- **Réplication** : 0 échec dans `repadmin /replsummary` ;
- **DNS** : zones `form-it.loc`, `_msdcs.form-it.loc` et zone inverse, redirecteurs, résolution de noms ;
- **DHCP** : deux serveurs autorisés, étendue active sur les deux ;
- **Basculement DHCP** : état `Normal`, mode `LoadBalance`, 50 % ;
- **WDS** : service démarré, image de démarrage et images d'installation présentes.

Environnement de test : hôte Windows 11 Pro, 32 Go de RAM, Windows Server 2022.

## Limites et pistes d'amélioration

**Limites actuelles**

- Les scripts ne sont pas idempotents (hors correctifs conditionnels des scripts 10 et 13) : on ne les rejoue pas.
- Les adresses, noms et plages sont écrits en dur, ce qui respecte les consignes mais réduit la réutilisabilité.
- La configuration initiale de Windows (mot de passe Administrateur) reste manuelle.
- Pas de GPO, d'unités d'organisation, de comptes utilisateurs ni de réservations DHCP.

**Pistes d'amélioration**

- Un fichier de réponses `unattend.xml` pour supprimer l'étape manuelle de configuration initiale.
- Une configuration externalisée (fichier `.psd1`) pour rendre le projet paramétrable.
- Une gestion d'erreurs (`try/catch`) et des tests de pré-requis en début de chaque script.
- Des tests automatisés (Pester) et une analyse statique (PSScriptAnalyzer) intégrés à une chaîne d'intégration continue.
- La création d'OU, de GPO et d'utilisateurs, et le déploiement automatisé d'un client via WDS.

## Dépannage

Les problèmes rencontrés pendant la mise en œuvre, avec leurs causes et leurs résolutions, sont détaillés dans
[docs/troubleshooting.md](docs/troubleshooting.md) : Sysprep lancé sur l'hôte, service ADWS désactivé, zones DNS manquantes,
identifiants refusés après promotion, import des images WDS, accents mal affichés, etc.

## Compétences mises en œuvre

Hyper-V (commutateurs, NAT, disques de différenciation, services d'intégration) · Sysprep et images de référence ·
PowerShell (cmdlets Hyper-V, `Invoke-Command`, PowerShell Direct, `SecureString`, scripts documentés) ·
Active Directory Domain Services (forêt, contrôleurs, réplication) · DNS (zones intégrées, redirecteurs, zone inverse) ·
DHCP (autorisation, étendues, options, basculement) · WDS et démarrage PXE · diagnostic et résolution d'incidents · documentation technique.

## Auteure et licence

Projet réalisé par **Rita Kohen** dans le cadre d'une formation en administration systèmes et réseaux.
Distribué sous licence MIT — voir [LICENSE](LICENSE).
