# TP11 - Test de restauration chronométré (jeudi, après la théorie RPO / RTO)

## Mission

« Une sauvegarde qui n'a jamais été restaurée n'est pas une sauvegarde. » CodaShop perd des données deux fois ce matin : à toi de les récupérer, **montre en main**, et d'en déduire le RPO et le RTO réels.

Ce TP est autonome : il ne dépend d'aucun autre TP. Garde le même terminal du début à la fin, les variables `$I`, `$V`, `$S`… ne survivent pas à un changement de terminal.

## Partie A - Un fichier supprimé dans S3 (15 min)

```bash
B=codashop-$TF_VAR_student-restore-$(aws sts get-caller-identity --query Account --output text)
aws s3api create-bucket --bucket $B
aws s3api put-bucket-versioning --bucket $B --versioning-configuration Status=Enabled

echo "catalogue v1 : 120 produits" > catalogue.csv && aws s3 cp catalogue.csv s3://$B/
echo "catalogue CORROMPU" > catalogue.csv && aws s3 cp catalogue.csv s3://$B/     # incident 1 : écrasement
aws s3 rm s3://$B/catalogue.csv                                                   # incident 2 : suppression
aws s3 ls s3://$B/                                                                # le bucket semble vide
```

Rien n'est perdu pour autant. Liste ce que S3 a conservé :

```bash
aws s3api list-object-versions --bucket $B \
  --query '{Versions:Versions[].[VersionId,IsLatest,LastModified],Marqueurs:DeleteMarkers[].[VersionId,IsLatest]}'
```

1. La suppression n'a rien effacé : elle a posé un **marqueur de suppression**. Retire-le, puis relance `aws s3 ls` :

   ```bash
   aws s3api delete-object --bucket $B --key catalogue.csv --version-id <id-du-marqueur>
   ```

2. Le fichier est revenu, mais lequel ? Télécharge la bonne version, la plus ancienne :

   ```bash
   aws s3api get-object --bucket $B --key catalogue.csv --version-id <id-de-la-v1> restaure.csv && cat restaure.csv
   ```

Question : le versioning protège de l'erreur humaine. Protège-t-il de la perte de la région, ou d'un administrateur qui supprime le bucket ?

## Partie B - Un disque de données perdu (30 min)

```bash
cd tp11-restauration
terraform init && terraform apply
I=$(terraform output -raw instance_id); AZ=$(terraform output -raw az)
TAGS="{Key=TP,Value=tp11},{Key=Owner,Value=$TF_VAR_student},{Key=Project,Value=codashop},{Key=Env,Value=lab}"
```

Le serveur n'a ni clé SSH ni port ouvert : tu l'administres avec `./ssm-run.sh "<commande>"`, qui passe par Systems Manager. Attends 1 à 2 minutes après l'`apply` avant la première commande.

### 1. Un disque de données et des commandes clients

```bash
V=$(aws ec2 create-volume --availability-zone $AZ --size 1 --volume-type gp3 --encrypted \
  --tag-specifications "ResourceType=volume,Tags=[{Key=Name,Value=codashop-$TF_VAR_student-data},$TAGS]" \
  --query VolumeId --output text)
aws ec2 wait volume-available --volume-ids $V
aws ec2 attach-volume --volume-id $V --instance-id $I --device /dev/sdf
aws ec2 wait volume-in-use --volume-ids $V && sleep 10

./ssm-run.sh "sudo mkfs -t xfs -L data /dev/sdf >/dev/null && sudo mkdir -p /data && sudo mount LABEL=data /data && echo 'commande 1001;2 mugs' | sudo tee /data/commandes.csv && sync && lsblk -o NAME,SIZE,LABEL,MOUNTPOINT"
```

### 2. La sauvegarde de la nuit

```bash
S=$(aws ec2 create-snapshot --volume-id $V --description "Sauvegarde CodaShop" \
  --tag-specifications "ResourceType=snapshot,Tags=[{Key=Name,Value=codashop-$TF_VAR_student-backup},$TAGS]" \
  --query SnapshotId --output text)
aws ec2 wait snapshot-completed --snapshot-ids $S && date
```

Note l'heure affichée : c'est l'heure de ta dernière sauvegarde.

### 3. La boutique continue de vendre

```bash
./ssm-run.sh "echo 'commande 1002;1 tshirt' | sudo tee -a /data/commandes.csv && sync && cat /data/commandes.csv"
```

### 4. L'incident

Lance ton chronomètre **maintenant**, puis :

```bash
./ssm-run.sh "sudo rm -f /data/commandes.csv; ls -la /data"
```

### 5. La restauration

Un snapshot ne se « remonte » pas : on en fait un **nouveau volume**, qu'on échange avec l'ancien.

```bash
V2=$(aws ec2 create-volume --availability-zone $AZ --snapshot-id $S --volume-type gp3 \
  --tag-specifications "ResourceType=volume,Tags=[{Key=Name,Value=codashop-$TF_VAR_student-restore},$TAGS]" \
  --query VolumeId --output text)
./ssm-run.sh "sudo umount /data"
aws ec2 detach-volume --volume-id $V
aws ec2 wait volume-available --volume-ids $V $V2
aws ec2 attach-volume --volume-id $V2 --instance-id $I --device /dev/sdf
aws ec2 wait volume-in-use --volume-ids $V2 && sleep 10
./ssm-run.sh "sudo mount LABEL=data /data && cat /data/commandes.csv"
```

Arrête ton chronomètre quand le fichier s'affiche.

## Questions (à reporter dans `docs/03-resilience.md`)

1. Quel est ton **RTO** mesuré, de l'incident au fichier relu ? Qu'est-ce qui a pris le plus de temps : la technique, ou la lecture de la procédure ?
2. La commande 1002 est-elle revenue ? Quel est donc ton **RPO** réel, et de quoi dépend-il ?
3. Que se serait-il passé si le volume restauré avait été créé dans une autre zone de disponibilité que le serveur ?
4. Retire `&& sync` à l'étape 1 dans ta tête : le snapshot aurait pu partir avant que le fichier soit écrit sur le disque. Comment une vraie application (une base de données) garantit-elle une sauvegarde cohérente ?
5. Qui lance cette procédure à 3 h du matin ? Qu'est-ce qui devrait exister pour qu'il n'ait pas à réfléchir ?

## Définition de terminé

- [ ] Le fichier `catalogue.csv` d'origine est récupéré depuis S3.
- [ ] `commandes.csv` est relu depuis le volume restauré.
- [ ] RTO et RPO mesurés sont notés dans `docs/03-resilience.md`.
- [ ] Le nettoyage est fait, et `tag-audit.sh` ne montre plus rien du TP11.

## Approfondissements

- **B1** : automatise la sauvegarde avec une politique **Data Lifecycle Manager** ou un plan **AWS Backup** (un snapshot par heure, 24 conservés). Quel RPO obtiens-tu ?
- **B2** : copie le snapshot vers `us-west-2` (`aws ec2 copy-snapshot`). À quel scénario de panne cela répond-il ?
- **B3** : écris la procédure de restauration en dix lignes, comme un runbook, et fais-la dérouler par un équipier sans l'aider.

## Nettoyage

Les volumes, le snapshot et le bucket ont été créés à la main : `terraform destroy` ne les connaît pas. Le script s'occupe de tout, y compris de l'ancien volume détaché, qui continue d'être facturé tant qu'il existe :

```bash
./cleanup.sh
rm -f ../catalogue.csv ../restaure.csv catalogue.csv restaure.csv
```
