# T-001 — Rapport de contrôle indépendant (AG-09)

| Champ | Valeur |
|---|---|
| Tâche contrôlée | T-001 — Inventaire et audit du projet et des dépendances (`docs/03-Suivi/taches/T-001.md`) |
| Livrable contrôlé | `docs/03-Suivi/rapports/etape-0-inventaire-audit.md` (AG-03, 14/12/2026) |
| Exigences liées | ENF-MNT-002, ENF-MNT-005, CTR-PLT-01, CTR-PLT-03, CTR-PLT-04 (D-09), CTR-BUD-01, CTR-MAT-01, CTR-EQP-02, TRV-01 ; CdCF 3.1 ; CdCF 17.1 (D-08) |
| Contrôleur | AG-09 (contrôle indépendant ; AG-09 n'a pas contribué au livrable) |
| Date | 14/12/2026 |
| Dépôt / branche | `C:\Users\smben\UNIVERSAL_BATTLEGROUNDS`, branche `agents-ia`, tête `75d32db` |
| Mode | Lecture seule : aucune installation, aucune modification du livrable, aucun commit |
| Destinataire | AG-00 (décision de validation) |

## 1. Méthode

1. Relecture du livrable contre les 7 critères mesurables de la fiche T-001.
2. Rejeu en lecture seule, le 14/12/2026, des commandes clés de l'annexe A du livrable, sur la même machine (sorties en section 4).
3. Recoupement de chaque ID d'exigence cité (livrable et fiche) avec `docs/01-CdCF/` (`grep -rhoE "\b<ID>\b" docs/01-CdCF`).
4. Recoupement sémantique de quelques affirmations de fond : environnement CdCF 3.1, matériel 17.1, D-08/D-09/D-11, documents liés, citations des services Roblox, FON-PRG-001.

Hors du périmètre du contrôle : les valeurs de quotas Roblox citées en section 3 du livrable. Elles viennent de pages web externes que AG-09 n'a pas consultées. Elles ne sont pas évaluées ici (voir A-05) et AG-12 doit les revérifier dans T-004, comme le livrable le prévoit.

## 2. Résultat par critère

| # | Critère (fiche T-001) | Résultat | Preuve | Commentaire |
|---|---|---|---|---|
| 1 | 100 % des dossiers de premier niveau listés avec leur rôle | **passé** | `ls -A` à la racine : `.claude`, `.git`, `.gitignore`, `CdCF_Universal_Battlegrounds_Agents_IA.docx`, `Guide_agents_Universal_Battlegrounds_v1.1.pdf`, `docs`, `tools`. `find -type d` (hors `.git`, `node_modules`, `.cache`) : même arborescence que l'annexe A.3. | Les 4 dossiers et les 3 fichiers racine figurent tous en 1.2, chacun avec son rôle. Les sous-dossiers de `docs/` et `tools/` sont aussi décrits. Détails vérifiés et exacts : `.claude/` ne contient que `agents/` (13 fichiers, aucun fichier local), `docs/01-CdCF/` contient 12 fichiers, `tools/export/node_modules` contient 135 entrées, les exports `docs/export` datent de 14:16 et le dernier Markdown CdCF de 14:12. |
| 2 | Chaque outil de CdCF 3.1 a un statut et une source de preuve | **passé** | CdCF `01-presentation-perimetre-acteurs.md` l. 9-10 : « Roblox Studio + VS Code + Rojo + Git », Luau. Rejeu : `git --version` → 2.53.0.windows.1 ; `code --version` → 1.150.0 ; `rojo --version` → command not found ; `luau`/`luau-lsp` → command not found ; aucun dossier `Roblox\Versions` ni `Roblox\Plugins`, pas de clé `roblox-studio`, seul `ROBLOXCorporation.RobloxGDK 2.750.2040.0` est installé ; `code --list-extensions` donne 0 correspondance. | Les 5 outils ont chacun un statut et une commande de preuve, et tous les statuts rejoués concordent. Les colonnes PC-A et PC-B sont marquées « non vérifié », ce qui respecte CTR-EQP-02. Le livrable précise bien que « absent » ne vaut que pour la machine d'audit. |
| 3 | Chaque service Roblox cité est relié à au moins un ID d'exigence | **passé** | Section 3 du livrable : chaque ligne (DataStore standard et journal, OrderedDataStore, Marketplace, Teleport, MemoryStore, Messaging, Analytics, services moteur) porte au moins un ID. Tous les IDs existent dans le CdCF (voir 3). | Le CdCF ne nomme que DataStore et MarketplaceService (ACT-05) et Analytics (OBJ-03). Les autres services sont rattachés par déduction : Teleport par DV-09 et FON-PVP-010 (« serveurs réservés »), OrderedDataStore par FON-NAV-011 (« données ordonnées côté serveur »). Ces rattachements sont pertinents. MemoryStore et Messaging sont signalés comme « non cités par le CdCF » (E-14), ce qui est correct. Voir A-02. |
| 4 | Statut des 3 documents liés indiqué | **passé** | `00-garde-historique.md` l. 17 cite les 3 documents. `find -iname` sur `*cdct*`, `*agile*` et `*UB-REQ*` : aucun fichier. `grep` sur les 3 noms : seulement dans le CdCF, les fiches et le rapport, plus le cache d'export `tools/export/.cache/doc.html`. | Les 3 documents sont marqués « absent », avec preuve et conséquence. Les renvois cités sont exacts : OBJ-P3 (UB-REQ), section 21 (UB-AGILE), ENF-MNT-001/003, CTR-PLT-01 et FON-PRG-001 (CdCT). |
| 5 | Statut de PC-A, PC-B, MOB-A, MOB-B et du groupe, avec renvoi D-08 / D-09 | **passé** | Section 5 du livrable, comparée à `10-enf-acceptation-contraintes-risques.md` l. 9-12 et à `11-roadmap-glossaire-decisions.md` l. 117-118. Machine rejouée : `Win32_ComputerSystem` → HP, HP mt46 Mobile Thin Client, 7 870 144 512 octets ; CPU AMD Ryzen 3 PRO 4450U. | Les 5 éléments sont « non vérifié », avec renvoi à D-08 (PC-B, MOB-A) et à D-09 (groupe). Les libellés CdCF sont repris fidèlement. Le livrable signale bien que la machine d'audit n'est pas PC-A et ne tranche pas pour PC-B : ce point dépend du propriétaire (D-08) et ne compte pas comme un échec. Voir A-01 (RAM). |
| 6 | Liste des écarts, chacun avec une action proposée et un agent | **passé** | Section 6 du livrable : E-01 à E-16. | Les 16 écarts ont chacun une exigence, une action et au moins un agent. Les décisions du propriétaire (E-03 dépôt distant, E-04 fusion, E-06 validation CdCF, E-07 double CdCF, E-11 groupe, E-12 matériel) passent par AG-00, sans action de l'IA. Pour E-05, l'attribution d'UB-AGILE à AG-11 est notée « à confirmer par AG-00 » : c'est acceptable. |
| 7 | Aucune affirmation « présent » ou « fonctionne » sans preuve | **passé** | Les éléments « présent » (Git, VS Code, Node, npm, Python, Chrome, Edge) ont tous une commande en annexe A.4, et chacun a été rejoué. Node v22.20.0, npm 10.9.3 et Python 3.13.9 concordent. Chrome et Edge existent sous `C:\Program Files\Google\Chrome\Application\chrome.exe` et `C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe`. | Le livrable n'emploie jamais « fonctionne ». Il dit que l'outil d'export « nécessite » Chrome ou Edge, ce qui n'affirme pas qu'il marche. La convention de statut est posée en tête du rapport. Voir A-03 pour la preuve Chrome/Edge, peu précise. |

**Bilan des critères : 7 passés, 0 échoué, 0 non vérifiable.**

## 3. Traçabilité des IDs d'exigence

- Les 55 IDs explicites cités dans le livrable et dans la fiche (FON, ENF, RG, CA, CTR, TRV, OBJ, RSK, DV, ACT, TS, D) apparaissent tous au moins une fois dans `docs/01-CdCF/`, et **aucun ID n'est introuvable**.
- Les plages implicites existent aussi : RG-PRG-02/03, CA-PRG-001-2/3, FON-PRG-003 à 008, ENF-PERF-002 à 006.
- Contrôles sémantiques concordants : ENF-MNT-002 (Git + Rojo, branches), ENF-MNT-005 (registre des assets), ENF-MNT-004 / RG-GEN-03 (configuration), CTR-PLT-03 (limites de stockage, FON-PRG-001), CTR-PLT-04 (groupe `[HYP]`), CTR-EQP-02 (l'IA ne voit pas le jeu), CTR-MAT-01 (PC-A, PC-B, mobile), FON-PRG-001 (verrou de session, autosave 120 s, scénario A2 de reprise du verrou), DV-09 (même serveur en V1, serveurs réservés en V2), D-11 (rôles Scrum).

## 4. Rejeu des commandes (14/12/2026, machine d'audit, lecture seule)

```
$ git remote -v                     -> (aucune sortie)                      = livrable
$ git status --short
 M docs/03-Suivi/etat-projet.md
 M docs/03-Suivi/journal-decisions.md
?? CdCF_Universal_Battlegrounds_Agents_IA.docx
?? Guide_agents_Universal_Battlegrounds_v1.1.pdf
?? docs/03-Suivi/rapports/          (contient désormais le livrable ; vide, donc invisible pour Git, lors de l'audit)
?? docs/03-Suivi/taches/
$ git branch -a                     -> * agents-ia, main                    = livrable
$ git log --oneline                 -> 75d32db, d3459a6 ; main -> d3459a6   = livrable
$ git ls-files | wc -l              -> 39                                   = livrable
$ git diff --stat main agents-ia    -> 21 files changed, 652 insertions(+)  = livrable
$ git config core.autocrlf          -> true                                 = livrable
$ rojo --version                    -> rojo: command not found              = livrable
$ rokit|aftman|foreman|selene|stylua|wally|luau|luau-lsp|lune|gh -> command not found = livrable
$ ls ~/.rokit ~/.aftman ~/.foreman  -> No such file or directory            = livrable
$ node --version / npm --version    -> v22.20.0 / 10.9.3                    = livrable
$ git --version / code --version    -> 2.53.0.windows.1 / 1.150.0           = livrable
$ python --version                  -> Python 3.13.9                        = livrable
$ code --list-extensions | grep -icE "rojo|luau|roblox|selene|stylua" -> 0  = livrable
$ ls $LOCALAPPDATA/Roblox           -> LocalStorage UniversalApp logs       = livrable
$ Test-Path Roblox\Versions, Roblox\Plugins, HKCU:\Software\Classes\roblox-studio -> False, False, False = livrable
$ Get-AppxPackage *Roblox*          -> ROBLOXCorporation.RobloxGDK 2.750.2040.0 = livrable
$ ls src default.project.json *.rbxl* rokit.toml aftman.toml selene.toml stylua.toml wally.toml -> tous absents = livrable
$ find (hors .git, node_modules) *.rbxl*, *.project.json, *.lua, *.luau -> aucun résultat = livrable
$ Win32_ComputerSystem              -> HP / HP mt46 Mobile Thin Client / 7870144512 = livrable
$ sha256sum
e1702bc2c09978ec25d066e01e78fdbf745d576f1f036b331c47743d294f3c68  CdCF_Universal_Battlegrounds_Agents_IA.docx   = livrable
7589c7928eb24bfec967f77feff8daabe9b2aa2b4f61a9bee28e4ecb1f49ce93  docs/export/UB-CdCF-v0.1.docx                 = livrable
8ebea2171801635e6b2b60059e8605c73f15a1d8dbfdea62ce57af8012a5bb03  Guide_agents_Universal_Battlegrounds_v1.1.pdf = livrable
```

Les 3 empreintes SHA-256 concordent à l'octet près. L'écart E-07 est confirmé : les deux `.docx` sont des fichiers différents.

## 5. Anomalies

| ID | Gravité | Constat | Attendu | Obtenu | Preuve | Renvoi |
|---|---|---|---|---|---|---|
| A-01 | mineur | Le livrable donne deux valeurs de RAM pour la machine d'audit. | Une valeur unique, avec son unité. | En-tête : « environ 7,3 Go » ; section 5 : « environ 8 Go ». La mesure est de 7 870 144 512 octets, soit 7,33 Gio ou 7,87 Go. | Livrable l. 18 et l. 134 ; `Win32_ComputerSystem` | AG-03 |
| A-02 | mineur | La section 3 est intitulée « Services Roblox dont dépend le CdCF ». Or Teleport et OrderedDataStore n'y sont pas nommés : ils sont déduits de DV-09, FON-PVP-010 et FON-NAV-011. Le livrable ne dit pas que ce lien est une déduction, alors qu'il le dit pour MemoryStore et Messaging. Par ailleurs, CTR-PLT-01 cite explicitement « téléportation » mais n'est pas rattaché à TeleportService. | Distinguer « cité nommément » de « déduit », et ajouter CTR-PLT-01 à la ligne TeleportService. | Rattachement implicite. Le critère 3 reste satisfait. | `grep` services sur `docs/01-CdCF` : seuls DataStore, MarketplaceService (ACT-05, l. 163) et Analytics (OBJ-03, l. 88) sont nommés ; CTR-PLT-01 (`10-…md` l. 138) | AG-03 |
| A-03 | mineur | La preuve de présence de Chrome et Edge (annexe A.4) ne donne pas les chemins (`ls chrome.exe msedge.exe`). Elle n'est donc pas reproductible telle quelle. | Chemins complets des exécutables. | « les deux présents », sans chemin. AG-09 a retrouvé les deux exécutables (voir critère 7). | Annexe A.4 l. 301 | AG-03 |
| A-04 | observation | L'instantané `git status` de l'annexe A.1 ne liste pas `docs/03-Suivi/rapports/`. | — | C'est cohérent : le dossier était vide lors de l'audit, donc invisible pour Git. Ce n'est pas un défaut. | Rejeu section 4 | — |
| A-05 | observation | Les quotas Roblox et les URL de l'annexe B n'ont pas été vérifiés par AG-09. | — | NON TESTÉ par AG-09. Le livrable les qualifie d'« informatifs » et les renvoie à AG-12 (T-004). | — | AG-12 (T-004) |

Bilan des anomalies : **0 bloquant, 0 critique, 0 majeur, 3 mineurs** (A-01 à A-03), 2 observations.

## 6. Points dépendant du propriétaire (correctement signalés, non comptés comme échecs)

- **D-08** : identification de PC-B et MOB-A, et rôle de la machine d'audit (HP mt46), qui n'est pas PC-A.
- **D-09** : existence du groupe Roblox, propriété des assets, Team Create, Analytics.
- **D-11** : qui installe et déclare les outils sur chaque PC.
- **E-03** : absence de dépôt distant. **E-07** : deux CdCF coexistent (empreintes différentes confirmées). E-04 et E-06 relèvent aussi d'AG-00 et du propriétaire.
- Les colonnes PC-A et PC-B des outils restent « non vérifié » tant que le propriétaire n'a pas fait de déclaration.

## 7. Verdict proposé à AG-00

**ACCEPTÉ (proposition)**, avec 3 réserves mineures non bloquantes (A-01, A-02, A-03). AG-00 décide si elles sont corrigées par AG-03 avant la clôture ou au fil de l'eau.

Justification : les 7 critères mesurables sont passés et étayés par des preuves rejouées. Tous les IDs cités existent dans le CdCF. Aucune affirmation « présent » n'est sans preuve. Les dépendances au propriétaire (D-08, D-09, D-11, E-03, E-07) sont signalées sans être tranchées. AG-09 ne valide pas : la décision revient à AG-00.

## 8. Recontrôle — 14/12/2026

Le coordinateur a demandé de recontrôler uniquement les réserves A-01, A-02 et A-03, après correction par AG-03 de `docs/03-Suivi/rapports/etape-0-inventaire-audit.md`. Le contrôle est fait en lecture seule ; branche `agents-ia`, tête `75d32db` inchangée.

| Réserve | Correction attendue | Résultat | Preuve | Commentaire |
|---|---|---|---|---|
| A-01 (RAM) | Une seule valeur de RAM, 7 870 144 512 octets, partout | **passé** | `grep -nE "Go\|Gio\|octets\|RAM\|7870"` sur le livrable : l. 18 et l. 134 indiquent toutes deux « ≈ 7,3 Gio de RAM, soit 7 870 144 512 octets » ; annexe A.5 l. 312 : `TotalPhysicalMemory : 7870144512`. `grep "environ [78]\|7,3 Go\|8 Go"` ne trouve plus rien. | La valeur est la même partout et concorde avec la mesure `Win32_ComputerSystem` rejouée. La conversion est juste : 7 870 144 512 / 2^30 = 7,33 Gio. Les autres « Go » restants (PC-A 32 Go, l. 18 et l. 133) sont des données CdCF et ne concernent pas la machine d'audit. |
| A-02 (services déduits) | TeleportService et OrderedDataStore signalés comme rattachés par déduction ; CTR-PLT-01 ajouté | **passé** | L. 103 (OrderedDataStore) : « Non nommé dans le CdCF ; rattaché par déduction », exigence « FON-NAV-011 (déduction) ». L. 105 (TeleportService) : « Non nommé dans le CdCF ; rattaché par déduction à partir de DV-09, FON-PVP-010 (serveurs réservés) et CTR-PLT-01 (qui cite la « téléportation »…) » ; colonne Exigences : `DV-09, CTR-PLT-01, FON-PVP-003 (V1, intra-serveur), FON-PVP-010 (V2), ENF-EVO-004, 6.1`. | Correction conforme. CTR-PLT-01 existe bien dans le CdCF (`10-enf-acceptation-contraintes-risques.md` l. 138, « stockage, achats, téléportation »). |
| A-03 (chemins Chrome / Edge) | Chemins complets en annexe A.4, et exécutables présents | **passé** | Annexe A.4 l. 301-303 : `ls "/c/Program Files/Google/Chrome/Application/chrome.exe" "/c/Program Files (x86)/Microsoft/Edge/Application/msedge.exe"` suivi des deux chemins. Rejeu AG-09 : `ls -l` renvoie `chrome.exe` (4 264 600 octets) et `msedge.exe` (5 379 952 octets), tous deux présents. | La preuve est maintenant reproductible et le rejeu concorde. La ligne du tableau en section 2 (l. 86) cite encore `ls` sans chemin, mais elle renvoie à l'annexe A.4, qui les donne : acceptable. |

Bilan du recontrôle : **3 réserves levées sur 3**. Il ne reste aucune anomalie ouverte : 0 bloquant, 0 critique, 0 majeur, 0 mineur. Les observations A-04 et A-05 sont inchangées ; A-05 (quotas Roblox) reste NON TESTÉ par AG-09 et renvoyé à AG-12 (T-004).

Régression du périmètre touché : seules les lignes corrigées ont changé dans le livrable. Les 7 critères de la section 2 restent satisfaits : la structure du rapport, les statuts des outils, des documents et du matériel, et les écarts E-01 à E-16 n'ont pas changé.

**Verdict final proposé à AG-00 : ACCEPTÉ, sans réserve.** Les points D-08, D-09, D-11, E-03 et E-07 restent à trancher par le propriétaire ; ils sont correctement signalés et ne comptent pas comme des échecs du livrable. AG-09 ne valide pas : la décision revient à AG-00.
