# UNIVERSAL BATTLEGROUNDS
## Cahier des Charges Fonctionnel (CdCF)

> *One map. Multiple universes. Unlimited battles.*

| | |
|---|---|
| **Projet** | Universal Battlegrounds |
| **Plateforme** | Roblox (Roblox Studio, Luau) |
| **Document** | Cahier des Charges Fonctionnel |
| **Référence** | UB-CDCF |
| **Version** | 0.2 (20/12/2026) — voir l'historique des versions |
| **Date** | 11/12/2026 |
| **Équipe** | Lil2ki, Léo |
| **Rédaction** | Claude (IA), à partir de la vision et des réponses de Léo |
| **Statut** | **À valider** par Lil2ki et Léo |
| **Documents liés** | UB-CDCT (Cahier des Charges Technique), UB-AGILE (Plan de projet Agile), UB-REQ (Registre des exigences) |

---

## Historique des versions

| Version | Date | Auteur | Modifications | Statut |
|---|---|---|---|---|
| 0.1 | 11/12/2026 | Claude (IA) pour Léo | Création initiale à partir du master prompt et des décisions validées le 11/12/2026 | Brouillon ; validé en l'état par le propriétaire le 15/12/2026 (E-06) |
| 0.2 | 20/12/2026 | AG-00 (IA), sur décision du propriétaire du 20/12/2026 | 3 modifications (journal des décisions du 20/12/2026) : (1) FON-CHR-002, ultime « Poing Colosse » : activation de 0,6 s à 0,7 s (HYP-T006-03, marge pour CA-ULT-001-3) ; (2) 10.0.3, état « Attaque — récupération » : le dash, les capacités et l'ultime n'annulent que la récupération d'un M1 (HYP-T006-04) ; (3) RG-CHR-03 : changement de combattant seulement si le combattant est libre de toute action (C-4, garde-fou I-6 de T-010). Les exports DOCX et PDF ne sont pas régénérés. | Validé (décisions du propriétaire) |

## Validation

| Rôle | Nom | Date | Décision |
|---|---|---|---|
| Co-développeur / Product Owner (hypothèse) | Lil2ki | — | En attente |
| Co-développeur / intégrateur Studio | Léo | — | En attente |

> **Règle de lecture.** Ce document distingue strictement :
> - **Décision validée** : confirmée par l'équipe le 11/12/2026 (listée en 3.4).
> - **Hypothèse** : proposée par la rédaction, marquée `[HYP]`, à confirmer (récapitulées dans l'annexe A « Décisions à confirmer »).
> - **Valeur initiale** : chiffre d'équilibrage (dégâts, cooldowns, distances) marqué `[EQ]`, destiné à être ajusté en playtest ; il est stocké en configuration, jamais en dur dans le code.

---

## Sommaire

1. Page de garde
2. Historique des versions
3. Présentation du projet
4. Contexte et problématique
5. Objectifs
6. Périmètre
7. Hors périmètre
8. Acteurs
9. Besoins fonctionnels (catalogue des exigences)
10. Description détaillée des fonctionnalités
11. Cas d'utilisation
12. User Stories
13. Règles métier transverses
14. Priorisation MoSCoW
15. Parcours utilisateurs
16. Maquettes fonctionnelles à prévoir
17. Exigences non fonctionnelles
18. Critères d'acceptation (recette)
19. Contraintes
20. Risques
21. Roadmap
22. Glossaire
- Annexe A — Décisions à confirmer
