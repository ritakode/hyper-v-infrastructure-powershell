# Architecture

## Plan d'adressage

| Élément | Valeur |
|---|---|
| Domaine / forêt | `form-it.loc` (NetBIOS `FORM-IT`) |
| Réseau | `192.168.100.0/24` |
| Passerelle (hôte, NAT) | `192.168.100.254` |
| SRV-DC1 | `192.168.100.240` |
| SRV-DC2 | `192.168.100.241` |
| SRV-WDS | `192.168.100.242` |
| Étendue DHCP | `192.168.100.100` à `192.168.100.200` |
| Redirecteurs DNS | `8.8.8.8`, `1.1.1.1` |
| Zone inverse | `100.168.192.in-addr.arpa` |

Les serveurs (.240 à .242) et la passerelle (.254) sont hors de l'étendue DHCP : aucun conflit d'adresse possible.

## Commutateurs virtuels Hyper-V

| Nom | Type | Usage |
|---|---|---|
| `Prive` | Privé | Réseau isolé entre VM, sans l'hôte |
| `Interne` | Interne | VM + hôte ; l'hôte porte `192.168.100.254` et fait le NAT |
| `Externe` | Externe | Lié à la carte physique de l'hôte (par défaut `Wi-Fi`) |

Les trois serveurs sont connectés à `Interne`. Le NAT (`NAT-Form-IT`) leur donne accès à Internet sans les exposer au réseau physique.

## Dépendances entre services

```mermaid
flowchart LR
    A["Hôte + NAT"] --> B["Serveurs nommés et adressés (09)"]
    B --> C["AD DS + DNS sur DC1 (10)"]
    C --> D["Redirecteurs + zone inverse (11)"]
    C --> E["DHCP sur DC1 (12)"]
    C --> F["AD DS + DNS sur DC2 (13)"]
    F --> G["DHCP sur DC2 (14)"]
    E --> H["Basculement DHCP (15)"]
    G --> H
    F --> I["DNS redondants (16)"]
    I --> J["WDS dans le domaine (17)"]
    J --> K["Rôle WDS (18) → config (19) → images (20)"]
```

Le domaine doit exister avant toute intégration : AD DS d'abord, puis DNS, DHCP et WDS, qui s'appuient sur l'annuaire.

## Pourquoi cet ordre

1. **AD DS en premier** : DNS, DHCP (autorisation) et WDS (mode intégré) dépendent de l'annuaire.
2. **Zone inverse et redirecteurs** une fois le DNS opérationnel.
3. **DHCP sur DC1 puis DC2** : le basculement exige deux serveurs autorisés.
4. **DNS redondant avant l'intégration de WDS** : le futur membre doit pouvoir joindre les deux DC.
5. **WDS en dernier** : il nécessite le domaine, puis le rôle, l'initialisation et enfin les images.

## Authentification selon l'étape

| Moment | Compte à utiliser |
|---|---|
| Avant promotion de DC1 (scripts 09-10) | `Administrateur` (local) |
| Après promotion de DC1 | `FORM-IT\Administrateur` |
| SRV-DC2 avant promotion (script 13) | `Administrateur` (local) ; après : `FORM-IT\Administrateur` |
| SRV-WDS avant intégration (scripts 16-17) | `Administrateur` (local) ; après : `FORM-IT\Administrateur` |

La promotion en contrôleur de domaine supprime les comptes locaux : le compte Administrateur devient celui du domaine, avec le même mot de passe.
