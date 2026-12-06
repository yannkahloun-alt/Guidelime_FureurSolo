local _, addon = ...
local elwynn = "Fureur solo - Forever 6-12 Elwynn et Hurlevent"
local westfall = "Fureur solo - Forever 12-18 Marche de l’Ouest et Carmines"
local duskwood = "Fureur solo - Forever 18-23 Comté-du-Lac et Sombre-Comté"
local oldLoch = "Fureur solo - Forever 12-18 Renfort au Loch Modan"
local chapters = {
    ["Fureur solo - Forever 1-6 Comté-du-Nord"] = true,
    [elwynn] = true, [westfall] = true, [duskwood] = true,
}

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

-- Quests from the retired Loch route are now split between the two main
-- chapters. The magistrate's reply also changed chapters. Only quest actions
-- move across guides; skipping the old navigation never skips a dungeon.
local function moveQuests(saved, source, chapter, steps, wasRewarded)
    local previous = saved and saved[source]
    if not previous then return end
    local fromLoch = source == oldLoch
    for line, entry in pairs(previous) do
        local tag = entry.stepText and entry.stepText:match("%[(Q[ACT]%d+)%]")
        if tag and (fromLoch or tag == "QT121") then
            local target = steps["[" .. tag .. "]"]
            -- The old combined hunt is split into two tracked objectives. Attach
            -- its note to the first. The current quest log handles both counters.
            if not target and tag == "QC224" and not wasRewarded and entry.text then
                target = steps["[QC224,1]"]
            end
            if target then
                local rows = saved[chapter] or {}
                local present = rows[target.line]
                if not present then
                    rows[target.line] = copyEntry(entry, target, wasRewarded, fromLoch)
                elseif entry.text and present.text and entry.text ~= present.text then
                    present.text = present.text .. "\n" .. entry.text
                end
                saved[chapter], previous[line] = rows, nil
            end
        end
    end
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
        if entry.text and (source == target.text or source:match("^Renfort pour les niveaux") or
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

-- GuideLime matches saved skips and notes against the complete source line,
-- including its old coordinates. Reconnect the affected chapters at registration,
-- before GuideLime loads the active guide or reads the saved row numbers.
function addon.RaccorderReperesElwynn(guide)
    local chapter = guide.name
    if chapter == oldLoch then
        keepLochNotes(guide, GuidelimeData and GuidelimeData.notes)
        return
    end
    if not chapters[chapter] then return end
    local progress = GuidelimeDataChar and GuidelimeDataChar.progress
    local notes = GuidelimeData and GuidelimeData.notes
    local source
    if chapter == elwynn or chapter == westfall then source = oldLoch
    elseif chapter == duskwood then source = westfall end
    if not ((progress and (progress[chapter] or progress[source])) or
            (notes and (notes[chapter] or notes[source]))) then return end
    local steps = {}
    for _, step in ipairs(guide.steps or {}) do
        local key = actionKey(step.text)
        if key then
            if key ~= step.text then steps[step.text] = step end
            if steps[key] == nil then steps[key] = step else steps[key] = false end
        end
    end
    -- The former combined well and mine objectives each gained two distinct
    -- map targets. Keep the original entry on the first stop in travel order.
    if chapter == westfall then
        steps["[QC92742]"] = steps["[QC92742,2]"]
        steps["[QC92745]"] = steps["[QC92745,1]"]
    end
    -- GuideLime appends this chapter's single next-guide link at guide.lines
    -- when it loads the full chapter. Its displayed text is localized.
    if guide.next and guide.next[1] and guide.lines then
        local key = "[LI" .. guide.next[1] .. "]"
        if steps[key] == nil then steps[key] = {line = guide.lines} end
    end
    local wasRewarded = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted
    reconnect(progress, chapter, steps, wasRewarded)
    reconnect(notes, chapter, steps)
    if source then
        moveQuests(progress, source, chapter, steps, wasRewarded)
        moveQuests(notes, source, chapter, steps)
    end
end
