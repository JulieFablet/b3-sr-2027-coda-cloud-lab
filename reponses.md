# TP2 - Réponses

1. L'association subnet ↔ route table est faite par `aws_route_table_association`.
   Une association ne relie qu'un seul subnet à une route table : comme il y a
   2 subnets publics (un par AZ), le `count` crée 2 associations.

2. `cidrsubnet("10.10.0.0/16", 8, 11)` ajoute 8 bits au masque (/16 → /24) et
   prend le sous-réseau n°11 : `10.10.11.0/24` (2e subnet privé, 2e AZ).

3. Le Learner Lab interdit de créer des rôles IAM. On utilise donc
   `LabInstanceProfile` (qui contient `LabRole`), fourni par AWS Academy.