# Pour aller plus loin : continuer après le module

Ton Learner Lab n'est pas éternel, mais ce que tu as appris ne dépend pas de lui. Voici de quoi continuer à pratiquer Terraform et le cloud **sans payer**, du plus simple au plus ambitieux. Les offres gratuites changent souvent : les chiffres ci-dessous ont été relevés le 15 décembre 2026, vérifie-les sur la page officielle avant de t'inscrire.

## 1. Sans aucun cloud : Terraform et Docker dans ton Codespace

Terraform ne sert pas qu'à AWS : il pilote tout ce qui a une API, y compris le Docker de ton Codespace. C'est le terrain d'entraînement idéal, parce qu'il n'y a **aucun risque de facture**. Un compte GitHub personnel inclut 120 heures-cœur de Codespaces par mois.

Crée un dossier, puis un fichier `main.tf` :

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

resource "docker_image" "nginx" {
  name = "public.ecr.aws/nginx/nginx:stable"
}

resource "docker_container" "web" {
  name  = "codashop-local"
  image = docker_image.nginx.image_id

  ports {
    internal = 80
    external = 8080
  }
}
```

```bash
terraform init && terraform apply
curl localhost:8080          # la page d'accueil nginx
terraform destroy
```

Idées pour t'entraîner : passe à trois conteneurs avec `count`, mets le port en variable, ajoute un `output`, arrête un conteneur à la main (`docker stop`) puis relance `terraform plan` : tu retrouves le drift du TP2.

Le même principe fonctionne chez toi avec les providers Proxmox, libvirt ou VMware si tu as un lab personnel.

## 2. Un faux AWS sur ta machine : LocalStack

[LocalStack](https://localstack.cloud) émule une partie des services AWS (S3, IAM, EC2, Lambda…) dans un conteneur. Ton code Terraform AWS s'applique dessus sans rien créer de réel.

- Gratuit pour un usage **non commercial** (plan Hobby). Un compte et un jeton d'authentification sont nécessaires.
- Une offre étudiante existe, accessible avec le [GitHub Student Developer Pack](https://education.github.com/pack).
- Limite : c'est une émulation. Tout n'est pas couvert, et le comportement n'est pas toujours identique à AWS.

## 3. Un vrai compte cloud, gratuitement

| Offre | Ce que tu obtiens | À savoir |
|---|---|---|
| [AWS, offre gratuite](https://aws.amazon.com/free/) | 100 $ de crédits à l'inscription, jusqu'à 100 $ de plus en réalisant des activités, pendant 6 mois | Au bout de 6 mois ou des crédits, le compte est suspendu, sauf passage à l'offre payante. Tes TP du module s'y appliquent presque tels quels (remplace `LabInstanceProfile` par un rôle à toi) |
| [Azure for Students](https://azure.microsoft.com/free/students/) | 100 $ de crédits sur 12 mois, renouvelable tant que tu es étudiant | Sans carte bancaire. Inscription avec l'adresse e-mail de ton école : à tester avec ton adresse CODA |
| [Oracle Cloud, Always Free](https://www.oracle.com/cloud/free/) | Sans limite de durée : 2 petites machines virtuelles, plus 2 cœurs ARM et 12 Go de mémoire | Les quotas ont été divisés par deux en juin 2026. Une machine inactive peut être récupérée par Oracle |

Pour Azure et Oracle, Terraform change de provider (`azurerm`, `oci`) mais pas de méthode : c'est le tableau « Du datacenter au cloud : les mêmes concepts » du lundi.

## 4. Les règles d'or sur un compte à toi

Dans le Learner Lab, un filet de sécurité t'empêchait de dépenser. Sur ton propre compte, c'est toi le filet.

1. **Une alerte de budget avant tout le reste** : c'est la première ressource à créer.
2. **`terraform destroy` après chaque séance**, et un audit par tags de temps en temps, comme au TP9.
3. **Jamais de clé d'accès dans Git.** Active le MFA sur le compte racine et n'utilise pas ce compte au quotidien.
4. **Lis ce qui est gratuit avant de créer** : un load balancer ou une passerelle NAT oubliés consomment tes crédits en quelques jours.

## 5. Apprendre et se certifier

- [Tutoriels Terraform de HashiCorp](https://developer.hashicorp.com/terraform/tutorials) : gratuits, pas à pas, sur AWS, Azure, GCP et Docker.
- [OpenTofu](https://opentofu.org) : la version libre de Terraform, compatible avec tout ce que tu as écrit cette semaine.
- [AWS Skill Builder](https://skillbuilder.aws) : cours gratuits, dont la préparation à la certification Cloud Practitioner.
- Certifications à viser dans l'ordre : AWS Cloud Practitioner, HashiCorp Terraform Associate, puis AWS Solutions Architect Associate.

Ton dépôt du module reste à toi : tes TP, ton dossier d'exploitation et ton projet sont une base que tu peux montrer en entretien.
