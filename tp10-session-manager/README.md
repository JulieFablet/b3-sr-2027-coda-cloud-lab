# TP10 - Administrer sans SSH (mercredi, après le TP4)

## Mission

Cet après-midi, l'audit reprochera à Legacy App son port 22 ouvert à tout Internet. Montre qu'on peut administrer une flotte de serveurs **sans ouvrir aucun port, et sans aucune clé SSH**.

Ce TP est autonome : il ne dépend d'aucun autre TP.

## Déploiement

```bash
cd tp10-session-manager
terraform init && terraform apply
```

Tu obtiens deux serveurs Amazon Linux. Lis `main.tf` et repère trois choses : il n'y a pas de `key_name`, le security group n'a aucun bloc `ingress`, et les serveurs portent le profil `LabInstanceProfile`.

## Étapes

### 1. Les serveurs sont-ils joignables ?

Vérifie d'abord qu'aucune règle entrante n'existe :

```bash
terraform output -raw count_inbound_rules | bash     # attendu : 0
```

Puis demande à Systems Manager quels serveurs il voit (attends 1 à 2 minutes après l'`apply` si la liste est vide) :

```bash
aws ssm describe-instance-information \
  --query 'InstanceInformationList[].[InstanceId,PingStatus,PlatformName]' --output table
```

Tes deux serveurs sont `Online`, alors que rien ne peut entrer. Comment est-ce possible ?

### 2. Ouvre une session, sans SSH

Dans la console AWS : **EC2 > Instances**, sélectionne un serveur `codashop-<prenom>-fleet-1`, puis **Se connecter > Session Manager > Se connecter**.

Dans le terminal qui s'ouvre :

```bash
whoami                      # qui es-tu sur ce serveur ?
sudo ss -tlnp               # quels ports écoutent ? y a-t-il un sshd joignable ?
curl -s https://checkip.amazonaws.com
```

### 3. Une commande sur toute la flotte

En entreprise, on ne se connecte pas à 50 serveurs un par un. Depuis ton Codespace, lance la même commande sur tous les serveurs qui portent le tag `Fleet` :

```bash
CMD=$(aws ssm send-command \
  --document-name AWS-RunShellScript \
  --targets "Key=tag:Fleet,Values=codashop-$TF_VAR_student" \
  --parameters 'commands=["hostname","uptime","sudo dnf -y install htop >/dev/null 2>&1 && echo htop-installe"]' \
  --comment "TP10 inventaire" \
  --query Command.CommandId --output text)
echo $CMD
```

Lis le résultat (relance la commande tant que le statut est `InProgress`, l'installation prend environ 45 secondes) :

```bash
aws ssm list-command-invocations --command-id $CMD --details \
  --query 'CommandInvocations[].[InstanceId,Status,CommandPlugins[0].Output]' --output text
```

Passe ensuite la flotte à 3 serveurs avec `terraform apply -var instance_count=3`, attends que le troisième soit `Online`, et relance la même commande : as-tu eu quelque chose à modifier ?

### 4. Qui a fait quoi ?

Chaque session et chaque commande est tracée, avec le nom de son auteur :

```bash
aws cloudtrail lookup-events \
  --lookup-attributes AttributeKey=EventSource,AttributeValue=ssm.amazonaws.com --max-results 30 \
  --query 'Events[].[EventTime,EventName,Username]' --output text | grep -E 'StartSession|SendCommand'
```

Les événements apparaissent avec quelques minutes de retard.

## Questions (réponses à noter pour le point d'étape)

1. Aucun port n'est ouvert en entrée. Qui établit la connexion, et dans quel sens ?
2. Quelles sont les trois conditions pour qu'un serveur apparaisse dans Systems Manager ? Indice : un logiciel, une identité, un chemin réseau.
3. Cite trois avantages par rapport à SSH avec une paire de clés, et une limite.
4. Avec SSH, comment saurais-tu qui s'est connecté hier à 15 h sur un serveur, et ce qu'il y a fait ?

## Définition de terminé

- [ ] Le security group n'a aucune règle entrante, et tes serveurs sont `Online`.
- [ ] Tu as ouvert une session sans clé SSH.
- [ ] Une commande a tourné sur toute la flotte, y compris le troisième serveur.
- [ ] Tu as retrouvé ta session et ta commande dans CloudTrail.

## Approfondissements

- **B1** : ouvre la session depuis ton Codespace avec `aws ssm start-session --target <instance-id>`. Il te faudra installer le plugin Session Manager de l'AWS CLI (cherche « session-manager-plugin » dans la documentation AWS).
- **B2** : lance un état des correctifs manquants sur la flotte, avec le document `AWS-RunPatchBaseline` et le paramètre `Operation=Scan`.
- **B3** : reprends ton socle du TP2 et supprime la règle SSH de son security group. Que deviennent `key_name` et `admin_cidr` ?

## Nettoyage

`terraform destroy` en fin de TP. Ce dossier n'est pas connu du script `cleanup-all.sh` : c'est à toi de le détruire.
