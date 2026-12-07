local _, addon = ...
addon.EnregistrerGuide([=[
[N 12-14 Sombrivage]
[D Depuis le Loch, repasse à Hurlevent pour ton entraînement et embarque à destination d’Auberdine. Fais le premier circuit de Sombrivage avant de rentrer à Hurlevent.]
[GA Human,Warrior,Forever]
[NX 14-15 Haggard et la marche de l’Ouest]
[GG OFF][GL OFF]
Depuis la station d’Algaz, prends ta pierre pour rentrer à la Rose dorée à Hurlevent [G60.4,75.3,15 Stormwind City][H][C]. Si elle recharge, reprends le griffon de Thelsamar pour Forgefer puis le tram. Si tu arrives à Comté-de-l’Or, remonte à pied jusqu’à Hurlevent.
À ton retour du Loch, passe chez Catherine Leland, au canal du quartier commerçant [G55.1,69.8,12 Stormwind City]. Achète une *Verroterie brillante* pour le pêcheur du port. [CI6529,1 -]
Chez Catherine, achète aussi trois *Asticots* (Nightcrawlers) pour le même pêcheur [G55.1,69.8,12 Stormwind City]. [CI6530,3 -]
En Vieille ville, ouvre l’entraînement d’Ilsa Corbin au centre de commandement [G80.4,59.8,12 Stormwind City]. Si tu connais déjà les trois techniques du niveau 12, coche cette étape. [T]
[OC]Chez Ilsa, apprends *Fulgurance*, *Cri de guerre rang 2* et *Coup de bouclier* (10 pièces d’argent chacun avant remise). Avec ton bouclier équipé, le dernier interrompt les sorts.
Au quartier des Nains, apporte la commande de Foudrepique à Furen Barbe-longue [G64.6,37.2,12 Stormwind City]. Si tu as encore une initiation de Sam prête, Gelman et Fée sont tout près. [QT1338]
[OC][A IT6948<0]Après Furen, prends « Business in Auberdine » chez Borgus Steelhand, à la forge du quartier des Nains [L59.4,34.3 Stormwind City]. Il veut des nouvelles de son frère. [QA97894]--OnLoad,OnStepUpdate>>VerifierLivraisonAuberdine,prise
Au port de Hurlevent, prends la commande d’appâts de Gilbert Gray [G26.2,47.1,12 Stormwind City]. [QA95065]
Remets-lui la verroterie et les trois appâts sur place [G26.2,47.1,12 Stormwind City]. [QT95065]
Au port de Hurlevent, attends le bateau d’Auberdine au quai sud-ouest [G21.8,56.9,18 Stormwind City][C]. Monte à bord et reste dessus jusqu’au quai de Sombrivage. Garde ta pierre liée à Hurlevent pour le retour.
Sur le ponton d’Auberdine, prends « Un amour éternel » chez Cerellean Blanchegriffe [G35.7,43.7,12 Darkshore]. Il veut le pendentif d’Anaya Coursaurore. Continue vers l’auberge pour trouver Wizbang à l’étage. [QA963]
[OC]À l’étage de l’auberge, prends « Bigobox 827 » chez Wizbang Cranktoggle [G37.0,44.1,12 Darkshore] si tu veux profiter des crabes de la plage. Il demande six pattes de clampant. [QA983]
À côté des hippogriffes, Gwennyth Bly’Leggonde veut un os de la créature échouée au sud du village [G36.6,45.6,12 Darkshore]. [QA3524]
À quelques pas de Gwennyth, parle à Caylais, le maître des hippogriffes [G36.3,45.6,12 Darkshore], pour débloquer le vol d’Auberdine. [P Auberdine]
Lis l’avis de recherche près de l’auberge et prends celui de *Jai’vhanel*, la chouette noire [G37.2,44.2,12 Darkshore]. Tu la chercheras au passage des tablettes d’Ameth’Aran. [QA98025]
Près du puits de lune, la sentinelle Glynda Nal’Shea te demande d’examiner un cristal rouge [G37.7,43.4,12 Darkshore]. [QA4811]
Dans la partie est d’Auberdine, prends le piège de Tharnariun pour capturer un ours malade [G38.8,43.4,12 Darkshore]. [QA2118]
À quelques pas, Terenthis te demande de repérer le camp des furbolgs [G39.4,43.5,12 Darkshore]. [QA984]
[O][A IT6948<0]En allant de Terenthis à Thundris, parle à Gorbold Steelhand pour rendre « Business in Auberdine » [L38.1,41.2 Darkshore]. Garde la visite des deux épaves pour plus tard. [QT97894]--OnLoad,OnStepUpdate>>VerifierLivraisonAuberdine,rendu
Au nord du village, prends l’enquête sur Bashal’Aran chez Thundris [G37.4,40.1,12 Darkshore]. [QA954]
Avant de quitter Thundris, prends aussi « Les outils des Bien-nés » [G37.4,40.1,12 Darkshore]. Ramasse les reliques sur les fantômes en allant d’une tablette à l’autre à Ameth’Aran. Si tu croises Anaya en chemin, tue-la et prends son pendentif. [QA958]
Chez Thundris, prends « Expanding Horizons » pour Baros Alexston à Hurlevent [G37.4,40.1,12 Darkshore]. Niveau 13 minimum ; si tu es encore 12, finis ton niveau avant le dernier passage chez Thundris. [QA97914]
[OC][A IT5385<6]En allant vers la créature échouée, tue les *clampants des marées pygmées* que tu croises sur la plage [L35.9,48.3 Darkshore]. Ramasse leurs pattes. Si tu en as moins de six à la carcasse, poursuis la reconnaissance des furbolgs. [QC983]--OnLoad,OnStepUpdate>>VerifierBigobox,collecte
Sors par la plage au sud d’Auberdine. Écarte le murloc le plus proche et fouille la grande créature échouée au bord de l’eau pour son os [G36.4,50.9,12 Darkshore]. [QC3524]
De la grève, remonte vers les arbres à l’est. Approche le camp des furbolgs Noirbois jusqu’à ce que la reconnaissance des furbolgs se valide [G39.0,54.1,25 Darkshore]. [QC984]
Contourne le camp par le nord et gagne le pied de la montagne à l’est d’Auberdine. Approche-toi du grand cristal rouge jusqu’à sa découverte [G47.3,48.7,15 Darkshore]. [QC4811]
Remonte vers le nord et entre dans Bashal’Aran par l’ouest. Dans la lueur bleue, parle à Asterion [G44.2,36.3,12 Darkshore]. [QT954]
Reparle à Asterion sur place [G44.2,36.3,12 Darkshore]. Prends la suite de « Bashal’Aran » pour pouvoir récupérer les boucles d’oreille. [QA955]
Dans les ruines juste au sud-est d’Asterion [G45.4,37.9,40 Darkshore], tue les *Grells sauvages* et les *Fées viles* pour ramasser huit boucles d’oreille de grell. Garde les satyres pour la prochaine quête. [QC955]
Rapporte les huit boucles d’oreille à Asterion dans la lueur bleue [G44.2,36.3,12 Darkshore]. [QT955]
Chez Asterion [G44.2,36.3,12 Darkshore], prends la suite de « Bashal’Aran ». Cette fois, il te demande un sceau. [QA956]
Cherche les *satyres Deth’ryll* dans les ruines au sud-est [G45.4,39.7,35 Darkshore]. Attire-les un par un et fouille-les jusqu’à obtenir le sceau. [QC956]
Rends le sceau à Asterion [G44.2,36.3,12 Darkshore]. Laisse-lui la suite qui mène à la flamme d’Ameth’Aran et pars chercher l’ours au nord. [QT956]
Un peu au nord des ruines, trouve un *ours des chardons enragé* isolé [G44.7,33.0,45 Darkshore]. Pose le piège de Tharnariun devant toi, puis attire l’ours dans sa lueur sans le tuer. Une fois la capture validée dans ton journal, tu peux continuer même si l’ours disparaît. [UI7586 -][QC2118]
Au retour à Auberdine, rends la quête de capture à Tharnariun, à l’est du village [G38.8,43.4,12 Darkshore]. [QT2118]
Prends sa deuxième mission [G38.8,43.4,12 Darkshore]. Elle demande vingt ours enragés. Tue ceux que tu croises pendant les deux prochaines boucles et garde le reste pour la fin. [QA2138]
Rends la reconnaissance du camp à Terenthis [G39.4,43.5,12 Darkshore]. [QT984]
Chez Terenthis, prends la chasse aux guides et aux messagers du vent Noirbois [G39.4,43.5,12 Darkshore]. Tu les retrouveras sur le chemin des tablettes. [QA985]
Prends aussi son message pour Thundris dans le même village [G39.4,43.5,12 Darkshore]. [QA4761]
Porte le message à Thundris au nord d’Auberdine [G37.4,40.1,12 Darkshore]. [QT4761]
Prends chez lui la fiole vide pour la Bondissante [G37.4,40.1,12 Darkshore]. [QA4762]
Reviens vers le pont de l’auberge. Rends la découverte du cristal à Glynda [G37.7,43.4,12 Darkshore]. [QT4811]
Prends son tube à essai [G37.7,43.4,12 Darkshore]. Tu rapporteras l’eau au cristal pendant la sortie vers Ameth’Aran. [QA4812]
Au puits de lune juste au sud de Glynda, utilise son tube vide au bord de l’eau [G37.8,44.0,10 Darkshore]. Garde le tube rempli. [UI14338 -][QC4812]
[O][A IT5385>5]Avec les six pattes, actionne la *Bigobox 827* dans l’herbe au bord de la plage, juste au sud de Gwennyth [L36.6,46.3 Darkshore]. Si tu les as réunies plus tard, la console se trouve aussi sur ton dernier retour par la côte sud. [QT983]--OnLoad,OnStepUpdate>>VerifierBigobox,rendu
[O][A IT6948<0]Sur cette même console, prends « Bigobox 411 » [L36.6,46.3 Darkshore]. Tu peux récupérer les trois yeux de batteur après avoir fouillé la tortue, puis sur la côte nord. [QA1001]--OnLoad,OnStepUpdate>>VerifierPriseBigobox411
Près des hippogriffes, donne l’os de la plage à Gwennyth [G36.6,45.6,12 Darkshore]. [QT3524]
Prends sa recherche des restes d’une tortue marine [G36.6,45.6,12 Darkshore]. [QA4681]
Suis le grand ponton vers la mer, puis sa branche sud. Depuis le bout de cette branche, nage vers le sud-ouest et plonge sur le squelette de tortue [G31.8,46.3,12 Darkshore]. Fouille-le et remonte respirer. [QC4681]
[OC][A IT5412<3]Une fois la tortue fouillée, chasse les *Batteurs de Sombrivage* sur le retour vers le grand ponton [L32.3,43.2 Darkshore]. Ramasse leurs yeux. Vise les niveaux 12 à 14 et laisse les Anciens. Tu auras une deuxième occasion sur la plage nord. [QC1001]--OnLoad,OnStepUpdate>>VerifierBigobox,collecte
Au village, donne les restes à Gwennyth [G36.6,45.6,12 Darkshore]. Tu peux maintenant examiner les deux autres échouages du parcours. [QT4681]
Prends la route du nord, puis rejoins la plage au nord-est d’Auberdine. Examine la grande carcasse sur le sable [G41.9,31.5,12 Darkshore] pour prendre son os et sa quête. [QA4723]
[OC][A IT5412<3]Il te manque encore des yeux. Depuis la carcasse, les *Batteurs de Sombrivage* nagent au large vers [L39.7,29.8 Darkshore]. Si tu veux finir la Bigobox, prends les derniers yeux ici. Si la plage est déjà vidée, tu peux abandonner la quête avant de remonter la rivière.--OnLoad,OnStepUpdate>>VerifierBigobox,collecte
[OC][A IT5412>2]Avec les trois yeux, longe la plage vers le nord. Dépose-les dans la *Bigobox 411*, la petite console au sol près de l’embouchure de la Bondissante [G42.0,28.6,12 Darkshore]. [QT1001]--OnLoad,OnStepUpdate>>VerifierBigobox,rendu
[O][A IT6948<0]Sur la Bigobox 411, prends « Bigobox 323 » [L42.0,28.6 Darkshore]. Il te faut six crocs de traquelune. Tu peux chasser les félins sur le chemin vers la Bondissante, sans bloquer le parcours si le butin tarde. [QA1002]--OnLoad,OnStepUpdate>>VerifierPriseBigobox323
[OC][A IT5413<6]Sur la route vers la Bondissante, tue les *Traquelunes* de niveau 14–15 isolables vers [L50.2,35.8 Darkshore]. Profite du passage pour récupérer les 6 crocs de la Bigobox 323 **dès ce premier Sombrivage**. Ne provoque pas de combat dangereux et ne farme pas longtemps si le butin tarde ; nous conservons un rattrapage ultérieur. --OnLoad,OnStepUpdate>>VerifierBigobox323,collecte
Rejoins la route et suis-la au nord jusqu’au pont sur la Bondissante. Du pont, suis la rivière vers l’amont jusqu’à la première cascade. Utilise la fiole vide de Thundris dans le bassin au pied de la chute [G50.8,25.6,14 Darkshore]. [UI12350 -][QC4762]
[OC][A IT5413<6]Au retour de la cascade, complète si possible les crocs sur les *Traquelunes* isolés vers [L50.2,35.8 Darkshore]. À ton niveau 13–14, évite les groupes et ne bloque pas le trajet sur les derniers drops [QC1002]--OnLoad,OnStepUpdate>>VerifierBigobox323,collecte
[OC][A IT5413>5]**Bigobox 323 (niveau de quête 14) :** avec tes six crocs, rends-les maintenant à la console près du pont nord [G51.3,24.6,12 Darkshore]. Fais-le **avant de quitter la Bondissante**, tant que nous sommes juste à côté [QT1002]--OnLoad,OnStepUpdate>>VerifierBigobox323,rendu
[OC][A IT6948<0]**Prends immédiatement « Bigobox 525 » (1003, niveau de quête 16)** à la même console 323 [L51.3,24.6 Darkshore]. Elle demande 4 *Grizzled Scalps* sur les ours gris niveau 16–17 de la côte sud (vers 40,76). Nous tenterons les ours uniquement si leur niveau et le combat sont sûrs, sinon conserve la quête pour notre retour [QA1003]--OnLoad,OnStepUpdate>>VerifierPriseBigobox525
Sur le chemin du retour, chasse les ours des chardons *enragés* isolés dans les clairières au sud-ouest de la cascade [L46.8,34.4 Darkshore]. À Auberdine, donne l’échantillon de la Bondissante à Thundris [G37.4,40.1,12 Darkshore]. [QT4762]
Rends l’os de la plage nord à Gwennyth près des hippogriffes [G36.6,45.6,12 Darkshore]. [QT4723]
Avec le tube rempli, rejoins le cristal rouge contre la montagne et interagis avec lui [G47.3,48.7,12 Darkshore]. [QT4812]
Examine les fragments dans le cristal et prends le rapport pour Glynda [G47.3,48.7,12 Darkshore]. [QA4813]
Redescends vers le sud-ouest jusqu’au camp déjà repéré. Depuis sa lisière, tue huit guides Noirbois [G39.3,53.7,40 Darkshore]. Les cinq messagers du vent Noirbois du même camp comptent aussi. [QC985,1]
Finis les cinq messagers du vent Noirbois en attirant les lanceurs un par un derrière un arbre [G39.9,55.5,40 Darkshore]. [QC985,2]
Au sud du camp, retrouve la sentinelle Tysha sur la route, à l’ouest des ruines d’Ameth’Aran. Elle t’envoie lire deux tablettes [G40.3,59.7,12 Darkshore]. [QA953]
Dans la partie nord-est des ruines, lis la première tablette qui raconte l’histoire d’Ameth’Aran [G43.3,58.7,10 Darkshore]. [QC953,1]
À la lisière des ruines, cherche la grande chouette noire *Jai’vhanel* qui patrouille le long de la montagne [G44.2,58.3,55 Darkshore]. Écarte les petites chouettes, tue Jai’vhanel et prends sa plume. Si elle vient d’être tuée, lis la tablette du sud pendant que tu attends son retour. [QC98025]
Dans la partie sud-est des ruines, lis la tablette de la chute d’Ameth’Aran [G42.7,63.1,10 Darkshore]. [QC953,2]
Cherche *Anaya Coursaurore* (Anaya Dawnrunner) parmi les ruines autour de [G41.8,60.7,65 Darkshore]. C’est un fantôme non élite de niveau 16. Attire-la à l’écart des autres esprits et récupère son *pendentif*. Si le combat est orange pour toi, groupe-toi sur place. [QC963]
En dernier, termine « Les outils des Bien-nés » : ramasse les *sept reliques* restantes sur les esprits d’Ameth’Aran [G42.2,61.2,45 Darkshore]. Les tablettes, la chouette Jai’vhanel et Anaya sont déjà traitées : tu peux maintenant farmer le butin sans quitter les ruines. [QC958]
Retourne voir Tysha au bord de la route [G40.3,59.7,12 Darkshore] pour lui rapporter ce que tu as lu. [QT953]
Descends vers la grève. Examine la tortue échouée sur le sable au sud d’Auberdine [G37.1,62.2,12 Darkshore] et prends les restes pour Gwennyth. [QA4722]
[OC][A IT5414<4]**Si « Bigobox 525 » est dans ton journal et que tu es au moins niveau 16**, profite de la descente pour tuer des *Grizzled Thistle Bears* isolés vers [L40.3,75.9 Darkshore] et [L39.2,79.2 Darkshore], afin d'obtenir 4 *Grizzled Scalps*. Un guerrier niveau 13–14 ne doit pas tenter ces ours niveau 16–17 : dans ce cas, saute ce détour et garde 525 pour le retour à Sombrivage [QC1003]--OnLoad,OnStepUpdate>>VerifierBigobox525,collecte
[OC][A IT5414>3]Avec les 4 scalps et uniquement si le combat précédent était sûr, rends « Bigobox 525 » à la console près de la clôture [G41.4,80.6,12 Darkshore]. Tu reçois la **Wizbang's Gunnysack (8 emplacements)** ; remonte ensuite à Auberdine en passant près de la tortue et des ours enragés [QT1003]--OnLoad,OnStepUpdate>>VerifierBigobox525,rendu
Remonte par la bande boisée entre la plage et la route. Termine les vingt ours des chardons *enragés* [G38.7,58.9,60 Darkshore]. Les ours ordinaires ne comptent pas. [QC2138]
De retour à Auberdine, rends les restes de la tortue du sud à Gwennyth [G36.6,45.6,12 Darkshore]. [QT4722]
Près de la jetée, remets le pendentif d’Anaya à Cerellean Blanchegriffe [G35.7,43.7,12 Darkshore]. [QT963]
Près du puits de lune, rapporte les fragments du cristal à Glynda [G37.7,43.4,12 Darkshore]. [QT4813]
Donne aussi la plume de Jai’vhanel à Glynda pour obtenir ta cape [G37.7,43.4,12 Darkshore]. [QT98025]
Rends la chasse aux vingt ours à Tharnariun [G38.8,43.4,12 Darkshore]. [QT2138]
À côté de lui, rends les furbolgs à Terenthis [G39.4,43.5,12 Darkshore]. [QT985]
Avant de prendre ta pierre, retrouve Thundris au nord du village [G37.4,40.1,12 Darkshore] et remets-lui les sept reliques. [QT958]
[O]S’il te manque un peu d’XP pour le niveau 14, chasse les ours ou les félins verts et jaunes isolés dans les bois en bordure de la route sud [L38.7,58.9 Darkshore]. Si tu es encore loin du niveau, poursuis vers Haggard et Sara. [XP14]
[OC][A IT5385<6]Tu as encore « Bigobox 827 » dans ton journal. Si tu veux la finir, les clampants sont sur la plage au sud [L35.9,48.3 Darkshore]. Sinon, tu peux abandonner cette quête dans ton journal avant de prendre ta pierre.--OnLoad,OnStepUpdate>>VerifierBigobox,depart
[OC][A IT5413<6]Si « Bigobox 323 » reste inachevée après ce premier circuit, **ne farme pas** : conserve-la pour le retour nord prévu vers la Bondissante (51.3,24.6). Son rendu puis la prise de 525 y seront encore possibles, sans voyage dédié.--OnLoad,OnStepUpdate>>VerifierBigobox323,collecte
[O]Si tu as déjà pris « Bigobox 525 » mais que les ours niveau 16–17 étaient trop difficiles, garde la quête : notre retour à Sombrivage passe précisément par les ours gris et la console 525 (41.4,80.6). Pas de détour dangereux maintenant [C].
Depuis Auberdine, prends ta pierre pour la Rose dorée à Hurlevent [G60.4,75.3,15 Stormwind City][H][C]. Si elle recharge ou si ton foyer est ailleurs, prends le bateau de Hurlevent au bout du grand ponton [L30.5,40.9 Darkshore]. À la descente du bateau, coche cette étape et rejoins le maître des griffons pour repartir vers Haggard.
]=], "Fureur solo - Forever")
