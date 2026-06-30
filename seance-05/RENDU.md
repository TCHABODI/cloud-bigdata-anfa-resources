# Rendu Seance 5

**Nom et prenom :** TCHABODI Sadikou
**Identifiant GitHub :** sadsad2326
**Date de soumission :** 30/06/2026

## Resume de la seance

Cluster Spark standalone deploye via Docker Compose avec 1 master et 2 workers. Deux jobs PySpark distribues executes : analyse du referentiel Anfa (statistiques de base) et calcul des heures de pointe sur 79 368 trajets simules. Les donnees sont lues depuis MinIO via le connecteur S3A et les resultats sont ecrits en Parquet partitionne dans le bucket anfa-processed. Comparaison subjective entre mode local et mode cluster effectuee.

## Etapes principales

1. Deploiement du cluster Spark standalone (1 master + 2 workers) via Docker Compose.
2. Preparation de MinIO : creation des buckets anfa-raw et anfa-processed, cle applicative.
3. Upload du referentiel CSV dans MinIO via upload_referentiel.py.
4. Premier job distribue (analyse_referentiel_cluster.py) : statistiques sur 12 lignes, 60 arrets, 100 bus.
5. Generation de 79 368 trajets simules sur 30 jours avec distribution realiste des heures de pointe.
6. Job heures_de_pointe.py : agregation par ligne et heure, ecriture en Parquet partitionne par ligne_id.

## Captures d'ecran

### Dashboard Spark Master avec 2 workers
![Spark Master Dashboard](captures/spark-master-dashboard.png)

### Application Spark executee avec succes
![Application terminee](captures/spark-app-completed.png)

### Top 10 des heures les plus chargees
![Top 10 heures de pointe](captures/top10-heures-pointe.png)

### Bucket anfa-processed avec heures_de_pointe partitionne
![MinIO heures_de_pointe](captures/minio-heures-pointe.png)

## Reflexion : local vs cluster

Sur 79 368 trajets, la difference de performance entre mode local et mode cluster est faible. Le mode cluster introduit un overhead de communication entre le driver et les executors (serialisation, transfert reseau) qui peut depasser le gain du parallelisme sur de petits volumes.

Mode local (local[*]) : plus rapide sur de petits jeux de donnees, pas de coordination reseau, toute la RAM disponible pour un seul process.

Mode cluster : avantageux a partir de volumes importants (plusieurs dizaines de millions de lignes) ou quand les donnees depassent la RAM d'une seule machine. Dans ce cas, la distribution sur plusieurs workers devient indispensable.

Pour Anfa : le mode cluster serait justifie lors du traitement des logs GPS en temps reel ou de l'historique complet sur plusieurs annees. Pour l'analyse du referentiel statique, le mode local suffit largement.

## Bonus Spark sur Kubernetes

Realise : non.

## Reponses aux exercices d'application

A completer d'apres les enonces fournis avec l'assignment.

## Difficultes rencontrees

Aucune difficulte majeure. La configuration HOME=/tmp et spark.jars.ivy=/tmp/.ivy2 etait necessaire car l'image apache/spark tourne sous un utilisateur sans repertoire home. Le premier lancement de spark-submit a pris environ 2 minutes pour telecharger les packages Maven hadoop-aws et aws-java-sdk-bundle.
