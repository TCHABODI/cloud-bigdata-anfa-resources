# Rendu Séance 2

**Nom et prénom :** TCHABODI Sadikou
**Identifiant GitHub :** TCHABODI

## Résumé de la séance

Cette séance a approfondi la maîtrise de Docker en abordant trois axes complémentaires : la rédaction d'un `Dockerfile` de production, l'orchestration multi-conteneurs avec Docker Compose, et l'exécution de traitements distribués dans des conteneurs. J'ai construit une image Python/Java capable d'exécuter un job PySpark en mode local, intégré cette image dans un `docker-compose.yml` aux côtés de MinIO et Jupyter, puis lancé l'ensemble de la stack pour analyser le référentiel ANFA. Cette séance illustre le passage d'un conteneur unique et éphémère (séance 1) à une architecture multi-services pilotée par un fichier déclaratif, ce qui est la norme en environnement data.

## Étapes principales

1. Analyse du `Dockerfile` fourni : image de base `python:3.11-slim-bookworm`, installation d'`openjdk-17-jre-headless` (requis par Spark), configuration de `JAVA_HOME`, installation de `pyspark==3.5.0` via `requirements.txt`, copie du code source, et définition du `CMD` de lancement.
2. Build de l'image `anfa-analyse:v1` depuis le dossier `seance-02/` :
   ```
   docker build -t anfa-analyse:v1 .
   ```
   Le build télécharge les couches Python, installe le JRE (53 Mo d'archives), puis la wheel PySpark (317 Mo) — durée totale ~4 minutes. L'image finale pèse 1,17 Go.
3. Test du conteneur `anfa-app` en isolation (sans Compose) pour valider l'analyse :
   ```
   docker run --rm \
     -v /chemin/vers/data/referentiel:/data/referentiel:ro \
     --name anfa-app anfa-analyse:v1
   ```
4. Lecture et analyse du `docker-compose.yml` : trois services (`minio`, `jupyter`, `anfa-app`), un volume nommé (`minio-data`), health check sur MinIO, et dépendance `depends_on` + `condition: service_healthy` pour que Jupyter n'attende que MinIO soit prêt.
5. Démarrage de la stack persistante :
   ```
   docker compose up -d
   ```
   MinIO et Jupyter sont lancés en mode `restart: unless-stopped` ; `anfa-app` a `restart: "no"` car c'est un job à usage unique (batch).
6. Exécution de l'analyse PySpark via le conteneur `anfa-app` et vérification des résultats.
7. Exploration de l'interface Jupyter à `http://localhost:8888` (token : `anfa-token`) et de la console MinIO à `http://localhost:9001`.

## Résultats de l'analyse PySpark

```
============================================================
  ANALYSE DU RÉFÉRENTIEL ANFA
============================================================

  Nombre de lignes de bus       : 12
  Nombre d'arrêts uniques        : 60
  Nombre total de bus            : 100
  Dont actifs                    : 93
  Capacité totale de la flotte   : 4538 places

  Top 3 des lignes les plus longues :
    1. Agoè Assiyéyé - Grand Marché              16.28 km
    2. Baguida - Adawlato                        13.13 km
    3. Avédji - Adawlato                         11.67 km

  Tarif moyen par type :
+----------+------------------+
|type      |prix_moyen        |
+----------+------------------+
|abonnement|14785.71 FCFA     |
|unitaire  |170.00 FCFA       |
+----------+------------------+

============================================================
  Analyse terminée.
```

## Captures d'écran

![docker-build.png](captures/docker-build.png)

La capture montre le terminal après `docker build`, avec la confirmation `Successfully built anfa-analyse:v1` et la taille de l'image.

![docker-compose-up.png](captures/docker-compose-up.png)

La capture montre `docker compose up -d` avec les trois services créés et `anfa-minio` et `anfa-jupyter` à l'état `Started`.

![anfa-app-output.png](captures/anfa-app-output.png)

La capture montre la sortie console de `docker run anfa-analyse:v1`, avec les résultats de l'analyse PySpark sur le référentiel ANFA.

## Difficultés rencontrées

La principale difficulté a été la durée du build : PySpark 3.5.0 est une archive de 317 Mo, ce qui rallonge significativement la phase `pip install`. Il n'y avait pas d'erreur bloquante, mais l'attente est trompeuse (aucun log pendant la construction de la wheel, qui prend ~20 secondes supplémentaires après le téléchargement).

Un second point d'attention est l'avertissement `ps: command not found` au démarrage de Spark : il est bénin (PySpark cherche `ps` pour afficher des informations de processus, absent dans l'image slim) et n'affecte pas l'exécution.

Enfin, le conteneur `anfa-app` portait déjà un nom enregistré par une exécution précédente (`docker compose up`) ; il a fallu le supprimer avec `docker rm anfa-app` avant de pouvoir relancer `docker run --name anfa-app`.

## Exercices d'application

### Exercice 1 : Lecture et analyse d'un Dockerfile

**1.1 — Rôle de chaque directive**

```dockerfile
FROM python:3.11-slim-bookworm
```
Définit l'image de base : Python 3.11 dans sa variante `slim` (Debian 12 Bookworm allégée, sans compilateurs ni bibliothèques de développement superflus). Ce choix réduit la surface d'attaque et la taille de l'image finale par rapport à l'image complète `python:3.11`.

```dockerfile
ENV PYTHONDONTWRITEBYTECODE=1 \
    PYTHONUNBUFFERED=1
```
Deux variables d'environnement de confort : `PYTHONDONTWRITEBYTECODE=1` empêche Python de créer les fichiers `.pyc` (inutiles dans un conteneur immuable), et `PYTHONUNBUFFERED=1` force Python à vider immédiatement ses tampons de sortie standard/erreur, ce qui assure que les logs apparaissent en temps réel dans `docker logs` sans être bloqués en mémoire.

```dockerfile
RUN apt-get update && \
    apt-get install -y --no-install-recommends openjdk-17-jre-headless && \
    rm -rf /var/lib/apt/lists/*
```
Installe la JRE Java 17 (indispensable à Spark, qui tourne sur la JVM) en suivant la bonne pratique Docker : les trois commandes sont enchaînées dans un seul `RUN` pour former une seule couche, et la suppression de `/var/lib/apt/lists/*` en fin de couche évite de conserver les index APT dans l'image finale, réduisant sa taille.

```dockerfile
ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64
```
Informe PySpark de l'emplacement de la JRE installée. Sans cette variable, Spark ne saurait pas où trouver le binaire `java` et échouerait au démarrage.

```dockerfile
WORKDIR /app
```
Définit le répertoire de travail dans le conteneur. Toutes les commandes suivantes (`COPY`, `CMD`) s'y réfèrent. Crée le dossier s'il n'existe pas.

```dockerfile
COPY requirements.txt .
RUN pip install --no-cache-dir -r requirements.txt
```
Copie d'abord le fichier de dépendances seul (avant le code source). C'est une optimisation de cache Docker : si seul le code change mais pas les dépendances, Docker réutilise la couche `pip install` mise en cache et ne la réexécute pas. L'option `--no-cache-dir` évite de stocker le cache pip dans l'image.

```dockerfile
COPY . .
```
Copie le reste des fichiers source (ici `analyse_referentiel.py`) dans `/app`. Placé après l'installation des dépendances pour bénéficier du cache de couches.

```dockerfile
CMD ["python", "analyse_referentiel.py"]
```
Définit la commande exécutée par défaut au démarrage du conteneur. La forme JSON (`["python", "analyse_referentiel.py"]`) est préférée à la forme shell car elle évite l'interposition d'un shell et permet aux signaux Unix (SIGTERM) d'atteindre directement le processus Python, permettant un arrêt propre.

**1.2 — Optimisations de cache**

Le Dockerfile respecte la règle fondamentale du cache Docker : **copier les fichiers qui changent peu en premier, ceux qui changent souvent en dernier**. Les dépendances (`requirements.txt` + `pip install`) changent rarement ; le code source (`COPY . .`) change à chaque développement. En les séparant dans deux `COPY` distincts, on s'assure que la couche coûteuse `pip install` (plusieurs minutes) n'est invalidée que lorsque `requirements.txt` change réellement — pas à chaque modification du code.

**1.3 — Pourquoi `slim` et pas l'image complète `python:3.11` ?**

L'image `python:3.11` inclut des compilateurs (`gcc`, `g++`), des en-têtes de développement et de nombreux outils qui ne sont utiles que pour *construire* des paquets. En production, une fois les dépendances installées, ces outils ne servent plus à rien et augmentent inutilement la taille de l'image (et la surface d'attaque). L'image `slim` ne contient que le strict nécessaire pour *exécuter* Python, ce qui résulte en une image finale plus petite et plus sécurisée.

### Exercice 2 : Analyse du docker-compose.yml

**2.1 — Les trois services**

| Service | Rôle |
|---|---|
| `minio` | Stockage objet compatible S3 (API sur :9000, console web sur :9001). Utilise un volume nommé `minio-data` pour la persistance. |
| `jupyter` | Notebook Jupyter exposé sur :8888, avec le dossier `./notebooks` monté en bind mount. Dépend de `minio` (condition `service_healthy`). |
| `anfa-app` | Job de traitement PySpark, construit depuis le `Dockerfile` local. Lit les CSV en lecture seule depuis `../data/referentiel`. `restart: "no"` car c'est un batch. |

**2.2 — Différence entre volume nommé et bind mount**

- **Volume nommé** (`minio-data:/data`) : géré entièrement par Docker, stocké dans le daemon Docker (`/var/lib/docker/volumes/` sur Linux). Portable, opaque pour l'hôte, idéal pour les données persistantes qu'on ne veut pas éditer manuellement (base de données, objets MinIO).
- **Bind mount** (`./notebooks:/home/jovyan/work`) : monte un dossier de l'hôte directement dans le conteneur. Le fichier est visible et modifiable depuis le système hôte en temps réel, idéal pour du code ou des notebooks en cours de développement.

**2.3 — Rôle du healthcheck et de `depends_on`**

Le healthcheck de `minio` envoie une requête `curl` à `http://localhost:9000/minio/health/live` toutes les 10 secondes. Si le serveur répond, le service est considéré `healthy`. La directive `depends_on: minio: condition: service_healthy` dans le service `jupyter` garantit que Jupyter ne démarre qu'une fois MinIO effectivement prêt à répondre — pas seulement lancé. Sans ce mécanisme, Jupyter pourrait démarrer et tenter de se connecter à MinIO avant que celui-ci n'accepte des connexions.

**2.4 — Pourquoi `restart: "no"` pour `anfa-app` ?**

`anfa-app` est un job batch : il démarre, exécute l'analyse et se termine. Si Docker le redémarrait automatiquement (comportement par défaut de `restart: unless-stopped`), il tournerait en boucle infinie, relançant l'analyse indéfiniment. `restart: "no"` est donc le comportement correct pour un service one-shot.

### Exercice 3 : Couches Docker et optimisation

**3.1 — Nombre de couches créées**

Le Dockerfile crée 6 couches (une par instruction `FROM`, `RUN`, `WORKDIR`, `RUN`, `COPY`, `COPY`) — les deux `ENV` et le `CMD` ne créent pas de nouvelles couches de système de fichiers mais ajoutent des métadonnées à la couche précédente.

**3.2 — Couche la plus volumineuse**

La couche `RUN pip install --no-cache-dir -r requirements.txt` est de loin la plus volumineuse (~450 Mo), car elle installe PySpark 3.5.0 (archive de 317 Mo décompressée en ~450 Mo) et py4j. La couche `apt-get install openjdk-17-jre-headless` (~200 Mo) est la seconde.

**3.3 — Amélioration possible : .dockerignore**

Sans fichier `.dockerignore`, la commande `COPY . .` copie tous les fichiers du contexte de build dans l'image, y compris des fichiers inutiles (`.git/`, `captures/`, `__pycache__/`, etc.) qui gonflent l'image et invalident le cache inutilement. Un `.dockerignore` adapté :
```
__pycache__/
*.pyc
captures/
.git/
.env
```

### Exercice 4 : Diagnostic et débogage

**4.1 — Interpréter `docker ps -a`**

La commande `docker ps -a` liste tous les conteneurs, y compris ceux à l'état `Exited`. Un conteneur `anfa-app` avec le statut `Exited (0)` il y a quelques minutes indique que le job PySpark s'est terminé normalement (code de retour 0). Un statut `Exited (1)` signalerait une erreur Python ou Spark.

**4.2 — Consulter les logs**

```bash
docker logs anfa-app
```
Pour un conteneur déjà arrêté, `docker logs` reste disponible tant que le conteneur n'est pas supprimé (`docker rm`). C'est la première commande à exécuter en cas d'anomalie.

**4.3 — Erreur type : `JAVA_HOME not set`**

Si `JAVA_HOME` n'était pas défini dans le Dockerfile, Spark lèverait l'erreur :
```
Exception in thread "main" java.lang.Error: JAVA_HOME is not set
```
La correction est d'ajouter `ENV JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64` dans le Dockerfile, après l'installation du JRE.

### Exercice 5 : Architecture et bonnes pratiques

**5.1 — Principe "un processus par conteneur"**

Faire tourner MinIO, Jupyter et le job PySpark dans le même conteneur violerait ce principe fondamental de Docker. Les avantages de les séparer : isolation des pannes (si MinIO crashe, Jupyter continue), scalabilité indépendante, logs et cycles de vie séparés, et possibilité de mettre à jour chaque service sans reconstruire l'ensemble.

**5.2 — Gestion des secrets**

Le `docker-compose.yml` expose les credentials MinIO en clair (`MINIO_ROOT_PASSWORD: anfa-password-2026`). En production, il faudrait :
1. Utiliser un fichier `.env` (non versionné dans Git) et le référencer avec `${MINIO_ROOT_PASSWORD}`.
2. Utiliser Docker Secrets (avec Docker Swarm) ou un gestionnaire de secrets dédié (Vault, AWS Secrets Manager).
3. Ajouter `.env` au `.gitignore` pour éviter tout commit accidentel.

**5.3 — Image de base pour la production**

Pour un environnement de production, on préférerait envisager une image encore plus légère (`python:3.11-alpine` — attention aux incompatibilités de musl libc avec certains paquets natifs) ou une image distroless (Google) qui ne contient que le runtime Python sans shell ni utilitaires, réduisant davantage la surface d'attaque.