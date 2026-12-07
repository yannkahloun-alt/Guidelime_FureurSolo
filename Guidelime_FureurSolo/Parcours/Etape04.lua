local _, addon = ...
addon.EnregistrerGuide([=[
[N 20-21 Retour à Sombrivage et échouages]
[D Passage à Hurlevent pour Ambidextrie, puis Auberdine : rendre Making Do et récupérer les sept échouages reportés. Aucune obligation de rejouer les Ruines de Lordaeron.]
[GA Human,Warrior,Forever]
[NX 20-22 Les Mortemines]
[GG OFF][GL OFF]
Ce chapitre commence normalement à la colline des Sentinelles, après le vol depuis Sombre-Comté. Si tu as déjà terminé les Mortemines et rendu leurs quêtes à Hurlevent, saute simplement le vol ci-dessous. Si tu es encore niveau 19, gagne les derniers points d'expérience sur des ennemis faciles avant de partir à Sombrivage. Les Ruines de Lordaeron restent facultatives. [XP20]
[O]Depuis la colline des Sentinelles, ouvre la carte des vols chez Thor et prends le griffon pour Hurlevent ; GuideLime peut choisir automatiquement Stormwind. Si tu es déjà à Hurlevent après les Mortemines, ne prends pas ce trajet [L56.5,52.6 Westfall][F Stormwind][C].
[O]Si « Look to the Stars » (174) est encore en cours parce qu'Herble n'avait pas de *Tube en bronze*, profite de ce passage à Hurlevent pour en acheter un à l'HV ou en fabriquer un si tu as Ingénierie 105 (2 barres de bronze et 1 catalyseur léger). Garde-le pour Viktori lors du prochain passage à Sombre-Comté, sans y retourner exprès. [L62.5,30.5 Stormwind City][C]
Chez Ilsa Corbin, en Vieille ville [G80.4,59.8,12 Stormwind City], apprends *Ambidextrie* et équipe ta deuxième arme à une main. Garde ton bouclier pour tanker ou interrompre. Si tu connais déjà la technique, coche cette étape. [T]
Au Parc, près du puits de lune [G36.2,67.6,15 Stormwind City], prends « La dépravation au loin » chez Argos Nightwhisper. S’il manque au Parc, cherche-le aussi sur le quai d’Auberdine en gagnant le port. Si tu as déjà commencé « Recherches sur la corruption », passe le courrier et son rendu. [QA3765]
Au port de Hurlevent, prends le bateau pour *Auberdine* [G21.8,56.9,15 Stormwind City]. [C]
À Auberdine, quitte la jetée et porte le message d’Argos à son frère *Gershala Nightwhisper* [G38.4,43.0,12 Darkshore]. Laisse la suite pour Brassenoire. [QT3765]
Avant de reprendre le bateau, rapporte « Making Do » à Thundris [G37.4,40.1,12 Darkshore]. Récupère la *Shipwright’s Satchel*, une sacoche de composants. [QT97926]
Avant de rentrer à Hurlevent, profite de ton niveau 20 pour un seul circuit des créatures échouées laissées à Sombrivage. Tu rendras les échantillons ensemble à Gwennyth. Évite les groupes de murlocs, même à ce niveau. [C]
[OC][A IT5413<6]Avant de remonter vers les plages du nord, chasse les *Traquelunes* isolés dans les clairières à l’est d’Auberdine vers [L46.0,54.0 Darkshore]. Si « Bigobox 323 » est en cours, achève les six crocs ici pour profiter du passage près de la console nord. [QC1002]--OnLoad,OnStepUpdate>>VerifierBigobox323,collecte
Remonte au nord-est d’Auberdine jusqu’à la tortue échouée sur la grève [G44.2,20.7,16 Darkshore]. Ouvre-la et prends la boîte à rapporter à Gwennyth. [QA4725]
Plus au nord-est, longe la côte jusqu’à l’autre tortue échouée [G53.1,18.1,16 Darkshore]. Prends ses restes pour Gwennyth. [QA4727]
[OC][A IT5413>5]Si « Bigobox 323 » est terminée et pas encore rendue, fais le détour maintenant à la console près du pont nord [G51.3,24.6,12 Darkshore]. Les six crocs valident le rendu ; ne prends pas « Bigobox 525 ». [QT1002]--OnLoad,OnStepUpdate>>VerifierBigobox323,rendu
Descends le long de la côte vers le sud d’Auberdine. Près des outils et de la brouette, fouille la créature échouée [G36.0,70.9,14 Darkshore] et prends ses os. [QA4728]
Plus au sud, à la lisière du camp murloc, récupère les os de la carcasse [G32.7,80.8,14 Darkshore]. Attire les ennemis un par un et renonce au détour si la zone est occupée par plusieurs murlocs. [QA4730]
Sur la plage au sud, examine la tortue et la boîte marquée [G31.7,83.7,14 Darkshore] pour prendre la livraison de Gwennyth. [QA4731]
Quelques pas plus au sud, fouille la tortue échouée [G31.3,85.6,14 Darkshore]. Prends ses restes. [QA4732]
Dans la petite anse rocheuse de la côte crépusculaire, approche la dernière grande créature échouée [G31.3,87.4,14 Darkshore]. Écarte les murlocs avant de prendre ses os. [QA4733]
Retourne vers Auberdine par la route ou la plage sûre, sans traverser les camps de murlocs. À Gwennyth Bly’Leggonde près des hippogriffes, rends d’abord la boîte de la tortue nord [G36.6,45.6,12 Darkshore]. [QT4725]
Remets-lui les restes de la deuxième tortue du nord [G36.6,45.6,12 Darkshore]. [QT4727]
Donne-lui les os de la carcasse à la brouette [G36.6,45.6,12 Darkshore]. [QT4728]
Rends les os de la carcasse située près du camp murloc [G36.6,45.6,12 Darkshore]. [QT4730]
Rends la boîte marquée trouvée près de la tortue du sud [G36.6,45.6,12 Darkshore]. [QT4731]
Remets-lui les restes de la tortue voisine [G36.6,45.6,12 Darkshore]. [QT4732]
Rends les derniers os de la côte crépusculaire [G36.6,45.6,12 Darkshore]. [QT4733]
Après le dernier rendu chez Gwennyth, retourne à Hurlevent avec ta pierre de foyer [H][C]. Si elle recharge, prends le bateau pour le port de Hurlevent depuis Auberdine [L30.5,40.9 Darkshore]. Garde ton foyer lié à Hurlevent.
[O]Si tu as déjà fait les *Mortemines* directement après le chapitre 18–20, ne les refais pas : rejoins maintenant « 21-23 Sombre-Comté » [LI 21-23 Sombre-Comté].
Sinon, poursuis maintenant par les *Mortemines* avec ton groupe de cinq. Les Ruines de Lordaeron sont un autre donjon et ne remplacent pas cette sortie.
]=], "Fureur solo - Forever")
