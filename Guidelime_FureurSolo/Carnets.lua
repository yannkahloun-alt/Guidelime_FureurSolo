local _, addon = ...
local books = {}
local bookTitles = {["Forge pour le guerrier"] = "Forge", ["Ingénierie du guerrier"] = "Ingenierie"}
local captions = {Forge = "Forge", Ingenierie = "Ingénierie"}
local panel
local zones = {["Stormwind City"] = "Hurlevent", Ironforge = "Forgefer", Tanaris = "Tanaris"}

local function gold(value) return "|cffffd100" .. value .. "|r" end

local function milestone(book, line)
    if book == "Forge" then return tonumber(line:match("^%*Niveaux? (%d+)")) end
    local rank = line:match("^Compétence (%d+)–") or line:match("^(%d+)–")
        or line:match("^À (%d+),") or line:match("^Dès le niveau de personnage %d+ et Ingénierie (%d+)")
    return tonumber(rank)
end

local function coordinates(x, y, zone)
    local position = x .. ", " .. y
    local region = zone ~= "" and ((zones[zone] or zone) .. " • ") or ""
    return "(" .. region .. position .. ")"
end

function addon.EnregistrerCarnet(guide)
    local book = bookTitles[guide.title]
    if not book or type(guide.text) ~= "string" then return end
    local rows = {}
    for raw in guide.text:gmatch("[^\r\n]+") do
        local line = raw:match("^%s*(.-)%s*$")
        if line ~= "" and not line:match("^%[N ") and not line:match("^%[D ") and not line:match("^%[GA ") then
            local rank = milestone(book, line)
            line = line:gsub("%[SK Engineering (%d+)%]", "Objectif de compétence %1.")
                :gsub("%[[GL]%s*([%d%.]+),%s*([%d%.]+)%s*([^%]]*)%]", coordinates)
                :gsub("%*(.-)%*", gold)
            if book == "Ingenierie" then
                line = line:gsub("^(%d+–%d+%.)", gold):gsub("^(Compétence %d+–%d+%.)", gold)
            end
            rows[#rows + 1] = {text = line, rank = rank}
        end
    end
    books[book] = rows
end

local function engineeringRank()
    if C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID then
        local info = C_SkillInfo.GetSkillLineInfoByID(202)
        if info and info.rank and info.rank > 0 then return info.rank end
    end
    if GetProfessions and GetProfessionInfo then
        for _, index in pairs({GetProfessions()}) do
            local name, _, rank, _, _, _, skillID = GetProfessionInfo(index)
            if (skillID == 202 or name == "Engineering" or name == "Ingénierie") and rank and rank > 0 then return rank end
        end
    end
    if GetNumSkillLines and GetSkillLineInfo then
        for i = 1, GetNumSkillLines() do
            local name, header, _, rank = GetSkillLineInfo(i)
            if not header and (name == "Engineering" or name == "Ingénierie") and rank and rank > 0 then return rank end
        end
    end
end

local function currentMilestone(book)
    if book == "Ingenierie" then
        local rank = engineeringRank()
        return rank, rank and ("Ingénierie " .. rank) or "Rang d’ingénierie indisponible"
    end
    local _, class = UnitClass("player")
    local level = UnitLevel("player")
    if class == "WARRIOR" and level and level > 0 then return level, "Guerrier de niveau " .. level end
    return nil, "Choisis le palier du guerrier auquel envoyer tes fournitures."
end

local function layout()
    local scroll = panel.scroll
    local rows = books[panel.book]
    local width, height = scroll:GetWidth(), scroll:GetHeight()
    if not rows or width <= 0 or height <= 0 then return end
    local offset = scroll:GetVerticalScroll()
    local y, chosen = 0, 0
    panel.content:SetWidth(width)
    for i, row in ipairs(rows) do
        local label = panel.labels[i]
        if not label then
            label = panel.content:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
            label:SetJustifyH("LEFT")
            label:SetJustifyV("TOP")
            label:SetWordWrap(true)
            panel.labels[i] = label
        end
        label:Show()
        label:ClearAllPoints()
        label:SetPoint("TOPLEFT", panel.content, "TOPLEFT", 0, -y)
        label:SetWidth(width - 4)
        label:SetText(row.text)
        if panel.jump and row.rank and row.rank <= panel.jump and row.rank > chosen then
            offset, chosen = y, row.rank
        end
        y = y + math.ceil(label:GetStringHeight()) + 12
    end
    for i = #rows + 1, #panel.labels do panel.labels[i]:Hide() end
    panel.content:SetHeight(math.max(height, y))
    scroll:UpdateScrollChildRect()
    scroll:SetVerticalScroll(math.max(0, math.min(offset, y - height)))
    panel.jump = nil
end

local function fit()
    panel:SetSize(math.min(600, UIParent:GetWidth() - 24), math.min(490, UIParent:GetHeight() - 24))
end

local function createPanel()
    panel = CreateFrame("Frame", "FureurSoloCarnets", UIParent, "BackdropTemplate")
    panel:SetPoint("CENTER")
    panel:SetFrameStrata("DIALOG")
    panel:SetToplevel(true)
    panel:SetClampedToScreen(true)
    panel:SetMovable(true)
    panel:EnableMouse(true)
    panel:RegisterForDrag("LeftButton")
    panel:SetScript("OnDragStart", panel.StartMoving)
    panel:SetScript("OnDragStop", panel.StopMovingOrSizing)
    panel:SetBackdrop({bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border", edgeSize = 16,
        insets = {left = 3, right = 3, top = 3, bottom = 3}})
    panel:SetBackdropColor(0.05, 0.06, 0.08, 0.96)
    local close = CreateFrame("Button", nil, panel, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    close:SetScript("OnClick", function() panel:Hide() end)
    UISpecialFrames[#UISpecialFrames + 1] = panel:GetName()
    local title = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 17, -15)
    title:SetText("Carnets de métier")
    panel.buttons = {}
    for i, book in ipairs({"Forge", "Ingenierie"}) do
        local button = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        button:SetSize(100, 23)
        button:SetPoint("TOPLEFT", 15 + (i - 1) * 105, -43)
        button:SetText(captions[book])
        local target = book
        button:SetScript("OnClick", function() addon.OuvrirCarnet(target) end)
        panel.buttons[book] = button
    end
    panel.status = panel:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    panel.status:SetPoint("TOPLEFT", 18, -74)
    panel.status:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -18, -74)
    panel.status:SetJustifyH("LEFT")
    panel.scroll = CreateFrame("ScrollFrame", nil, panel, "UIPanelScrollFrameTemplate")
    panel.scroll:SetPoint("TOPLEFT", 18, -98)
    panel.scroll:SetPoint("BOTTOMRIGHT", -40, 18)
    panel.content = CreateFrame("Frame", nil, panel.scroll)
    panel.content:SetSize(1, 1)
    panel.scroll:SetScrollChild(panel.content)
    panel.labels = {}
    panel.scroll:HookScript("OnSizeChanged", layout)
    UIParent:HookScript("OnSizeChanged", fit)
    fit()
    panel:Hide()
end

function addon.OuvrirCarnet(book)
    book = book or "Ingenierie"
    if not books[book] then return end
    if not panel then createPanel() end
    panel.book = book
    local rank, status = currentMilestone(book)
    panel.status:SetText(status)
    for key, button in pairs(panel.buttons) do button:SetEnabled(key ~= book) end
    panel:Show()
    panel:Raise()
    panel.scroll:SetVerticalScroll(0)
    panel.jump = rank
    layout()
end

SLASH_FUREURSOLOCARNET1 = "/carnetfury"
SlashCmdList.FUREURSOLOCARNET = function(message)
    local arg = (message or ""):match("^%s*(.-)%s*$"):lower()
    if arg == "forge" then
        addon.OuvrirCarnet("Forge")
    elseif arg == "" or arg == "ingenierie" or arg == "ingénierie" or arg == "ingé" then
        addon.OuvrirCarnet("Ingenierie")
    else
        print("Fureur solo — /carnetfury forge ou /carnetfury ingé")
    end
end
