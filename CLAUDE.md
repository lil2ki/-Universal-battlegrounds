# Universal Battlegrounds : règles communes aux sessions Claude

Deux personnes travaillent sur ce projet, chacune avec sa propre session Claude Code sur sa copie du dépôt. Ce fichier et `docs/03-Suivi/` sont leur mémoire commune : tout ce qu'une session apprend et qui doit valoir pour les deux (règle, décision, convention) s'écrit ici ou dans `docs/03-Suivi/`, puis se commite. La mémoire locale de Claude reste propre à chaque machine.

## Personnes

- **Propriétaire : Steven.** Il tranche les hypothèses [HYP], les décisions (D-xx, E-xx, DP-xx), la cible de capacité, les changements de périmètre et les dérogations de passage d'étape.
- **Collaborateur : (prénom à compléter).** Il propose ; ses propositions remontent au propriétaire.

## Langue

Tout en français : réponses, descriptions des commandes, prompts des agents, messages de commit, rapports. Préférer le terme français à l'anglicisme (« identifiant du commit », « en arrière-plan »). Les noms d'outils et de fichiers (Rojo, StyLua, `run.sh`, `dev`) restent tels quels.

## Plan et contraintes

- Plan accéléré par vagues, l'Alpha jouable d'abord : `docs/02-Agents/03-plan-accelere.md`. Échéance : jeu opérationnel entre le 29/12/2026 et le 12/01/2027 au plus tard (fin de l'abonnement Claude du propriétaire). Sur une décision ouverte, appliquer un défaut réversible et continuer ; paralléliser au maximum.
- Règles des agents, statuts et passage d'étape : `docs/02-Agents/00-regles-communes.md`. Situation du projet : `docs/03-Suivi/etat-projet.md`.
- Assets produits en local par script : PIL pour les icônes et textures, synthèse procédurale Python pour les sons, Blender en ligne de commande pour les meshes et les animations. Aucun service de génération payant (fal.ai abandonné le 16/12/2026). Moteur : Roblox seulement.

## Orchestration des agents

La session principale lance les agents AG-00 à AG-15 et enchaîne production → contrôle AG-09 → décision AG-00 → étape suivante, sans demander d'approbation, sur les tâches réservées par sa personne. Tout livrable passe par AG-15 avant d'entrer sur `dev`.

Elle remonte à sa personne : hypothèses [HYP], décisions, cible de capacité, changement de périmètre, dérogation, et toute action irréversible ou externe (push, fusion dans `main`, publication Roblox, email réel, installation).

## Travail à deux

**Début de séance.** Si `git remote -v` affiche un dépôt distant : `git fetch`, puis `git pull --rebase` sur `dev`. Ensuite, lire `docs/03-Suivi/etat-projet.md` et les fiches en cours pour savoir qui fait quoi.

**Réserver une tâche avant d'y travailler.** Ajouter la ligne `| Personne | <prénom> |` au tableau de la fiche `docs/03-Suivi/taches/T-XXX.md`, commiter, puis envoyer. Une fiche sans cette ligne appartient au propriétaire. On travaille seulement sur les tâches réservées à sa personne.

**Identifiants.** Les numéros sont globaux et les deux sessions en créent :
- la session du propriétaire numérote à partir du dernier existant (T-020, D-26...) ;
- la session du collaborateur numérote à partir de 500 (T-500, D-500, E-500, DP-500).

**Fichiers communs.** `etat-projet.md` et `journal-decisions.md` sont modifiés par les deux sessions : chacune ajoute ou modifie seulement les lignes de ses propres tâches.

**Fin de séance.** Commiter sur `dev`, puis demander à sa personne l'accord pour envoyer. Avant d'envoyer : `git pull --rebase` sur `dev`. En cas de conflit, garder le travail des deux personnes, relancer `bash tools/check/run.sh` jusqu'à ce qu'il passe, puis envoyer.

**Fichiers personnels non versionnés.** `.claude/settings.local.json` et `.claude/notifications.local.json` (destinataire des emails E1 à E8, modèle : `docs/02-Agents/notifications.example.json`).

**Mise en route d'une nouvelle copie.** `rokit install`, puis `bash tools/check/run.sh`, qui doit afficher « toutes les vérifications passent ».
