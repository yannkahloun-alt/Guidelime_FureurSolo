local _, addon = ...
local group = "Fureur solo - Forever"
local activeGuide, previousMode, hookedHost
local loggingOut = false
local hookedBoxes = setmetatable({}, {__mode = "k"})

-- GuideLime 6.026 keeps drawing this icon even in normal-row mode. Its links
-- use byte positions in the original EditBox markup. Invisible colour resets
-- of the same length keep quest, map and chapter links under the cursor.
local pin = "|TInterface\\Addons\\Guidelime\\Icons\\pushpin:12|t"
local spacer = string.rep("|r", math.floor(#pin / 2)) .. string.rep(" ", #pin % 2)

local function isActive()
    return activeGuide and GuidelimeDataChar and GuidelimeDataChar.currentGuide == activeGuide
end

local function restoreMode()
    if activeGuide and GuidelimeDataChar and GuidelimeDataChar.pinOngoingSteps == "DISABLED" then
        GuidelimeDataChar.pinOngoingSteps = previousMode
    end
    activeGuide, previousMode = nil, nil
end

local function syncMode()
    if not isActive() then
        restoreMode()
    elseif GuidelimeDataChar.pinOngoingSteps ~= "DISABLED" then
        previousMode = GuidelimeDataChar.pinOngoingSteps
        GuidelimeDataChar.pinOngoingSteps = "DISABLED"
    end
end

local function clearPin(box, text)
    if isActive() and text and text:sub(1, #pin) == pin then
        box:SetText(spacer .. text:sub(#pin + 1))
    end
end

local function formatRows()
    if not isActive() then return end
    for _, row in pairs(hookedHost.steps or {}) do
        local box = row.textBox
        if row.visible and row.optionalStep and box then
            if not hookedBoxes[box] then
                hookedBoxes[box] = true
                hooksecurefunc(box, "SetText", clearPin)
            end
            clearPin(box, box:GetText())
        end
    end
end

local function attachHost()
    local host = _G.GuidelimeWindow
    if not host or host == hookedHost or not host.titleBox or not host.pinnedStepsFrame then return end
    hookedHost = host
    -- The title is shown or hidden before GuideLime lays out the chapter.
    -- With inline rows the pinned container is hidden after every layout,
    -- including those that create or replace the row widgets.
    hooksecurefunc(host.titleBox, "Show", syncMode)
    hooksecurefunc(host.titleBox, "Hide", syncMode)
    hooksecurefunc(host.pinnedStepsFrame, "Hide", formatRows)
    formatRows()
end

local callbacks = type(Guidelime[group]) == "table" and Guidelime[group] or {}
Guidelime[group] = callbacks

local function queteRendue(id)
    local api = (C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted) or IsQuestFlaggedCompleted
    if not api then return false end
    local ok, rendue = pcall(api, id)
    return ok and (rendue == true or rendue == 1)
end

function callbacks.VerifierCarteSombrefer(context, _, event)
    -- GuideLime ne réévalue les conditions de sac lors d'un BAG_UPDATE
    -- que pour les chapitres marqués. Une carte ou un baril peut tomber au dernier combat.
    if event == "OnLoad" then context.guide.itemUpdate = true end
    -- Le prérequis doit avoir été rendu au feu de Farsen avant que sa suite
    -- puisse s'afficher. La condition initiale IT274268<0 laisse la ligne masquée.
    if queteRendue(96391) then
        context.step.itemReq = nil
    else
        context.step.itemReq = 274268
    end
end

local function queteAuJournal(id)
    if C_QuestLog and C_QuestLog.IsOnQuest then return C_QuestLog.IsOnQuest(id) end
    local indexForQuest = GetQuestLogIndexByID or (C_QuestLog and C_QuestLog.GetLogIndexForQuestID)
    local index = indexForQuest and indexForQuest(id)
    return index and index > 0
end

-- GuideLime 6.026 has no player-level or quest-log condition on a row.
-- IT6948<0 keeps each optional stop hidden until its condition is satisfied.
function callbacks.VerifierLivraisonAuberdine(context, args)
    local afficher
    if args[1] == "prise" then
        afficher = UnitLevel("player") >= 13
    else
        afficher = queteAuJournal(97894)
    end
    if afficher then
        context.step.itemReq = nil
    else
        context.step.itemReq = 6948
    end
end

function callbacks.VerifierPriseBigobox411(context)
    -- La console propose la suite dès la remise des pattes. Une fois la
    -- carcasse nord visitée, le parcours a déjà quitté la console de départ.
    if queteRendue(983) and not queteAuJournal(4723) and not queteRendue(4723) then
        context.step.itemReq = nil
    else
        context.step.itemReq = 6948
    end
end

function callbacks.VerifierBigobox(context, args, event)
    if event == "OnLoad" then context.guide.itemUpdate = true end
    local step = context.step
    local yeux = step.itemReq == 5412
    local quete = yeux and 1001 or 983
    local quantite = yeux and 3 or 6
    -- GuideLime compares counts with strict bounds. Zero hides the row
    -- when the quest is absent, even if the character kept some items.
    if not queteAuJournal(quete) then
        step.itemMin, step.itemMax = nil, 0
    elseif args[1] == "rendu" then
        step.itemMin, step.itemMax = quantite - 1, nil
    else
        step.itemMin, step.itemMax = nil, quantite
    end
end

function callbacks.VerifierPriseBigobox323(context)
    if queteRendue(1001) and not queteRendue(1002) then
        context.step.itemReq = nil
    else
        context.step.itemReq = 6948
    end
end

function callbacks.VerifierBigobox323(context, args, event)
    if event == "OnLoad" then context.guide.itemUpdate = true end
    local step = context.step
    if not queteAuJournal(1002) then
        step.itemMin, step.itemMax = nil, 0
    elseif args[1] == "rendu" then
        step.itemMin, step.itemMax = 5, nil
    else
        step.itemMin, step.itemMax = nil, 6
    end
end

-- Only suggest the next terminal when the prior quest was actually rewarded.
-- Used in both the first Darkshore pass and the later catch-up route.
function callbacks.VerifierPriseBigobox525(context)
    if queteRendue(1002) and not queteAuJournal(1003) and not queteRendue(1003) then
        context.step.itemReq = nil
    else
        context.step.itemReq = 6948
    end
end

-- A level-13 or 14 solo warrior should not be routed into level-16/17 bears.
-- Suppress the early objectives until level 16, retaining the level-20 fallback.
function callbacks.VerifierBigobox525(context, args, event)
    if event == "OnLoad" then context.guide.itemUpdate = true end
    local step = context.step
    if not queteAuJournal(1003) or UnitLevel("player") < 16 then
        step.itemMin, step.itemMax = nil, 0
    elseif args[1] == "rendu" then
        step.itemMin, step.itemMax = 3, nil
    else
        step.itemMin, step.itemMax = nil, 4
    end
end

function callbacks.AfficherParcoursEnLigne(context)
    local name = context.guide.name
    if loggingOut or not GuidelimeDataChar or GuidelimeDataChar.currentGuide ~= name then return end
    if not activeGuide then previousMode = GuidelimeDataChar.pinOngoingSteps end
    activeGuide = name
    syncMode()
    attachHost()
end

function addon.TexteParcoursEnLigne(text, guideGroup)
    if guideGroup ~= group then return text end
    -- Attach the native guide callback to metadata, keeping playable lines
    -- identical so saved completions, skips and notes still match.
    local title = text:match("%[N ([^%]\r\n]+)%]")
    local split = addon.chapitresDecoupes and addon.chapitresDecoupes[title]
    -- A space after the tag produces an empty playable checkbox. Keep the
    -- legacy metadata byte-for-byte in chapters that already have saved notes.
    local spacer = split and "" or " "
    return (text:gsub("(%[N [^%]\r\n]+%])", "%1" .. spacer .. "--OnLoad,OnStepUpdate>>AfficherParcoursEnLigne", 1))
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGOUT")
events:SetScript("OnEvent", function()
    loggingOut = true
    restoreMode()
end)
