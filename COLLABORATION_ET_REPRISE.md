# Fureur Solo — notre méthode de travail et de reprise

> Document de passation entre conversations. Dernier état vérifié : **7 décembre 2026, version 1.6.55**. Avant toute intervention, vérifier si le dépôt a évolué.

## 1. Ce que nous construisons

**Fureur Solo** est **notre** guide Alliance 1–60 pour **WoW Forever**, intégré au jeu via **GuideLime**. Ce n'est pas le guide TUG : TUG n'est qu'une référence éventuelle. Le personnage ciblé est un **guerrier humain Fureur**, jouant surtout **en solo**, avec deux armes à une main dès que l'ambidextrie est disponible ; l'ingénierie est prévue pour ce guerrier. Le joueur dispose de points Legacy.

**Source de vérité :** [dépôt GitHub](https://github.com/yannkahloun-alt/Guidelime_FureurSolo), branche `main`.

- Dossier de l'addon : **`Guidelime_FureurSolo`** — ne jamais le renommer.
- Fichier d'entrée : **`Guidelime_FureurSolo/Guidelime_FureurSolo.toc`**.
- Titre affiché de l'addon : **`GuideLime - Fureur solo`**.
- Groupe des guides : **`Fureur solo - Forever`**.
- Chapitres : **`Guidelime_FureurSolo/Parcours/*.lua`**.
- Outil d'audit présent dans le dépôt : **`tools/audit_route.py`**.
- **Autre projet, distinct :** CraftTodo Forever (liste de crafts). Ne pas mélanger ses fichiers à Fureur Solo.

Attention : le `README.md` et certaines notices historiques décrivent parfois **d'anciens parcours**. En cas de divergence, lire les fichiers Lua actuels sur `main`, puis contrôler les prérequis réels sur WoW Forever.

## 2. Notre philosophie d'optimisation

Nous améliorons le trajet **chapitre par chapitre**, à partir de la partie réellement jouée. L'objectif est une progression **sûre, efficace et agréable**, pas un speedrun ni un nettoyage exhaustif de chaque zone.

1. **Réduire les allers-retours.** Prendre les quêtes au premier passage utile, réaliser plusieurs objectifs sur une même boucle et rendre les quêtes au prochain passage naturel.
2. **Privilégier les objectifs déterministes.** Faire coffres, objets fixes, livraisons et monstres nommés sur le trajet ; récolter les butins aléatoires pendant les autres combats.
3. **Ne pas bloquer sur les drops.** Si un objectif facultatif n'est pas prêt, le conserver pour plus tard plutôt qu'imposer du farming.
4. **Préserver les dépendances.** Vérifier l'ordre prise → objectif → rendu et les chaînes de quêtes qui débloquent les donjons. Ne pas rapprocher deux étapes si un prérequis intermédiaire l'interdit.
5. **Éviter le risque inutile.** Guerrier solo : ennemis verts/jaunes, pulls isolés, pas de packs dangereux ni de détour disproportionné pour une récompense médiocre.
6. **Ne pas proposer d'arme à deux mains** pour l'équipement Fureur prévu. Tenir compte des professions, des récompenses et des trajets déjà prévus.
7. **Optimiser à l'échelle de plusieurs chapitres.** Un report doit être inscrit dans le futur chapitre, pas seulement mentionné oralement.

Une quête « gratuite » sur le chemin est intéressante, mais **sa prise, son objectif et son rendu** doivent être pensés ensemble. Les propositions de quêtes doivent être vérifiées sur **WoW Forever live**, sans supposer que Classic, WoWHead ou le PTR coïncident.

## 3. Comment nous collaborons

Le joueur teste réellement le guide en jeu, relève les oublis et propose des changements concrets : « prends cette quête », « rends-la plus tard », « on passe déjà ici », « ce trajet doit être automatique ».

**Ce que doit faire l'assistant :**

- Quand le joueur **pose une question ou suggère une idée**, examiner le vrai parcours, les niveaux, PNJ, prérequis et trajets ; répondre **fonctionnellement**, avec la recommandation et sa raison.
- Quand il dit **« ajoute », « retire », « fais la modif », « go », « mets à jour l'addon »**, effectuer la modification réelle, sans redemander une validation déjà donnée.
- **Ne pas déverser le code** dans la conversation : le joueur veut savoir *ce qui change en jeu*, pas lire les diffs Lua, sauf demande explicite.
- Être **direct, analytique et sobre**. Signaler les compromis et les incertitudes ; ne pas approuver une idée simplement pour faire plaisir.
- Si une capture montre un problème, **diagnostiquer le chargement, l'étape et la sauvegarde**, pas seulement constater que la ligne existe dans un fichier.
- Ne **jamais** affirmer « testé en jeu » : nous pouvons vérifier la syntaxe, la structure, les quêtes et parfois simuler l'enregistrement, mais **seul le joueur** confirme le fonctionnement dans son client.

**Cas important : GuideLime.** Un vol doit avoir **sa propre étape** avec un marqueur `[F Destination]`, distinct du rendu de quête suivant, afin que GuideLime puisse sélectionner le vol automatiquement si l'option est activée. Éviter les instructions de voyage et de rendu fusionnées sur une seule ligne.

## 4. Procédure obligatoire pour chaque modification

1. **Lire la dernière branche `main`** et le vrai chapitre concerné. Repérer aussi les étapes antérieures et ultérieures liées à la quête. Ne jamais repartir d'un ancien ZIP ni reconstruire le guide à partir d'un résumé.
2. **Vérifier le fonctionnel** : IDs, prérequis, emplacement, niveau, difficulté, rendement, séquence de prise/objectif/rendu, étapes facultatives et vols.
3. **Modifier le minimum de fichiers utiles**, sans perdre les changements déjà validés. Si une étape est déplacée, enlever son ancien doublon et vérifier la suite dans les autres chapitres.
4. **Incrémenter la version** dans le `.toc` et garder un changement traçable.
5. **Contrôler** les fichiers modifiés : syntaxe Lua si possible, tags GuideLime, ordre et unicité des quêtes, liens `[NX]` / `[LI]`, et audit `python3 tools/audit_route.py` si applicable. Toute vérification non exécutée doit être signalée.
6. **Créer un ZIP directement installable**, qui ne contient **qu'un dossier racine `Guidelime_FureurSolo`**, avec le fichier `.toc` de même nom directement dedans. Pas d'enveloppe GitHub, pas de nouveau nom de dossier.
7. **Publier sur GitHub** et comparer les fichiers du ZIP avec ceux du commit (empreintes/SHA). Ne pas déclarer « publié » avant d'avoir la confirmation.
8. **Livrer** un lien vers le ZIP, le lien du commit et un court résumé **des changements fonctionnels** ; préciser que le test réel dans WoW reste à faire.

**Erreurs passées à ne pas reproduire :** changement intempestif du nom de dossier, archive GitHub non installable, étapes présentes dans le code mais absentes du guide chargé, doublons de prise de quête, oubli d'un rendu, vol automatique non reconnu, confusion entre une quête obligatoire et une collecte opportuniste.

## 5. Décisions de parcours à préserver

- **Sombrivage** après le premier Loch Modan ; dans Ameth'Aran, **Tools of the Highborne en dernier** des objectifs locaux. Les **sept échouages dangereux** sont reportés au retour vers le **niveau 20**. Les traquelunes / Bigobox 323 se reprennent conditionnellement.
- **Premier Westfall (14–15)** : collectes opportunistes (*Poor Old Blanchy*, moissonneurs, composants) et objectifs fixes groupés. *Humble Beginnings* : coffre Alexston pendant la **deuxième milice**, rendu chez Baros au prochain passage utile à Hurlevent. La chaîne *The Defias Brotherhood* commence chez Gryan dès la première milice.
- **Pierre de foyer conservée à Hurlevent** pendant le circuit des Sentinelles, et vols GuideLime automatisés avec étapes distinctes.
- **HoT** peut être déjà terminé avant la chaîne *Dungar Longdrink* ; ne pas forcer une deuxième visite du donjon. Les introductions **Gnoarn → Shoni / Bingles** sont déplacées au chapitre du **deuxième Loch Modan**, pas dans HoT.
- **Ruines de Lordaeron** : chapitre **facultatif dès le niveau 15** ; le circuit de retour à Sombrivage vers le niveau 20 reste séparé. Sur la traversée maritime, débloquer le **vol de Menethil** à l'escale, puis reprendre le bateau vers Austrivage.
- **Second Westfall / Carmines (18–20)** : regrouper caisses de Ruisselune → troisième milice → huiles au phare → *The Coastal Menace* facultative → rendus chez Alba et Gryan. Aux Carmines, intégrer *Show of Force* opportunément pendant les gnolls et les chaînes de courriers sans aller-retour dédié.
- **Préparation des Mortemines** : regrouper en un trajet Hurlevent les courriers vers **Mathias Shaw**, les missions **Wilder/Shoni** et la chaîne d'explosifs **Fée → Jasper → Fée**, puis revenir à **Alba et Gryan**. Le **messager Défias (142)** débloque l'**escorte (155)**, qui précède **VanCleef (166)**. Ne pas casser cet ordre.

Ces points décrivent les **décisions de principe**, pas un substitut à la lecture des chapitres Lua.

- **Carmines élites au niveau 25–27** : chapitre facultatif accessible après les quêtes de Sombre-Comté, avant les Paluns. Les quêtes A Baying of Gnolls (124) et Blackrock Blockade (98387) sont reportées depuis le chapitre 18–20 ; six élites et leurs prérequis sont regroupés avec un vrai trajet et des rendus, uniquement avec un groupe. Le chapitre normal 18–20 conserve ses courriers et sa préparation des Mortemines.

- **Escalade Sombre-Comté avant Mortemines (1.6.42)** : à la fin du chapitre 18–20, rendre #145 à Ebonlocke, prendre #146 facultativement, rendre #95161 chez Avette seulement si la quête a été obtenue aux Ruines de Lordaeron. Prendre chez Elaine Carevin les trois courriers (163, 164, 165), plus « The Valor Family » (96139) facultative chez Sirra, puis découvrir [P Darkshire] et prendre [F Stormwind] pour rejoindre Hurlevent. Les prises correspondantes ont été retirées du 21–23, où restent leurs objectifs et rendus. Garder la pierre liée à Hurlevent jusqu'au chapitre 21–23. Proposer le chapitre « 20–22 Les Mortemines » si un groupe est prêt ; sinon suivre le « 20–21 Retour à Sombrivage ». Si les Mortemines sont faites d'abord, revenir ensuite à Sombrivage, sans refaire le donjon. Ne plus répéter les rendus à Sombre-Comté au chapitre 21–23.

- **Look to the Stars et vol de Sombre-Comté (1.6.43)** : la première quête #174 exige un *Tube en bronze* (#4371), et NON un tube en cuivre. Le prendre chez Viktori à Sombre-Comté au niveau 20 minimum. Tenter l'achat sur place chez Herble Baubbletump, ou fabriquer si Ingénierie 105 ; si stock vide, profiter de l'HV au prochain passage normal à Hurlevent. Ne pas camper le marchand. Quand #174 est rendu, prendre #175 (Blind Mary), puis continuer la chaîne avec prudence lors du vrai circuit Duskwood. Vol automatique **Darkshire → Sentinel Hill** juste avant la proposition des Mortemines. Pour le départ à Sombrivage, vol automatique **Sentinel Hill → Stormwind**. L'ordre des chapitres reste libre selon la disponibilité du groupe.

- **Mortemines 1.6.44** : début de chapitre simplifié. Une unique vérification des six quêtes (trois de Hurlevent et trois de Westfall), vol optionnel depuis Hurlevent si le personnage revient de Sombrivage, départ direct depuis les Sentinelles si le personnage vient de Sombre-Comté. Les deux objectifs de Wilder restent avant le portail ; on garde le contrôle de leurs objets après les combats.

- **Mortemines 1.6.45** : après le retour de la tête de VanCleef et des bandanas aux Sentinelles, le vol vers Hurlevent est une étape autonome `[F Stormwind]` depuis Thor. Les rendus à Hurlevent se font **Wilder à la taverne (#168 puis #167)** avant **Shoni (#2040)**. Éviter de fusionner le vol avec le rendu de Shoni.

- **Mortemines 1.6.46** : après le rendu de « The Unsent Letter » (#373) à Baros, prendre immédiatement « Bazil Thredd » (#389) au même PNJ ; puis rendre #389 à Thelwater devant la Prison, sans entrer dans le donjon. Prendre « The Stockade Riots » (#391) facultativement si l'on prévoit une sortie Prison plus tard. Lors du retour à Hurlevent, faire Wilder → Shoni → éventuellement HV (tube bronze) → Baros → Thelwater.

- **Sombrivage 1.6.47** : le chapitre « 20-21 Retour à Sombrivage et échouages » regroupe dix quêtes nouvelles en deux boucles. La boucle nord (les deux navires, deux échouages, Althalaxx 965→966→967, Cave Mushrooms 947, Blackwood Corrupted 4763, Tharnariun's Hope 2139) se termine par 5 peaux de traquelune sur les matriarches au retour : rendre A Lost Master 986 et prendre 993 **avant** la descente du sud. La boucle sud (Murkdeep 4740, cinq échouages, prospecteur 729→731, Volcor 993) passe ensuite en Orneval rendre 967 à Delgren, découvre le griffon d'Astranaar et retourne à Auberdine pour grouper les rendus. Researching the Corruption 1275 est à prendre à Auberdine après 3765 et à faire en groupe dans Brassenoire plus tard. Unrequited Love 98461 est à prendre chez Hollee et à rendre chez Tarrel à Menethil pendant 23–27. La suite du prospecteur (#741 Darnassus → #942 Menethil → #943 fossiles) est facultative si le déplacement n'est pas rentable. Le chapitre Renfort04 ne doit pas répéter 947/965/966/967 ; il garde la suite Onu facultative.

- **Trek to Ashenvale 1.6.48** : la quête #990 (Selarin, 39.3,43.5 Sombrivage) exige d'avoir terminé l'une des deux évasions de Volcor (#995 Stealth ou #994 Force). Notre itinéraire choisit la **fuite furtive #995** au niveau 20, après le rendu de #993 à Volcor ; elle est rendue à Terenthis au retour déjà prévu à Auberdine. Prendre alors #990 chez Selarin à côté. Si le griffon d'Astranaar a été découvert lors du passage Maestra→Astranaar, voler Auberdine → Astranaar et rendre #990 à Raene (36.6,49.6), puis pierre de foyer pour Hurlevent ; sinon, garder #990 pour le passage en renfort à Orneval, sans marche supplémentaire imposée. L'évasion par la force est exclusive de la fuite furtive. Ne pas ajouter #990 avant le rendu de #995/#994.

- **Glaive et Therylune (1.6.49)** : dans la boucle sud du chapitre « 20–21 Retour à Sombrivage », rendre #948 chez Onu puis prendre #944, utiliser la fiole au Glaive (38.6,86.2), faire #949 au tome et prendre #950. Sur le même camp, #98042 (œil des sectateurs) est facultative et se rend à Thundris à Auberdine. Juste à côté, escorter la dryade **Therylune** (#945) vers 40.5,87.1 ; rendre à sa sœur **Therysil** au sanctuaire d'Aessina (22.6,51.9 Ashenvale) en traversant Orneval vers Astranaar. Après la dryade, faire **Volcor** : rendre #993, prendre immédiatement l'évasion furtive #995 (ne pas combiner avec #994), attendre la validation près de la grotte. Repasser à Onu rendre #950 avant Orneval. La défense d'Aynasha (#5713) peut être réalisée sur la route et rendue à Onaeya à Maestra. Le chapitre de renfort ne double plus les étapes 944/949/950, conservant seulement Mathystra 951 facultative.

- **Sombrivage 1.6.50** : après le Glaive et l'escorte de Therylune, rendre « Return to Onu » (#950) au Bosquet des Anciens **avant** d'aller à la grotte de Volcor. L'enchaînement final est Therylune → Onu → Volcor (#993 puis #995) → frontière d'Orneval. Cela évite de remonter du repaire de Volcor jusqu'à Onu puis de redescendre à la frontière. Les prérequis, rendus à Auberdine, le griffon d'Astranaar et « Trek to Ashenvale » (#990) sont inchangés.

- **Sombrivage 1.6.51 — Swelling Forces** : juste après le rendu de « Return to Onu » (#950), prendre facultativement chez Arbal (43.8,76.5) « Swelling Forces » (#98013, 12 Stormscale Myrmidons, 8 Sorceresses, 6 Warriors), mais **ne pas repartir au nord pendant la boucle sud**. Le chapitre facultatif « 18–23 Renfort à Sombrivage » propose de combiner les 26 nagas avec « Mathystra Relics » (#951) dans **une seule** boucle nord, puis de rendre #951 chez Onu et #98013 chez Arbal sur le même retour au Bosquet. Si le renfort n'est pas nécessaire au niveau réel du joueur, laisser cette quête facultative en attente sans farming forcé.

- **Donjons facultatifs 1.6.52 — Brassenoire et Prison** : deux chapitres indépendants, « 24-26 Brassenoire facultatif » (Etape04d) et « 26-28 La Prison de Hurlevent facultatif » (Etape06b), ajoutés au .toc. BFD est proposé après le premier 21–23 à Sombre-Comté, ou depuis 23–27 si le groupe se forme plus tard. Préparation BFD : #971 à Forgefer dès 18 pendant le chapitre 18–20 ; #1275 à Auberdine dans le retour à Sombrivage ; #1198/#1199 à Darnassus dans le même détour que le prospecteur si possible ; #1200 dans le donjon chez Thaelrid. Rendus #1275 à Auberdine si complet, #1199 et #1200 à Darnassus, #971 à Forgefer lors d'un passage opportun. Stockades est proposé au retour à Hurlevent à la fin de 27–30, vers 26–28 avec groupe. Préparation : #391 après la chaîne VanCleef (#373→#389) au chapitre Mortemines ; #377 à Sombre-Comté au départ du 23–27 ; #386 chez Berton pendant la branche Carmines élites, sinon rattrapage facultatif au début de la Prison ; #303 ÉLITE à Dun Modr dans le renfort Thandol, puis #378, sans forcer cette branche en solo. #388 (Nikova) et #387 (Thelwater) sont prises à Hurlevent avant l'entrée ; ensuite les objectifs Targorr, Dextren, Kam, Bazil, morts et bandanas. Rendus Stormwind (y compris les suites #392→#393→#350 si #391 terminée), Carmines, Sombre-Comté, Dun Modr facultatif. Ne jamais imposer une deuxième visite si le donjon ou les quêtes sont terminés. La compatibilité réelle en jeu reste à tester.

- **Sombrivage 1.6.53 — Bathran's Hair et Orendil's Cure** : transfert de la chaîne #1010 → #1020 du renfort « 23–27 Orneval » vers le circuit principal « 20–21 Retour à Sombrivage et échouages ». Lors de l'arrivée au poste de Maestra, prendre #1010 chez Orendil Broadleaf (26.4,38.6 Ashenvale), puis faire les cinq plantes à Bathran's Haunt (31.7,23.0) pendant le même trajet nord-est que l'éventuel objectif Althalaxx #970 (31.0,30.9). Revenir chez Orendil rendre #1010 et prendre #1020 ; après l'escorte de Therylune rendue au sanctuaire d'Aessina, rendre #1020 à Pelturas Whitemoon à Astranaar (37.4,51.8), avant le griffon vers Auberdine. Dans Renfort05, supprimer les doublons QA/QC/QT 1010/1020, conserver « Elune's Tear » #1033 (niveau 22) pour la boucle de renfort et un lien de rattrapage si le chapitre principal a été sauté. Les donjons facultatifs BFD et Stockades ajoutés en 1.6.52 restent présents.

- **Maestra 1.6.54 — enchaînement obligatoire + Althalaxx #973** : dans « 20–21 Retour à Sombrivage et échouages », remplacer les étapes [O] de la route principale par des prises/objets/rendus obligatoires : Aynasha #5713 → Onaeya, chez Delgren rendre #967 puis prendre #970, chez Orendil prendre #1010, faire une **seule boucle nord** Ordil'Aran pour la Glowing Soul Gem #970 puis Bathran's Haunt pour cinq plantes #1010, revenir rendre #970 et prendre immédiatement #973 chez Delgren, rendre #1010 et prendre immédiatement « Orendil's Cure » #1020 chez Orendil, rendre Therylune #945 à Therysil (Aessina), découvrir le vol d'Astranaar, rendre #1020 à Pelturas, puis vol autonome [F Auberdine]. La quête #973 (niveau 24, minimum 13) est **prise systématiquement après #970**, mais le combat d'Ilkrud Magthrull (niveau 24, succube et invocation de marcheurs du Vide) est volontairement différé à un niveau approprié (24–26) dans « 23–27 Renfort à Orneval », avec [QC973] au sanctuaire de la Cicatrice ardente (25.3,60.7 Ashenvale) puis [QT973] chez Delgren (26.2,38.7). Le chapitre principal 23–27 renvoie explicitement vers cette suite ; ne pas la perdre si le renfort n'est pas nécessaire pour l'XP. #1140 est une étape ultérieure niveau 28 à traiter séparément. Éviter les doublons QA/QC/QT 970/1010/1020/973. Vérifications de structure et ZIP ne remplacent pas le test du joueur dans le client WoW Forever.

- **Astranaar 1.6.55 — trois prises et un rendu oubliés** : après le rendu de « Orendil's Cure » #1020 chez Pelturas (37.4,51.8 Ashenvale), **prendre immédiatement « Elune's Tear » #1033** (niveau 22, minimum 20), mais garder ses objectifs pour le renfort Orneval. Premier vol autonome [F Auberdine]. Après les rendus d'Auberdine, rendre l'évasion de Volcor #995 à Terenthis puis **prendre « Trek to Ashenvale » #990** chez Selarin. Deuxième vol autonome [F Astranaar], rendre #990 à **Raene** (36.6,49.6), **prendre « Raene's Cleansing » #991** chez elle, puis avant de quitter Astranaar **prendre « The Zoram Strand » #1008** chez **Shindrell Swiftfire** (34.7,48.8), près du griffon. Ne pas aller chercher ses 20 têtes de Wrathtail immédiatement : l'objectif [QC1008] est regroupé avec la côte des nagas à l'entrée de Brassenoire dans Etape04d, et [QT1008] y est prévu à Astranaar si le retour est naturel (ne pas imposer un détour exclusivement pour 1 450 XP). Retirer [QA1033] et [QA991] du renfort 23–27 pour éviter les prises en double ; conserver leurs objectifs et rendus. La pierre reste à Hurlevent pour le retour final ; le trajet alternatif via le vol d'Astranaar et le bateau reste possible. L'ordre des deux vols, prise → objectif → rendu et les liens GuideLime doivent être conservés.

## 6. Reprise dans une nouvelle conversation

**Message de départ conseillé :**

> Nous poursuivons **Fureur Solo** pour **WoW Forever**. Lis d'abord `COLLABORATION_ET_REPRISE.md` dans le dépôt `yannkahloun-alt/Guidelime_FureurSolo`, puis consulte la **dernière branche `main`** et le chapitre Lua concerné. Ne repars pas de TUG et ne renomme jamais le dossier `Guidelime_FureurSolo`. Je veux des optimisations de parcours **fonctionnelles** ; quand je valide une modification, mets à jour l'addon, produis le ZIP installable et pousse le commit GitHub.

**Référence à cette date :** version **1.6.55**, chapitre **18–20 « La Confrérie défias et les Carmines »** en cours d'amélioration ; les vols automatiques vers Hurlevent sont opérationnels via les balises GuideLime. Le courrier « Messenger to Darkshire » (#145) se prend chez Solomon après #144 et se rend **à la fin du chapitre 18–20**, avant les Mortemines ; #146 reste facultative jusqu’à un passage naturel à Comté-du-Lac. Les rendus des Ruines et la découverte du vol Darkshire sont également en fin de 18–20 ; la destination est désormais **Sentinel Hill**, et le Tube en bronze de #174 se vérifie chez Herble durant cette même escale. Le niveau et les quêtes exacts du personnage continuent d'évoluer : partir des informations données dans la nouvelle conversation, **ne pas les inventer**.
