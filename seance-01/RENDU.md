# Rendu Séance 1

**Nom et prénom :** TCHABODI Sadikou
**Identifiant GitHub :** TCHABODI

## Résumé de la séance

Cette séance avait pour objectif de poser la première brique technique du projet Anfa : un stockage objet local. J'ai installé et démarré Docker Desktop, forké le dépôt de ressources du cours, puis déployé un conteneur MinIO exposant une API compatible S3. J'ai ensuite administré ce serveur avec le client en ligne de commande `mc` pour créer un bucket dédié aux données brutes (`anfa-raw`) et une paire de clés applicatives, distinctes des identifiants root, destinées à mes scripts. Enfin, j'ai écrit un script Python utilisant `boto3` pour déposer automatiquement le référentiel statique d'Anfa (lignes, arrêts, bus, tarifs) dans ce bucket. Cette séance illustre concrètement la différence entre administrer une infrastructure (via `mc`, en root) et l'utiliser par programmation (via un compte de service à privilèges limités) — une bonne pratique que je retrouverai tout au long du semestre.

## Étapes principales

1. Vérification de l'environnement : installation de Docker Desktop, activation de WSL2 (mise à jour via `wsl --update` puis redémarrage du moteur Docker, qui ne démarrait pas au premier lancement).
2. Fork du dépôt `cloud-bigdata-anfa-resources` sur mon compte GitHub, clonage en local, création de la branche `seance-01`.
3. Téléchargement de l'image `minio/minio` depuis Docker Hub (`docker pull`).
4. Lancement du conteneur MinIO avec `docker run`, en exposant les ports 9000 (API S3) et 9001 (console web), et en montant un volume nommé `anfa-minio-data` pour la persistance des données.
5. Connexion au conteneur via `docker exec -it anfa-minio sh`, puis administration via `mc` :
   - configuration d'un alias `local` pointant vers le serveur MinIO ;
   - création du bucket `anfa-raw` ;
   - création d'un compte de service applicatif (`anfa-app-key` / `anfa-app-secret-2026`), distinct des identifiants root.
6. Mise en place d'un environnement virtuel Python (`venv`) et installation de `boto3` via `requirements.txt`.
7. Écriture du script `upload_referentiel.py` qui vérifie l'accessibilité du bucket, parcourt les fichiers CSV du dossier `data/referentiel/`, les dépose sous le préfixe `referentiel/` dans `anfa-raw`, puis liste le contenu du bucket pour confirmation.
8. Exécution du script : les 4 fichiers CSV (`arrets.csv`, `bus.csv`, `lignes.csv`, `tarifs.csv`) ont été uploadés avec succès.
9. Vérification visuelle dans la console MinIO (`http://localhost:9001`) et capture d'écran.
10. Rédaction du `docker-compose.yml` (aperçu de l'Infrastructure as Code, étudié en détail en séance 2).

## Capture d'écran
![bucket-anfa-raw.png](captures/bucket-anfa-raw.png)

La capture montre le bucket `anfa-raw`, le préfixe `referentiel/` et les 4 fichiers CSV uploadés par le script Python.

## Difficultés rencontrées

Le principal blocage a été le démarrage de Docker Desktop : la commande `docker ps` retournait l'erreur `failed to connect to the docker API at npipe:////./pipe/dockerDesktopLinuxEngine`, signe que le moteur Docker (daemon) n'était pas démarré malgré le lancement de l'application. La cause était une distribution WSL2 (`docker-desktop`) restée à l'état `Stopped`. La résolution a nécessité une mise à jour de WSL (`wsl --update`), un arrêt complet du sous-système (`wsl --shutdown`) puis un redémarrage propre de Docker Desktop, après quoi le statut est passé à `Engine running`. J'ai également eu une erreur d'activation de l'environnement virtuel Python (`Activate.ps1` introuvable) causée par la création du dossier `.venv` au mauvais niveau dans l'arborescence (à la racine de `tps/` au lieu de `seance-01/`) ; la suppression du dossier mal placé et sa recréation au bon endroit a résolu le problème.

## Exercices d'application

### Exercice 1 : QCM conceptuel

**1.1** — Réponse : **D**. Les 5 caractéristiques essentielles du cloud computing selon le NIST sont le libre-service à la demande, l'accès réseau large, la mutualisation des ressources, l'élasticité rapide et le service mesuré. Le fait qu'un service soit open source ou non est une question de modèle de licence logicielle, totalement indépendante de ces caractéristiques techniques et économiques.

**1.2** — Réponse : **C (SaaS)**. En tant qu'utilisateur de Gmail, je consomme une application complète et fonctionnelle accessible depuis un navigateur, sans gérer ni l'infrastructure, ni le système d'exploitation, ni même le code de l'application — c'est la définition même du Software as a Service.

**1.3** — Réponse : **D (FaaS)**. Le besoin décrit (déclenchement par un événement, exécution brève, absence de serveur tournant en permanence) correspond exactement au modèle Function as a Service : le code n'est exécuté qu'à la réception d'une nouvelle position GPS, et l'infrastructure sous-jacente est entièrement gérée par le fournisseur, sans provisionnement permanent.

**1.4** — Réponse : **C (Cloud hybride)**. Ce modèle permet de conserver les données sensibles soumises à régulation dans un environnement maîtrisé (cloud privé ou on-premise), tout en exploitant l'élasticité et les coûts avantageux du cloud public pour les traitements non sensibles — répondant ainsi simultanément aux deux contraintes exprimées par la banque.

**1.5** — Réponse : **B**. Le vendor lock-in désigne la dépendance technique et économique qui empêche ou rend très coûteux le changement de fournisseur cloud, du fait de l'utilisation d'API, de formats de données ou de services propriétaires difficiles à migrer ailleurs. Ce n'est ni un acte contractuel en soi (A), ni une technique de chiffrement (C), ni une contrainte légale (D).

**1.6** — Réponse : **C**. Cette affirmation est fausse : la performance d'un service dépend de son implémentation, de son optimisation et de son infrastructure d'exécution, pas de la nature de sa licence. De nombreux outils open source (Kafka, Spark, PostgreSQL...) sont aussi performants, voire plus, que des solutions propriétaires équivalentes ; ils sont d'ailleurs largement utilisés en interne par les services managés des grands clouds (affirmation A, vraie).

### Exercice 2 : Classification de services

| Service | Modèle | Justification |
|---|---|---|
| Google Compute Engine (VM) | IaaS | Fournit une infrastructure brute (machine virtuelle) sur laquelle l'utilisateur installe et configure lui-même son système et ses applications. |
| AWS Lambda | FaaS | Exécute du code à la demande en réponse à des événements, sans gestion de serveur par l'utilisateur, facturé à l'exécution. |
| Snowflake (entrepôt de données) | PaaS | Plateforme managée de stockage et de traitement de données : l'utilisateur écrit des requêtes/pipelines sans gérer l'infrastructure sous-jacente. |
| Heroku | PaaS | Plateforme de déploiement d'applications : le développeur pousse son code, la plateforme gère runtime, scaling et infrastructure. |
| Microsoft 365 (Word, Excel en ligne) | SaaS | Application complète directement utilisable par l'utilisateur final via le navigateur, sans aucune gestion technique de son côté. |
| Databricks (Spark managé) | PaaS | Plateforme managée fournissant un environnement Spark prêt à l'emploi (clusters, notebooks) sans que l'utilisateur gère l'infrastructure. |
| Microsoft Azure Functions | FaaS | Équivalent d'AWS Lambda chez Microsoft : exécution de fonctions déclenchées par événements, sans serveur permanent à gérer. |
| Tableau Online | SaaS | Outil de visualisation de données utilisé directement en ligne, sans installation ni gestion d'infrastructure par l'utilisateur. |

### Exercice 3 : Lecture et interprétation

**3.1 Commande docker run**

```
docker run -d --name analyse-anfa -p 8888:8888 -v /home/koffi/notebooks:/notebooks \
  -e JUPYTER_TOKEN=anfa-token \
  jupyter/pyspark-notebook
```

- `-d` : lance le conteneur en mode détaché (en arrière-plan), sans bloquer le terminal.
- `--name analyse-anfa` : attribue au conteneur le nom `analyse-anfa`, utilisable ensuite pour le désigner (`docker stop analyse-anfa`, etc.) plutôt que son identifiant généré automatiquement.
- `-p 8888:8888` : publie le port 8888 du conteneur sur le port 8888 de la machine hôte, rendant le service accessible via `http://localhost:8888`.
- `-v /home/koffi/notebooks:/notebooks` : monte le dossier hôte `/home/koffi/notebooks` dans le conteneur à l'emplacement `/notebooks`, assurant que les notebooks créés survivent à l'arrêt ou à la suppression du conteneur.
- `-e JUPYTER_TOKEN=anfa-token` : définit une variable d'environnement à l'intérieur du conteneur, ici utilisée par l'image pour fixer le jeton d'authentification de Jupyter à `anfa-token`.
- `jupyter/pyspark-notebook` : nom de l'image Docker Hub utilisée pour créer le conteneur, contenant un environnement Jupyter préconfiguré avec PySpark.

En résumé, cette commande lance en arrière-plan un conteneur nommé `analyse-anfa` exécutant un notebook Jupyter avec PySpark, accessible depuis le navigateur de l'hôte sur le port 8888 avec le jeton `anfa-token`. Les notebooks créés dans l'interface sont sauvegardés de façon persistante dans le dossier `/home/koffi/notebooks` de la machine hôte.

**3.2 Lecture d'un docker-compose.yml**

a. Le service est accessible depuis le navigateur de l'hôte à deux adresses : `http://localhost:9000` (API S3 utilisée par les programmes) et `http://localhost:9001` (console web d'administration), conformément aux deux ports publiés.

b. Non, les données ne sont pas perdues. Le conteneur `anfa-minio` est une instance d'exécution éphémère, mais les données de MinIO sont stockées dans le volume nommé `minio-data`, qui existe indépendamment du conteneur. Supprimer le conteneur avec `docker rm` ne supprime pas ce volume ; lorsque `docker compose up -d` relance un nouveau conteneur, celui-ci remonte le même volume `minio-data` et retrouve donc l'intégralité des données précédemment écrites.

c. Le problème de sécurité principal est que le mot de passe administrateur (`MINIO_ROOT_PASSWORD: secret`) est écrit en clair directement dans le fichier YAML. Si ce fichier est versionné dans un dépôt Git (même privé), le secret se retrouve exposé dans l'historique. En production, il faudrait externaliser ce mot de passe via un fichier `.env` non versionné, ou mieux, via un gestionnaire de secrets dédié (Vault, AWS Secrets Manager, etc.).

### Exercice 4 : Diagnostic

a. La cause précise de l'erreur est que le script utilise les identifiants **root** de MinIO (`anfa-admin` / `anfa-password-2026`) comme s'il s'agissait d'une access key / secret key S3, alors que ce ne sont pas le même type d'identifiants : MinIO ne reconnaît pas `anfa-admin` comme un *Access Key Id* valide pour l'API S3, d'où l'erreur `InvalidAccessKeyId`.

b. Il faut corriger le code pour utiliser les clés applicatives créées en partie 3.4 du TP, et non les identifiants root :
```python
s3 = boto3.client(
    "s3",
    endpoint_url="http://localhost:9000",
    aws_access_key_id="anfa-app-key",
    aws_secret_access_key="anfa-app-secret-2026",
    region_name="us-east-1",
)
```

c. MinIO distingue deux espaces d'identifiants : les identifiants **root**, qui servent à l'authentification administrative globale (console web, opérations d'administration via `mc`), et les **access keys / secret keys** des comptes de service, qui sont les seuls identifiants reconnus par l'API S3 (`PutObject`, `GetObject`, etc.) pour des raisons de sécurité et de granularité des permissions. Le compte root n'apparaît donc pas dans la table des access keys consultée par l'API S3, ce qui explique pourquoi `anfa-admin`/`anfa-password-2026` fonctionne pour la console web (authentification différente) mais pas pour les appels S3 via boto3.

### Exercice 5 : Mini-cas d'architecture

**a. Deux limites de l'architecture actuelle**

1. L'export CSV mensuel ne permet aucune prédiction en temps réel ou même quasi temps réel : les données utilisées par le modèle ont jusqu'à un mois de retard, ce qui est incompatible avec le besoin de prédictions horaires.
2. Le PC portable du data scientist constitue un point unique de défaillance et un goulot d'étranglement de capacité : aucune élasticité n'est possible en cas de pic de charge, et aucun accès partagé n'existe pour les autres analystes qui voudraient consulter un tableau de bord.

**b. Caractéristiques NIST répondant à chaque besoin**

- *Prédictions en quasi temps réel* → **accès réseau large** : un service cloud accessible via le réseau permet d'alimenter et de consulter les prédictions en continu, depuis n'importe quel poste, sans dépendre d'un export manuel.
- *Tableau de bord partagé sans installation locale* → **libre-service à la demande** (et accès réseau large) : chaque analyste peut accéder au tableau de bord directement via une URL, sans intervention ni installation préalable.
- *Augmenter la capacité lors des pics* → **élasticité rapide** : les ressources de calcul peuvent être automatiquement ajustées à la hausse les vendredis soirs ou pendant les fêtes, puis réduites ensuite, sans surdimensionnement permanent.
- *Maîtriser les coûts* → **service mesuré (pay-as-you-go)** : la facturation à l'usage permet de ne payer que les ressources réellement consommées, plutôt que d'investir dans une infrastructure dimensionnée pour le pic.
- *Conserver la possibilité de changer de fournisseur* → cette exigence renvoie davantage à la prévention du vendor lock-in qu'à une caractéristique NIST directe ; elle est traitée par les choix d'architecture (cf. question e) plutôt que par une caractéristique du cloud en tant que telle.

**c. Modèle de service par composant**

- *(i) Tableau de bord partagé* → **SaaS** : un outil de visualisation comme Tableau Online ou Power BI permet aux analystes de consulter directement les résultats sans installer ni gérer quoi que ce soit.
- *(ii) Calcul des prédictions à l'heure* → **FaaS** (ou PaaS pour un pipeline plus complexe) : un calcul déclenché toutes les heures, de durée limitée, sans besoin de serveur permanent, correspond bien au modèle Function as a Service ; une plateforme de data science managée (PaaS) est une alternative si le traitement est plus lourd.
- *(iii) Stockage des données clients* → **IaaS** ou stockage objet managé (souvent classé à part, proche de l'IaaS) : un stockage objet de type S3/MinIO offre le contrôle nécessaire sur la localisation et la gestion des données sensibles, avec un haut niveau de maîtrise.

**d. Modèle de déploiement recommandé**

Un **cloud hybride** est recommandé : les données clients, soumises à des contraintes de conformité, restent hébergées dans un environnement privé ou on-premise sous contrôle direct de l'entreprise, tandis que les traitements analytiques non sensibles (calcul des prédictions, tableau de bord) peuvent exploiter l'élasticité et le coût à l'usage du cloud public. Cette combinaison permet de répondre simultanément à l'exigence de conformité et au besoin de scalabilité lors des pics d'activité.

**e. Trois stratégies contre le vendor lock-in**

1. Privilégier des outils et standards **open source et portables** (MinIO, Kafka, PostgreSQL, Spark) compatibles avec plusieurs fournisseurs plutôt que des services strictement propriétaires.
2. Utiliser la **conteneurisation** (Docker, Kubernetes) pour empaqueter les applications de façon à pouvoir les redéployer facilement sur un autre fournisseur cloud sans réécriture majeure.
3. Concevoir l'architecture avec des **API standardisées** (compatibles S3, par exemple) et éviter autant que possible les services propriétaires non portables (fonctions spécifiques à un fournisseur, formats de données fermés), afin de limiter le coût de migration vers un autre cloud.
