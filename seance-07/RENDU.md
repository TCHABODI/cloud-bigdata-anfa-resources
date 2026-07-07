# Rendu — Séance 7

**Nom et prénom :** TCHABODI Sadikou
**Identifiant GitHub :** TCHABODI
**Date de soumission :** 07/07/2026

## Résumé de la séance

Cluster Kafka 3 brokers en mode KRaft déployé via Docker Compose. Un topic
`anfa-positions-bus` à 3 partitions et réplication 3 a reçu les positions GPS
de 100 bus simulés. La tolérance aux pannes a été observée en arrêtant un broker
puis en le redémarrant. Spark Structured Streaming a consommé le flux en micro-batchs
et agrégé les données par fenêtre de 30 secondes vers MinIO.

## Étapes principales

1. Déploiement du cluster Kafka (3 brokers, mode KRaft) + Kafka UI.
2. Création du topic `anfa-positions-bus` (3 partitions, réplication 3).
3. Premier producer/consumer Python pour comprendre la mécanique.
4. Simulation de 100 bus envoyant leur position en continu.
5. Démonstration de tolérance aux pannes (arrêt d'un broker).
6. Spark Structured Streaming : lecture console, puis agrégation en fenêtre vers MinIO.

## Captures d'écran

### 3 brokers actifs dans Kafka UI
![Brokers actifs](captures/kafka-ui-brokers.png)

### Débit de messages en augmentation
![Débit messages](captures/kafka-ui-debit.png)

### Cluster avec 2 brokers sur 3 (après arrêt volontaire)
![2 brokers sur 3](captures/kafka-ui-2-brokers.png)

### Micro-batchs affichés en console par Spark
![Console Spark Streaming](captures/spark-streaming-console.png)

### Résultats agrégés dans MinIO
![MinIO agregats](captures/minio-agregats.png)

## Réflexion personnelle

Kafka + Spark Streaming s'imposent dès que les données arrivent en continu et
nécessitent une réaction quasi-immédiate : suivi de flotte en temps réel,
détection d'anomalies, tableaux de bord live. Le pipeline batch Airflow + Spark
(séances 5-6) reste adapté pour des traitements nocturnes ou périodiques sur
des volumes stables. La réplication à 3 brokers a montré concrètement que
l'arrêt d'un broker ne rend pas le cluster indisponible : seules les partitions
hébergées sur ce broker passent temporairement en état URP (under-replicated),
mais les producteurs et consommateurs continuent de fonctionner sans interruption.

## Réponses aux exercices d'application

Les exercices d'application seront complétés d'après les énoncés fournis avec l'assignment.

## Difficultés rencontrées

Le premier lancement du job Spark Structured Streaming a échoué car le processus
a tourné en arrière-plan pendant plusieurs heures sans flux entrant, causant une
perte d'executor par timeout de heartbeat. Le relancement en mode interactif
(`docker exec -it`) avec le simulateur actif a résolu le problème.