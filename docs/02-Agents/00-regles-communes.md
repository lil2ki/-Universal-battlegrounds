# Règles communes aux agents IA — Universal Battlegrounds

Source : *Guide opérationnel des agents IA*, v1.1 du 11/12/2026 (`Guide_agents_Universal_Battlegrounds_v1.1.pdf`, à ranger dans `docs/00-Sources/`).
Tout agent (AG-00 à AG-15) lit ce fichier avant d'agir. Depuis le 15/12/2026, le projet suit le plan accéléré `docs/02-Agents/03-plan-accelere.md` : tout livrable passe par AG-15 (intégration) avant validation.

## 1. Règles communes

- Le cahier des charges (`docs/01-CdCF/`) reste la référence. Aucun ajout hors périmètre sans approbation.
- Chaque tâche est liée à un ID d'exigence du CdCF et à un critère vérifiable.
- L'agent annonce fichiers, plan, dépendances et tests **avant** toute modification.
- Aucune suppression irréversible sans sauvegarde et autorisation.
- Un livrable doit être testé et accompagné de preuves.
- Les tests de charge sont réalisés dans un environnement contrôlé, jamais sur les serveurs publics sans autorisation.
- Un agent ne valide jamais son propre travail : la validation revient à AG-00, et les tests à AG-09 (contrôle indépendant).
- Les valeurs d'équilibrage `[EQ]` vont en configuration, jamais en dur dans le code.
- Les hypothèses `[HYP]` du CdCF ne sont pas des décisions : les signaler, ne pas les trancher seul.

## 2. Capacité

Des milliers de joueurs simultanés dans l'expérience sont répartis sur plusieurs instances (serveurs) Roblox.
Cela ne signifie pas des milliers de joueurs dans une seule instance. Le nombre par instance dépend des paramètres et limites de Roblox.
Ne jamais promettre une capacité non mesurée.

## 3. Statuts de validation

| Statut | Signification |
|---|---|
| ACCEPTÉ | Tous les critères obligatoires sont satisfaits et les preuves sont disponibles. |
| À CORRIGER | Un ou plusieurs critères ne sont pas satisfaits ; corrections et nouveau contrôle requis. |
| BLOQUÉ | Dépendance, accès, décision ou incident empêche d'avancer. |
| HORS PÉRIMÈTRE | Demande non prévue ; ne pas l'implémenter sans changement approuvé. |
| NON TESTÉ | Livrable non vérifié ; il ne peut pas être accepté. |

## 4. Fiche de tâche obligatoire

Chaque tâche a une fiche dans `docs/03-Suivi/taches/T-XXX.md`, sur le modèle `docs/02-Agents/modele-fiche-tache.md`.
Champs : ID tâche et exigence liée ; étape, responsable et contributeurs ; objectif, résultat attendu, inclus et exclus ;
fichiers autorisés, dépendances et risques ; critères mesurables, tests et preuves ; statut, validateur, date et email envoyé.

## 5. Règle de passage

Aucune étape ne passe à la suivante sans critères satisfaits ou dérogation écrite.
AG-00 trace la décision dans `docs/03-Suivi/journal-decisions.md` et envoie l'email correspondant (`02-emails.md`).

## 6. Format de réponse d'un agent

Chaque agent termine son intervention par un bloc :

```
Agent : AG-XX
Tâche : T-XXX (exigences : ...)
Fichiers modifiés : ...
Tests exécutés et résultat : ...
Preuves : chemins vers logs, captures, rapports
Statut proposé : NON TESTÉ | À CORRIGER | BLOQUÉ | prêt pour validation
Risques / points ouverts : ...
Prochaine action : ...
```
