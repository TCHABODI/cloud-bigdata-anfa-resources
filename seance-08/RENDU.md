# Rendu — Séance 8

**Nom et prénom :** TCHABODI Sadikou
**Identifiant GitHub :** TCHABODI
**Date de soumission :** 07/07/2026

## Résumé de la séance

La logique métier du pipeline Anfa a été extraite dans `anfa_logic.py`, séparée
du DAG Airflow, et couverte par 5 tests unitaires pytest. Un workflow GitHub Actions
enchaîne lint (flake8), tests, puis déploiement simulé via `needs:`. Un bug
volontaire (division par 1000 au lieu de 1024) a bloqué le déploiement ; sa
correction a restauré le pipeline en vert.

## Étapes principales

1. Séparation de la logique métier (`anfa_logic.py`) du DAG Airflow.
2. Écriture de 5 tests unitaires avec pytest.
3. Écriture du workflow GitHub Actions (lint + tests + déploiement simulé).
4. Démonstration : un bug volontaire bloque le déploiement ; correction et succès.

## Captures d'écran

### Workflow réussi (2 jobs)
![CI succès](captures/ci-succes.png)

### Job en échec, déploiement non exécuté
![CI échec](captures/ci-echec.png)

## Réflexion personnelle

Ce pipeline aurait empêché l'incident de Mawuli : tout code poussé passe d'abord
par le lint et les tests unitaires avant d'atteindre la production. Sans CI,
un bug de calcul ou une régression syntaxique peut être déployé directement.
Le mot-clé `needs:` est la clé : il crée une dépendance explicite entre les jobs,
ce qui signifie que le déploiement ne démarre jamais si les tests échouent —
le cluster Airflow ne reçoit jamais un DAG cassé.

## Difficultés rencontrées

Aucune. Les fichiers de logique, tests et workflow étaient déjà fournis ;
la séance a consisté à observer le pipeline CI/CD en action et à en comprendre
le mécanisme de blocage via `needs:`.