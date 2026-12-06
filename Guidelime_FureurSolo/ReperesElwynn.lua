local _, addon = ...
local chapters = {
    ["Fureur solo - Forever 1-6 Comté-du-Nord"] = true,
    ["Fureur solo - Forever 6-12 Elwynn et Hurlevent"] = true,
    ["Fureur solo - Forever 12-18 Marche de l’Ouest et Carmines"] = true,
}

-- These travel steps gained a native hearth, bind or level condition in 1.4.3.
local oldTravel = {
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
    return text
end

local function reconnect(saved, chapter, steps, wasRewarded)
    local previous = saved and saved[chapter]
    if not previous then return end
    local updated, changed = {}, false
    for line, entry in pairs(previous) do
        local target = steps[actionKey(entry.stepText)]
        local newLine = target and target.line or line
        -- Leave ambiguous records to GuideLime's own exact-text matching.
        if updated[newLine] then return end
        local newText = target and target.text or entry.stepText
        if target and (newLine ~= line or entry.stepText ~= newText) then
            local copy = {}
            for key, value in pairs(entry) do copy[key] = value end
            if wasRewarded and entry.skip and not target.optional then
                local quest = tonumber(entry.stepText:match("%[Q[ACT](%d+)"))
                local oldBooks = (quest == 91775 or quest == 91777) and entry.stepText:find("[O]", 1, true)
                local oldToken = quest == 59 and entry.stepText:find("[A IT748>0]", 1, true)
                if oldBooks or oldToken then
                    local ok, rewarded = pcall(wasRewarded, quest)
                    if ok and rewarded == false then copy.skip, copy.completed = nil, nil end
                end
            end
            copy.stepText = newText
            entry, changed = copy, true
        end
        updated[newLine] = entry
    end
    if changed then saved[chapter] = updated end
end

-- GuideLime matches saved skips and notes against the complete source line,
-- including its old coordinates. Reconnect the affected chapters at registration,
-- before GuideLime loads the active guide or reads the saved row numbers.
function addon.RaccorderReperesElwynn(guide)
    local chapter = guide.name
    if not chapters[chapter] then return end
    local progress = GuidelimeDataChar and GuidelimeDataChar.progress
    local notes = GuidelimeData and GuidelimeData.notes
    if not ((progress and progress[chapter]) or (notes and notes[chapter])) then return end
    local steps = {}
    for _, step in ipairs(guide.steps or {}) do
        local key = actionKey(step.text)
        if key then
            if steps[key] == nil then steps[key] = step else steps[key] = false end
        end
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
end
