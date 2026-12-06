local _, addon = ...
local label = "|cff88d79bFureur solo|r"
local bags = C_Container
local completed = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted
local numSlots = bags and bags.GetContainerNumSlots or GetContainerNumSlots
local getID = bags and bags.GetContainerItemID or GetContainerItemID
local pendingTurnIns

local function applies()
    local _, race = UnitRace("player")
    local _, class = UnitClass("player")
    return race == "Human" and class == "WARRIOR"
end

local function onQuest(quest)
    if C_QuestLog and C_QuestLog.IsOnQuest then return C_QuestLog.IsOnQuest(quest) end
    local index = GetQuestLogIndexByID and GetQuestLogIndexByID(quest)
    return index and index > 0
end

local function quantity(bag, slot)
    if bags and bags.GetContainerItemInfo then
        local info = bags.GetContainerItemInfo(bag, slot)
        return info and info.stackCount or 0
    end
    local _, count = GetContainerItemInfo(bag, slot)
    return count or 0
end

local function inventory()
    local counts, protected = {}, {}
    for bag = 0, NUM_BAG_SLOTS or 4 do
        for slot = 1, numSlots(bag) or 0 do
            local id = getID(bag, slot)
            if id and addon.objets[id] then
                counts[id] = (counts[id] or 0) + quantity(bag, slot)
                if bags and bags.GetContainerItemQuestInfo then
                    local info = bags.GetContainerItemQuestInfo(bag, slot)
                    if info and info.questID and info.questID > 0 and (info.isActive or onQuest(info.questID)) then
                        protected[id] = true
                    end
                end
            end
        end
    end
    return counts, protected
end

local function advice(rule, count, active)
    local kind, quest, note = rule[1], rule[2], rule[3]
    if kind == "keep" then return "Garder", note, 0 end
    if not completed then return nil end
    local done = completed(quest)
    if kind == "page" then
        local bound = done or completed(338)
        local required = bound and 0 or 1
        local spare = count - required
        if spare > 0 then
            local why = required == 0 and "Chapitre déjà rendu." or "Garde un exemplaire pour le chapitre."
            return "Vendre ou envoyer", note .. ". " .. why, spare
        end
        return "Garder", note .. ". Une page à remettre à Barnil.", 0
    end
    if active or onQuest(quest) then return "Garder", "Un objectif de ton journal utilise cet objet.", 0 end
    if kind == "chapter" and not done then return "Garder", note, 0 end
    if done then
        if kind == "lore" then return "Jetable", note .. " Garde-le si tu veux le relire.", count end
        return "Jetable", "La dernière remise connue pour cet objet est validée.", count
    end
    if kind == "chain" then return "Garder", note, 0 end
    return "Garder", "La remise associée n’est pas encore validée sur ce personnage.", 0
end

local function report(turnIns)
    local manual = turnIns == nil
    if not applies() then
        if manual then print(label .. " — aide aux sacs du guerrier humain.") end
        return
    end
    local counts, protected = inventory()
    local ids = {}
    for id in pairs(counts) do ids[#ids + 1] = id end
    table.sort(ids)
    local actions = 0
    local summary = {}
    for _, id in ipairs(ids) do
        local rule = addon.objets[id]
        local relevant = manual or turnIns[rule[2]] or (rule[1] == "page" and turnIns[338])
        local status, why, spare = advice(rule, counts[id], protected[id])
        if relevant and status and spare > 0 then
            actions = actions + 1
            local itemInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
            local name, link = itemInfo(id)
            local line = status .. " ×" .. spare .. " : " .. (link or name or ("objet #" .. id))
            if manual then
                print(label .. " — " .. line .. ". " .. why)
            elseif #summary < 3 then
                summary[#summary + 1] = line
            end
        end
    end
    if manual and actions == 0 then print(label .. " — aucun objet suivi à libérer dans tes sacs.") end
    if #summary > 0 then
        local more = actions > #summary and " · Liste complète dans Aide → Trier les sacs." or ""
        print(label .. " — tri disponible · " .. table.concat(summary, " · ") .. more)
    end
end

function addon.AfficherTriSacs() report() end
SLASH_FUREURSOLOSACS1 = "/sacguide"
SlashCmdList.FUREURSOLOSACS = addon.AfficherTriSacs

local watchedQuests = {[338] = true}
for _, rule in pairs(addon.objets) do watchedQuests[rule[2]] = true end
local frame = CreateFrame("Frame")
local function flushTurnIns()
    if not pendingTurnIns then return end
    local turnIns = pendingTurnIns
    pendingTurnIns = nil
    report(turnIns)
end
frame:RegisterEvent("QUEST_TURNED_IN")
frame:RegisterEvent("BAG_UPDATE_DELAYED")
frame:SetScript("OnEvent", function(_, event, quest)
    if event == "QUEST_TURNED_IN" then
        if watchedQuests[quest] and applies() then
            if not pendingTurnIns then
                pendingTurnIns = {}
                local batch = pendingTurnIns
                C_Timer.After(0.8, function() if pendingTurnIns == batch then flushTurnIns() end end)
            end
            pendingTurnIns[quest] = true
        end
    else flushTurnIns() end
end)

if GameTooltip and GameTooltip.SetBagItem then
    hooksecurefunc(GameTooltip, "SetBagItem", function(tooltip, bag, slot)
        if not applies() then return end
        local id = getID(bag, slot)
        local rule = id and addon.objets[id]
        if not rule then return end
        local counts, protected = inventory()
        if not counts[id] then return end
        local status, why, spare = advice(rule, counts[id], protected[id])
        if not status then return end
        local total = spare > 0 and (" ×" .. spare .. " dans tes sacs") or ""
        tooltip:AddLine("Fureur solo — " .. status .. total, 0.55, 0.88, 0.63, true)
        tooltip:AddLine(why, 0.86, 0.86, 0.86, true)
        tooltip:Show()
    end)
end
