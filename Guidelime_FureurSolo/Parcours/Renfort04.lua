local _, addon = ...
addon.EnregistrerGuide([=[
[N 18-23 Renfort à Sombrivage]
[D Rattrapage limité des Bigobox et entraînement supplémentaire. Les quêtes Mathystra Relics, Swelling Forces et Holy Diver sont désormais faites et rendues dans le parcours principal 20–21.]
[GA Human,Warrior,Forever]
[NX 23-27 Bois de la Pénombre et Paluns]
[GG OFF][GL OFF]
Ce chapitre sert uniquement aux personnages ayant quitté le premier Sombrivage sans terminer une Bigobox ou ayant besoin d'un peu d'expérience. **N'ouvre pas ce renfort pour Holy Diver, Mathystra Relics ou Swelling Forces : leur boucle complète et leurs rendus figurent déjà dans « 20-21 Retour à Sombrivage et échouages ».** [LI 20-21 Retour à Sombrivage et échouages]
[OC][A IT5413>5]Pour un personnage ayant conservé « Bigobox 323 » (1002) : avec les six crocs, rends la quête à la console près du pont nord (51.3,24.6), pendant ton passage vers la Bondissante [G51.3,24.6,12 Darkshore]. [QT1002]--OnLoad,OnStepUpdate>>VerifierBigobox323,rendu
[OC][A IT6948<0]Prends alors « Bigobox 525 » (1003) à cette même console, à condition d'avoir rendu 323 et de ne pas déjà l'avoir faite [L51.3,24.6 Darkshore]. [QA1003]--OnLoad,OnStepUpdate>>VerifierPriseBigobox525
[OC][A IT5414<4]En redescendant au sud, complète les quatre *Grizzled Scalps* de « Bigobox 525 » sur les ours gris isolés autour de 42.4,82.4 [L42.4,82.4 Darkshore]. N'affronte pas un groupe entier [QC1003]--OnLoad,OnStepUpdate>>VerifierBigobox525,collecte
[OC][A IT5414>3]Rends « Bigobox 525 » à la console près de la clôture (41.4,80.6) pour récupérer la sacoche de 8 places [G41.4,80.6,12 Darkshore]. [QT1003]--OnLoad,OnStepUpdate>>VerifierBigobox525,rendu
Pour compléter la barre d'expérience, privilégie les ennemis verts que tu peux isoler sur les routes de Sombrivage. Reprends ensuite le parcours principal au niveau de progression où tu t'es arrêté ; ne refais pas les quêtes de la boucle nord déjà terminées [LI 20-21 Retour à Sombrivage et échouages].
]=], "Fureur solo - Forever")
