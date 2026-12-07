local _, addon = ...
local elwynn = "Fureur solo - Forever 6-12 Elwynn et Hurlevent"
local westfall = "Fureur solo - Forever 12-18 Marche de l’Ouest et Carmines"
local duskwood = "Fureur solo - Forever 18-23 Comté-du-Lac et Sombre-Comté"
local oldLoch = "Fureur solo - Forever 12-18 Renfort au Loch Modan"
local group = "Fureur solo - Forever "
local abbey = group .. "1-6 Comté-du-Nord"
local eastvale = group .. "8-10 Jaspe et le val d’Est"
local mixed = group .. "10-11 Hurlevent et Dun Morogh"
local oldHaggard = group .. "12-15 Haggard et la marche de l’Ouest"
local sections = {
    "6-8 Comté-de-l’Or et Fondugouffre",
    "8-10 Elwynn et Hurlevent",
    "10-11 Forgefer et Dun Morogh",
    "10-12 Loch Modan et la vallée des Rois",
    "12-14 Sombrivage",
    "14-15 Haggard et la marche de l’Ouest",
    "15-16 Salle des Thanes",
    "16-18 Loch Modan et le barrage",
    "18-20 La Confrérie défias et les Carmines",
    "20-21 Retour à Sombrivage et échouages",
    "20-22 Les Mortemines",
    "22-24 Sombre-Comté - premières boucles et Stalvan",
}
-- Each former chapter occupies a contiguous set of pages. Two pages span
-- the old chapter boundaries, at the first militia and the horseshoe delivery.
local ranges = {
    [elwynn] = {1, 6}, [westfall] = {6, 9}, [duskwood] = {9, 12},
    [eastvale] = {2, 2}, [mixed] = {2, 3}, [oldHaggard] = {5, 6},
}
local joins = {[6] = "[QA12]", [9] = "[QT118]"}
local pages = {}
local sectionNumber = {}
for i, title in ipairs(sections) do sectionNumber[title] = i end
addon.chapitresDecoupes = sectionNumber

-- Older versions tracked these journeys and training reminders as plain text.
local oldTravel = {
    ["Si tu es encore sous le niveau 20, les gnolls ordinaires au nord-ouest de Comté-du-Lac permettent de compléter la barre en restant près de la route."] = "[XP20]",
    ["Au niveau 20, passe chez le maître guerrier de Hurlevent si tu n’as pas encore appris Ambidextrie. Puis rejoins Sombre-Comté par la route au sud des Carmines. Prends le griffon et fixe ta pierre à l’auberge."] = "[T Stormwind City]",
    ["Utilise ta pierre pour rentrer à l’auberge de Comté-de-l’Or [G43.8,65.8 Elwynn Forest]."] = "[H]",
    ["Descends la route jusqu’à la colline des Sentinelles. Prends le griffon et fixe ta pierre à l’auberge."] = "[S]",
    ["Si le niveau 10 te manque, chasse les gnolls ordinaires à la lisière du camp de la garnison du ruisseau de l’Ouest. Garde tes distances avec Lardeur."] = "[XP10]",
    ["Reviens à Comté-de-l’Or [G43.8,65.8,18 Elwynn Forest]. Utilise ta pierre de foyer si elle est prête. Sinon, reprends la route de Thelsamar, vole à Forgefer et prends le tram pour Hurlevent, puis la route de Comté-de-l’Or."] = "[H Stormwind City]",
}

local function actionKey(text)
    if type(text) ~= "string" then return nil end
    if oldTravel[text] then return oldTravel[text] end
    if text:match("^À Hurlevent, vérifie les missions de Shoni et de Wilder") then
        return "[Rendez-vous Mortemines]"
    end
    if text:match("^Les deux circuits du Loch ") then return "[Reprise Loch]" end
    -- Keep the older unqualified keys for binding at Sentinel Hill and returning to Goldshire.
    local zone = text:match("%[G[%d.,]+ ([^%]]+)%]")
    if text:find("[T]", 1, true) and zone then return "[T " .. zone .. "]" end
    if text:find("[S]", 1, true) and (zone == "Elwynn Forest" or zone == "Stormwind City") then
        return "[S " .. zone .. "]"
    end
    if text:find("[H]", 1, true) and zone == "Stormwind City" then return "[H Stormwind City]" end
    if text:find("[OC]", 1, true) and text:find("[L79.5,68.8 Elwynn Forest]", 1, true) then
        return "[OC Sara]"
    end
    -- McBride's documents identify the first of two visits to Sam for Mining 101.
    if text:find("[QA97923]", 1, true) and text:find("IT745>0", 1, true) then
        return "[IT745>0][QA97923]"
    end
    -- The Dark Iron map and Durgen's head each have one opportunity per
    -- quest action. They became optional in 1.6.1 without changing identity.
    local dropAction = text:match("%[(Q[ACT]9639[13])%]")
    if dropAction then return "[" .. dropAction .. "]" end
    local actions = {}
    for tag in text:gmatch("%[([^%]]+)%]") do
        if tag:match("^Q[ACT]%d") or tag:match("^CI%d") or tag:match("^SK ") or
           tag:match("^XP%d") or tag:match("^LI") or tag:match("^[PF] ") or tag == "H" or tag == "S" then
            actions[#actions + 1] = "[" .. tag .. "]"
        end
    end
    if #actions > 0 then
        -- Keep a time-limited opportunity distinct from its later required step.
        local window = text:find("[OC]", 1, true) and "[OC]" or ""
        return window .. table.concat(actions)
    end
    -- An authored waypoint can be added to an existing instruction.
    return (text:gsub("%s*%[[GL][%d.,]+ [^%]]+%]", ""))
end

local function copyEntry(entry, target, wasRewarded, fromLoch)
    local copy = {}
    for key, value in pairs(entry) do copy[key] = value end
    local text = entry.stepText
    local quest = tonumber(text:match("%[Q[ACT](%d+)"))
    local newOptional = target.text and (target.text:find("[O]", 1, true) or target.text:find("[OC]", 1, true))
    if wasRewarded and entry.skip and quest and not newOptional then
        local previousOptional = text:find("[O]", 1, true)
        local alba = quest == 92742 or quest == 92744 or quest == 92745
        local books = quest == 91775 or quest == 91777
        local token = quest == 59 and text:find("[A IT748>0]", 1, true)
        if fromLoch or (previousOptional and (alba or books)) or token then
            local ok, rewarded = pcall(wasRewarded, quest)
            if ok and rewarded == false then copy.skip, copy.completed = nil, nil end
        end
    end
    copy.stepText = target.text or text
    return copy
end

local function reconnect(saved, chapter, steps, wasRewarded)
    local previous = saved and saved[chapter]
    if not previous then return end
    local updated, unmatched, changed = {}, {}, false
    for line, entry in pairs(previous) do
        local target = steps[entry.stepText] or steps[actionKey(entry.stepText)]
        if target and not updated[target.line] then
            if target.line ~= line or (target.text and entry.stepText ~= target.text) then
                entry, changed = copyEntry(entry, target, wasRewarded), true
            end
            updated[target.line] = entry
        else
            unmatched[line] = entry
        end
    end
    -- Keep retired or ambiguous rows available for GuideLime's text matching,
    -- without letting their old line numbers collide with a new action.
    local spare = -1
    for line, entry in pairs(unmatched) do
        if line > 0 or updated[line] then
            while updated[spare] or unmatched[spare] do spare = spare - 1 end
            line, changed = spare, true
        end
        updated[line] = entry
    end
    if changed then saved[chapter] = updated end
end

-- Keep personal notes from the retired navigation together on its return page.
-- Its old checkbox state must never advance the new main route.
local function keepLochNotes(guide, notes)
    if not notes or not (notes[oldLoch] or notes[westfall]) then return end
    local target
    for _, step in ipairs(guide.steps or {}) do
        if step.text:match("^Les deux circuits du Loch ") then target = step; break end
    end
    if not target then return end
    local rows = notes[oldLoch] or {}
    local messages = {}
    -- The old return page had an introduction, an XP reminder and its next
    -- chapter link. Re-registration can also find the current return-page note.
    for line, entry in pairs(rows) do
        local source = entry.stepText or ""
        if entry.text and (source:match("^Les deux circuits du Loch ") or source:match("^Renfort pour les niveaux") or
                source:match("^Si le niveau 18 te manque") or source:find("[LI18-23 ", 1, true)) then
            messages[#messages + 1] = {line = line, entry = entry}
            rows[line] = nil
        end
    end
    table.sort(messages, function(a, b) return a.line < b.line end)
    for line, entry in pairs(notes[westfall] or {}) do
        if entry.text and (entry.stepText or ""):match("%[LI%s*12%-18 Renfort au Loch Modan%]") then
            messages[#messages + 1] = {entry = entry}
            notes[westfall][line] = nil
        end
    end
    if #messages == 0 then return end
    local kept = copyEntry(messages[1].entry, target)
    for i = 2, #messages do kept.text = kept.text .. "\n" .. messages[i].entry.text end
    rows[target.line], notes[oldLoch] = kept, rows
end

local function indexStep(index, step)
    local key = actionKey(step.text)
    index[step.text] = step
    if key and key ~= step.text then
        if index[key] == nil then index[key] = step else index[key] = false end
    end
end

local function link(title)
    return "[LI" .. title .. "]"
end

-- Keep the user's localized surrounding text in GuideLime's generated next
-- link. Native matching uses that full string when the new guide first opens.
local function replaceLink(rows, old, new)
    for _, entry in pairs(rows or {}) do
        if entry.stepText and entry.stepText:find(link(old), 1, true) then
            entry.stepText = entry.stepText:gsub("%[LI[^%]]+%]", function() return link(new) end, 1)
        end
    end
end

local function sectionIndex(source)
    local index = {}
    for i = ranges[source][1], ranges[source][2] do
        local guide = pages[i]
        for _, step in ipairs(guide.steps) do
            indexStep(index, step)
            -- Earlier routes ended the Stormwind errands at the port. Their
            -- hearthstone notes belong to the trip from Algaz, even though
            -- the new chapter returns to the same inn from Darkshore.
            if i == 5 and step.text:find("[QT95065]", 1, true) then break end
        end
    end
    return index
end

local function transfer(saved, source, index, notes, wasRewarded)
    local rows = saved and saved[source]
    if not rows then return end
    for line, entry in pairs(rows) do
        local text = entry.stepText or ""
        local key = actionKey(text)
        local target = index[text] or index[key]
        if target then
            local chapter = target.guide.name
            local dest = saved[chapter] or {}
            local present = dest[target.line]
            if not present then
                dest[target.line] = copyEntry(entry, target, wasRewarded, source == oldLoch)
            elseif notes and entry.text and present.text ~= entry.text then
                present.text = present.text and (present.text .. "\n" .. entry.text) or entry.text
            end
            saved[chapter], rows[line] = dest, nil
        end
    end
    if not next(rows) then saved[source] = nil end
end

local completedQuests
local function rewarded(quest)
    local api = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted
    if api then
        local ok, value = pcall(api, quest)
        if ok and value ~= nil then return value end
    end
    -- Some clients expose only the bulk query that GuideLime itself uses.
    if completedQuests == nil then
        local bulk = GetQuestsCompleted or (C_QuestLog and C_QuestLog.GetAllCompletedQuestIDs)
        local ok, result
        if bulk then ok, result = pcall(bulk) end
        completedQuests = false
        if ok and type(result) == "table" then
            if GetQuestsCompleted then completedQuests = result
            else
                completedQuests = {}
                for _, id in ipairs(result) do completedQuests[id] = true end
            end
        end
    end
    if completedQuests then return completedQuests[quest] == true end
end

local function logContains(quest)
    if C_QuestLog and C_QuestLog.IsOnQuest then return C_QuestLog.IsOnQuest(quest) end
    local api = C_QuestLog and C_QuestLog.GetLogIndexForQuestID or GetQuestLogIndexByID
    local index = api and api(quest)
    return index and index > 0
end

local function done(step, checked)
    local text = step.text
    if checked and (checked.skip or checked.completed) then return true end
    if text:find("[O]", 1, true) or text:find("[OC]", 1, true) then return true end
    local item, minimum = text:match("^%[A IT(%d+)>(%d+)%]")
    if item and GetItemCount and GetItemCount(tonumber(item)) <= tonumber(minimum) then return true end
    local action, id = text:match("%[Q([ACT])(%d+)")
    if id then
        id = tonumber(id)
        if rewarded(id) then return true end
        if action == "A" then return logContains(id) end
        local complete = C_QuestLog and C_QuestLog.IsComplete or IsQuestComplete
        return action == "C" and complete and complete(id)
    end
    local level = text:match("%[XP(%d+)%]")
    return level and UnitLevel("player") >= tonumber(level)
end

local function isAction(step)
    local header = step.text:match("^%[([A-Z]+) ")
    return header ~= "N" and header ~= "NX" and header ~= "D" and header ~= "GA" and header ~= "GG"
end

local function startedSection(guide, progress)
    local rows = progress and progress[guide.name] or {}
    for _, step in ipairs(guide.steps) do
        -- A quest carried through the previous chapter (Haggard, Sara) is
        -- only evidence here once turned in. Training can be done elsewhere.
        local action, id = step.text:match("%[Q([ACT])(%d+)")
        local optional = step.text:find("[O]", 1, true) or step.text:find("[OC]", 1, true)
        if id and (guide == pages[3] or not optional) then
            id = tonumber(id)
            if rewarded(id) or (action == "A" and logContains(id)) then return true end
        end
        local row = rows[step.line]
        if row and (row.skip or row.completed) and isAction(step)
                and not optional and not step.text:find("[LI", 1, true) then return true end
    end
end

-- A character could open the former mixed page directly. Keep its old start
-- at Argus on this visit even if there is no saved Jaspe progress. Native
-- chapter selection clears 'completed' and keeps the player's own skip flags.
local function resumeAtCapital(progress)
    local guide = pages[2]
    local rows = progress[guide.name] or {}
    for _, step in ipairs(guide.steps) do
        if step.text:find("[QA1097]", 1, true) then break end
        if isAction(step) and not done(step, rows[step.line]) then
            local row = rows[step.line] or {stepText = step.text}
            row.completed = true
            rows[step.line] = row
        end
    end
    progress[guide.name] = rows
end

-- The native client has no saved cursor. Locate the earliest unfinished
-- compulsory action in the former active chapter, including quests that
-- GuideLime completes directly from the journal without saving a checkbox.
local function resume(source)
    local range = ranges[source]
    local progress = GuidelimeDataChar.progress or {}
    for i = range[1], range[2] - 1 do
        local guide = pages[i]
        local rows = progress[guide.name] or {}
        local opening = source == mixed and "[QA1097]" or joins[i]
        local started = i ~= range[1] or not opening
        for _, step in ipairs(guide.steps) do
            if not started and step.text:find(opening, 1, true) then started = true end
            if started and isAction(step) then
                if not done(step, rows[step.line]) then return guide.name end
            end
        end
    end
    return pages[range[2]].name
end

local function split(progress, notes)
    local indices = {}
    for _, source in ipairs({elwynn, westfall, duskwood}) do
        indices[source] = sectionIndex(source)
    end
    -- Before 1.5.0 the reply to the magistrate was in the Westfall chapter.
    indices[westfall]["[QT121]"] = indices[duskwood]["[QT121]"]
    indices[westfall]["[QC92742]"] = indices[westfall]["[QC92742,2]"]
    indices[westfall]["[QC92745]"] = indices[westfall]["[QC92745,1]"]
    for _, source in ipairs({elwynn, westfall, duskwood}) do
        local index = indices[source]
        local nextTitle = source == elwynn and westfall or source == westfall and duskwood
        if not nextTitle then
            -- Still the final transition to the same 23–27 chapter.
            local guide = pages[#sections]
            index[link(guide.next[1])] = {guide = guide, line = guide.lines}
        end
        local header = "[N " .. source:sub(#group + 1) .. "] "
        if progress and progress[source] then
            -- A checked heading or retired link carries no gameplay state.
            for line, entry in pairs(progress[source]) do
                if entry.stepText == header or
                   (nextTitle and actionKey(entry.stepText) == link(nextTitle:sub(#group + 1))) then
                    progress[source][line] = nil
                end
            end
        end
        transfer(progress, source, index, false, rewarded)
        if nextTitle then
            -- These former links now fall in the middle of a page. Keep notes
            -- on the first action after the old boundary, never skip that action.
            index[link(nextTitle:sub(#group + 1))] = index[joins[ranges[source][2]]]
        end
        -- Old title callbacks left a single space and appeared as an empty
        -- playable line. Keep a note there with the first quest of that block.
        local opening = source == elwynn and "[QT96627]" or joins[ranges[source][1]]
        index[header] = index[opening]
        transfer(notes, source, index, true)
    end
    -- In 1.4.x the Loch detour held quest entries archived under a fourth
    -- title. Navigation checkboxes from that obsolete detour do not carry over.
    local loch = {}
    for _, i in ipairs({4, 8}) do
        for _, step in ipairs(pages[i].steps) do
            local key = actionKey(step.text)
            if key and key:match("^%[Q[ACT]%d") then loch[key] = step end
        end
    end
    transfer(progress, oldLoch, loch, false, rewarded)
    loch["[QC224]"] = loch["[QC224,1]"]
    transfer(notes, oldLoch, loch, true)
end

-- The last human errands and the tram used to open the Dun Morogh page.
-- Its old entry link now falls immediately before Argus in the middle of
-- Elwynn. Keep notes there without making its checkbox skip Argus's quest.
local function moveRegionalPages(progress, notes)
    for _, source in ipairs({eastvale, mixed, oldHaggard}) do
        if (progress and progress[source]) or (notes and notes[source]) then
            local index = sectionIndex(source)
            if source ~= eastvale then
                local guide = pages[ranges[source][2]]
                index[link(guide.next[1])] = {guide = guide, line = guide.lines}
            end
            local oldLink = link(mixed:sub(#group + 1))
            if source == eastvale then
                for line, entry in pairs(progress and progress[source] or {}) do
                    if actionKey(entry.stepText) == oldLink then progress[source][line] = nil end
                end
            end
            transfer(progress, source, index, false, rewarded)
            if source == eastvale then index[oldLink] = index["[QA1097]"] end
            transfer(notes, source, index, true)
        end
    end
end

local function repairSingle(guide, progress, notes)
    local index = {}
    for _, step in ipairs(guide.steps or {}) do indexStep(index, step) end
    local nextTitle = guide.next and guide.next[1]
    if nextTitle then
        local old = guide.name == abbey and elwynn or guide.name == oldLoch and westfall
            or guide == pages[1] and eastvale or guide == pages[4] and oldHaggard
        if old then
            for _, data in pairs({progress = progress, notes = notes}) do
                replaceLink(data[guide.name], old:sub(#group + 1), nextTitle)
            end
        end
        index[link(nextTitle)] = {line = guide.lines}
    end
    reconnect(progress, guide.name, index, rewarded)
    reconnect(notes, guide.name, index)
end

-- The old head objective included the boss tactics. Its saved checkbox
-- belongs to the optional head objective. A confirmed turn-in independently
-- proves the kill, even when GuideLime never saved a checkbox for the quest.
local function restoreDurgenKill(guide, progress)
    if not progress or not rewarded(96393) then return end
    for _, step in ipairs(guide.steps) do
        if step.text:match("^Continue avec le groupe%. Sur %*Magmatus%*") and
                not step.text:find("[QC96393]", 1, true) then
            local rows = progress[guide.name] or {}
            if not rows[step.line] then
                -- GuideLime clears completed when opening a chapter from its
                -- menu. A saved skip is its persistent form of objective credit.
                rows[step.line] = {stepText = step.text, skip = true, completed = true}
                progress[guide.name] = rows
            end
            return
        end
    end
end

-- Versions through 1.6.7 sent the player straight to the bear after meeting
-- Asterion. Preserve their place if they already turned in the capture at
-- Auberdine without taking either hunt. A captured bear can still vanish
-- while the player finishes the hunts in the ruins.
local function resumeAfterBashalAran(guide, char)
    local size = char and char.guideSize and char.guideSize[guide.name]
    local rows = char and char.progress and char.progress[guide.name]
    if not rows or not size or size > 74 or logContains(955) or logContains(956) then return end
    if not rewarded(2118) then return end
    for _, step in ipairs(guide.steps or {}) do
        if step.text:match("%[Q[ACT]95[56]%]") and not rows[step.line] then
            rows[step.line] = {stepText = step.text, skip = true}
        end
    end
end

-- All guide files have registered by PLAYER_LOGIN. Quest flags are accessible
-- then, and GuideLime has not yet loaded the character's selected guide.
local function migrate()
    completedQuests = nil
    local char = GuidelimeDataChar
    local progress = char and char.progress
    local notes = GuidelimeData and GuidelimeData.notes
    if pages.abbey then repairSingle(pages.abbey, progress, notes) end
    if not pages[#sections] then return end
    for i = 1, #sections do if not pages[i] then return end end
    -- Align existing 1.6.0 saves before merging any older rows whose page
    -- titles changed in 1.6.0. New keg and boss rows must start independently.
    repairSingle(pages[1], progress, notes)
    repairSingle(pages[2], progress, notes)
    repairSingle(pages[3], progress, notes)
    -- GuideLime compares page lengths. Reconnect saved rows when visits
    -- change order or their directions change on an existing page.
    repairSingle(pages[4], progress, notes)
    repairSingle(pages[5], progress, notes)
    resumeAfterBashalAran(pages[5], char)
    repairSingle(pages[7], progress, notes)
    moveRegionalPages(progress, notes)
    if pages.loch then keepLochNotes(pages.loch, notes) end
    for _, old in ipairs({elwynn, westfall, duskwood, oldLoch}) do
        if (progress and progress[old]) or (notes and notes[old]) then
            split(progress, notes)
            break
        end
    end
    if pages.loch then repairSingle(pages.loch, progress, notes) end
    restoreDurgenKill(pages[7], progress)
    if char and ranges[char.currentGuide] then
        local source = char.currentGuide
        if source == mixed and startedSection(pages[3], progress) then
            char.currentGuide = pages[3].name
        elseif (source == oldHaggard or source == elwynn) and startedSection(pages[6], progress) then
            char.currentGuide = pages[6].name
        elseif source == oldHaggard then
            char.currentGuide = pages[5].name
        else
            char.currentGuide = resume(source)
            if source == mixed and char.currentGuide == pages[2].name then
                char.progress = progress or {}
                resumeAtCapital(char.progress)
            end
        end
    end
end

local waiting
function addon.RaccorderReperesElwynn(guide)
    local i = sectionNumber[guide.name:sub(#group + 1)]
    if i then pages[i] = guide
    elseif guide.name == abbey then pages.abbey = guide
    elseif guide.name == oldLoch then pages.loch = guide
    else return end
    if IsLoggedIn and not IsLoggedIn() then
        if waiting then return end
        waiting = CreateFrame("Frame")
        waiting:RegisterEvent("PLAYER_LOGIN")
        waiting:SetScript("OnEvent", function(self)
            self:UnregisterEvent("PLAYER_LOGIN")
            waiting = nil
            migrate()
        end)
    elseif i == #sections or guide.name == oldLoch then
        migrate()
    elseif guide.name == abbey then
        repairSingle(guide, GuidelimeDataChar and GuidelimeDataChar.progress, GuidelimeData and GuidelimeData.notes)
    end
end
