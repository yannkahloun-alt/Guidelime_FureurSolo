# Fureur solo pour GuideLime

Guide de progression du niveau 1 au niveau 60 sur WoW Forever, pour un guerrier humain de l’Alliance qui joue Fureur ambidextre en solo. Il comprend quatorze chapitres, quatre circuits de renfort et deux carnets pour l’ingénierie du guerrier et les crafts de son forgeron.

Le parcours privilégie les chasses à compteur fixe sur des ennemis verts, les livraisons et les objets à emplacement connu. Les boucles facultatives indiquent ce que débloque un prérequis gris ou une collecte longue. Pour Dunston, par exemple, le guide explique le détour des peaux de lions avant de proposer la masse.

## Installation

1. Installe GuideLime et Questie pour WoW Forever, puis ferme le jeu.
2. Copie le dossier `Guidelime_FureurSolo` dans `World of Warcraft/_forever_/Interface/AddOns/`. Le fichier `Guidelime_FureurSolo.toc` doit se trouver directement dans ce dossier.
3. Relance WoW, ouvre `/lime` et sélectionne « Fureur solo - Forever ».

## Commandes en jeu

| Commande | Usage |
| --- | --- |
| `/armesfury` | Compare tes deux armes portées aux armes de forge et aux récompenses de Riverglades. |
| `/quetesfury` | Montre les quêtes à rendre en priorité, les remises d’un autre chapitre et les anciennes remises des quêtes retirées encore en journal. |
| `/quetesfury 237` | Consulte la couleur actuelle et la remise d’une quête précise. Remplace 237 par son identifiant. |
| `/quetesfury tout` | Liste les remises des quêtes du parcours que tu portes. |
| `/sacguide` | Affiche les objets de quête suivis que tu peux retirer de tes sacs et les quantités. |
| `/retourfury` | Signale une étape avec sa ligne, ses quêtes et une note facultative. |
| `/retourfury export` | Copie les retours enregistrés sur ce personnage. |

Les fichiers Lua et le manifeste se trouvent dans [Guidelime_FureurSolo](Guidelime_FureurSolo/). Le [mode d’emploi](Guidelime_FureurSolo/Lire-moi.txt) détaille les commandes et le parcours.


## Vérification du parcours

Depuis la racine du dépôt, exécute `python3 tools/audit_route.py`. L’audit parcourt les liens entre chapitres et les détours, contrôle les prises et remises dans l’ordre de jeu, puis les prérequis positifs (tous nécessaires ou au moins un) du jeu de données Forever. Il rejoue chaque chemin avec les étapes facultatives, puis avec les seules étapes obligatoires. Dans la version 1.2.0, ce contrôle couvre 302 quêtes et 16 combinaisons de détours.

L’option `--show-forecasts` signale les remises qui pourraient devenir grises vers la borne haute d’un chapitre selon le barème historique. En jeu, `/quetesfury` consulte la couleur de la quête pour le personnage courant quand le client la fournit.
