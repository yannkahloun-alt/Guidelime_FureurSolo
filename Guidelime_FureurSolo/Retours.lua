local _, addon = ...
local groupName = "Fureur solo - Forever"
local guides = {}
local reasons = {"Repère incorrect", "Prérequis manquant", "Combat difficile en solo", "Détour trop long", "Autre"}
local form, export, help, toolbar
local pageSize = 12

-- GuideLime 6.026 reparses this same table in place and marks its published
-- step objects active. Keep the chapter reference, never cache its steps.
function addon.EnregistrerGuide(text, group)
    if addon.TexteParcoursEnLigne then text = addon.TexteParcoursEnLigne(text, group) end
    local guide = Guidelime.registerGuide(text, group)
    if guide and group == groupName and guide.name then
        if addon.RaccorderReperesElwynn then addon.RaccorderReperesElwynn(guide) end
        guides[guide.name] = guide
        if addon.IndexerRemises then addon.IndexerRemises(guide) end
        if addon.EnregistrerCarnet then addon.EnregistrerCarnet(guide) end
    end
    return guide
end

local function entries()
    if type(FureurSoloRetours) ~= "table" then FureurSoloRetours = {} end
    return FureurSoloRetours
end

local function oneLine(value)
    return (tostring(value or ""):gsub("[%c]+", " "):gsub("%s+", " "):match("^%s*(.-)%s*$"))
end

local function labelForStep(step)
    local text = (step.text or ""):gsub("%-%-.*$", ""):gsub("%[Q[ACTS](%d+)[^%]]*%]", " #%1 "):gsub("%[.-%]", ""):gsub("%*", "")
    return oneLine(text)
end

local function snapshot()
    local selected = GuidelimeDataChar and GuidelimeDataChar.currentGuide
    if selected == "" then selected = nil end
    local guide = selected and guides[selected]
    local spot = {chapter = selected or "Aucun guide", level = UnitLevel("player"), zone = GetRealZoneText(), when = date("%Y-%m-%d %H:%M")}
    if C_Map and C_Map.GetBestMapForUnit and C_Map.GetPlayerMapPosition then
        spot.map = C_Map.GetBestMapForUnit("player")
        local pos = spot.map and C_Map.GetPlayerMapPosition(spot.map, "player")
        if pos then
            local x, y = pos:GetXY()
            if x and y and (x ~= 0 or y ~= 0) then spot.x, spot.y = x * 100, y * 100 end
        end
    end
    local steps, primary, first = {}, nil, nil
    for _, step in ipairs(guide and guide.steps or {}) do
        -- Only playable lines get "index" on loading the chapter.
        if step.index and step.line then
            local ids, seen = {}, {}
            for _, element in ipairs(step.elements or {}) do
                local id = element.questId
                if id and not seen[id] then ids[#ids + 1], seen[id] = tostring(id), true end
            end
            steps[#steps + 1] = {line = step.line, index = step.index, text = labelForStep(step), quests = table.concat(ids, ", ")}
            if step.active and not step.completed and not step.skip then
                first = first or #steps
                if GuidelimeDataChar.pinOngoingSteps == "DISABLED" or not step.optional or step.completeWithNext then primary = primary or #steps end
            end
        end
    end
    return spot, steps, primary or first
end

local function location(record)
    local where = record.zone or "Zone inconnue"
    if record.map then where = where .. " (#" .. record.map .. ")" end
    if record.x and record.y then where = where .. (" %.1f, %.1f"):format(record.x, record.y) end
    return where
end

local function displayChapter(spot)
    return ((spot.chapter or "Aucun guide"):gsub("^Fureur solo %- Forever ", ""))
end

local function makeWindow(name, title, width, height)
    local panel = CreateFrame("Frame", name, UIParent, "BackdropTemplate")
    panel:SetSize(width, height)
    panel:SetPoint("CENTER")
    panel:SetClampedToScreen(true)
    panel:SetFrameStrata("DIALOG")
    panel:SetToplevel(true)
    panel:EnableMouse(true)
    panel:SetMovable(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    panel:SetBackdrop({bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 16, insets = {left=3, right=3, top=3, bottom=3}})
    panel:SetBackdropColor(0.05, 0.06, 0.08, 0.96)
    local heading = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    heading:SetPoint("TOPLEFT", 16, -16)
    heading:SetText(title)
    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    close:SetScript("OnClick", function() panel:Hide() end)
    UISpecialFrames[#UISpecialFrames + 1] = name
    panel:Hide()
    return panel
end

local function button(parent, text, width, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width, 23)
    b:SetText(text)
    b:SetScript("OnClick", onClick)
    return b
end

local function label(panel, x, y, width, font)
    local f = panel:CreateFontString(nil, "OVERLAY", font or "GameFontHighlight")
    f:SetPoint("TOPLEFT", panel, "TOPLEFT", x, -y)
    f:SetWidth(width)
    f:SetJustifyH("LEFT")
    return f
end

local function setStep(index)
    form.selected = index
    local step = index and form.steps[index]
    form.stepText:SetText(step and ("Ligne " .. step.line .. " • " .. step.text) or "Aucune étape active. Tu peux signaler le chapitre ou choisir une ligne.")
    form.questText:SetText(step and step.quests ~= "" and ("Quête(s) " .. step.quests) or "")
    form.previous:SetEnabled(index and index > 1 or not index and #form.steps > 0)
    form.next:SetEnabled(index and index < #form.steps or not index and #form.steps > 0)
end

local function selectReason(index)
    form.reason = index
    for i, b in ipairs(form.reasonButtons) do
        if index == i then b:LockHighlight() else b:UnlockHighlight() end
    end
    form.save:SetEnabled(index ~= nil)
end

local function saveReport()
    if not form.spot or not form.reason then return end
    local record = form.spot
    local step = form.selected and form.steps[form.selected]
    if step then record.line, record.index, record.step, record.quests = step.line, step.index, step.text, step.quests end
    record.reason, record.note = reasons[form.reason], oneLine(form.note:GetText())
    local log = entries()
    log[#log + 1] = record
    form:Hide()
    print("|cff88d79bFureur solo|r — retour nº" .. #log .. " enregistré dans ton journal.")
end

local showExport
local function makeForm()
    form = makeWindow("FureurSoloFenetreRetour", "Signaler une étape", 500, 365)
    form.chapter = label(form, 18, 49, 455, "GameFontNormal")
    form.stepText = label(form, 18, 76, 459)
    form.stepText:SetHeight(45)
    form.stepText:SetJustifyV("TOP")
    if form.stepText.SetMaxLines then form.stepText:SetMaxLines(3) end
    form.questText = label(form, 18, 127, 270, "GameFontHighlightSmall")
    form.previous = button(form, "‹ Préc.", 63, function() setStep(form.selected and form.selected - 1 or #form.steps) end)
    form.previous:SetPoint("TOPLEFT", 333, -119)
    form.next = button(form, "Suiv. ›", 63, function() setStep(form.selected and form.selected + 1 or 1) end)
    form.next:SetPoint("LEFT", form.previous, "RIGHT", 8, 0)
    form.place = label(form, 18, 153, 458, "GameFontHighlightSmall")
    form.reasonButtons = {}
    local widths = {145, 150, 158, 145, 150}
    local points = {{18,180},{169,180},{325,180},{18,207},{169,207}}
    for i, reason in ipairs(reasons) do
        local index = i
        local b = button(form, reason, widths[i], function() selectReason(index) end)
        b:SetPoint("TOPLEFT", points[i][1], -points[i][2])
        form.reasonButtons[i] = b
    end
    label(form, 19, 245, 440, "GameFontNormal"):SetText("Note facultative")
    form.note = CreateFrame("EditBox", nil, form, "InputBoxTemplate")
    form.note:SetAutoFocus(false)
    form.note:SetMaxLetters(300)
    form.note:SetSize(453, 25)
    form.note:SetPoint("TOPLEFT", 24, -265)
    form.note:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    form.note:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    form.save = button(form, "Enregistrer", 125, saveReport)
    form.save:SetPoint("BOTTOMRIGHT", -18, 19)
    local journal = button(form, "Journal des retours", 152, function() showExport(false) end)
    journal:SetPoint("BOTTOMLEFT", 18, 19)
    form:SetScript("OnHide", function(self) self.note:ClearFocus(); self.spot = nil; self.steps = {} end)
end

function addon.OuvrirRetours()
    if not form then makeForm() end
    if help then help:Hide() end
    if export then export:Hide() end
    -- Snapshot now: a kill, turn-in or movement while typing must not shift the report.
    local spot, steps, selected = snapshot()
    form.spot, form.steps = spot, steps
    form.chapter:SetText(displayChapter(spot))
    form.place:SetText("Niveau " .. (spot.level or "?") .. " • " .. location(spot))
    setStep(selected)
    form.note:SetText("")
    selectReason(nil)
    form:Show()
    form:Raise()
end

local function selectPage()
    export.copyOnPage = true
    export.edit:SetFocus()
    export.edit:HighlightText()
    export.legend:SetText("Texte sélectionné. Utilise le raccourci Copier.")
end

local function renderPage(page)
    local log = entries()
    local total = #log
    local pages = math.max(1, math.ceil(total / pageSize))
    page = math.max(1, math.min(pages, page))
    export.page = page
    local first = (page - 1) * pageSize + 1
    local last = math.min(page * pageSize, total)
    local text = {"Fureur solo | Retours de parcours"}
    for i = first, last do
        local r = log[i]
        text[#text + 1] = ("#%d • %s • %s • niveau %s • %s"):format(i, r.when or "", r.reason or "Autre", r.level or "?", location(r))
        text[#text + 1] = displayChapter(r) .. (r.index and (" • étape " .. r.index) or "") .. (r.line and (" • ligne " .. r.line) or "") .. (r.quests and r.quests ~= "" and (" • quêtes " .. r.quests) or "")
        if r.step and r.step ~= "" then text[#text + 1] = r.step end
        if r.note and r.note ~= "" then text[#text + 1] = r.note end
        text[#text + 1] = ""
    end
    export.legend:SetText(total > 0 and ("Retours %d à %d sur %d"):format(first, last, total) or "Le journal de ce personnage est vide.")
    export.edit:SetText(total > 0 and table.concat(text, "\n") or "")
    export.edit:SetCursorPosition(0)
    export.scroll:SetVerticalScroll(0)
    export.edit:ClearFocus()
    export.edit:HighlightText(0, 0)
    export.select:SetEnabled(total > 0)
    export.previous:SetEnabled(page > 1)
    export.next:SetEnabled(page < pages)
    if export.copyOnPage and total > 0 then selectPage() end
end

showExport = function(selectForCopy)
    if not export then
        export = makeWindow("FureurSoloExportRetours", "Journal des retours", 510, 365)
        export.legend = label(export, 18, 49, 465)
        export.scroll = CreateFrame("ScrollFrame", nil, export, "UIPanelScrollFrameTemplate")
        export.scroll:SetPoint("TOPLEFT", 20, -80)
        export.scroll:SetPoint("BOTTOMRIGHT", -42, 62)
        export.edit = CreateFrame("EditBox", nil, export.scroll)
        export.edit:SetMultiLine(true)
        export.edit:SetAutoFocus(false)
        export.edit:SetFontObject(ChatFontNormal)
        export.edit:SetWidth(446)
        export.edit:SetHeight(215)
        if export.edit.GetNumLines then
            export.edit:SetScript("OnTextChanged", function(self)
                self:SetHeight(math.max(215, self:GetNumLines() * (select(2, self:GetFont()) or 14) + 14))
            end)
        end
        export.edit:SetScript("OnEscapePressed", function() export:Hide() end)
        export.scroll:SetScrollChild(export.edit)
        export.previous = button(export, "Page précédente", 128, function() renderPage(export.page - 1) end)
        export.previous:SetPoint("BOTTOMLEFT", 18, 18)
        export.next = button(export, "Page suivante", 125, function() renderPage(export.page + 1) end)
        export.next:SetPoint("LEFT", export.previous, "RIGHT", 5, 0)
        export.select = button(export, "Sélectionner le texte", 157, selectPage)
        export.select:SetPoint("BOTTOMRIGHT", -18, 18)
        export:SetScript("OnHide", function() export.edit:ClearFocus() end)
    end
    if form then form:Hide() end
    if help then help:Hide() end
    export.copyOnPage = selectForCopy
    export:Show()
    export:Raise()
    renderPage(math.max(1, math.ceil(#entries() / pageSize)))
end

SLASH_FUREURSOLORETOURS1 = "/retourfury"
SlashCmdList.FUREURSOLORETOURS = function(message)
    if oneLine(message):lower() == "export" then showExport(true) else addon.OuvrirRetours() end
end

local function showHelp()
    if not help then
        help = makeWindow("FureurSoloAide", "Aide du parcours", 430, 264)
        help.chapter = label(help, 18, 47, 394, "GameFontNormal")
        label(help, 18, 82, 394):SetText("Affiche dans la discussion les remises prévues ou les objets à trier.")
        local quests = button(help, "Quêtes du parcours", 169, function()
            help:Hide()
            addon.AfficherQuetesParcours()
        end)
        quests:SetPoint("TOPLEFT", 18, -118)
        local bags = button(help, "Trier les sacs", 144, function()
            help:Hide()
            addon.AfficherTriSacs()
        end)
        bags:SetPoint("LEFT", quests, "RIGHT", 8, 0)
        label(help, 18, 158, 394):SetText("Ouvre une fiche métier en gardant ton étape en cours.")
        local forge = button(help, "Forge", 169, function()
            help:Hide()
            addon.OuvrirCarnet("Forge")
        end)
        forge:SetPoint("TOPLEFT", 18, -181)
        local engineering = button(help, "Ingénierie", 144, function()
            help:Hide()
            addon.OuvrirCarnet("Ingenierie")
        end)
        engineering:SetPoint("LEFT", forge, "RIGHT", 8, 0)
        local journal = button(help, "Journal des retours", 169, function() showExport(false) end)
        journal:SetPoint("BOTTOMLEFT", 18, 17)
    end
    local chapter = GuidelimeDataChar and GuidelimeDataChar.currentGuide
    help.chapter:SetText(displayChapter({chapter = chapter}))
    help:Show()
    help:Raise()
end

local discovery
local function attachToolbar()
    local host = _G.GuidelimeWindow
    if not host or toolbar then return end
    if discovery then discovery:Cancel(); discovery = nil end
    toolbar = CreateFrame("Frame", nil, host)
    local toolbarWidth = 65 + 79 + 54 + 2 * 3
    toolbar:SetSize(toolbarWidth, 24)
    toolbar:SetClampedToScreen(true)
    local function showForChapter()
        if addon.ActualiserVeilleQuetes then addon.ActualiserVeilleQuetes() end
        toolbar:SetShown(GuidelimeDataChar ~= nil and guides[GuidelimeDataChar.currentGuide] ~= nil)
    end
    local function position()
        local top, bottom = host:GetTop(), host:GetBottom()
        local left, right = host:GetLeft(), host:GetRight()
        local scale = UIParent:GetEffectiveScale() / host:GetEffectiveScale()
        local screenHeight, screenWidth = UIParent:GetHeight() * scale, UIParent:GetWidth() * scale
        local pin = GuidelimeDataChar and GuidelimeDataChar.pinOngoingSteps
        toolbar:ClearAllPoints()
        if top and screenHeight - top >= 26 and pin ~= "ABOVE" then
            toolbar:SetPoint("BOTTOMLEFT", host, "TOPLEFT", 3, 1)
        elseif bottom and bottom >= 26 and pin ~= "BELOW" then
            toolbar:SetPoint("TOPLEFT", host, "BOTTOMLEFT", 3, -1)
        elseif right and screenWidth - right >= toolbarWidth + 2 then
            toolbar:SetPoint("TOPLEFT", host, "TOPRIGHT", 2, 0)
        elseif left and left >= toolbarWidth + 2 then
            toolbar:SetPoint("TOPRIGHT", host, "TOPLEFT", -2, 0)
        else
            toolbar:SetPoint("BOTTOMLEFT", host, "BOTTOMLEFT", 3, 2)
        end
        showForChapter()
    end
    position()
    host:HookScript("OnShow", position)
    host:HookScript("OnSizeChanged", position)
    host:HookScript("OnEnter", showForChapter)
    hooksecurefunc(host, "StopMovingOrSizing", position)
    -- GuideLime invokes Show or Hide on its title on each chapter redraw,
    -- even when the user has disabled guide titles.
    if host.titleBox then
        hooksecurefunc(host.titleBox, "Show", position)
        hooksecurefunc(host.titleBox, "Hide", position)
    end
    local planner = button(toolbar, "Armes", 65, function() if addon.OuvrirArmes then addon.OuvrirArmes() end end)
    planner:SetPoint("LEFT")
    local feedback = button(toolbar, "Signaler", 79, addon.OuvrirRetours)
    feedback:SetPoint("LEFT", planner, "RIGHT", 3, 0)
    local assistance = button(toolbar, "Aide", 54, showHelp)
    assistance:SetPoint("LEFT", feedback, "RIGHT", 3, 0)
end

local startup = CreateFrame("Frame")
startup:RegisterEvent("PLAYER_LOGIN")
startup:SetScript("OnEvent", function()
    local _, class = UnitClass("player")
    local _, race = UnitRace("player")
    if race ~= "Human" or class ~= "WARRIOR" then return end
    -- The engine can first create its window several seconds after login, or
    -- much later via the private guide-selection path. Stop polling on attach.
    attachToolbar()
    if not toolbar and not discovery then discovery = C_Timer.NewTicker(1, attachToolbar) end
end)
