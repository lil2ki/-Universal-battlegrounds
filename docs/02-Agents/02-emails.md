# Emails obligatoires envoyés par AG-00

Source : guide v1.1, section 6.

## Prérequis

- Connecteur email autorisé : Gmail (outils `mcp__claude_ai_Gmail__create_draft` et `mcp__claude_ai_Gmail__send_message`).
- Configuration locale, non versionnée : `.claude/notifications.local.json`
  (modèle : `docs/02-Agents/notifications.example.json`).
- Envoi de test réussi, tracé dans `docs/03-Suivi/journal-decisions.md`.

Tant que ces prérequis ne sont pas remplis, aucun email ne part : AG-00 note « Email : BLOQUÉ (connecteur non configuré) » dans la fiche.

Mode `draft` : AG-00 crée un brouillon que le propriétaire envoie lui-même. Mode `send` : AG-00 envoie directement.

## Déclencheurs

| Code | Déclencheur | Contenu spécifique |
|---|---|---|
| E1 | Début d'étape | Objectif, périmètre, agents, livrables, date cible |
| E2 | Fin de conception | Résumé, documents/fichiers produits, points à vérifier |
| E3 | Soumission pour validation | Critères, tests, preuves |
| E4 | Décision | Statut et justification |
| E5 | Blocage ou risque important | Cause, impact, action attendue |
| E6 | Changement de périmètre | Impact, décision demandée |
| E7 | Passage à l'étape suivante | Clôture et prochaine étape |
| E8 | Fin de phase / publication | État global, anomalies, risques |

## Modèle

Objet : `[UB][Étape N][E#][STATUT] <résumé court>`

```
Étape : N — <nom>
Type : E# — <déclencheur>
Statut : ACCEPTÉ | À CORRIGER | BLOQUÉ | HORS PÉRIMÈTRE | NON TESTÉ
Exigences concernées : <IDs>
Livrables : <chemins>
Critères réussis : <liste>
Critères échoués : <liste ou « aucun »>
Risques : <liste>
Prochaine action : <qui, quoi, quand>
<contenu spécifique au déclencheur>
```

AG-00 ne doit jamais annoncer une validation sans preuve.
