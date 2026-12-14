# Étapes de réalisation et validation

Source : guide v1.1, section 4. Le premier agent cité est le responsable de l'étape ; AG-00 valide toutes les étapes.

| Étape | Nom | Agents | Tâches | Critères de passage |
|---|---|---|---|---|
| 0 | Cadrage et audit | AG-00, AG-01, AG-03, AG-12 | Auditer projet, fichiers, dépendances, risques, objectifs de fréquentation. Définir les hypothèses de capacité. | Inventaire livré ; périmètre V1/V2/V3 clair ; risques identifiés ; cible de capacité exprimée sur toute l'expérience, pas par instance. |
| 1 | Analyse fonctionnelle | AG-01, AG-02, AG-00 | Découper les fonctions en exigences numérotées, priorisées, testables. | Chaque exigence a ID, priorité, responsable, dépendances, critère d'acceptation. |
| 2 | Conception UX/UI | AG-08, AG-02, AG-01 | Écrans, parcours, menus, HUD, états d'interface. | Tous les parcours représentés ; navigation cohérente ; états chargement/vide/erreur prévus ; maquettes approuvées. |
| 3 | Architecture Roblox et capacité | AG-03, AG-04, AG-10, AG-12 | Modules, flux, client/serveur, files d'attente, répartition entre instances, services inter-serveurs, persistance. | Architecture documentée ; limites d'une instance prises en compte ; stratégie multi-serveurs ; quotas des services vérifiés ; pas de point central unique non maîtrisé. |
| 4 | Prototype jouable | AG-03, AG-04, AG-02, AG-09 | Démo minimale : hub, déplacement, interaction, boucle de jeu élémentaire. | Prototype exécutable ; scénario reproductible ; pas d'erreur bloquante ; code versionné ; test basique réussi. |
| 5 | Fondations et hub | AG-04, AG-08, AG-06, AG-07, AG-09 | Hub, points d'apparition, navigation, interfaces de base. | Le joueur rejoint le hub, se déplace, ouvre les menus prévus et poursuit le parcours ; tests documentés. |
| 6 | Combat de base | AG-02, AG-04, AG-05, AG-06, AG-07, AG-09, AG-10 | Attaques, combos, défense, états, hitboxes, dégâts, dash. | Scénarios de combat réussis ; dégâts et états cohérents ; contrôles serveur vérifiés ; animations, VFX et sons déclenchés correctement. |
| 7 | Personnages et capacités | AG-02, AG-04, AG-05, AG-06, AG-07, AG-09 | Personnages V1 et leurs capacités. | Chaque personnage V1 jouable ; capacités conformes à leur fiche ; pas de régression sur le combat commun. |
| 8 | Modes PVP et matchmaking | AG-02, AG-03, AG-04, AG-08, AG-09, AG-10, AG-12 | Modes PVP, files, transitions, répartition entre serveurs/instances. | Entrée/sortie des files fonctionnelle ; parties lancées et terminées ; abandon/erreur gérés ; comportement multi-serveurs testé. |
| 9 | MVP, cosmétiques et emotes | AG-02, AG-04, AG-05, AG-06, AG-07, AG-08, AG-09 | Système MVP, cosmétiques, emotes. | Règle MVP testée ; éléments équipables et visibles ; aucun cosmétique ne donne d'avantage non prévu. |
| 10 | Progression, boutique et sauvegarde | AG-01, AG-03, AG-04, AG-08, AG-09, AG-10, AG-11 | Progression, inventaire, boutique, persistance. | Données récupérées après reconnexion ; erreurs gérées ; attributions contrôlées côté serveur ; tests de reconnexion réussis. |
| 11 | Tests fonctionnels et de régression | AG-09, AG-04, AG-00 | Tester chaque exigence, les parcours complets et les corrections. | Rapport lié aux IDs d'exigence ; aucun bug bloquant/critique ouvert ; retests passés ; preuves archivées. |
| 12 | Tests de charge et capacité | AG-12, AG-10, AG-03, AG-04, AG-09 | Plan de charge progressif et autorisé ; mesures files, services partagés, données, réseau, CPU, mémoire ; pics simulés en environnement de test. | Rapport (joueurs simulés, durée, conditions, latence, erreurs, CPU/mémoire, limites) ; goulots identifiés ; objectifs atteints ou plan de remédiation approuvé ; aucun test massif non autorisé sur serveurs publics. |
| 13 | Optimisation et validation finale | AG-10, AG-12, AG-09, AG-04, AG-00 | Corriger les goulots ; répéter tests fonctionnels, sécurité, charge. | Pas de bug bloquant/critique ; seuils de performance atteints ; régressions testées ; rapport final accepté. |
| 14 | Préparation et publication | AG-11, AG-00, AG-03, AG-04, AG-09, AG-12 | Version, notes, paramètres de publication, suivi en production, plan de retour arrière. | Version identifiée ; checklist complète ; documentation alignée ; suivi post-publication prévu ; approbation finale AG-00. |

## Correspondance avec la roadmap du CdCF (section 21)

| Étapes du guide | Sprints CdCF |
|---|---|
| 0–3 | S1 Préproduction (validation CdCF/CdCT, outillage) |
| 4–5 | S1–S3 Prototype R6 et Fondations |
| 6 | S4–S6 Combat |
| 7 | S7–S9 Combattants 1–2, puis S14–S15 Combattant 3 |
| 8 | S10–S12 PVP |
| 9 | S10–S12 (cérémonie MVP), S16–S17 Personnalisation |
| 10 | S2–S3 (sauvegarde), S18 Progression et boutique |
| 11–13 | S13 Alpha, S19 Optimisation et sécurité |
| 14 | S13 Alpha publique, S20 V1 |
