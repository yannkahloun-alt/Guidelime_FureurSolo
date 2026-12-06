local _, addon = ...

-- Les niveaux de route des récompenses sont distincts du niveau minimum de leur quête.
local weapons = {
    {id=2847,  name="Épée courte en cuivre",     level=4,  route=4,  skill=43,  low=9, high=18, speed=2.50, stats="+1 Force", forge=25},
    {id=2850,  name="Épée courte en bronze",     level=19, route=19, skill=43,  low=21, high=40, speed=2.50, stats="+3 Agilité", forge=95},
    {id=3849,  name="Épée courte en fer trempé", level=27, route=27, skill=43,  low=21, high=39, speed=1.80, stats="+5 Endurance", forge=135},
    {id=274928,name="Couperet de Kurty",         level=36, route=37, skill=44,  low=30, high=56, speed=2.00, stats="+6 Endurance, +2 Défense", quest=94861, where="Scierie de Turner"},
    {id=274920,name="Découpeuse du Crépuscule",  level=36, route=39, skill=43,  low=39, high=73, speed=2.50, stats="+4 Endurance, +10 puissance d’attaque", quest=94877, where="Fort-Lointain"},
    {id=7945,  name="Grande masse noire",        level=41, route=41, skill=54,  low=49, high=93, speed=2.60, stats="+8 Force", forge=205},
    {id=275025,name="Écrase-Ogre de Dunston",    level=38, route=43, skill=54,  low=54, high=101,speed=2.60, stats="+10 Force, +4 Endurance", quest=94927, where="Guet de Terral"},
    {id=12774, name="Courroux de l’aube",        level=50, route=50, skill=44,  low=53, high=100,speed=2.10, stats="+14 au score de critique", forge=250},
}
local byID, byQuest = {}, {}
for index, weapon in ipairs(weapons) do
    byID[weapon.id] = weapon
    if weapon.quest then byQuest[weapon.quest] = index end
end

local skillBySubclass = {[0]=44,[1]=172,[4]=54,[5]=160,[6]=229,[7]=43,[8]=55,[10]=136,[13]=473,[15]=173}
local skillNames = {[43]="Épées",[44]="Haches",[54]="Masses",[173]="Dagues",[473]="Armes de pugilat"}
local skillSpells = {[43]=201,[44]=196,[54]=198,[173]=1180,[473]=15590}
local allowedOffhand = {INVTYPE_WEAPON=true, INVTYPE_WEAPONOFFHAND=true}
local statLabels = {
    {"ITEM_MOD_STRENGTH_SHORT","For"}, {"ITEM_MOD_AGILITY_SHORT","Agi"},
    {"ITEM_MOD_STAMINA_SHORT","End"}, {"ITEM_MOD_ATTACK_POWER_SHORT","PA"},
    {"ITEM_MOD_HIT_RATING_SHORT","toucher"}, {"ITEM_MOD_CRIT_RATING_SHORT","crit."},
    {"ITEM_MOD_DEFENSE_SKILL_RATING_SHORT","défense"},
}
local getInfo = C_Item and C_Item.GetItemInfo or GetItemInfo
local getStats = C_Item and C_Item.GetItemStats or GetItemStats
local getCount = C_Item and C_Item.GetItemCount or GetItemCount
local getDone = C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted or IsQuestFlaggedCompleted
local frame, scanner, pendingChoice, selected, refreshPending
local relevant, requested = {}, {}
local enchantNames = {[803]="Arme flamboyante",[1900]="Croisé"}
local function accessible(value)
    return not issecretvalue or not issecretvalue(value)
end
local function decimal(value, places)
    return (string.format("%." .. (places or 1) .. "f",value):gsub("%.",","))
end

local function skillInfo(id)
    if not id then return end
    if C_SkillInfo and C_SkillInfo.GetSkillLineInfoByID then
        local info = C_SkillInfo.GetSkillLineInfoByID(id)
        if info and info.rank and info.maxRank and info.maxRank > 0 then
            return info.rank, info.maxRank, info.modifier or 0
        end
    end
    if GetNumSkillLines and GetSkillLineInfo and skillSpells[id] then
        local spellName
        if C_Spell and C_Spell.GetSpellName then spellName = C_Spell.GetSpellName(skillSpells[id])
        elseif GetSpellInfo then spellName = GetSpellInfo(skillSpells[id]) end
        for i=1,GetNumSkillLines() do
            local name, header, _, rank, _, bonus, maximum = GetSkillLineInfo(i)
            if not header and name == spellName then return rank, maximum, bonus or 0 end
        end
    end
end

local function skillText(id)
    local rank, cap, bonus = skillInfo(id)
    local name = skillNames[id] or "Compétence"
    if not rank then return name .. " · vérifie le maniement chez le maître d’armes" end
    local suffix = bonus ~= 0 and string.format(" (%+d)",bonus) or ""
    return name .. " " .. rank .. "/" .. cap .. suffix
end

local function readLine(data, left, right)
    if not accessible(left) or not accessible(right) then return end
    local function scan(text)
        if type(text) ~= "string" then return end
        text = text:gsub("|c%x%x%x%x%x%x%x%x",""):gsub("|r",""):gsub(",","."):gsub(" "," "):gsub(" "," ")
        local lower = text:lower()
        local speed = lower:match("speed%s*:?%s*([%d%.]+)") or lower:match("vitesse%s*:?%s*([%d%.]+)")
        if speed then data.speed = tonumber(speed) end
        local dps = lower:match("([%d%.]+)%s+damage per second") or lower:match("([%d%.]+)%s+dégâts par seconde")
        if dps then data.dps = tonumber(dps) end
        local enchant = text:match("^[Ee]nchanted:%s*(.+)") or text:match("^Enchantement%s*:%s*(.+)") or text:match("^Enchanté%s*:%s*(.+)")
        if enchant then data.enchantName = enchant end
        if not data.low and (lower:find("damage",1,true) or lower:find("dégâts",1,true)) then
            local low, high = lower:match("(%d+)%s*%-%s*(%d+)")
            if low and high then data.low, data.high = tonumber(low), tonumber(high) end
        end
    end
    scan(left)
    scan(right)
end

local function readTooltip(data, link)
    if C_TooltipInfo and C_TooltipInfo.GetHyperlink then
        local tip = C_TooltipInfo.GetHyperlink(link)
        if tip and tip.lines then
            for _,line in ipairs(tip.lines) do readLine(data,line.leftText,line.rightText) end
            if data.dps or data.speed then return end
        end
    end
    if not scanner then
        scanner = CreateFrame("GameTooltip","FureurSoloArmeScan",UIParent,"GameTooltipTemplate")
    end
    scanner:SetOwner(UIParent,"ANCHOR_NONE")
    scanner:ClearLines()
    scanner:SetHyperlink(link)
    for i=1,scanner:NumLines() do
        local left = _G["FureurSoloArmeScanTextLeft"..i]
        local right = _G["FureurSoloArmeScanTextRight"..i]
        readLine(data,left and left:GetText(),right and right:GetText())
    end
    scanner:Hide()
end

local function readItem(id, link)
    local ref = byID[id]
    local name, cached, _, _, requirement, _, _, _, equip, _, _, class, subclass = getInfo(link or id)
    if not equip and C_Item and C_Item.GetItemInfoInstant then
        local _, _, _, location, _, kind, sub = C_Item.GetItemInfoInstant(id)
        equip, class, subclass = location, kind, sub
    end
    local data = {id=id,name=name or (ref and ref.name) or ("Objet #"..id),link=link or cached,
        equip=equip,required=requirement,class=class,skill=ref and ref.skill or skillBySubclass[subclass]}
    relevant[id] = true
    if not cached and not requested[id] and C_Item and C_Item.RequestLoadItemDataByID then
        requested[id] = true
        C_Item.RequestLoadItemDataByID(id)
    end
    if data.link and (class == 2 or ref) then
        -- Unrestricted tooltip data can be unavailable briefly during item caching.
        if not InCombatLockdown or not InCombatLockdown() then pcall(readTooltip,data,data.link) end
        local stats
        if getStats then
            local ok, value = pcall(getStats,data.link)
            if ok and accessible(value) then stats=value end
        end
        if stats then
            local parts = {}
            for _, pair in ipairs(statLabels) do
                local value = stats[pair[1]]
                if accessible(value) and type(value)=="number" and value ~= 0 then
                    parts[#parts+1] = string.format("%+d %s",value,pair[2])
                end
            end
            data.stats = #parts > 0 and table.concat(parts,", ") or nil
            local dps = stats.ITEM_MOD_DAMAGE_PER_SECOND_SHORT
            if not data.dps and accessible(dps) and type(dps)=="number" and dps>0 then data.dps=dps end
        end
        data.enchant = tonumber(data.link:match("item:%d+:(%d+)")) or 0
    end
    if not data.dps and data.low and data.high and data.speed and data.speed>0 then
        data.dps=(data.low+data.high)/(2*data.speed)
    end
    if ref then
        data.dps=data.dps or (ref.low+ref.high)/(2*ref.speed)
        data.speed=data.speed or ref.speed
        data.stats=data.stats or ref.stats
        data.equip=data.equip or "INVTYPE_WEAPON"
        data.class=data.class or 2
    end
    return data
end

local function equipped(slot)
    local id=GetInventoryItemID("player",slot)
    if not id then return {empty=true,name="Emplacement libre"} end
    local link=GetInventoryItemLink("player",slot)
    local item = readItem(id,link)
    if not link then item.enchant=nil end
    return item
end

local function canDual(level)
    if level<20 then return false end
    if CanDualWield then return CanDualWield() end
    if C_SpellBook and C_SpellBook.IsSpellKnown then return C_SpellBook.IsSpellKnown(674) end
    if IsPlayerSpell then return IsPlayerSpell(674) end
    if IsSpellKnown then return IsSpellKnown(674) end
    return nil
end

local function metrics(item)
    if item.empty then return "" end
    if item.class and item.class~=2 then return "Équipement défensif" end
    local parts={item.dps and (decimal(item.dps).." DPS") or "DPS indisponible"}
    if item.speed then parts[#parts+1]=decimal(item.speed,2).." s" end
    if item.stats then parts[#parts+1]=item.stats end
    return table.concat(parts,"  ·  ")
end

local function possession(w)
    if not getCount then return nil end
    return getCount(w.id,true) -- personnage courant, banque comprise
end
local function questDone(w)
    if w.quest and getDone then return getDone(w.quest) end
end
local function acquiredOrGone(w)
    return questDone(w) or (possession(w) or 0)>0
end

local function delta(item, candidate, off, dual)
    if off and (not dual or not allowedOffhand[candidate.equip]) then return nil end
    if item.empty or (item.class and item.class~=2) then return candidate.dps end
    if item.dps then return candidate.dps-item.dps end
end

local function plan(w, item, main, off, level, dual, preview)
    local held=possession(w)
    local done=questDone(w)
    if w.quest and (main.id==w.id or off.id==w.id) then return "Récompense déjà équipée sur ton guerrier." end
    if w.quest and done and (not held or held==0) then
        return "Quête déjà rendue. Cette récompense n’est plus à obtenir auprès du donneur."
    end
    local minLevel = math.max(w.level,item.required or 0)
    if level<minLevel then return "À préparer pour le niveau "..minLevel..". Équipe tes meilleures armes actuelles jusque-là." end
    local dm = delta(main,item,false,dual)
    -- Une arme à deux mains en main droite bloque l'autre emplacement.
    local dg = main.equip~="INVTYPE_2HWEAPON" and delta(off,item,true,dual) or nil
    if not dm and not dg then return "Les dégâts des armes portées sont en cours de lecture. Survole-les pour ouvrir leurs infobulles." end
    local target, gain = main, dm
    -- Si la nouvelle arme renforce les deux mains, garde le meilleur DPS à droite
    -- et conserve l’ancienne arme (et son enchantement) à gauche.
    local movedGain = dual and dm and dm>0.05 and main.dps and delta(off,main,true,dual)
    local moveMain = movedGain and movedGain>0.05 and (off.empty or off.enchant==0)
    if not moveMain then
        if dg and (not dm or dg>dm) then target,gain=off,dg end
        if target.enchant and target.enchant>0 and dm and dg then
            if target==main and dg>0.05 and (off.empty or off.enchant==0) then target,gain=off,dg
            elseif target==off and dm>0.05 and main.enchant==0 then target,gain=main,dm end
        end
    end
    if gain<=0.05 then
        if not dm or (dual and main.equip~="INVTYPE_2HWEAPON" and allowedOffhand[item.equip] and not dg) then
            return "Comparaison en attente. Le DPS d’une arme équipée reste à lire."
        end
        if level==19 and w.id==2850 then
            return "Garde ta main droite. Tu peux préparer cette épée pour la main gauche après l’apprentissage d’Ambidextrie au niveau 20."
        end
        if w.forge then return "Garde les composants de forge. Le DPS d’arme n’améliore aucune main disponible." end
        if preview then return "Tes armes égalent ou dépassent son DPS de base. Tu peux passer les peaux si seule la masse t’intéresse." end
        return "Tes armes égalent ou dépassent son DPS de base. Compare les bonus avant de choisir la récompense."
    end
    local hand=target==main and "main droite" or "main gauche"
    local use
    if w.quest then
        use = held and held>0 and "Tu possèdes déjà cette arme." or "Prends cette récompense si le gain te convient."
        if preview and not (held and held>0) then use="Gain possible avec tes armes actuelles." end
    elseif held and held>0 and main.id~=w.id and off.id~=w.id then
        use="Un exemplaire se trouve déjà sur ton personnage ou en banque."
    elseif w.id==7945 and not acquiredOrGone(weapons[7]) then
        use="Attends la comparaison avec la masse de Dunston avant de commander le mithril."
    else
        use="Un exemplaire peut améliorer ta "..hand.."."
    end
    if moveMain then
        local note = main.enchant and main.enchant>0 and " Son enchantement est conservé." or ""
        local replacement = off.empty and "" or (" à la place de "..off.name)
        return use.." En main droite, +"..decimal(gain).." DPS d’arme. Passe "..main.name.." en main gauche"..replacement.."."..note
    end
    if target.empty then return use.." Emplacement libre en "..hand.."." end
    if target.class and target.class~=2 then return use.." Le bouclier occupe actuellement cette main." end
    local msg=use.." Comparaison en "..hand.." : +"..decimal(gain).." DPS d’arme."
    if target.enchant and target.enchant>0 then
        msg=msg.." Ton arme porte un enchantement permanent. Compare son effet avant de la remplacer."
    elseif target.enchant==nil and target.class==2 then
        msg=msg.." L’enchantement de l’arme équipée reste à vérifier."
    end
    return msg
end

function addon.ConseilArmeQuete(questID, preview)
    local w=weapons[byQuest[questID]]
    if not w or select(2,UnitClass("player"))~="WARRIOR" then return end
    local level=UnitLevel("player")
    local item=readItem(w.id)
    local required=math.max(item.required or 0,w.level)
    local eligible = preview and math.max(level,required) or level
    local when = preview and level<required and (" · utilisable au niveau "..required) or ""
    local advice=plan(w,item,equipped(16),equipped(17),eligible,canDual(level),preview)
    return (item.link or item.name).." ("..decimal(item.dps).." DPS"..when..") — "..advice
end

local function statusFor(w,level)
    if w.quest then
        if questDone(w) then return "Quête rendue" end
        if C_QuestLog and C_QuestLog.IsOnQuest and C_QuestLog.IsOnQuest(w.quest) then return "Quête en cours" end
        return "Niv. "..w.level.." minimum · selon ta progression dans les quêtes"
    end
    return "Forge "..w.forge.." · équipement au niveau "..w.level
end

local function makeLabel(parent,x,y,width,font)
    local label=parent:CreateFontString(nil,"OVERLAY",font or "GameFontHighlight")
    label:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    label:SetWidth(width)
    label:SetJustifyH("LEFT")
    label:SetJustifyV("TOP")
    return label
end
local function withTooltip(widget)
    widget:SetScript("OnEnter",function(self)
        if not self.item then return end
        GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
        if self.slot then GameTooltip:SetInventoryItem("player",self.slot)
        elseif self.item.link then GameTooltip:SetHyperlink(self.item.link)
        elseif GameTooltip.SetItemByID then GameTooltip:SetItemByID(self.item.id) end
        GameTooltip:Show()
    end)
    widget:SetScript("OnLeave",function() GameTooltip:Hide() end)
end
local function itemWidget(parent,x,y,width,height,slot)
    local box=CreateFrame("Button",nil,parent)
    box:SetSize(width,height)
    box:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    box.slot=slot
    box.name=makeLabel(box,0,0,width,"GameFontNormal")
    box.details=makeLabel(box,0,-21,width,"GameFontHighlightSmall")
    withTooltip(box)
    return box
end

local function paintHand(box,item,dual)
    box.item=not item.empty and item or nil
    local header=box.slot==16 and "Main droite" or "Main gauche"
    box.name:SetText(header.."  ·  "..item.name)
    local lines={}
    if not item.empty then
        lines[#lines+1]=metrics(item)
        if item.class==2 then
            lines[#lines+1]=skillText(item.skill)
            if (item.enchant or 0)>0 then
                lines[#lines+1]="Enchantement : "..(item.enchantName or enchantNames[item.enchant] or ("n° "..item.enchant))
            end
        end
    end
    if box.slot==17 and not dual then
        lines[#lines+1]=dual==false and "Ambidextrie à apprendre au niveau 20." or "Vérifie Ambidextrie auprès du maître guerrier."
    end
    box.details:SetText(table.concat(lines,"\n"))
end

local function defaultChoice(level)
    local best=1
    for i,w in ipairs(weapons) do
        if w.route<=level and not (w.quest and questDone(w) and (possession(w) or 0)==0) then best=i end
    end
    return best
end

local function repaint()
    if not frame or not frame:IsShown() then return end
    local level=UnitLevel("player")
    local dual=canDual(level)
    local main,off=equipped(16),equipped(17)
    selected=selected or pendingChoice or defaultChoice(level)
    local w=weapons[selected]
    local item=readItem(w.id)
    paintHand(frame.main,main,dual)
    paintHand(frame.off,off,dual)
    for i,b in ipairs(frame.rows) do
        if i==selected then b:LockHighlight() else b:UnlockHighlight() end
    end
    frame.candidate.item=item
    frame.candidate.name:SetText(item.name)
    frame.candidate.details:SetText(metrics(item).."\n"..skillText(item.skill))
    frame.source:SetText(statusFor(w,level)..(w.where and ("\n"..w.where.." · quête "..w.quest) or ""))
    local numbers={}
    for i,hand in ipairs({main,off}) do
        local compatible=i==1 or (dual and main.equip~="INVTYPE_2HWEAPON" and allowedOffhand[item.equip])
        local text
        if not compatible then text="emplacement indisponible"
        elseif hand.empty then text="libre"
        elseif hand.class and hand.class~=2 then text="bouclier ou objet tenu"
        elseif hand.dps then
            local diff=item.dps-hand.dps
            text=(diff>=0 and "+" or "")..decimal(diff).." DPS d’arme"
        else text="DPS inconnu" end
        numbers[i]=(i==1 and "Main droite" or "Main gauche").."   "..text
    end
    frame.comparison:SetText(table.concat(numbers,"\n"))
    frame.advice:SetText(plan(w,item,main,off,level,dual))
end

local function createPanel()
    frame=CreateFrame("Frame","FureurSoloArmes",UIParent)
    frame:SetSize(666,468)
    frame:SetPoint("CENTER")
    frame:SetFrameStrata("DIALOG")
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart",frame.StartMoving)
    frame:SetScript("OnDragStop",frame.StopMovingOrSizing)
    local background=frame:CreateTexture(nil,"BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(.055,.06,.073,.98)
    makeLabel(frame,18,-17,580,"GameFontNormalLarge"):SetText("Armes du guerrier Fureur")
    local close=CreateFrame("Button",nil,frame,"UIPanelCloseButton")
    close:SetPoint("TOPRIGHT",-4,-4)
    frame.main=itemWidget(frame,18,-60,307,90,16)
    frame.off=itemWidget(frame,341,-60,308,90,17)
    makeLabel(frame,18,-158,251,"GameFontNormal"):SetText("Armes du parcours")
    frame.rows={}
    for i,w in ipairs(weapons) do
        local row=CreateFrame("Button",nil,frame)
        row:SetSize(257,30)
        row:SetPoint("TOPLEFT",frame,"TOPLEFT",16,-180-(i-1)*30)
        row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight","ADD")
        local title=makeLabel(row,4,-6,247,"GameFontHighlightSmall")
        title:SetText(w.route.."   "..w.name)
        row:SetScript("OnClick",function() selected=i; repaint() end)
        frame.rows[i]=row
    end
    frame.candidate=itemWidget(frame,282,-160,362,72)
    frame.source=makeLabel(frame,282,-232,362)
    frame.comparison=makeLabel(frame,282,-281,362,"GameFontNormal")
    frame.advice=makeLabel(frame,282,-331,362)
    makeLabel(frame,18,-437,630,"GameFontDisableSmall"):SetText("Le DPS indiqué est celui de l’arme. Survole une arme pour lire ses effets, ses procs et son enchantement.")
    if UISpecialFrames then table.insert(UISpecialFrames,"FureurSoloArmes") end
    frame:SetScript("OnShow",repaint)
    frame:Hide()
end

function addon.OuvrirArmes()
    if not frame then createPanel() end
    if pendingChoice then selected=pendingChoice elseif not frame:IsShown() then selected=nil end
    if frame:IsShown() then repaint() else frame:Show() end
end

SLASH_FUREURSOLOARMES1="/armesfury"
SlashCmdList.FUREURSOLOARMES=addon.OuvrirArmes

local events=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_EQUIPMENT_CHANGED","PLAYER_LEVEL_UP","SKILL_LINES_CHANGED","BAG_UPDATE_DELAYED","GET_ITEM_INFO_RECEIVED","QUEST_COMPLETE","QUEST_FINISHED","QUEST_TURNED_IN","PLAYER_REGEN_ENABLED"}) do
    if not C_EventUtils or not C_EventUtils.IsEventValid or C_EventUtils.IsEventValid(event) then
        events:RegisterEvent(event)
    end
end
events:SetScript("OnEvent",function(_,event,arg)
    if event=="QUEST_COMPLETE" then
        local index=GetQuestID and byQuest[GetQuestID()]
        if index and index~=pendingChoice and select(2,UnitClass("player"))=="WARRIOR" then
            pendingChoice=index
            print("|cffffd16aFureur solo|r — "..addon.ConseilArmeQuete(weapons[index].quest))
            if frame and frame:IsShown() then selected=index end
        end
    elseif event=="QUEST_FINISHED" then pendingChoice=nil end
    if not frame or not frame:IsShown() or refreshPending then return end
    if event=="GET_ITEM_INFO_RECEIVED" and not relevant[arg] then return end
    refreshPending=true
    C_Timer.After(.15,function() refreshPending=false; repaint() end)
end)
