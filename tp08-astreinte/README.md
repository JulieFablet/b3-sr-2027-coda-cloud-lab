# TP8 - Exercice d'astreinte (jeudi, 15:40 - 17:00)

## Principe

CodaShop est en production, supervisé (TP7). Il est temps de tester l'astreinte en conditions réelles : quelqu'un casse quelque chose, et la personne d'astreinte doit le voir, comprendre et rétablir le service avec ses seuls outils de supervision.

Travail en **binômes au sein de l'équipe** : un « injecteur » et une personne « d'astreinte ».

1. L'astreinte s'éloigne de son poste (2 min). L'injecteur reçoit un **scénario** du formateur (lu sur son téléphone, jamais projeté) et l'applique **dans le compte de l'astreinte**, sur son poste et dans sa console.
2. L'astreinte revient. Chrono lancé. Elle n'a le droit qu'à ses outils de supervision : dashboard, mails d'alerte, CloudTrail, CLI.
3. Le binôme note l'heure de **détection** (le symptôme est correctement énoncé) et l'heure de **rétablissement** (la page CodaShop répond de nouveau via l'ALB). Ces temps servent au post-mortem, pas à un classement.
4. On inverse les rôles avec un nouveau scénario. 2 manches.
5. Chaque binôme rédige un **post-mortem** de 5 lignes dans `docs/04-postmortem.md` du dépôt d'équipe (modèle fourni et rappelé ci-dessous).
6. À 17:00, débrief : les scénarios sont révélés un par un, avec la leçon de chacun.

## Avant de commencer (5 min, chacun dans son compte)

1. Les TP6 et TP7 sont déployés, et l'abonnement SNS est confirmé.
2. Ton adresse IP est à jour, sinon le SSH vers tes instances échouera :

   ```bash
   ./setup.sh --ip && source ~/.coda-env
   cd tp06-haute-dispo && terraform apply
   ```

3. **La vue du client** tourne dans un terminal dédié, que tu gardes visible pendant tout l'exercice. Elle affiche chaque seconde le code HTTP renvoyé par CodaShop : `200` quand tout va bien, `502`, `503` ou `504` en cas d'erreur, `000` si le site ne répond plus du tout.

   ```bash
   cd tp06-haute-dispo
   URL=$(terraform output -raw alb_url)
   while true; do echo "$(date +%T) $(curl -s -o /dev/null -w '%{http_code}' --max-time 2 $URL)"; sleep 1; done
   ```

   La boucle du TP6 (`terraform output -raw watch_command | bash`) reste utile dans un autre terminal : elle montre quelle instance répond, mais elle n'affiche rien en cas d'erreur.

## Les scénarios

8 scénarios de panne, du plus simple au plus retors. L'astreinte ne connaît jamais le scénario avant d'avoir rétabli le service. Certains ne demandent aucune action : savoir le reconnaître et l'expliquer fait partie du métier.

## Pendant l'incident : la posture d'astreinte

- D'abord le **symptôme** (que voit le client ? regarde ta boucle « vue du client »), ensuite la cause.
- Regarder dans l'ordre : alarmes, dashboard, cibles de l'ALB, activité de l'ASG, CloudTrail (« qui a fait quoi ? »), puis les instances.
- Rétablir avant de comprendre finement : `terraform plan` révèle souvent le drift, `terraform apply` le corrige.
- Noter ce qu'on fait et à quelle heure : c'est la matière du post-mortem.

### Et si le système se répare tout seul ?

Certaines pannes sont absorbées par la plateforme. Ton travail change alors de nature : il ne s'agit plus de réparer, mais de le **constater et de l'expliquer**.

1. Énonce le symptôme et l'impact client : y a-t-il eu des erreurs dans la vue du client ? Combien de serveurs sains ?
2. Vérifie que la réparation est en cours : **EC2 > Auto Scaling Groups > Activité**.
3. Décide de ne pas intervenir, et dis-le à voix haute. Agir pendant que le système converge aggrave souvent les choses.
4. Cherche la cause : CloudTrail (« qui a fait quoi ? »), puis les métriques.
5. Prononce la fin de l'incident sur des critères : nombre nominal de serveurs sains, mail « OK » reçu, `terraform plan` qui répond « No changes ».

## Modèle de post-mortem (sans reproche)

- **Résumé** : quoi, quand, impact client.
- **Détection** : comment l'avons-nous su ? En combien de temps ?
- **Cause racine** : les « 5 pourquoi ».
- **Résolution** : ce qui a rétabli le service. En combien de temps ?
- **Actions** : 1 à 3 améliorations concrètes (propriétaire, échéance).

## Définition de terminé

- [ ] Deux manches jouées, les rôles ont été inversés.
- [ ] Un post-mortem par binôme dans `docs/04-postmortem.md`, avec les temps de détection et de rétablissement.
- [ ] La plateforme est de nouveau saine (`terraform plan` : « No changes ») avant le débrief.
