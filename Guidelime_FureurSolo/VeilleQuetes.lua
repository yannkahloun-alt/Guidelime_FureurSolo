local _, addon = ...
local groupe = "Fureur solo - Forever"
local chapitres, remises, ids = {}, {}, {}
local guides = {}
local liaisons, destinations = {}, {}
local dialogue, dernierMessage, recherche

-- Le moteur conserve le texte du guide dès l'enregistrement, avant de charger les étapes.
function addon.IndexerRemises(guide)
    if not guide or guide.group ~= groupe or not guide.text then return end
    local chapitre = guide.name and guide.name:match("^Fureur solo %- Forever (%d+%-%d+ .+)$")
    if not chapitre or chapitres[guide.name] then return end
    chapitres[guide.name] = chapitre
    guides[chapitre] = guide
    local sorties = {}
    liaisons[chapitre] = sorties
    destinations = {}
    for line in guide.text:gmatch("[^\r\n]+") do
        line = line:gsub("%-%-.*$", "")
        for suivant in line:gmatch("%[NX%s+([^%]]+)%]") do sorties[suivant] = true end
        for lien in line:gmatch("%[LI%s+([^%]]+)%]") do
            if lien:find(" Renfort ", 1, true) then sorties[lien] = true end
        end
        for id in line:gmatch("%[QT(%d+)") do
            id = tonumber(id)
            if not remises[id] then
                remises[id] = {}
                ids[#ids + 1] = id
            end
            remises[id][chapitre] = true
        end
    end
end

local function chapitreActif()
    local chapitre = GuidelimeDataChar and chapitres[GuidelimeDataChar.currentGuide]
    if not chapitre then return end
    local _, race = UnitRace("player")
    local _, classe = UnitClass("player")
    if race == "Human" and classe == "WARRIOR" then return chapitre end
end

local function nomQuete(id, titre)
    local nom = titre or (C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id))
    return nom and nom ~= "" and (nom .. " (#" .. id .. ")") or ("Quête #" .. id)
end

-- Deux circuits du même niveau peuvent se suivre. L'ordre vient des boutons
-- de chapitre et des détours proposés à leur sortie.
local function accessibles(depart)
    if destinations[depart] then return destinations[depart] end
    local vus = {}
    local function visiter(nom)
        if vus[nom] then return end
        vus[nom] = true
        for suivant in pairs(liaisons[nom] or {}) do visiter(suivant) end
    end
    visiter(depart)
    destinations[depart] = vus
    return vus
end

local function lieuRemise(id, chapitre)
    if remises[id][chapitre] then return "Remise prévue · " .. chapitre .. "." end
    local avant, apres, renfort = {}, {}, {}
    local suite = accessibles(chapitre)
    for nom in pairs(remises[id]) do
        local detour = nom:find(" Renfort ", 1, true)
        local liste = not suite[nom] and avant or (detour and renfort) or apres
        liste[#liste + 1] = nom
    end
    if #apres > 0 then
        table.sort(apres)
        return "Remise prévue dans le chapitre " .. table.concat(apres, " ou ") .. "."
    end
    if #renfort > 0 then
        table.sort(renfort)
        return "Remise sur un détour facultatif. Prends cette quête seulement si tu suis " .. table.concat(renfort, " ou ") .. "."
    end
    table.sort(avant)
    return "Remise dans un chapitre précédent (" .. table.concat(avant, " ou ") .. "). Aucune remise prévue plus loin sur ton parcours."
end

local function couleurClient(id)
    -- Un ID sans données peut donner une difficulté par défaut. Ne pas en tirer un conseil.
    if HaveQuestData then
        if not HaveQuestData(id) then return nil end
    else
        local titre = C_QuestLog and C_QuestLog.GetTitleForQuestID and C_QuestLog.GetTitleForQuestID(id)
        if not titre or titre == "" then return nil end
    end
    local couleurs = Enum and Enum.RelativeContentDifficulty
    if C_PlayerInfo and C_PlayerInfo.GetContentDifficultyQuestForPlayer and couleurs then
        local d = C_PlayerInfo.GetContentDifficultyQuestForPlayer(id)
        if d ~= nil then
            if d == couleurs.Trivial then return "grise" end
            if d == couleurs.Easy then return "verte" end
            if d == couleurs.Fair then return "jaune" end
            if d == couleurs.Difficult then return "orange" end
            if d == couleurs.Impossible then return "rouge" end
        end
    end
    if C_QuestLog and C_QuestLog.IsQuestTrivial then
        local grise = C_QuestLog.IsQuestTrivial(id)
        if grise == true then return "grise" end
        if grise == false then return "nonGrise" end
    end
end

local function ecartNiveau(id, niveau)
    local objectif = addon.niveauxQuetes and addon.niveauxQuetes[id]
    if objectif and objectif > 0 then return niveau - objectif end
end

local libelles = {
    grise="Grise sur ton personnage.", verte="Verte sur ton personnage.", jaune="Jaune sur ton personnage.",
    orange="Orange sur ton personnage.", rouge="Rouge sur ton personnage.",
    nonGrise="Elle est encore verte ou supérieure. Couleur exacte indisponible."
}

local function risque(id, niveau)
    local couleur = couleurClient(id)
    if couleur == "grise" or couleur == "orange" or couleur == "rouge" then return couleur, libelles[couleur] end
    local ecart = ecartNiveau(id, niveau)
    local plage = C_QuestLog and C_QuestLog.GetTrivialRange and C_QuestLog.GetTrivialRange()
    -- Marge de deux niveaux autour de la plage actuelle du client. La plage peut changer au prochain niveau.
    local alerte = type(plage) == "number" and plage > 0 and math.max(3, plage - 2) or 4
    if ecart and ecart >= alerte then
        local texte = "Tu as " .. ecart .. " niveaux d’avance. Priorise la remise si tu poursuis cette quête."
        return "marge", texte .. " " .. (libelles[couleur] or "Couleur actuelle à vérifier.")
    end
    if not couleur then return "inconnue", "Couleur actuelle indisponible." end
    return couleur, libelles[couleur]
end

local function rendue(id)
    return id and C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(id)
end

local function interet(id, niveau, dejaGrise)
    local objectif = addon.objectifsQuetes and addon.objectifsQuetes[id]
    local gain = addon.deblocagesQuetes and addon.deblocagesQuetes[id]
    if gain then
        if objectif and objectif ~= id and rendue(objectif) then
            return "La quête qui débloque " .. gain .. " est déjà rendue."
        end
        return "À garder pour " .. gain .. "."
    end
    local suite = addon.suitesQuetes and addon.suitesQuetes[id]
    if suite then
        local terminee = rendue(suite)
        local cible = nomQuete(suite)
        local conseil = dejaGrise and " Pour l’XP seule, tu peux passer." or ""
        if terminee then return "La suite " .. cible .. " est déjà rendue." .. conseil end
        local couleur = couleurClient(suite)
        if couleur == "verte" or couleur == "jaune" then return "À garder pour atteindre " .. cible .. ", actuellement " .. couleur .. "." end
        if couleur == "orange" or couleur == "rouge" then return "Ouvre " .. cible .. ", actuellement " .. couleur .. ". Tu peux différer ses combats." end
        if couleur == "nonGrise" then return "Ouvre " .. cible .. ", encore verte ou supérieure. Vérifie ses objectifs." end
        if couleur == "grise" then return "La suite " .. cible .. " est déjà grise." .. conseil end
        local ecart = ecartNiveau(suite, niveau)
        local niv = ecart and (" (niveau " .. (niveau - ecart) .. ")") or ""
        return "Ouvre la suite " .. cible .. niv .. ". Vérifie sa couleur avant d’y investir du temps."
    end
    return "Pour l’XP seule, tu peux passer. Aucun déblocage suivi n’est indiqué."
end

local function difficile(etat)
    return etat == "orange" or etat == "rouge"
end

-- Pour ces étapes, la couleur du journal ne mesure aucun combat à livrer.
local livraisons = {
    [97894] = "Dès le niveau 13, Borgus te confie cette livraison au quartier des Nains. Parle à Gorbold en passant chez Thundris à Auberdine.",
    [97914] = "Prends chez Thundris au niveau 13 et rends à Baros à Hurlevent après Sombrivage.",
    [97926] = "Prends chez Baros à Hurlevent. Rends à Thundris durant le transit obligatoire par Auberdine vers Lordaeron au niveau 20 pour la sacoche de composants.",
    [59] = "Apporte le jeton de Dughan à Sara Timberlain au camp de bûcherons du val d’Est.",
    [1097] = "Parle à Grimand Elmore au quartier des Nains, en allant chez Fée Dérailleur.",
    [1666] = "Rends visite au maréchal Haggard au manoir du val d’Est. Sara habite dans le même camp.",
    [353] = "Remets le colis de Grimand à Foudrepique à l’étage de la station d’Algaz.",
    [1338] = "Remets la commande de Foudrepique à Furen au quartier des Nains de Hurlevent.",
    [6661] = "Attire cinq rats avec la flûte de Monty sur le quai côté Forgefer.",
    [96408] = "Rejoins Farsen sur la hauteur qui domine la carrière de Gol’Bolar.",
    [96392] = "Demande à Farsen de te montrer la carrière, puis reparle-lui sur place.",
    [91740] = "Porte la tête de Coassie à Merell Ross, dans la tour de la Crête.",
    [61] = "Apporte le colis de William à Morgan Pestle dans le quartier commerçant de Hurlevent.",
    [40] = "Porte le message de Remy à Dughan, de l’autre côté du carrefour.",
    [35] = "Suis la route jusqu’au garde Thomas, au pont de l’est.",
    [99129] = "Parle à Remy pour Jason à ton retour à Comté-de-l’Or.",
    [79092] = "Apporte le journal de Théocrite à Garion. Chaque titre différent compte pour la bibliothèque.",
    [79093] = "Apporte le tome de Rumi à Garion. Chaque titre différent compte pour la bibliothèque.",
}

local quetesDeButin = {[983] = true, [1001] = true, [1002] = true, [95213] = true, [96391] = true, [96393] = true}
local parcoursObligatoire = {}
for etape, quetes in pairs({
    ["Vagash"] = {314},
    ["la chasse aux espions de Farsen"] = {96408, 96392, 96390},
    ["la salle des Thanes"] = {96394, 96395, 96403, 98423},
    ["les courriers entre Sombrivage et Hurlevent"] = {97914, 97926},
    ["la boussole d’Alexston"] = {399},
    ["les échouages repris au niveau 20"] = {4725, 4727, 4728, 4730, 4731, 4732, 4733},
    ["le premier passage à Sombrivage"] = {3524, 4681, 4722, 4723, 4811, 4812, 4813, 984, 985, 4761, 4762, 954, 955, 956, 958, 963, 2118, 2138, 953, 98025},
    ["le circuit du Loch Modan"] = {224, 237, 263, 267, 1339, 307, 436, 297, 298, 257, 258, 385, 86758, 2039, 2038, 250, 199, 301},
    ["les ruines de Lordaeron"] = {95250, 95195, 95189, 92415, 95161, 3765},
    ["les Mortemines"] = {65, 132, 135, 141, 142, 155, 166, 167, 168, 214, 2041, 2040, 92742, 92744, 92745, 92747, 92748, 92749, 92750, 92751, 92752, 92753, 92819},
}) do
    for _, id in ipairs(quetes) do parcoursObligatoire[id] = etape end
end

local function messageQuete(id, chapitre, niveau, titre, action)
    local etat, avis = risque(id, niveau)
    local suite = addon.suitesQuetes and addon.suitesQuetes[id]
    local gain = addon.deblocagesQuetes and addon.deblocagesQuetes[id]
    local collecte = addon.collectesQuetes and addon.collectesQuetes[id]
    local prete = action == "REWARD" or (C_QuestLog and C_QuestLog.IsComplete and C_QuestLog.IsComplete(id))
    local parcours = parcoursObligatoire[id]
    if quetesDeButin[id] then
        local consigne = prete and "Objectifs remplis, rends-la au passage prévu." or collecte
        return etat, nomQuete(id, titre) .. " — " .. avis .. " Quête facultative. " ..
            (consigne or "") .. " " .. lieuRemise(id, chapitre)
    end
    if parcours then
        avis = avis .. " Étape du parcours principal pour " .. parcours .. "."
        if prete then
            avis = avis .. " Objectifs remplis, rends-la au passage prévu."
        elseif collecte then
            avis = avis .. " " .. collecte
        end
        return etat, nomQuete(id, titre) .. " — " .. avis .. " " .. lieuRemise(id, chapitre)
    end
    if livraisons[id] then
        avis = avis .. " " .. livraisons[id]
    elseif difficile(etat) then
        if prete then
            avis = avis .. " Objectifs remplis, tu peux la rendre."
        else
            local prise = action == "ACCEPT" and " Diffère la prise si elle t’envoie combattre." or ""
            avis = avis .. prise .. " Garde les combats pour quand la quête sera verte, ou jaune si l’enjeu vaut le détour."
            local objectif = addon.niveauxQuetes and addon.niveauxQuetes[id]
            if objectif and objectif - 2 > niveau and objectif - 2 <= 60 then
                avis = avis .. " Réévalue vers le niveau " .. (objectif - 2) .. " (estimation)."
            end
        end
    elseif etat == "jaune" and not prete and not collecte and not gain and not suite then
        avis = avis .. " Fais-la si elle est courte et sûre en solo. Sinon, préfère une quête verte."
    end
    if not prete and collecte then avis = avis .. " " .. collecte end
    if (etat == "grise" and (not livraisons[id] or suite or gain)) or ((etat == "marge" or etat == "jaune" or difficile(etat)) and (suite or gain)) then
        avis = avis .. " " .. interet(id, niveau, etat == "grise")
    end
    if id == 94925 and action == "ACCEPT" and not prete and addon.ConseilArmeQuete then
        local comparaison = addon.ConseilArmeQuete(94927, true)
        if comparaison then avis = avis .. " " .. comparaison end
    end
    return etat, nomQuete(id, titre) .. " — " .. avis .. " " .. lieuRemise(id, chapitre)
end

local function afficher(texte)
    print("|cff8ed6abFureur solo|r — " .. texte)
end

-- Au plus une demande par ID et par session. Le client peut aussi remplir son cache autrement.
local demandes, annonces = {}, {}
local bigobox323Alerte = false

-- Une seule alerte au moment où le sixième croc est obtenu, indépendamment
-- de l'étape visible et sans détourner la flèche GuideLime.
local function signalerBigobox323()
    local chapitre = chapitreActif()
    local dansGuide = chapitre == "12-14 Sombrivage" or chapitre == "20-21 Retour à Sombrivage et échouages"
    local enCours = dansGuide and C_QuestLog and C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(1002)
    if not enCours or rendue(1002) then
        bigobox323Alerte = false
        return
    end
    local compte = GetItemCount and GetItemCount(5413) or 0
    local complete = compte >= 6 or (C_QuestLog.IsComplete and C_QuestLog.IsComplete(1002))
    if complete and not bigobox323Alerte then
        bigobox323Alerte = true
        print("|cff8ed6abFureur solo|r — Bigobox 323 terminée : rends les six crocs au terminal 51.3, 24.6 de Sombrivage, puis prends Bigobox 525. Garde cette suite pour le retour si les ours niveau 16–17 sont dangereux.")
    elseif not complete then
        bigobox323Alerte = false
    end
end
local chapitreSuivi, revisionPrevue
local function demander(id)
    if not id or demandes[id] or not HaveQuestData or HaveQuestData(id) then return end
    if C_QuestLog and C_QuestLog.RequestLoadQuestByID then
        demandes[id] = true
        C_QuestLog.RequestLoadQuestByID(id)
    end
end

local function demanderDossier(id, etat)
    demander(id)
    if (etat == "grise" or etat == "marge" or etat == "jaune" or difficile(etat)) and addon.suitesQuetes and not (addon.deblocagesQuetes and addon.deblocagesQuetes[id]) then
        demander(addon.suitesQuetes[id])
    end
end

local function afficherDialogue(charger)
    local chapitre = chapitreActif()
    if not dialogue or not chapitre then return end
    local id = dialogue.id
    local texte
    if not remises[id] then
        if dialogue.prise then texte = nomQuete(id, GetTitleText and GetTitleText()) .. " — hors parcours. Le guide ne prévoit aucune remise." end
    else
        local etat, avis = messageQuete(id, chapitre, UnitLevel("player"), GetTitleText and GetTitleText(), dialogue.action)
        local collecte = addon.collectesQuetes and addon.collectesQuetes[id]
        if (etat ~= "verte" and etat ~= "nonGrise") or (dialogue.prise and collecte) or not remises[id][chapitre] then texte = avis end
        if charger then demanderDossier(id, etat) end
    end
    if texte and texte ~= dernierMessage then afficher(texte) end
    dernierMessage = texte
end

local function dansJournal(id)
    if C_QuestLog and C_QuestLog.IsOnQuest then return C_QuestLog.IsOnQuest(id) end
    local index = C_QuestLog and C_QuestLog.GetLogIndexForQuestID or GetQuestLogIndexByID
    if index then return (index(id) or 0) > 0 end
end

local function quetesActives(forcer)
    local chapitre = chapitreActif()
    if chapitreSuivi ~= chapitre then annonces, chapitreSuivi = {}, chapitre end
    if not chapitre then return end
    local guide = guides[chapitre]
    local niveau = UnitLevel("player")
    local function signaler(id, action)
        if not remises[id] or rendue(id) then return end
        if action == "ACCEPT" and dansJournal(id) then return end
        local etat, texte = messageQuete(id, chapitre, niveau, nil, action)
        demanderDossier(id, etat)
        if action == "COMPLETE" and not difficile(etat) then return end
        local choix = action == "ACCEPT" and (etat == "jaune" or (addon.collectesQuetes and addon.collectesQuetes[id]))
        if not choix and not difficile(etat) and etat ~= "grise" and etat ~= "marge" and remises[id][chapitre] then return end
        local cle = action .. "|" .. id
        if forcer or annonces[cle] ~= texte then
            annonces[cle] = texte
            if action == "COMPLETE" then
                afficher("Objectif actif · " .. texte)
            else
                local intro = action == "ACCEPT" and "Avant d’accepter" or "Avant la remise"
                afficher(intro .. " · " .. texte .. " Maintiens Maj en parlant au PNJ pour choisir manuellement dans GuideLime.")
            end
        end
    end
    local apresRemise
    for _, etape in ipairs(guide.steps or {}) do
        if etape.index and not etape.completed and not etape.skip then
            local suiteImmediate = apresRemise and etape.index == apresRemise + 1
            apresRemise = nil
            for _, element in ipairs(etape.elements or {}) do
                if element.available ~= false and element.questId then
                    if element.t == "ACCEPT" and (etape.active or (suiteImmediate and not quetesDeButin[element.questId])) then
                        signaler(element.questId, "ACCEPT")
                    elseif element.t == "COMPLETE" and etape.active and dansJournal(element.questId) then
                        signaler(element.questId, "COMPLETE")
                    elseif element.t == "TURNIN" and etape.active then
                        signaler(element.questId, "TURNIN")
                        apresRemise = etape.index
                    end
                end
            end
        end
    end
end

-- Le bouton de GuideLime peut avancer une étape sans produire d'événement de quête.
-- Retours.lua appelle cette fonction après le rafraîchissement du titre de la fenêtre.
function addon.ActualiserVeilleQuetes()
    if revisionPrevue or not chapitreActif() then return end
    revisionPrevue = true
    C_Timer.After(0.15, function()
        revisionPrevue = false
        quetesActives(false)
        signalerBigobox323()
    end)
end

local function remiseRetiree(id)
    local destination = addon.anciennesRemises and addon.anciennesRemises[id]
    if not destination or remises[id] or not dansJournal(id) then return end
    local prete = C_QuestLog and C_QuestLog.IsComplete and C_QuestLog.IsComplete(id)
    local conseil = prete and "Objectifs remplis. Tu peux la rendre si tu passes près du PNJ." or "Si tu veux la terminer, utilise cette ancienne étape."
    return nomQuete(id) .. " — retirée du parcours. Ancienne remise · " .. destination .. " " .. conseil
end

local function journal(tout, automatique, niveau)
    local chapitre = chapitreActif()
    if not chapitre then
        if not automatique then afficher("Ouvre un chapitre de progression Fureur solo sur ton guerrier humain.") end
        return
    end
    if not automatique then quetesActives(true) end
    local total, lignes = 0, 0
    for _, id in ipairs(ids) do
        if dansJournal(id) then
            total = total + 1
            local etat, texte = messageQuete(id, chapitre, niveau)
            local urgent = etat == "grise" or etat == "marge" or difficile(etat)
            if tout or urgent or (not automatique and (etat == "inconnue" or not remises[id][chapitre])) then
                afficher(texte)
                lignes = lignes + 1
            end
        end
    end
    if not automatique then
        local anciennes = {}
        for id in pairs(addon.anciennesRemises or {}) do
            local texte = remiseRetiree(id)
            if texte then anciennes[#anciennes + 1] = texte end
        end
        table.sort(anciennes)
        for _, texte in ipairs(anciennes) do afficher(texte) end
        if total == 0 and #anciennes > 0 then return end
        if total == 0 then afficher("Aucune quête avec remise prévue dans ton journal.")
        elseif lignes == 0 then afficher(total .. " quête(s) du parcours en journal. Aucune alerte. /quetesfury tout pour voir les remises.")
        elseif not tout then afficher(total .. " quête(s) du parcours en journal. /quetesfury tout pour voir toutes les remises.") end
    end
end

function addon.AfficherQuetesParcours()
    journal(true, false, UnitLevel("player"))
end

local function examinerQuete(id, charger)
    local chapitre = chapitreActif()
    if not chapitre or not remises[id] then return end
    local niveau = UnitLevel("player")
    local etat, texte = messageQuete(id, chapitre, niveau)
    local ecart = ecartNiveau(id, niveau)
    if ecart then texte = "Quête de niveau " .. (niveau - ecart) .. " · " .. texte end
    if rendue(id) then texte = texte .. " Tu as déjà rendu cette quête." end
    local suite = addon.suitesQuetes and addon.suitesQuetes[id]
    local gain = addon.deblocagesQuetes and addon.deblocagesQuetes[id]
    if (etat == "verte" or etat == "nonGrise" or etat == "inconnue") and (suite or gain) then
        texte = texte .. " " .. interet(id, niveau, false)
    end
    if not recherche or recherche.texte ~= texte then afficher(texte) end
    recherche = {id=id, chapitre=chapitre, texte=texte}
    if charger then demander(id); if suite and not gain then demander(suite) end end
end

SLASH_FUREURSOLOVEILLE1 = "/quetesfury"
SlashCmdList.FUREURSOLOVEILLE = function(arg)
    recherche = nil
    arg = (arg or ""):lower():match("^%s*(.-)%s*$")
    local id = tonumber(arg:match("^%d+$"))
    if id and chapitreActif() then
        if remises[id] then examinerQuete(id, true)
        else afficher(remiseRetiree(id) or ("Quête #" .. id .. " — hors parcours. Le guide ne prévoit aucune remise.")) end
    elseif arg == "" or arg == "tout" or id then journal(arg == "tout", false, UnitLevel("player"))
    else afficher("Utilise /quetesfury, /quetesfury tout ou /quetesfury suivi d’un numéro de quête.") end
end

local cadre = CreateFrame("Frame")
for _, event in ipairs({"QUEST_DETAIL", "QUEST_PROGRESS", "QUEST_COMPLETE", "QUEST_FINISHED", "QUEST_DATA_LOAD_RESULT", "PLAYER_LEVEL_UP", "PLAYER_ENTERING_WORLD", "QUEST_LOG_UPDATE", "ZONE_CHANGED_NEW_AREA", "BAG_UPDATE_DELAYED"}) do
    if not C_EventUtils or not C_EventUtils.IsEventValid or C_EventUtils.IsEventValid(event) then cadre:RegisterEvent(event) end
end
cadre:SetScript("OnEvent", function(_, event, arg, ok)
    if event == "QUEST_FINISHED" then
        dialogue, dernierMessage = nil, nil
    elseif event == "PLAYER_ENTERING_WORLD" or event == "QUEST_LOG_UPDATE" or event == "ZONE_CHANGED_NEW_AREA" or event == "BAG_UPDATE_DELAYED" then
        addon.ActualiserVeilleQuetes()
    elseif event == "PLAYER_LEVEL_UP" then
        if chapitreActif() then
            local niveau = arg
            C_Timer.After(0.5, function()
                journal(false, true, niveau or UnitLevel("player"))
                quetesActives(false)
            end)
        end
    elseif event == "QUEST_DATA_LOAD_RESULT" then
        if ok and demandes[arg] then
            if dialogue and GetQuestID() == dialogue.id and (dialogue.id == arg or (addon.suitesQuetes and addon.suitesQuetes[dialogue.id] == arg)) then
                afficherDialogue(false)
            end
            if recherche and recherche.chapitre == chapitreActif() and (recherche.id == arg or (addon.suitesQuetes and addon.suitesQuetes[recherche.id] == arg)) then
                examinerQuete(recherche.id, false)
            end
            addon.ActualiserVeilleQuetes()
        end
    elseif chapitreActif() then
        local id = GetQuestID()
        if not id or id <= 0 then return end
        if not dialogue or dialogue.id ~= id then dialogue, dernierMessage = {id = id}, nil end
        dialogue.prise = event == "QUEST_DETAIL"
        dialogue.action = event == "QUEST_COMPLETE" and "REWARD" or (dialogue.prise and "ACCEPT" or nil)
        afficherDialogue(true)
    end
end)
