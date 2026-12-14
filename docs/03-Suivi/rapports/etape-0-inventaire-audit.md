# Étape 0 — Rapport d'inventaire et d'audit du projet et des dépendances

| Champ | Valeur |
|---|---|
| Tâche | T-001 (`docs/03-Suivi/taches/T-001.md`) |
| Exigences liées | ENF-MNT-002, ENF-MNT-005, CTR-PLT-01, CTR-PLT-03, CTR-PLT-04 (D-09), CTR-BUD-01, CTR-MAT-01, CTR-EQP-02, TRV-01 ; CdCF 3.1 ; CdCF 17.1 (D-08) |
| Auteur | AG-03 (architecte technique Roblox) |
| Date | 14/12/2026 |
| Dépôt / branche | `C:\Users\smben\UNIVERSAL_BATTLEGROUNDS`, branche `agents-ia` (commit de tête `75d32db`) |
| Statut | prêt pour validation (non auto-validé ; contrôle AG-09 puis décision AG-00) |

Conventions de statut utilisées dans ce rapport :

- **présent** : vérifié par une commande exécutée le 14/12/2026 sur la machine d'audit (sortie citée en annexe A).
- **absent (machine d'audit)** : la commande ou la recherche a échoué sur la machine d'audit. Cela ne dit rien de PC-A ni de PC-B.
- **non vérifié** : l'IA n'a aucun moyen de le constater (CTR-EQP-02). Une déclaration du propriétaire est nécessaire.

> **Machine d'audit.** Les commandes ont été exécutées sur un **HP mt46 Mobile Thin Client** (AMD Ryzen 3 PRO 4450U, Radeon intégrée, ≈ 7,3 Gio de RAM, soit 7 870 144 512 octets). Elle ne correspond pas au PC-A déclaré (HP Omen, RTX 5060, i7-14650HX, 32 Go). Le rapport ne dit pas s'il s'agit de PC-B (« HP EliteBook de Lil2ki ») : c'est au propriétaire de le confirmer (D-08). Tous les statuts « présent » valent **uniquement pour cette machine**.

---

## 1. Inventaire du dépôt Git

### 1.1 État Git

| Élément | Constat | Preuve |
|---|---|---|
| Branches locales | `main` (1 commit : `d3459a6`), `agents-ia` (2 commits : `d3459a6`, `75d32db`) — branche courante `agents-ia` | `git branch -a`, `git log --oneline` |
| Dépôt distant | **Aucun** (`git remote -v` ne renvoie rien) | `git remote -v` |
| Fichiers suivis | 39 fichiers (liste en annexe A.2) | `git ls-files \| wc -l` |
| Modifiés non commités | `docs/03-Suivi/etat-projet.md`, `docs/03-Suivi/journal-decisions.md` | `git status` |
| Non suivis | `CdCF_Universal_Battlegrounds_Agents_IA.docx`, `Guide_agents_Universal_Battlegrounds_v1.1.pdf`, `docs/03-Suivi/taches/` (T-001 à T-004) | `git status` |
| Écart `main` / `agents-ia` | 21 fichiers, +652 lignes (agents et suivi) ; `agents-ia` n'est pas fusionnée dans `main` | `git diff --stat main agents-ia` |
| Fin de ligne | `core.autocrlf=true` ; avertissements LF→CRLF sur les fichiers de suivi | `git config core.autocrlf`, `git diff --stat` |
| Ignorés (`.gitignore`) | `.claude/notifications.local.json`, `.claude/settings.local.json`, `node_modules/`, `.cache/` ; `tools/export/.gitignore` : `node_modules/`, `.cache/` | lecture des fichiers |

### 1.2 Dossiers de premier niveau (critère 1)

L'inventaire couvre toute l'arborescence. Le niveau `docs/` est détaillé un cran plus bas parce que chaque sous-dossier a un rôle distinct.

| Dossier / fichier racine | Suivi Git | Rôle |
|---|---|---|
| `.claude/` | oui (`agents/`) | Définitions des agents IA AG-00 à AG-12 (`.claude/agents/*.md`, 13 fichiers). Aucun fichier local (`settings.local.json`, `notifications.local.json`) présent. |
| `.git/` | — | Base Git locale (pas de distant). |
| `docs/` | oui | Documentation du projet. |
| `docs/01-CdCF/` | oui | CdCF v0.1 « Brouillon — À valider » en 12 fichiers Markdown (`00` à `11`). Référence du projet. En lecture seule pour cette tâche. |
| `docs/02-Agents/` | oui | Règles communes, étapes, modèles d'emails, modèle de fiche de tâche, exemple de configuration des notifications. |
| `docs/03-Suivi/` | partiel | État du projet et journal des décisions (suivis, modifiés) ; `taches/` (non suivi) ; `rapports/` (vide avant ce rapport). |
| `docs/export/` | oui | Exports générés `UB-CdCF-v0.1.docx` et `UB-CdCF-v0.1.pdf` (11/12/2026 14:16, postérieurs au dernier Markdown CdCF modifié à 14:12). |
| `tools/` | oui | Outillage hors jeu. |
| `tools/export/` | partiel | Outil Node d'export Markdown → DOCX/PDF (`export.js`, `package.json` : `docx`, `marked`, `puppeteer-core`, `@mermaid-js/mermaid-cli`). `node_modules/` (135 entrées) et `.cache/` (rendus Mermaid, `doc.html`) sont présents localement et ignorés. Nécessite Chrome ou Edge (les deux sont présents sur la machine d'audit). |
| `.gitignore` | oui | Voir 1.1. |
| `CdCF_Universal_Battlegrounds_Agents_IA.docx` | **non** | Document distinct du CdCF du dépôt : « Cahier des charges fonctionnel et plan de construction multi-agents IA », v0.1 du 11/12/2026, généré par python-docx. Son empreinte SHA-256 (`e1702bc2…`) diffère de celle de `docs/export/UB-CdCF-v0.1.docx` (`7589c792…`). Voir écart E-07. |
| `Guide_agents_Universal_Battlegrounds_v1.1.pdf` | **non** | Guide opérationnel des agents v1.1, source déclarée de `docs/02-Agents/00-regles-communes.md`. |

### 1.3 Code de jeu : constat d'absence

| Élément attendu (ENF-MNT-002, CdCF 3.1) | Statut | Preuve |
|---|---|---|
| Dossier source Luau (`src/` ou équivalent) | absent | arborescence (annexe A.3) |
| Projet Rojo (`default.project.json`) | absent | arborescence |
| Fichier de place Roblox (`.rbxl` / `.rbxlx`) | absent | arborescence |
| Configuration des outils (`rokit.toml` / `aftman.toml`, `selene.toml`, `stylua.toml`, `wally.toml`) | absent | arborescence |
| Configuration d'équilibrage `[EQ]` séparée du code (ENF-MNT-004) | absent | arborescence |
| Registre des assets (ENF-MNT-005) | absent | arborescence |

**À créer plus tard (étapes 3 et 4, pas dans cette tâche) :** projet Rojo et arborescence `src/` (serveur, client, partagé), module de configuration `[EQ]`, place de développement et place de test, registre des assets, conventions de nommage et d'en-tête (ENF-MNT-003 ; le CdCF les renvoie au CdCT), configuration du lint et du formatage, stratégie de branches (une branche par fonctionnalité, ENF-MNT-002).

---

## 2. Outils requis par le CdCF (critères 2 et 7)

Source des besoins : CdCF 3.1 (« Roblox Studio + VS Code + Rojo + Git », langage Luau), TRV-01 (apprentissage de Rojo, Git, Animation Editor, Developer Console), RSK-13 (Team Create).

| Outil | Exigence | Machine d'audit | PC-A | PC-B | Preuve |
|---|---|---|---|---|---|
| Git | 3.1, ENF-MNT-002 | **présent** — `git version 2.53.0.windows.1` | non vérifié | non vérifié | `git --version` |
| VS Code | 3.1 | **présent** — `1.150.0` | non vérifié | non vérifié | `code --version` |
| Extensions VS Code Luau / Rojo | 3.1 (implicite) | **absent** (aucune extension Rojo, Luau, Roblox, Selene ou StyLua) | non vérifié | non vérifié | `code --list-extensions` |
| Rojo | 3.1, ENF-MNT-002 | **absent** (`rojo: command not found`) ; gestionnaires `rokit`, `aftman`, `foreman` absents ; pas de `~/.rokit`, `~/.aftman` ni `~/.foreman` | non vérifié | non vérifié | `rojo --version`, `ls ~/.rokit ~/.aftman ~/.foreman` |
| Roblox Studio | 3.1, CTR-PLT-01 | **absent** : aucun `RobloxStudio*.exe` dans `%LOCALAPPDATA%\Roblox` ni dans `Program Files`, pas de dossier `Versions`, pas de clé `roblox-studio`. Seul le **client joueur** Microsoft Store est installé (`ROBLOXCorporation.RobloxGDK 2.750.2040.0`). | non vérifié | non vérifié | `find`, `reg query`, `Get-AppxPackage *Roblox*` |
| Plugin Rojo pour Studio | ENF-MNT-002 | absent (pas de dossier `%LOCALAPPDATA%\Roblox\Plugins`) | non vérifié | non vérifié | `ls` |
| Luau (CLI, `luau-lsp`) | 3.1 | absent en ligne de commande. Luau est fourni par Studio ; la CLI n'est pas obligatoire. | non vérifié | non vérifié | `luau --version`, `luau-lsp --version` |
| Selene / StyLua / Wally / Lune (facultatifs, non exigés par le CdCF) | — | absents | non vérifié | non vérifié | `--version` |
| Node.js / npm (outil d'export uniquement) | — (outillage documentaire) | **présent** — `v22.20.0` / `10.9.3` | — | — | `node --version`, `npm --version` |
| Chrome / Edge (outil d'export) | — | **présents** (les deux exécutables existent) | — | — | `ls` |
| Python | — | présent, `3.13.9` (non requis) | — | — | `python --version` |
| GitHub CLI `gh` | — | absent (aucun distant de toute façon) | — | — | `gh --version` |
| Team Create | RSK-13 | non vérifié : il faut une place publiée et, de préférence, un groupe (D-09) | — | — | — |

Rien n'a été installé. Les colonnes PC-A et PC-B restent « non vérifié » tant que le propriétaire n'a pas transmis les sorties de `git --version`, `rojo --version`, `code --version` et la version de Studio (menu Aide > À propos, ou capture).

---

## 3. Services Roblox dont dépend le CdCF (critère 3)

Documentation officielle consultée le **14/12/2026**. Les valeurs ci-dessous sont informatives. AG-12 doit les revérifier à l'étape 3 (T-004 et architecture), car Roblox les fait évoluer.

| Service | Usage prévu | Exigences du CdCF | Version | Limites officielles pertinentes (consultées le 14/12/2026) |
|---|---|---|---|---|
| **DataStoreService** (standard) | Profil joueur : chargement, autosave 120 s, sauvegarde au départ, à la fermeture (BindToClose) et après achat ; verrouillage de session ; migration de schéma ; historique des reçus | FON-PRG-001 (RG-PRG-01 à 03, CA-PRG-001-1 à 3), FON-PRG-002 à 008, FON-SHP-001 (RG-SHP-03), FON-SHP-002, FON-NAV-006 (paramètres), ENF-SEC-003, ENF-SEC-004, OBJ-06, CTR-PLT-03, ACT-05 | V1 | Par serveur et par minute : lecture et écriture standard `60 + 40 × joueurs`. Expérience : lecture `300 + 40 × CCU`, écriture `300 + 20 × CCU`. Valeur max. 4 Mio par clé ; écriture 4 Mo/min par clé. File de 30 requêtes par type (au-delà : erreurs 301–306). Stockage : `500 Mo + 1 Mo × utilisateurs cumulés`. [Error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits) |
| **DataStoreService** (journal d'administration) | Compteur d'expulsions sur 24 h, journal des comportements suspects | FON-ADM-002 (RG-ADM-03, RG-ADM-04) | V1 | Idem ci-dessus. Le support reste à choisir (DataStore ou MemoryStore) dans le CdCT. |
| **OrderedDataStore** | **Non nommé dans le CdCF ; rattaché par déduction.** FON-NAV-011 décrit des classements « basés sur des données ordonnées côté serveur » (hebdomadaires et globaux, 100 joueurs). | FON-NAV-011 (déduction) | V2 | Écriture ordonnée `30 + 5 × joueurs` par serveur ; `GetSortedAsync` `5 + 2 × joueurs` (même source). |
| **MarketplaceService** | Developer Products (cosmétiques Robux), `ProcessReceipt` idempotent ; Game Pass « Supporter » reconnu à la connexion | FON-SHP-001, FON-SHP-003 (CA-SHP-003-1), FON-NAV-005, ENF-SEC-004, OBJ-05, OBJ-07, D-05, ACT-05 | V1 (alpha pour le pass) | Un seul callback `ProcessReceipt` par expérience, défini côté serveur. Renvoyer `PurchaseGranted` seulement après l'attribution, sinon `NotProcessedYet` (nouvel essai au prochain passage du joueur). Roblox ne conserve pas d'historique d'achat par joueur : c'est au jeu de le stocker. Prix de 1 à 1 milliard de Robux. [Developer products](https://create.roblox.com/docs/production/monetization/developer-products) |
| **TeleportService** | **Non nommé dans le CdCF ; rattaché par déduction** à partir de DV-09, FON-PVP-010 (serveurs réservés) et CTR-PLT-01 (qui cite la « téléportation » parmi les services imposés par Roblox). V1 : **aucune téléportation entre places**. Les arènes sont dans la même place que le hub (DV-09) ; la « téléportation » de FON-PVP-003 est un déplacement de personnage (CFrame) dans le serveur. V2 : serveurs réservés pour le Ranked. | DV-09, CTR-PLT-01, FON-PVP-003 (V1, intra-serveur), FON-PVP-010 (V2), ENF-EVO-004, 6.1 (« serveurs réservés / matchmaking inter-serveurs : V2 ») | V2 | `TeleportAsync` est réservé au serveur. Une téléportation peut échouer de façon asynchrone (`TeleportInitFailed`, `Flooded`/`Failure`) : prévoir des nouvelles tentatives. Les données de téléportation sont visibles par le client. En test Studio, seul `TeleportAsync` est pris en charge. La page ne donne aucun quota chiffré. [Teleport between places](https://create.roblox.com/docs/projects/teleport) |
| **MemoryStoreService** | **Non cité par le CdCF.** Candidat V2 pour la file Ranked globale (FON-PVP-010) et, éventuellement, pour le verrou de session (FON-PRG-001 A2). Choix d'architecture à faire à l'étape 3, pas une exigence. | FON-PVP-010 (V2, indirect), FON-PRG-001 A2 (option) | V2 / option | Mémoire : `64 Ko + 1,2 Ko × utilisateurs`. Requêtes : `1000 + 120 × CCU` unités/min. Environ 30 000 unités/min par partition (estimation). Élément max. 32 Ko. Expiration max. 45 jours. [Memory stores](https://create.roblox.com/docs/cloud-services/memory-stores) |
| **MessagingService** | **Non cité par le CdCF.** Candidat V2 (coordination inter-serveurs, annonces). Aucun besoin V1 identifié (hub et arènes dans un seul serveur). | FON-PVP-010 (V2, indirect) | V2 / option | Message max. 1 Kio ; sujet max. 80 caractères. Envoi : `600 + 240 × joueurs` par serveur et par minute. Réception : `40 + 80 × serveurs` par sujet, `400 + 200 × serveurs` pour toute l'expérience. Abonnements : `20 + 8 × joueurs` par serveur. [Usage — messaging](https://create.roblox.com/docs/cloud/guides/usage-messaging) |
| **Analytics** | Mesure de la rétention D1, de la durée de session et du taux de payeurs. Le CdCF cite le « tableau Analytics Roblox » (tableau de bord du Creator Hub). L'API `AnalyticsService` (événements personnalisés) n'est pas exigée. | OBJ-03, OBJ-04, OBJ-05 ; ENF-ACC-005 (statistiques par combattant, plutôt via le profil et FON-PRG-004) | V1 (après publication) | Non consulté. Une expérience publiée est nécessaire, donc dépendance à D-09. |
| Services moteur (pour mémoire) | RemoteEvent/RemoteFunction (intentions client limitées en fréquence), chat (`TextChatService`, modération par Roblox), Developer Console (mesures de performance) | ENF-SEC-001, ENF-SEC-002, FON-ADM-002, RG-CTL-03, ACT-05, ENF-PERF-001 à 006, TRV-01 | V1 | Contrats des Remotes à définir à l'étape 3 avec AG-10. |

Constat pour l'architecture : en V1, **DataStoreService et MarketplaceService sont les seuls services Roblox partagés et critiques**. TeleportService, MemoryStoreService, MessagingService et OrderedDataStore ne servent qu'en V2. La mission de l'étape 3 (« stratégie multi-serveurs ») doit donc s'appuyer sur des instances indépendantes de 20 joueurs `[HYP]` (D-03), réparties par le matchmaking natif de Roblox. Avec cette organisation, le seul point central partagé est le DataStore, protégé par le verrou de session et les quotas ci-dessus. Ce constat est à confirmer par AG-12 dans T-004.

---

## 4. Documents liés cités par le CdCF (critère 4)

Cités dans `docs/01-CdCF/00-garde-historique.md` (« Documents liés ») et ailleurs : CTR-PLT-01, ENF-MNT-001 et 003 et FON-PRG-001 renvoient au CdCT ; la section 21 renvoie à UB-AGILE ; OBJ-P3 et la section 18.1 renvoient à UB-REQ.

| Document | Statut | Preuve | Conséquence |
|---|---|---|---|
| UB-CDCT (Cahier des charges technique) | **absent** | aucun fichier dans l'arborescence ni dans `git ls-files` ; `grep` sur `CDCT` limité au CdCF | Les conventions (ENF-MNT-003), l'absence de dépendances circulaires (ENF-MNT-001), la structure technique du profil (FON-PRG-001) et les choix techniques (CTR-PLT-01) n'ont pas encore de support. |
| UB-AGILE (Plan de projet Agile) | **absent** | idem | Planning détaillé, backlog et rôles (D-11) non formalisés. |
| UB-REQ (Registre des exigences) | **absent** | idem | La règle d'acceptation (18.1, statut « Validé » dans UB-REQ) n'est pas encore applicable. |

Ces documents ne sont pas rédigés ici (hors périmètre de T-001).

---

## 5. Matériel de référence et groupe Roblox (critère 5)

| Élément | Statut CdCF (17.1, D-08, D-09) | Constat de l'audit |
|---|---|---|
| PC-A — HP Omen, RTX 5060, i7-14650HX, 32 Go (PC de Léo) | « Confirmé » | **non vérifié** par l'IA ; ce n'est pas la machine d'audit. Il manque la déclaration des outils installés (Studio, Rojo, Git). |
| PC-B — HP EliteBook de Lil2ki | « Modèle à confirmer » (D-08) | **non vérifié**. La machine d'audit est un *HP mt46 Mobile Thin Client* (Ryzen 3 PRO 4450U, Radeon intégrée, ≈ 7,3 Gio de RAM, soit 7 870 144 512 octets). Le propriétaire doit dire si c'est PC-B, ou bien fournir le modèle et le GPU de l'EliteBook. **D-08** |
| MOB-A — smartphone d'un membre | « À identifier » (D-08) | **non vérifié / non identifié**. Sans MOB-A, ENF-PERF-001 à 005 (mobile), TS-FON-05 et CA-NAV-001-1 ne sont pas vérifiables. **D-08** |
| MOB-B — smartphone d'entrée de gamme emprunté | « Optionnel » | **non vérifié** |
| Groupe Roblox commun | `[HYP]` (CTR-PLT-04, D-09) | **non vérifié** : existence, propriétaire, rôles et accès Team Create inconnus. Il conditionne la propriété des assets (CTR-PLT-04), les Developer Products et le Game Pass (FON-SHP-001 et 003), les revenus et DevEx (D-10), ainsi que l'accès Analytics. **D-09** |

---

## 6. Écarts CdCF / dépôt et actions proposées (critère 6)

| # | Écart constaté | Exigence | Action proposée | Agent |
|---|---|---|---|---|
| E-01 | Aucun projet Rojo, aucun `src/`, aucune place ; Rojo absent de la machine d'audit | ENF-MNT-002, 3.1 | Définir la structure Rojo, l'arborescence `src/` et les conventions à l'étape 3. L'équipe installe Rojo, le plugin Studio et l'extension VS Code (S1, roadmap 21). | AG-03 (structure) ; propriétaire (installation) |
| E-02 | Roblox Studio absent de la machine d'audit ; statut sur PC-A et PC-B inconnu | 3.1, CTR-PLT-01, CTR-MAT-01 | Le propriétaire déclare les versions de Studio sur PC-A et PC-B (capture « À propos »). | AG-00 (demande) ; propriétaire |
| E-03 | **Aucun dépôt distant Git** : tout l'historique n'existe que sur une machine | ENF-MNT-002, RSK-13 | Créer un dépôt distant privé partagé par les deux membres (point central unique non maîtrisé sinon). C'est une décision du propriétaire ; aucune action de l'IA sans accord. | AG-00 → propriétaire ; AG-03 (conventions de branches) |
| E-04 | `agents-ia` non fusionnée dans `main` ; fiches `taches/` non suivies ; deux fichiers de suivi modifiés et non commités | ENF-MNT-002 (fusion après revue) | Revue puis commit et fusion, sur décision d'AG-00 et du propriétaire. | AG-00 |
| E-05 | Documents UB-CDCT, UB-AGILE et UB-REQ absents | 00-garde, CTR-PLT-01, ENF-MNT-001 et 003, 18.1, OBJ-P3 | Planifier leur rédaction (CdCT à l'étape 3 ; REQ à l'étape 1 ; AGILE à l'étape 0 ou 1). | AG-00 (planification) ; AG-03 (CdCT) ; AG-01 (UB-REQ) ; AG-11 (UB-AGILE, à confirmer par AG-00) |
| E-06 | CdCF v0.1 « À valider » : validations de Lil2ki et Léo « En attente » | 00-garde, roadmap 21 (S1) | Obtenir la validation, ou des corrections, du propriétaire avant l'étape 1. | AG-00 |
| E-07 | Deux CdCF coexistent : `docs/01-CdCF/` (UB-CDCF v0.1, suivi) et le fichier racine non suivi `CdCF_Universal_Battlegrounds_Agents_IA.docx` (« CdCF et plan de construction multi-agents IA » v0.1, contenu différent) | Règle commune 1 (le CdCF est la référence) | Le propriétaire confirme que `docs/01-CdCF/` est la seule référence. Le `.docx` racine est alors archivé ou rangé comme document source. Ne rien supprimer sans autorisation. | AG-00 ; AG-01 (traçabilité) |
| E-08 | Guide des agents v1.1 (PDF) non suivi par Git, alors qu'il est la source des règles communes | Traçabilité | Décider s'il faut le versionner (par exemple dans `docs/02-Agents/sources/`) ou le référencer seulement. | AG-00 ; AG-11 |
| E-09 | Pas de registre des assets | ENF-MNT-005, CTR-PI-02, CTR-PLT-04 | Créer le modèle de registre (source, licence, propriétaire) avant le premier asset. | AG-11 (modèle) ; AG-05, AG-06, AG-07 (alimentation) |
| E-10 | Pas de configuration `[EQ]` séparée | ENF-MNT-004, RG-GEN-03 | Prévoir le module de configuration dans l'architecture (étape 3). | AG-03 ; AG-02 (valeurs) |
| E-11 | Groupe Roblox non vérifié | CTR-PLT-04, D-09, D-10 | Le propriétaire tranche D-09 et déclare l'existence du groupe et les rôles. | AG-00 → propriétaire |
| E-12 | PC-B, MOB-A et MOB-B non identifiés ; la machine d'audit ne correspond pas à PC-A | 17.1, D-08, CTR-MAT-01 | Le propriétaire fournit modèles, GPU, RAM et OS de PC-B et MOB-A, et précise le rôle de la machine d'audit. | AG-00 → propriétaire ; AG-12 (fiches appareils) |
| E-13 | Le CdCF ne fixe **aucune cible de fréquentation sur toute l'expérience** (seulement 20 joueurs par serveur `[HYP]`, D-03) ; le critère de passage de l'étape 0 l'exige | Étape 0 (`01-etapes.md`), D-03, OBJ-03 à 05 | Traiter dans T-004 sans promettre de capacité non mesurée. | AG-12 (T-004) ; AG-03 (contributeur) |
| E-14 | MemoryStoreService et MessagingService absents du CdCF alors que la mission AG-03 et AG-12 les mentionne | DV-09, FON-PVP-010 | Les garder hors V1 et les documenter comme options V2 dans l'architecture, sans les ajouter au périmètre sans approbation. | AG-03 ; AG-12 ; AG-01 (T-002) |
| E-15 | Outils de qualité de code (lint, formatage, LSP Luau) absents et non exigés par le CdCF | ENF-MNT-003 | Proposer dans le CdCT un outillage gratuit (CTR-BUD-01) ; décision du propriétaire. | AG-03 |
| E-16 | Aucune extension Luau ou Rojo dans VS Code (machine d'audit) | 3.1 | Inclure les extensions dans la procédure d'installation S1. | AG-03 (procédure) ; propriétaire (installation) |

---

## 7. Hypothèses et décisions signalées (non tranchées)

| Réf. | Sujet | Pourquoi T-001 en dépend |
|---|---|---|
| **D-08** | Appareils de référence (PC-B, MOB-A) | Statuts du matériel (section 5) ; machine d'audit non identifiée. |
| **D-09** | Propriété du jeu : groupe Roblox commun `[HYP]` | Assets, produits Robux, Analytics, Team Create (sections 3 et 5). |
| **D-11** | Rôles Scrum (Lil2ki PO et pilotage de l'IA ; Léo intégration Studio) | Détermine qui installe Studio et Rojo sur quel PC (CTR-MAT-01) et qui déclare les outils. |
| D-03 | 20 joueurs par serveur `[HYP]` | Base des calculs de quotas (section 3) ; traité par T-004. |
| D-10 | Éligibilité DevEx | Lié à D-09 ; hors T-001. |

---

## 8. Correspondance avec les critères mesurables de T-001

| # | Critère | Où dans ce rapport |
|---|---|---|
| 1 | Dossiers de premier niveau listés avec leur rôle | 1.2 |
| 2 | Chaque outil de 3.1 avec statut et preuve | 2 |
| 3 | Chaque service Roblox relié à au moins un ID | 3 |
| 4 | Statut des 3 documents liés | 4 |
| 5 | PC-A, PC-B, MOB-A, MOB-B et groupe, avec renvoi D-08 et D-09 | 5 |
| 6 | Écarts avec action et agent | 6 |
| 7 | Aucun « présent » sans preuve | Conventions en tête ; annexe A |

L'évaluation de ces critères revient à AG-09 et AG-00.

---

## Annexe A — Preuves (sorties de commandes du 14/12/2026, machine d'audit)

### A.1 Git

```
$ git branch -a
* agents-ia
  main
$ git log --oneline
75d32db Ajoute les agents IA AG-00 à AG-12 et le suivi de projet
d3459a6 Ajoute le CdCF v0.1 et l'outil d'export DOCX/PDF
$ git log --oneline main
d3459a6 Ajoute le CdCF v0.1 et l'outil d'export DOCX/PDF
$ git remote -v
(aucune sortie)
$ git status
On branch agents-ia
Changes not staged for commit:
	modified:   docs/03-Suivi/etat-projet.md
	modified:   docs/03-Suivi/journal-decisions.md
Untracked files:
	CdCF_Universal_Battlegrounds_Agents_IA.docx
	Guide_agents_Universal_Battlegrounds_v1.1.pdf
	docs/03-Suivi/taches/
$ git diff --stat main agents-ia | tail -1
 21 files changed, 652 insertions(+)
$ git config core.autocrlf
true
```

### A.2 `git ls-files` (39 fichiers)

```
.claude/agents/ag-00-chef-projet.md
.claude/agents/ag-01-analyste-fonctionnel.md
.claude/agents/ag-02-game-designer.md
.claude/agents/ag-03-architecte-roblox.md
.claude/agents/ag-04-developpeur-luau.md
.claude/agents/ag-05-animation.md
.claude/agents/ag-06-vfx.md
.claude/agents/ag-07-sound-designer.md
.claude/agents/ag-08-ux-ui.md
.claude/agents/ag-09-qa.md
.claude/agents/ag-10-securite-performance.md
.claude/agents/ag-11-documentation-release.md
.claude/agents/ag-12-capacite-charge.md
.gitignore
docs/01-CdCF/00-garde-historique.md
docs/01-CdCF/01-presentation-perimetre-acteurs.md
docs/01-CdCF/02-besoins-fonctionnels.md
docs/01-CdCF/03-fonctionnalites-navigation-controles.md
docs/01-CdCF/04-fonctionnalites-hub-combat-dash.md
docs/01-CdCF/05-fonctionnalites-combattants-ultimes.md
docs/01-CdCF/06-fonctionnalites-pvp-mvp.md
docs/01-CdCF/07-fonctionnalites-cosmetiques-progression-boutique.md
docs/01-CdCF/08-cas-utilisation-user-stories.md
docs/01-CdCF/09-regles-moscow-parcours-maquettes.md
docs/01-CdCF/10-enf-acceptation-contraintes-risques.md
docs/01-CdCF/11-roadmap-glossaire-decisions.md
docs/02-Agents/00-regles-communes.md
docs/02-Agents/01-etapes.md
docs/02-Agents/02-emails.md
docs/02-Agents/modele-fiche-tache.md
docs/02-Agents/notifications.example.json
docs/03-Suivi/etat-projet.md
docs/03-Suivi/journal-decisions.md
docs/export/UB-CdCF-v0.1.docx
docs/export/UB-CdCF-v0.1.pdf
tools/export/.gitignore
tools/export/export.js
tools/export/package-lock.json
tools/export/package.json
```

### A.3 Arborescence des dossiers (hors `.git`, `node_modules`, `.cache`)

```
.
./.claude
./.claude/agents
./docs
./docs/01-CdCF
./docs/02-Agents
./docs/03-Suivi
./docs/03-Suivi/rapports
./docs/03-Suivi/taches
./docs/export
./tools
./tools/export
```

### A.4 Outils

```
$ git --version            -> git version 2.53.0.windows.1
$ code --version           -> 1.150.0 (c1c08d4b…, x64)
$ node --version           -> v22.20.0
$ npm --version            -> 10.9.3
$ python --version         -> Python 3.13.9
$ rojo --version           -> rojo: command not found
$ rokit|aftman|foreman --version -> command not found
$ selene|stylua|wally|luau|luau-lsp|lune --version -> command not found
$ gh --version             -> command not found
$ ls ~/.rokit ~/.aftman ~/.foreman -> No such file or directory
$ code --list-extensions | grep -iE "rojo|luau|roblox|selene|stylua" -> (aucune correspondance)
$ ls %LOCALAPPDATA%/Roblox -> LocalStorage  UniversalApp  logs   (pas de Versions/, pas de Plugins/)
$ find … -iname "RobloxStudio*.exe" -> (aucun résultat)
$ reg query HKCU\Software\Classes\roblox-studio -> clé introuvable
$ Get-AppxPackage *Roblox* -> ROBLOXCorporation.RobloxGDK 2.750.2040.0
$ ls "/c/Program Files/Google/Chrome/Application/chrome.exe" "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"
  -> /c/Program Files/Google/Chrome/Application/chrome.exe
  -> /c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe
  (les deux présents ; ce sont les chemins recherchés par tools/export/export.js)
```

### A.5 Machine d'audit

```
Manufacturer        : HP
Model               : HP mt46 Mobile Thin Client
TotalPhysicalMemory : 7870144512
CPU                 : AMD Ryzen 3 PRO 4450U with Radeon Graphics
GPU                 : AMD Radeon(TM) Graphics
OS                  : Windows 11 Pro 10.0.26300
```

### A.6 Empreintes des documents racine

```
e1702bc2c09978ec25d066e01e78fdbf745d576f1f036b331c47743d294f3c68  CdCF_Universal_Battlegrounds_Agents_IA.docx
7589c7928eb24bfec967f77feff8daabe9b2aa2b4f61a9bee28e4ecb1f49ce93  docs/export/UB-CdCF-v0.1.docx
8ebea2171801635e6b2b60059e8605c73f15a1d8dbfdea62ce57af8012a5bb03  Guide_agents_Universal_Battlegrounds_v1.1.pdf
```

## Annexe B — Sources externes (consultées le 14/12/2026)

- https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits
- https://create.roblox.com/docs/cloud-services/memory-stores
- https://create.roblox.com/docs/cloud/guides/usage-messaging
- https://create.roblox.com/docs/projects/teleport
- https://create.roblox.com/docs/production/monetization/developer-products
