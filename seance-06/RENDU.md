# Rendu : Séance 6

**Nom et prénom :** TCHABODI Sadikou
**Identifiant GitHub :** TCHABODI
**Date de soumission :** 03/07/2026

## Résumé de la séance

Airflow déployé via Docker Compose aux côtés de MinIO et Spark. Un premier DAG
simple (`hello_anfa`) a servi à comprendre la mécanique, puis un DAG métier
(`anfa_pipeline_quotidien`) orchestre le pipeline de la séance 5 :
génération → analyse Spark → vérification → notification. Les retries et la
propagation d'échec ont été observés via un bug volontaire.

## Étapes principales

1. Déploiement de la stack (Airflow + PostgreSQL + MinIO + Spark) via Docker Compose.
2. Premier DAG `hello_anfa` à 2 tâches : initiation à la mécanique Airflow.
3. DAG métier `anfa_pipeline_quotidien` à 4 tâches : génération → Spark → vérification → notification.
4. Démonstration des retries et de la gestion d'erreur via un bug volontaire.

## Captures d'écran

### UI Airflow après connexion (vue d'accueil)
![Airflow Home](captures/airflow-home.png)

### DAG hello_anfa exécuté en succès
![Hello Anfa](captures/hello-anfa-graph.png)

### DAG anfa_pipeline_quotidien complet en succès
![Pipeline Anfa](captures/pipeline-anfa-graph.png)

### Logs de la tâche `verifier_resultats`
![Logs verifier](captures/logs-verifier-resultats.png)

### Démonstration du retry : tâche en échec et propagation
![Retry et échec](captures/retry-failed.png)

### Récupération après correction du bug
![Récupération](captures/recovery.png)

## Réflexion personnelle

Airflow apporte une observabilité et un contrôle que le cron ne peut pas offrir :
chaque tâche est tracée, les échecs sont visibles dans l'UI, et les retries
sont configurables sans modifier le système. La dépendance entre tâches est
explicite (DAG), ce qui rend le pipeline facile à comprendre et à déboguer.
Sur un vrai projet, Airflow s'impose dès que le pipeline dépasse deux étapes,
implique des sources de données externes, ou nécessite une reprise sur erreur
sans intervention manuelle.

## Difficultés rencontrées

L'image `postgres:18-alpine` provoquait un crash au démarrage (incompatibilité
du répertoire de données avec le volume existant) ; remplacée par `postgres:16-alpine`.
La soumission Spark depuis Airflow a nécessité de monter le socket Docker et
d'utiliser le SDK Python pour exécuter `spark-submit` dans le conteneur Spark
Master, évitant d'installer Java dans l'image Airflow.
