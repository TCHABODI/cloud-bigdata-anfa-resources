# Rendu Séance 3

**Nom et prénom :** TCHABODI Sadikou
**Identifiant GitHub :** TCHABODI

---

## Résumé de la séance

Cette séance a introduit Kubernetes comme orchestrateur de conteneurs à l'échelle. En partant de MinIO déployé via Docker Compose (séance 2), j'ai traduit ce déploiement en manifestes Kubernetes déclaratifs et l'ai exécuté dans un cluster Kind (Kubernetes IN Docker) tournant localement. Les concepts clés abordés sont : le Control Plane (API Server, Scheduler, etcd, Controller Manager), les objets fondamentaux (Pod, Deployment, Service, PersistentVolumeClaim, Namespace, Secret), et les commandes `kubectl` pour piloter le cluster. Cette séance illustre le saut qualitatif entre Docker Compose (orchestration mono-machine) et Kubernetes (orchestration distribuée, auto-guérison, scaling déclaratif).

---

## Étapes principales

### 1. Installation de l'environnement

Vérification des prérequis (Docker Desktop déjà installé depuis séance 1) et installation de `kind` et `kubectl` :

```powershell
# Installation de kind via winget
winget install Kubernetes.kind

# Installation de kubectl via winget
winget install Kubernetes.kubectl

# Vérification
kind version
kubectl version --client
```

### 2. Création du cluster Kind

Le fichier `kind-config.yaml` définit un cluster à un nœud avec des mappings de ports pour accéder à MinIO depuis l'hôte (ports 9000 et 9001 mappés sur les NodePorts 30900 et 30901) :

```yaml
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
name: anfa-cluster
nodes:
  - role: control-plane
    extraPortMappings:
      - containerPort: 30900
        hostPort: 9000
      - containerPort: 30901
        hostPort: 9001
```

Création du cluster :

```bash
kind create cluster --config kind-config.yaml
```

Vérification :

```bash
kubectl cluster-info --context kind-anfa-cluster
kubectl get nodes
```

Sortie attendue :
```
NAME                         STATUS   ROLES           AGE   VERSION
anfa-cluster-control-plane   Ready    control-plane   60s   v1.32.x
```

### 3. Application des manifestes dans l'ordre

```bash
# Namespace en premier
kubectl apply -f k8s/namespace.yaml

# Secret (credentials MinIO)
kubectl apply -f k8s/minio-secret.yaml

# PersistentVolumeClaim (stockage)
kubectl apply -f k8s/minio-pvc.yaml

# Attendre que le PVC soit lié
kubectl get pvc -n anfa --watch

# Deployment
kubectl apply -f k8s/minio-deployment.yaml

# Service NodePort
kubectl apply -f k8s/minio-service.yaml
```

### 4. Vérification du déploiement

```bash
# Vérifier tous les objets dans le namespace anfa
kubectl get all -n anfa

# Suivre le démarrage du pod en temps réel
kubectl get pods -n anfa --watch

# Vérifier les détails du pod (events, volumes montés)
kubectl describe pod -l app=minio -n anfa
```

Sortie attendue de `kubectl get all -n anfa` :
```
NAME                         READY   STATUS    RESTARTS   AGE
pod/minio-xxxxxxxxx-xxxxx    1/1     Running   0          45s

NAME            TYPE       CLUSTER-IP      EXTERNAL-IP   PORT(S)
service/minio   NodePort   10.96.xxx.xxx   <none>        9000:30900/TCP,9001:30901/TCP

NAME                    READY   UP-TO-DATE   AVAILABLE
deployment.apps/minio   1/1     1            1
```

### 5. Accès à MinIO

Grâce aux `extraPortMappings` dans la config Kind, MinIO est accessible directement depuis le navigateur de l'hôte :

- **API S3** : `http://localhost:9000`
- **Console web** : `http://localhost:9001` (login : `anfa-admin` / `anfa-password-2026`)

Ou via port-forward si les mappings ne fonctionnent pas :

```bash
kubectl port-forward service/minio 9001:9001 -n anfa
```

### 6. Test de la persistance et de l'auto-guérison

**Test de l'auto-guérison** — suppression manuelle du pod pour observer la recréation automatique :

```bash
# Récupérer le nom du pod
kubectl get pods -n anfa

# Supprimer le pod (le Deployment le recrée immédiatement)
kubectl delete pod <nom-du-pod> -n anfa

# Observer la recréation
kubectl get pods -n anfa --watch
```

Le Deployment détecte que le nombre de pods actifs (0) est inférieur à l'état souhaité (1) et recrée un pod en quelques secondes.

**Test du scaling** :

```bash
# Passer à 2 replicas
kubectl scale deployment minio --replicas=2 -n anfa

# Vérifier
kubectl get pods -n anfa
```

### 7. Consultation des logs

```bash
kubectl logs -l app=minio -n anfa --tail=50
```

### 8. Nettoyage

```bash
# Supprimer tous les objets du namespace
kubectl delete namespace anfa

# Supprimer le cluster Kind
kind delete cluster --name anfa-cluster
```

---

## Structure des fichiers du TP

```
seance-03/
├── kind-config.yaml          # Configuration du cluster Kind (1 nœud + port mappings)
├── k8s/
│   ├── namespace.yaml        # Namespace "anfa"
│   ├── minio-secret.yaml     # Credentials MinIO (Secret Kubernetes)
│   ├── minio-pvc.yaml        # PersistentVolumeClaim 2Gi
│   ├── minio-deployment.yaml # Deployment MinIO (1 replica, probes)
│   └── minio-service.yaml    # Service NodePort (30900/30901)
└── captures/
    └── ...                   # Captures d'écran des étapes clés
```

---

## Captures d'écran

![kind-cluster-ready.png](captures/kind-cluster-ready.png)

La capture montre la sortie de `kubectl get nodes` avec le nœud `anfa-cluster-control-plane` en statut `Ready`.

![minio-pod-running.png](captures/minio-pod-running.png)

La capture montre la sortie de `kubectl get all -n anfa` avec le pod MinIO en statut `Running` (1/1 Ready), le Deployment `1/1` et le Service NodePort sur les ports 30900 et 30901.

![minio-console-k8s.png](captures/minio-console-k8s.png)

La capture montre la console web MinIO accessible à `http://localhost:9001`, confirmant que le Service NodePort avec `extraPortMappings` Kind permet un accès direct depuis le navigateur de l'hôte.

![self-healing.png](captures/self-healing.png)

La capture montre la séquence `kubectl delete pod` suivi de `kubectl get pods --watch` : le pod supprimé passe en `Terminating` et un nouveau pod est immédiatement créé par le Deployment pour maintenir l'état souhaité (1 replica).

---

## Difficultés rencontrées

**Délai de démarrage du pod MinIO** : le pod reste quelques instants en `ContainerCreating` le temps que Kind télécharge l'image `minio/minio:latest` depuis Docker Hub dans le conteneur-nœud. Une fois l'image mise en cache, les démarrages suivants sont quasi-instantanés.

**PVC en `Pending` si la capacité est trop grande** : une demande de stockage supérieure à l'espace disque réel disponible sur l'hôte entraîne un PVC bloqué en `Pending`. Le choix de 2Gi (au lieu de 500Gi comme dans l'exercice 3.2) garantit que le provisioner `standard` de Kind peut honorer la demande.

**Accès à MinIO avec Kind** : contrairement à Docker Compose où les ports sont directement mappés sur l'hôte, Kind nécessite soit des `extraPortMappings` dans la config du cluster (approche utilisée ici), soit `kubectl port-forward`. Sans ces mappings définis à la création du cluster, il n'est pas possible de les ajouter après coup sans recréer le cluster.

---

## Exercices d'application

---

### Exercice 1 : QCM conceptuel

**1.1** Réponse : **B**
Kubernetes orchestre des conteneurs sur un cluster de machines en s'appuyant sur un container runtime (containerd, Docker, CRI-O) ; il ne fournit pas lui-même un moteur de conteneurs et ne remplace pas Docker.

**1.2** Réponse : **B — etcd**
etcd est le store clé-valeur distribué qui conserve l'intégralité de l'état et de la configuration du cluster Kubernetes.

**1.3** Réponse : **C — Scheduler**
Le Scheduler analyse les ressources disponibles sur chaque nœud et sélectionne le nœud le plus adapté pour placer un nouveau pod.

**1.4** Réponse : **C — À l'API Server**
`kubectl` communique exclusivement avec l'API Server, qui est le point d'entrée unique et authentifié de toutes les opérations du cluster.

**1.5** Réponse : **B**
Le Deployment maintient en permanence l'état souhaité (le nombre de replicas défini) ; si un pod est supprimé, le Controller Manager détecte l'écart et le Deployment recrée immédiatement un nouveau pod.

**1.6** Réponse : **B — NodePort**
NodePort ouvre un port statique sur chaque nœud du cluster et y redirige le trafic vers le service, ce qui permet un accès externe sans nécessiter un load balancer cloud (contrairement à LoadBalancer).

**1.7** Réponse : **B**
La commande modifie le champ `replicas` dans l'état souhaité du Deployment à 5 ; Kubernetes converge ensuite vers ce nombre en créant ou supprimant des pods.

**1.8** Réponse : **B**
Un Namespace isole logiquement les ressources au sein d'un même cluster physique, permettant de séparer les environnements (dev, prod) ou les équipes sans avoir à déployer plusieurs clusters.

**1.9** Réponse : **B — Des conteneurs Docker**
Avec Kind (Kubernetes IN Docker), chaque nœud du cluster (control-plane et workers) est en réalité un conteneur Docker s'exécutant sur la machine hôte.

---

### Exercice 2 : Lecture et interprétation d'un manifeste

**2.1 — selector.matchLabels et son lien avec template.metadata.labels**

`selector.matchLabels` définit les critères que le Deployment utilise pour identifier les pods qu'il doit gérer. Il doit correspondre exactement aux labels définis dans `template.metadata.labels` (ici `app: anfa-api`). C'est ce lien qui permet au Deployment de savoir quels pods lui appartiennent, pour en surveiller le nombre et les recréer si nécessaire. Sans cohérence entre les deux, le Deployment ne pourrait pas trouver ses propres pods.

**2.2 — Nombre de pods et comportement en cas de mort**

Ce Deployment crée **2 pods** (champ `replicas: 2`). Si l'un des pods meurt (crash, nœud défaillant, suppression manuelle), le Controller Manager détecte immédiatement que l'état réel (1 pod) diverge de l'état souhaité (2 pods) et ordonne la création d'un nouveau pod pour revenir à 2 replicas. C'est le principe de réconciliation continue de Kubernetes.

**2.3 — Résolution DNS de `minio` au lieu d'une adresse IP**

Kubernetes intègre un serveur DNS interne (CoreDNS) qui crée automatiquement une entrée DNS pour chaque Service du cluster. Le nom `minio` est résolu en l'adresse IP virtuelle du Service nommé `minio` dans le même namespace (`anfa`). Utiliser un nom DNS plutôt qu'une IP est indispensable car les adresses IP des pods changent à chaque redémarrage, alors que le nom du Service reste stable.

**2.4 — Conséquence de l'absence de Service**

Sans Service, les pods de l'API sont inaccessibles depuis l'extérieur du cluster et depuis les autres pods/services du cluster. Chaque pod possède une adresse IP interne éphémère, mais aucune entité stable ne permet de les joindre de manière fiable. En pratique, l'API ne peut pas recevoir de requêtes.

**2.5 — Manifeste de Service ClusterIP**

```yaml
apiVersion: v1
kind: Service
metadata:
  name: anfa-api
  namespace: anfa
spec:
  type: ClusterIP
  selector:
    app: anfa-api
  ports:
    - port: 80
      targetPort: 8000
      protocol: TCP
```

Ce Service de type `ClusterIP` (par défaut, interne uniquement) écoute sur le port 80 et redirige le trafic vers le port 8000 des pods sélectionnés via le label `app: anfa-api`.

---

### Exercice 3 : Diagnostic

#### 3.1 — Le pod qui ne démarre pas

**a. Signification de ImagePullBackOff**
`ImagePullBackOff` signifie que Kubernetes n'arrive pas à télécharger l'image du conteneur depuis le registre (Docker Hub ou autre). Après plusieurs tentatives échouées, il entre en « backoff exponentiel » (attente croissante entre les tentatives).

**b. Cause probable**
Le nom de l'image est erroné : `minio/miniooo:latest` contient une faute de frappe (`miniooo` au lieu de `minio`). L'image `minio/miniooo` n'existe pas sur Docker Hub, d'où l'échec du pull.

**c. Commande pour obtenir plus de détails**
```bash
kubectl describe pod minio-7d9f8b6c5-x2k9p
```
La section `Events` en bas de la sortie indique précisément le message d'erreur retourné par le registre (ex. : `Error response from daemon: pull access denied`).

---

#### 3.2 — Le PVC qui ne se lie pas

**a. Signification du statut Pending pour un PVC**
`Pending` signifie que le PersistentVolumeClaim n'a pas encore trouvé de PersistentVolume disponible correspondant à ses critères (capacité, mode d'accès, StorageClass). Le PVC attend qu'un volume soit provisionné ou libéré.

**b. Cause la plus probable dans un cluster Kind local**
Dans Kind, la StorageClass `standard` provisionne du stockage local, mais sa capacité totale est limitée par le disque de la machine hôte. Une demande de **500Gi** est très probablement supérieure à l'espace disque disponible, ce qui empêche le provisionnement automatique du PersistentVolume.

**c. Commande pour confirmer le diagnostic**
```bash
kubectl describe pvc data-pvc
```
La section `Events` indiquera si le provisionnement a échoué et pour quelle raison (ex. : capacité insuffisante). On peut aussi vérifier les PV existants avec `kubectl get pv`.

---

#### 3.3 — Le port-forward qui échoue

**a. Raison de l'erreur**
`kubectl port-forward` établit un tunnel vers un pod en cours d'exécution (`Running`). Si le pod est en statut `Pending` (non encore démarré, en attente de ressources ou de planification), il n'y a aucun processus vers lequel forwarder le trafic, d'où l'erreur.

**b. Commande pour comprendre pourquoi le pod est en Pending**
```bash
kubectl describe pod <nom-du-pod>
```
ou, si le pod est dans un namespace particulier :
```bash
kubectl describe pod <nom-du-pod> -n <namespace>
```
La section `Events` indique la raison du blocage (PVC non lié, ressources insuffisantes, image introuvable, etc.).

**c. Ordre logique avant de tenter un port-forward**
1. Vérifier que le PVC est lié (`kubectl get pvc` → STATUS = `Bound`)
2. Vérifier que le pod est en `Running` (`kubectl get pods` → STATUS = `Running`, READY = `1/1`)
3. Lancer `kubectl port-forward` seulement lorsque les deux conditions précédentes sont satisfaites

---

### Exercice 4 : De Docker Compose à Kubernetes

**4.1 — Manifestes Kubernetes nécessaires**

Pour reproduire ce service Compose en Kubernetes, il faut **4 manifestes distincts** :

| Manifeste | Rôle |
|-----------|------|
| `Namespace` | Crée un espace d'isolation logique (ex. `anfa`) pour regrouper les ressources |
| `Deployment` (ou `StatefulSet`) | Déploie et gère le pod MinIO avec l'image, les variables d'environnement et la commande |
| `Service` | Expose MinIO à l'intérieur du cluster (port 9000) et éventuellement en NodePort (port 9001 pour la console) |
| `PersistentVolumeClaim` | Réclame du stockage persistant pour remplacer le volume nommé `minio-data` |

**4.2 — Volume Docker nommé vs PersistentVolumeClaim Kubernetes**

Un **volume Docker nommé** est géré directement par le daemon Docker sur la machine hôte : Docker crée un répertoire dans son espace de stockage local, sans notion de capacité ni de classe de stockage. En **Kubernetes**, un **PersistentVolumeClaim** est une demande abstraite de stockage (capacité, mode d'accès, StorageClass) découplée de l'implémentation physique. Un provisioner crée automatiquement un **PersistentVolume** (disque cloud, NFS, stockage local…) qui répond à cette demande. Cette abstraction permet de changer le backend de stockage sans modifier les manifestes applicatifs.

**4.3 — Pourquoi port-forward avec Kind vs localhost avec Compose ?**

Avec Docker Compose, les ports mappés (`9000:9000`) sont directement ouverts sur l'interface réseau de l'hôte par le daemon Docker. Avec Kind, les nœuds Kubernetes sont eux-mêmes des conteneurs Docker : un Service `NodePort` ouvre un port sur le nœud Kind (qui est un conteneur), mais ce port n'est pas automatiquement exposé vers l'hôte. `kubectl port-forward` crée un tunnel applicatif pour contourner cette limite. Pour un accès direct comme avec Compose, il faudrait soit configurer Kind avec un mapping de port explicite lors de la création du cluster (`extraPortMappings` dans la config Kind), soit utiliser un vrai cluster avec un LoadBalancer cloud qui expose une IP publique.

**4.4 — Deux apports concrets de Kubernetes par rapport à Compose**

1. **Auto-guérison (self-healing)** : Observé en TP, si le pod MinIO est supprimé manuellement (`kubectl delete pod`), le Deployment le recrée automatiquement pour maintenir l'état souhaité — ce que Compose ne fait que partiellement avec `restart: unless-stopped`.
2. **Scalabilité déclarative** : En TP, une seule commande (`kubectl scale deployment minio --replicas=3`) permet de passer à plusieurs instances de MinIO, alors qu'avec Compose on est limité à une seule instance par service sans orchestration supplémentaire.

---

### Exercice 5 : Mini-cas d'architecture

**5.1 — Type d'objet Kubernetes pour chaque composant**

| Composant | Type Kubernetes | Justification |
|-----------|----------------|---------------|
| `pipeline-anfa` | **CronJob** | C'est une tâche planifiée (chaque nuit à 2h), qui s'exécute puis se termine ; CronJob est précisément conçu pour déclencher des Jobs selon une planification cron. |
| `anfa-api` | **Deployment** | C'est un service stateless toujours disponible qui doit gérer des requêtes HTTP en continu avec plusieurs replicas ; Deployment gère le cycle de vie, le rolling update et le scaling horizontal. |
| `anfa-dashboard` | **Deployment** | Grafana est une application web stateless avec une disponibilité standard ; un Deployment avec 1 ou 2 replicas suffit pour 3-4 utilisateurs simultanés en journée. |

**5.2 — Paramètres HPA pour anfa-api**

```yaml
minReplicas: 2
maxReplicas: 10
métrique cible: CPU à 60 %
```

**Justification** : Le profil de charge montre un ratio 10:1 entre pointe (50 req/s) et creux (5 req/s). Un `minReplicas: 2` garantit la haute disponibilité (aucun SPOF) même en période calme. Le `maxReplicas: 10` permet d'absorber les pics du matin et du soir. La cible CPU à 60 % laisse une marge pour absorber les pics soudains avant que le scaling n'ait eu le temps de démarrer de nouveaux pods (délai de ~30-60 secondes).

**5.3 — Type de Service pour anfa-api**

Réponse : **LoadBalancer**

L'API doit être accessible depuis des applications mobiles externes au cluster. Un Service `LoadBalancer` provisionne automatiquement un load balancer cloud avec une IP publique ou un nom DNS stable, ce qui est approprié pour un trafic externe à 50 req/s avec haute disponibilité. `ClusterIP` est interne uniquement, et `NodePort` expose sur des ports non-standard sans gestion du load balancing externe.

**5.4 — Mécanisme de mise à jour sans coupure (Rolling Update)**

Par défaut, Kubernetes utilise la stratégie `RollingUpdate` pour les Deployments. Lors d'une mise à jour, Kubernetes crée progressivement de nouveaux pods avec la nouvelle image **avant** de supprimer les anciens. Il respecte deux paramètres : `maxUnavailable` (nombre maximum de pods anciens pouvant être indisponibles simultanément, défaut : 25 %) et `maxSurge` (nombre maximum de pods supplémentaires pouvant être créés au-dessus du nombre souhaité, défaut : 25 %). Le Service continue de router le trafic vers les pods anciens tant que les nouveaux ne sont pas `Ready` (vérifiés via les readinessProbes). Ainsi, il n'y a jamais de moment où aucun pod ne répond, ce qui garantit la continuité de service.

**5.5 — Squelette de manifeste YAML pour anfa-api**

```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: anfa-api
  namespace: anfa
spec:
  replicas: 3
  selector:
    matchLabels:
      app: anfa-api
  strategy:
    type: RollingUpdate
    rollingUpdate:
      maxUnavailable: 1
      maxSurge: 1
  template:
    metadata:
      labels:
        app: anfa-api
    spec:
      containers:
        - name: api
          image: anfa/api:v1
          ports:
            - containerPort: 8000
          env:
            - name: MINIO_ENDPOINT
              value: "http://minio:9000"
          readinessProbe:
            httpGet:
              path: /health
              port: 8000
            initialDelaySeconds: 5
            periodSeconds: 10
```
