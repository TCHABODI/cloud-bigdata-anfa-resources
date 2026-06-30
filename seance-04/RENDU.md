# Rendu -- Seance 4

**Nom et prenom :** TCHABODI Sadikou
**Identifiant GitHub :** sadsad2326
**Date de soumission :** 27/06/2026

## Resume de la seance

Terraform installe et configure en version 1.15.7. Infrastructure Docker complete decrite en HCL : reseau, volume persistant et conteneur MinIO deployes via le provider kreuzwerker/docker. Workflow plan/apply/destroy maitrise avec comprehension du state Terraform et des changements incrementaux. Code refactorise avec variables et fichier `.tfvars` pour separer secrets et configuration.

## Etapes principales

1. Installation de Terraform et premier `main.tf` minimal.
2. Maitrise du workflow `init` > `plan` > `apply` > `destroy`.
3. Comprehension du state Terraform et bonnes pratiques de versioning.
4. Stack complete : reseau, volume, conteneur MinIO.
5. Refactoring en variables et fichier `.tfvars`.

## Captures d'ecran

### terraform plan (creation initiale)
![terraform plan](captures/terraform-plan.png)

### terraform apply reussi
![terraform apply](captures/terraform-apply.png)

### Console MinIO creee par Terraform
![Console MinIO](captures/console-minio-tf.png)

### terraform destroy
![terraform destroy](captures/terraform-destroy.png)

## Reponses aux exercices d'application

### Exercice 1 - QCM conceptuel

**1.1 - Reponse : B**
L'IaC automatise le deploiement mais ne remplace pas la comprehension de l'infrastructure sous-jacente. Il faut toujours savoir ce qu'on decrit pour ecrire un code correct et securisé.

**1.2 - Reponse : B**
Le declaratif (Terraform) decrit ce qu'on veut obtenir ; l'imperatif (un script shell) decrit comment y arriver etape par etape.

**1.3 - Reponse : B**
Une operation idempotente appliquee plusieurs fois produit toujours le meme resultat. C'est ce que demontre `terraform apply` qui dit "No changes" quand l'infrastructure correspond deja au code.

**1.4 - Reponse : B**
Un provider est un plugin qui traduit les resources HCL en appels API vers un systeme specifique (Docker, AWS, Kubernetes...).

**1.5 - Reponse : B**
Terraform compare le state existant avec le code, ne detecte aucune difference, et n'effectue aucune action. C'est l'idempotence en pratique.

**1.6 - Reponse : C**
`terraform.tfstate` memorise l'etat reel de l'infrastructure geree par Terraform, ce qui lui permet de calculer uniquement les changements necessaires lors des applications suivantes.

**1.7 - Reponse : B**
Le fichier peut contenir des mots de passe, cles API et autres secrets en clair dans le JSON. Le committer exposerait ces secrets dans l'historique Git, et des modifications concurrentes pourraient le corrompre.

**1.8 - Reponse : C**
`terraform plan` affiche ce que Terraform compte faire sans rien modifier. C'est le reflexe fondamental avant tout `apply`.

**1.9 - Reponse : B**
OpenTofu est un fork open source de Terraform cree par la communaute apres que HashiCorp a change la licence de Terraform en BSL (non-open source) en 2023.

**1.10 - Reponse : B**
Terraform et Ansible sont complementaires : Terraform provisionne l'infrastructure (creer un serveur, un reseau, un bucket) et Ansible configure les machines existantes (installer des logiciels, modifier des fichiers de config).

---

### Exercice 2 - Lecture et interpretation d'un fichier Terraform

**2.1 - Les 4 resources**

| Resource | Role |
|----------|------|
| `docker_network.back` | Cree un reseau Docker prive nomme "anfa-backend" pour isoler les conteneurs |
| `docker_volume.data` | Cree un volume persistant nomme "postgres-data" pour stocker les donnees de la base |
| `docker_image.postgres` | Telecharge et reference l'image Docker postgres:15 |
| `docker_container.db` | Cree et lance le conteneur PostgreSQL avec ses ports, volumes et connexion reseau |

**2.2 - La reference `docker_image.postgres.image_id`**

Cette reference pointe vers l'identifiant SHA256 reel de l'image cree par la resource `docker_image.postgres`. Par rapport a ecrire `image = "postgres:15"` directement, cela apporte deux avantages : Terraform sait qu'il doit creer l'image avant le conteneur (dependance implicite), et le conteneur utilisera exactement la meme version ancree par son hash plutot qu'un tag flottant qui pourrait pointer vers une version differente selon le moment du telechargement.

**2.3 - Ordre de creation**

Terraform analysera les dependances et creera dans cet ordre :
1. `docker_network.back`, `docker_volume.data` et `docker_image.postgres` en parallele (aucune dependance entre eux)
2. `docker_container.db` en dernier (depend des trois precedents via `docker_image.postgres.image_id`, `docker_volume.data.name` et `docker_network.back.name`)

Terraform construit un graphe de dependances a partir des references entre resources et determine lui-meme l'ordre optimal.

**2.4 - Probleme de securite**

Le mot de passe `POSTGRES_PASSWORD=secret123` est ecrit en clair dans le code HCL. Il se retrouvera dans l'historique Git et sera visible de tous ceux qui ont acces au depot.

Correction concrete :

```hcl
variable "postgres_password" {
  description = "Mot de passe PostgreSQL"
  type        = string
  sensitive   = true
}

# Dans docker_container.db, remplacer la ligne du mot de passe par :
env = [
  "POSTGRES_DB=anfa",
  "POSTGRES_USER=anfa_user",
  "POSTGRES_PASSWORD=${var.postgres_password}",
]
```

La valeur reelle est fournie dans un fichier `terraform.tfvars` exclu de Git par le `.gitignore`.

**2.5 - Modification du port externe**

Terraform va detruire le conteneur existant et en creer un nouveau (`-/+`). Les ports d'un conteneur Docker ne peuvent pas etre modifies a chaud : Docker ne propose pas d'API pour cela. Terraform le sait et planifie donc un remplacement complet du conteneur. Le reseau, le volume et l'image ne seront pas touches.

---

### Exercice 3 - Diagnostic

**3.1 - L'apply qui echoue avec une dependance circulaire**

**a.** Cette erreur signifie que Terraform a detecte un cycle dans le graphe de dependances : `container-a` reference `docker_container.b.name` et `container-b` reference `docker_container.a.name`, ce qui forme un cercle.

**b.** Terraform construit un graphe oriente acyclique (DAG) pour determiner l'ordre de creation. Avec un cycle, il est impossible de determiner quelle resource creer en premier puisque chacune depend de l'autre.

**c.** Solution : supprimer la reference circulaire. Les noms des conteneurs etant connus a l'avance, on peut utiliser des valeurs fixes plutot que des references Terraform :

```hcl
resource "docker_container" "a" {
  name  = "container-a"
  image = "alpine"
  env   = ["LINKED_TO=container-b"]
}

resource "docker_container" "b" {
  name  = "container-b"
  image = "alpine"
  env   = ["LINKED_TO=container-a"]
}
```

**3.2 - Le plan qui veut tout recreer**

**a.** Les variables d'environnement ne peuvent pas etre modifiees sur un conteneur en cours d'execution. Docker n'expose pas d'API pour changer `env` a chaud. Terraform doit donc detruire le conteneur existant et en creer un nouveau avec la nouvelle configuration.

**b.** Non, les donnees ne seront pas perdues. Le volume est une resource separee dans Terraform (`docker_volume`) et n'est pas supprime lors de la recreation du conteneur. Le nouveau conteneur monte le meme volume et retrouve les donnees intactes.

**c.** Non, ce n'est pas une operation gratuite en production. Pendant la recreation du conteneur, le service est indisponible. Des requetes en cours peuvent etre interrompues, et les utilisateurs verront une erreur pendant quelques secondes. Dans un contexte critique, cela necessite une fenetre de maintenance.

**3.3 - Le state corrompu**

**a.** `terraform.tfstate` contient les secrets en clair (le mot de passe MinIO dans notre cas). Le pousser sur GitHub les expose a toute personne ayant acces au depot, et ils restent dans l'historique Git meme apres suppression du fichier.

**b.** Quand Awa lance `terraform apply` avec le state recupere, Terraform pense gerer une infrastructure qui existe sur la machine de l'etudiant original. Il va tenter de reconcilier ce state avec ce qu'il trouve reellement chez Awa : soit creer des doublons, soit produire des conflits, soit corrompre davantage le state. Le comportement est impredictible.

**c.** Solution perenne : utiliser un remote backend (S3 + DynamoDB pour le lock, Terraform Cloud, ou le state manageur integre de GitLab) pour stocker le state de facon centralisee avec un mecanisme de verrouillage. Tous les membres de l'equipe pointent vers le meme state distant et Terraform empeche deux `apply` simultanees.

---

### Exercice 4 - Adaptation Compose vers Terraform

```hcl
terraform {
  required_providers {
    docker = {
      source  = "kreuzwerker/docker"
      version = "~> 3.0"
    }
  }
}

provider "docker" {}

variable "minio_root_password" {
  description = "Mot de passe root MinIO"
  type        = string
  sensitive   = true
}

resource "docker_network" "anfa_net" {
  name = "anfa-network"
}

resource "docker_volume" "minio_data" {
  name = "minio-data"
}

resource "docker_image" "minio" {
  name = "minio/minio:latest"
}

resource "docker_image" "jupyter" {
  name = "jupyter/scipy-notebook:latest"
}

resource "docker_container" "minio" {
  name    = "anfa-minio"
  image   = docker_image.minio.image_id
  command = ["server", "/data", "--console-address", ":9001"]

  ports {
    internal = 9000
    external = 9000
  }

  ports {
    internal = 9001
    external = 9001
  }

  env = [
    "MINIO_ROOT_USER=anfa-admin",
    "MINIO_ROOT_PASSWORD=${var.minio_root_password}",
  ]

  volumes {
    volume_name    = docker_volume.minio_data.name
    container_path = "/data"
  }

  networks_advanced {
    name = docker_network.anfa_net.name
  }

  lifecycle {
    ignore_changes = [log_opts]
  }
}

resource "docker_container" "jupyter" {
  name  = "anfa-jupyter"
  image = docker_image.jupyter.image_id

  ports {
    internal = 8888
    external = 8888
  }

  env = [
    "JUPYTER_TOKEN=anfa-token",
  ]

  networks_advanced {
    name = docker_network.anfa_net.name
  }

  lifecycle {
    ignore_changes = [log_opts]
  }
}
```

Note : `depends_on` n'est pas necessaire. En referecant `docker_network.anfa_net.name` dans les deux conteneurs, Terraform sait automatiquement creer le reseau avant les conteneurs.

---

### Exercice 5 - Mini-cas d'architecture

**5.1 - Types de resources Terraform pour l'infrastructure cloud Anfa**

1. Un bucket de stockage objet (equivalent S3 chez OVHcloud) pour stocker les CSV bruts et les futurs logs GPS
2. Un cluster Kubernetes manage pour deployer et orchestrer les conteneurs Spark, Jupyter et Grafana
3. Un reseau prive virtuel avec sous-reseaux pour isoler les services internes des services publics
4. Des regles de pare-feu (security groups) pour controler les acces : autoriser uniquement les ports 80/443 vers Grafana
5. Un load balancer public pour exposer Grafana de facon securisee et accessible depuis n'importe quel telephone
6. Des noeuds de calcul autoscalables pour les traitements Spark (elasticite aux heures de pointe)

**5.2 - Recommandation : option B (plusieurs fichiers)**

L'approche avec plusieurs fichiers separes (`network.tf`, `storage.tf`, `compute.tf`, `monitoring.tf`) est clairement preferable. Un seul fichier de 800 lignes devient rapidement illisible et difficile a maintenir. Separer par responsabilite facilite la revue de code (une PR ne touche que `storage.tf` si on modifie le stockage), la recherche de pannes, et l'onboarding d'un nouvel arrivant. Terraform fusionne de toute facon tous les fichiers `.tf` du repertoire avant interpretation, donc la separation est purement organisationnelle sans cout technique.

**5.3 - Deux mecanismes pour gerer dev et prod**

1. Les fichiers `.tfvars` distincts : `terraform.dev.tfvars` et `terraform.prod.tfvars` avec des valeurs differentes (taille de cluster, noms de buckets, mots de passe), appliques avec `terraform apply -var-file=terraform.prod.tfvars`
2. Les workspaces Terraform : `terraform workspace new prod` cree un state isole par environnement avec la meme configuration HCL, chaque workspace ayant ses propres valeurs via des conditions sur `terraform.workspace`

**5.4 - Reponse au directeur technique sur la migration OVH vers AWS**

La migration ne sera pas triviale et demandera un effort important, probablement plusieurs semaines pour une infrastructure de cette taille.

Ce qui se transpose facilement : la structure du code HCL (variables, outputs, separation en fichiers), les bonnes pratiques (state distant, `.gitignore`, variables sensibles), et la logique de dependances entre resources.

Ce qui demande du travail : chaque resource devra etre reecrite avec le bon provider AWS (les noms de resources, les arguments et les attributs sont completement differents entre OVH et AWS). Un `docker_volume` n'a aucun equivalent direct, un bucket OVH n'est pas un `aws_s3_bucket` sans adaptation. De plus, le state actuel ne peut pas etre migre automatiquement : il faudra soit tout detruire et recreer, soit importer les ressources existantes une par une avec `terraform import`. La migration est donc possible et coherente, mais pas automatique.

**5.5 - Trois bonnes pratiques pour travailler a 4 sur Terraform**

1. Remote backend avec verrouillage : stocker le state dans un espace partage (S3 + DynamoDB, Terraform Cloud, ou le state manager de GitLab) avec un mecanisme de lock qui empeche deux `apply` simultanees et evite la corruption du state.

2. Revue obligatoire du plan avant tout apply : integrer `terraform plan` dans le processus de PR sur Git. Personne n'applique directement en production sans que le plan ait ete relu et valide par un autre membre de l'equipe.

3. Aucun secret dans le code versionne : utiliser exclusivement des variables `sensitive = true`, fournir les valeurs via des fichiers `.tfvars` exclus du Git ou un gestionnaire de secrets (HashiCorp Vault, AWS Secrets Manager). Ajouter `*.tfvars` et `*.tfstate` au `.gitignore` des le debut du projet.

## Difficultes rencontrees

Un conteneur MinIO residuel de la seance precedente (`anfa-minio`) utilisait l'image et a bloque la premiere tentative de `terraform destroy`. Resolution : suppression manuelle du conteneur avec `docker rm anfa-minio` puis relance de `destroy`.
