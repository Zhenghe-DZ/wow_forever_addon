local _, addon = ...
local model = addon.CraftProfit
if not (model and addon.RegisterSettingsPage) then return end

local translations = {
    enUS = {
        title = "Crafting Profit", all = "All professions", high = "Profit: high to low", low = "Profit: low to high",
        refresh = "Refresh", recipe = "Recipe", cost = "Materials", net = "Net sale", profit = "Profit", back = "Back",
        missing = "Enable Auctionator and SkillUpForever to calculate profit.", loading = "Reading recipes and auction prices…",
        empty = "No profitable recipes with complete price data for this selection.",
        count = "%d profitable recipes  •  Page %d / %d", fee = "%d%% auction cut", sources = "How to learn",
        trainer = "Profession trainer", skill = "Skill %d", pattern = "Recipe item: %s", vendor = "Vendor: %s",
        quest = "Quest: %s", drop = "Drop: %s", world = "World drop", unknown = "No more specific source in the recipe data.",
        costLine = "Materials %s    Net sale %s    Profit %s", output = "Output: %s × %s",
        age = "Oldest auction price: %d day(s)", detailHint = "Estimates assume a sale. Recipe purchase and lost deposits are excluded.",
        vendorPrice = "vendor price",
    },
    deDE = {
        title = "Herstellungsgewinn", all = "Alle Berufe", high = "Gewinn: absteigend", low = "Gewinn: aufsteigend",
        refresh = "Aktualisieren", recipe = "Rezept", cost = "Material", net = "Nettoerlös", profit = "Gewinn", back = "Zurück",
        missing = "Aktiviere Auctionator und SkillUpForever für die Gewinnberechnung.", loading = "Rezepte und Auktionspreise werden gelesen…",
        empty = "Keine gewinnbringenden Rezepte mit vollständigen Preisen in dieser Auswahl.",
        count = "%d profitable Rezepte  •  Seite %d / %d", fee = "%d%% Auktionsgebühr", sources = "So lernst du das Rezept",
        trainer = "Berufslehrer", skill = "Fertigkeit %d", pattern = "Rezeptgegenstand: %s", vendor = "Händler: %s",
        quest = "Quest: %s", drop = "Beute von: %s", world = "Weltbeute", unknown = "Die Rezeptdaten enthalten keine genauere Quelle.",
        costLine = "Material %s    Nettoerlös %s    Gewinn %s", output = "Ergebnis: %s × %s",
        age = "Ältester Auktionspreis: %d Tag(e)", detailHint = "Schätzung bei erfolgreichem Verkauf. Rezeptkauf und verlorene Anzahlungen fehlen.",
        vendorPrice = "Händlerpreis",
    },
    zhCN = {
        title = "制造业盈利", all = "全部专业", high = "利润从高到低", low = "利润从低到高",
        refresh = "刷新", recipe = "配方", cost = "材料成本", net = "扣费后卖价", profit = "利润", back = "返回",
        missing = "请启用 Auctionator 和 SkillUpForever 后计算利润。", loading = "正在读取配方和拍卖行价格…",
        empty = "当前分类没有价格齐全且盈利的配方。", count = "%d 个盈利配方  •  第 %d / %d 页",
        fee = "拍卖行扣费 %d%%", sources = "学习来源", trainer = "专业训练师", skill = "专业技能 %d",
        pattern = "配方物品：%s", vendor = "商人：%s", quest = "任务：%s", drop = "掉落：%s", world = "世界掉落",
        unknown = "配方库暂无更具体的来源。", costLine = "材料 %s    扣费后卖价 %s    利润 %s", output = "产量：%s × %s",
        age = "最旧拍卖行价格：%d 天前", detailHint = "按成功卖出估算，不含买图纸的花费和流拍押金。", vendorPrice = "商人价",
    },
}
local locale = GetLocale()
local L = translations[locale] or translations.enUS
local professions = model.Professions

local function Profession(id)
    local names = professions[id]
    return names and names[locale == "deDE" and 2 or locale == "zhCN" and 3 or 1] or ("#" .. id)
end

local function Coins(copper)
    copper = math.floor(copper)
    local formatCoins = C_CurrencyInfo and C_CurrencyInfo.GetCoinTextureString
    if formatCoins then
        local ok, display = pcall(formatCoins, copper, 11)
        if ok and type(display) == "string" and display ~= "" then return display end
    end
    local gold = math.floor(copper / 10000)
    local silver = math.floor(copper / 100) % 100
    local remainder = copper % 100
    if gold > 0 then return ("%dg %02ds %02dc"):format(gold, silver, remainder) end
    if silver > 0 then return ("%ds %02dc"):format(silver, remainder) end
    return ("%dc"):format(remainder)
end

local labels = {
    enUS = { search = "Search recipes", choose = "Select a recipe to see materials and sources.",
        matched = "%d shown / %d profitable", excluded = "%d checked · %d missing price · %d no profit · %d unavailable",
        noValues = "Run a full Auctionator scan for more prices." },
    deDE = { search = "Rezepte suchen", choose = "Wähle ein Rezept für Material und Bezugsquellen.",
        matched = "%d angezeigt / %d profitabel", excluded = "%d geprüft · %d ohne Preis · %d ohne Gewinn · %d nicht verfügbar",
        noValues = "Ein vollständiger Auctionator-Scan liefert weitere Preise." },
    zhCN = { search = "搜索配方", choose = "选择配方查看材料和学习来源。",
        matched = "显示 %d 个 / %d 个盈利", excluded = "已检查 %d 个 · 缺价 %d 个 · 无利润 %d 个 · 不可估价 %d 个",
        noValues = "可运行一次 Auctionator 全扫补充价格。" },
}
local T = labels[locale] or labels.enUS
local page = CreateFrame("Frame")

local function Label(parent, font, x, y, width, align)
    local text = parent:CreateFontString(nil, "ARTWORK", font)
    text:SetPoint("TOPLEFT", x, y)
    text:SetWidth(width)
    text:SetJustifyH(align or "LEFT")
    return text
end

local function Panel(x, width)
    local panel = CreateFrame("Frame", nil, page, "BackdropTemplate")
    panel:SetPoint("TOPLEFT", x, -62)
    panel:SetSize(width, 345)
    panel:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
    panel:SetBackdropColor(0.08, 0.12, 0.15, 1)
    panel:SetBackdropBorderColor(0.29, 0.32, 0.34, 1)
    return panel
end

local function Dropdown(x, width, default)
    local menu = CreateFrame("DropdownButton", nil, page, "WowStyle1DropdownTemplate")
    menu:SetPoint("TOPLEFT", x, -23)
    menu:SetWidth(width)
    menu:SetDefaultText(default)
    return menu
end

local function Highlight(button)
    button:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
    button:GetHighlightTexture():SetVertexColor(0.29, 0.54, 0.50, 0.38)
end

local function ItemIcon(parent, size, x, y)
    local icon = parent:CreateTexture(nil, "ARTWORK")
    icon:SetSize(size, size)
    icon:SetPoint("TOPLEFT", x, y)
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    return icon
end

local function ShowItem(icon, itemID)
    icon:SetTexture(C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(itemID) or 134400)
end

local function ShowItemTooltip(owner, itemID)
    if not (itemID and GameTooltip and (GameTooltip.SetItemByID or GameTooltip.SetHyperlink)) then return end
    GameTooltip:SetOwner(owner, "ANCHOR_LEFT")
    if GameTooltip.SetItemByID then
        GameTooltip:SetItemByID(itemID)
    else
        GameTooltip:SetHyperlink("item:" .. itemID)
    end
    GameTooltip:Show()
end

local function HideItemTooltip(owner)
    if GameTooltip and GameTooltip:IsOwned(owner) then GameTooltip:Hide() end
end

local function LinkToChat(itemID)
    if not IsModifiedClick("CHATLINK") then return false end
    local getActive = ChatFrameUtil and ChatFrameUtil.GetActiveWindow or ChatEdit_GetActiveWindow
    local insert = ChatFrameUtil and ChatFrameUtil.InsertLink or ChatEdit_InsertLink
    if not (itemID and getActive and insert and C_Item and C_Item.GetItemInfo) then return true end
    local editBox = getActive()
    if not editBox then return true end

    local function InsertIfStillEditing(link)
        if not link or getActive() ~= editBox or (C_ChatInfo and C_ChatInfo.InChatMessagingLockdown
            and C_ChatInfo.InChatMessagingLockdown()) then return end
        insert(link)
    end

    local _, link = C_Item.GetItemInfo(itemID)
    if link then
        InsertIfStillEditing(link)
    elseif Item and Item.CreateFromItemID then
        Item:CreateFromItemID(itemID):ContinueOnItemLoad(function()
            local _, loadedLink = C_Item.GetItemInfo(itemID)
            InsertIfStillEditing(loadedLink)
        end)
    end
    return true
end

local function AttachItemInteractions(button)
    button:SetScript("OnEnter", function(self) ShowItemTooltip(self, self.itemID) end)
    button:SetScript("OnLeave", HideItemTooltip)
    button:SetScript("OnHide", HideItemTooltip)
    button:SetScript("OnClick", function(self) LinkToChat(self.itemID) end)
end

local function SetTooltipItem(button, itemID)
    if button.itemID == itemID then return end
    button.itemID = itemID
    if itemID and GameTooltip and GameTooltip:IsOwned(button) then ShowItemTooltip(button, itemID) end
end

local categories = Panel(14, 146)
local catalog = Panel(168, 446)
local inspector = Panel(622, 300)
local summary = Label(page, "GameFontHighlightSmall", 14, -418, 906)
local title = Label(page, "GameFontNormalLarge", 14, -23, 178)
title:SetText(L.title)
local matchCount = Label(catalog, "GameFontHighlightSmall", 12, -14, 150)
Label(catalog, "GameFontNormal", 189, -13, 70, "RIGHT"):SetText(L.cost)
Label(catalog, "GameFontNormal", 267, -13, 73, "RIGHT"):SetText(L.net)
Label(catalog, "GameFontNormal", 348, -13, 76, "RIGHT"):SetText(L.profit)
local emptyCatalog = Label(catalog, "GameFontHighlight", 18, -62, 399)

local search = CreateFrame("EditBox", nil, page, "InputBoxTemplate")
search:SetPoint("TOPLEFT", 201, -22)
search:SetSize(160, 24)
search:SetAutoFocus(false)
search:SetMaxLetters(80)
local placeholder = Label(search, "GameFontDisableSmall", 4, -5, 147)
placeholder:SetText(T.search)
search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
search:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
search:SetScript("OnEditFocusGained", function() placeholder:Hide() end)
search:SetScript("OnEditFocusLost", function(self) placeholder:SetShown(self:GetText() == "") end)

local sortMenu = Dropdown(373, 154, L.high)
local feeMenu = Dropdown(537, 155, L.fee:format(5))
local refresh = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
refresh:SetPoint("TOPLEFT", 704, -23)
refresh:SetSize(106, 24)
refresh:SetText(L.refresh)

local scrollbar = CreateFrame("Slider", nil, catalog, "UIPanelScrollBarTemplate")
scrollbar:SetPoint("TOPRIGHT", -5, -42)
scrollbar:SetPoint("BOTTOMRIGHT", -5, 19)
scrollbar:SetWidth(12)
for _, arrow in ipairs({ scrollbar:GetChildren() }) do arrow:Hide() end
scrollbar:SetValueStep(1)
scrollbar:SetObeyStepOnDrag(true)
scrollbar:SetMinMaxValues(0, 0)

local detailScroll = CreateFrame("ScrollFrame", nil, inspector, "UIPanelScrollFrameTemplate")
detailScroll:SetPoint("TOPLEFT", 2, -3)
detailScroll:SetPoint("BOTTOMRIGHT", -25, 4)
local detailPage = CreateFrame("Frame", nil, detailScroll)
detailPage:SetSize(272, 337)
detailScroll:SetScrollChild(detailPage)
local detailProduct = CreateFrame("Button", nil, detailPage)
detailProduct:SetSize(250, 49)
detailProduct:SetPoint("TOPLEFT", 10, -8)
detailProduct:Hide()
AttachItemInteractions(detailProduct)
local detailIcon = ItemIcon(detailProduct, 39, 0, -1)
local detailTitle = Label(detailProduct, "GameFontNormalLarge", 48, -2, 200)
detailTitle:SetWordWrap(false)
local detailProfession = Label(detailProduct, "GameFontHighlightSmall", 48, -30, 200)
local detailText = Label(detailPage, "GameFontHighlight", 12, -68, 244)
detailText:SetSpacing(3)
local materialHeading = Label(detailPage, "GameFontNormal", 12, 0, 244)
materialHeading:SetText(L.cost)
local sourceHeading = Label(detailPage, "GameFontNormal", 12, 0, 244)
sourceHeading:SetText(L.sources)
local sourceText = Label(detailPage, "GameFontHighlight", 12, 0, 244)
sourceText:SetSpacing(3)
local detailItems = {}

local function PlaceDetail(widget, top)
    widget:ClearAllPoints()
    widget:SetPoint("TOPLEFT", detailPage, "TOPLEFT", 12, -top)
end

local function DrawDetailItem(index, top, itemID, name, secondary)
    local row = detailItems[index]
    if not row then
        row = CreateFrame("Button", nil, detailPage)
        row:SetWidth(244)
        Highlight(row)
        row.icon = ItemIcon(row, 27, 3, -3)
        row.name = Label(row, "GameFontHighlight", 37, -2, 203)
        row.name:SetWordWrap(false)
        row.secondary = Label(row, "GameFontHighlightSmall", 37, -20, 203)
        AttachItemInteractions(row)
        detailItems[index] = row
    end
    PlaceDetail(row, top)
    SetTooltipItem(row, itemID)
    row:SetHeight(34)
    ShowItem(row.icon, itemID)
    row.name:SetText(name)
    row.secondary:SetText(secondary or "")
    if secondary then row.name:SetPoint("TOPLEFT", 37, -2) else row.name:SetPoint("TOPLEFT", 37, -10) end
    row:Show()
end

local function HideDetailItems(first)
    for index = first, #detailItems do
        local row = detailItems[index]
        row:Hide()
        row.itemID = nil
    end
end

local allRows, visible, counts, rows, categoryButtons = {}, {}, {}, {}, {}
local profession, ascending, fee, offset = 0, false, 5, 0
local timer, message, selected
local generation, detailGeneration = 0, 0
local maxRows = 10

local function Location(npc)
    if type(npc.zone) == "string" and npc.zone ~= "" then return npc.name .. " · " .. npc.zone end
    return npc.name
end

local function DrawDetails(info, retries, token)
    if selected ~= info or not page:IsVisible() or token ~= detailGeneration then return end
    if not info then
        detailProduct:Hide()
        detailProduct.itemID = nil
        local group = counts[profession]
        local needsPrices = group and group.profitable == 0 and group.missingMaterial + group.missingOutput > 0
        detailText:SetText(needsPrices and T.noValues or T.choose)
        materialHeading:Hide()
        sourceHeading:Hide()
        sourceText:Hide()
        HideDetailItems(1)
        detailPage:SetHeight(337)
        return
    end
    ShowItem(detailIcon, info.itemID)
    detailTitle:SetText(model.RecipeName(info))
    detailProfession:SetText(Profession(info.profession))
    SetTooltipItem(detailProduct, info.itemID)
    detailProduct:Show()
    local lines = {
        L.output:format(tostring(info.quantity), model.ItemName(info.itemID)),
        L.cost .. "  " .. Coins(info.cost), L.net .. "  " .. Coins(info.net),
        "|cff7ee5ae" .. L.profit .. "|r  " .. Coins(info.profit),
    }
    if info.age then lines[#lines + 1] = L.age:format(info.age) end
    detailText:SetText(table.concat(lines, "\n"))
    local top = 80 + detailText:GetStringHeight()
    PlaceDetail(materialHeading, top)
    materialHeading:Show()
    top = top + 21
    for index, material in ipairs(info.reagents) do
        local vendor = material.vendor and (" · " .. L.vendorPrice) or ""
        DrawDetailItem(index, top, material.itemID, ("%s × %s"):format(material.quantity, model.ItemName(material.itemID)),
            Coins(material.unit * material.quantity) .. vendor)
        top = top + 37
    end
    top = top + 5
    PlaceDetail(sourceHeading, top)
    sourceHeading:Show()
    top = top + 21
    local data, requirement, best, reason = model.Sources(info.recipeID)
    local pattern = data and data.itemID or requirement and requirement.recipeItem
    local nextItem = #info.reagents + 1
    if type(pattern) == "number" and pattern > 0 then
        DrawDetailItem(nextItem, top, pattern, model.ItemName(pattern))
        top = top + 38
        nextItem = nextItem + 1
    end
    HideDetailItems(nextItem)

    lines = {}
    if requirement and requirement.source == "trainer" then
        lines[#lines + 1] = L.trainer .. (requirement.skill and (" · " .. L.skill:format(requirement.skill)) or "")
    end
    if data then
        for _, npc in ipairs(data.vendors or {}) do
            if npc.usable ~= false and npc.name then lines[#lines + 1] = L.vendor:format(Location(npc)) end
        end
        for _, quest in ipairs(data.quests or {}) do
            if quest.usable ~= false and quest.title then lines[#lines + 1] = L.quest:format(quest.title) end
        end
        if best and best.name then
            local chance = best.chance
            local rate = type(chance) == "number" and chance > 0 and (" · " .. (chance < 0.001 and "<0.001%" or ("%.3g%%"):format(chance))) or ""
            lines[#lines + 1] = L.drop:format(Location(best)) .. rate
        end
        if data.world then lines[#lines + 1] = L.world end
    end
    if reason == "loading" and retries > 0 then
        lines[#lines + 1] = L.loading
        C_Timer.After(0.35, function() DrawDetails(info, retries - 1, token) end)
    elseif #lines == 0 then
        lines[#lines + 1] = L.unknown
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = L.detailHint
    PlaceDetail(sourceText, top)
    sourceText:SetText(table.concat(lines, "\n"))
    sourceText:Show()
    detailPage:SetHeight(math.max(337, top + sourceText:GetStringHeight() + 14))
end

local function DrawRows()
    for index, row in ipairs(rows) do
        local info = visible[offset + index]
        row.info = info
        row:SetShown(info ~= nil)
        if info then
            ShowItem(row.icon, info.itemID)
            row.name:SetText(model.RecipeName(info))
            row.cost:SetText(Coins(info.cost))
            row.net:SetText(Coins(info.net))
            row.profit:SetText(Coins(info.profit))
            row.active:SetShown(selected == info)
        end
    end
end

local function Pick(info)
    selected = info
    detailGeneration = detailGeneration + 1
    detailScroll:SetVerticalScroll(0)
    DrawRows()
    DrawDetails(info, 10, detailGeneration)
end

local function DrawStatus()
    local group = counts[profession]
    if group then
        matchCount:SetText(T.matched:format(#visible, group.profitable))
        summary:SetText(T.excluded:format(group.total, group.missingOutput + group.missingMaterial, group.unprofitable, group.unavailable))
    else
        matchCount:SetText("")
        summary:SetText(message or L.empty)
    end
    emptyCatalog:SetShown(#visible == 0)
    if #visible == 0 then
        emptyCatalog:SetText(message or L.empty)
    end
    for id, button in pairs(categoryButtons) do
        local info = counts[id]
        button.count:SetText(info and info.profitable or "")
        button.active:SetShown(id == profession)
    end
end

local function ApplyFilters(resetScroll)
    visible = {}
    local term = search:GetText():lower()
    local selectedID = selected and selected.recipeID
    local replacement, selectedIndex
    for _, info in ipairs(allRows) do
        if (profession == 0 or profession == info.profession) and (term == "" or
            model.RecipeName(info):lower():find(term, 1, true) or model.ItemName(info.itemID):lower():find(term, 1, true)) then
            visible[#visible + 1] = info
        end
    end
    table.sort(visible, function(a, b)
        if a.profit == b.profit then return a.recipeID < b.recipeID end
        if ascending then return a.profit < b.profit end
        return a.profit > b.profit
    end)
    for index, info in ipairs(visible) do
        if info.recipeID == selectedID then
            replacement, selectedIndex = info, index
            break
        end
    end
    local limit = math.max(0, #visible - maxRows)
    if resetScroll then
        offset = math.max(0, (selectedIndex or 1) - maxRows)
    end
    offset = math.min(offset, limit)
    scrollbar:SetMinMaxValues(0, limit)
    scrollbar:SetValue(offset)
    scrollbar:SetShown(limit > 0)
    DrawStatus()
    if (replacement or visible[1]) ~= selected or not selected then
        Pick(replacement or visible[1])
    else
        DrawRows()
    end
end

local function Update(retries)
    if timer then
        timer:Cancel()
        timer = nil
    end
    generation = generation + 1
    local current = generation
    message = L.loading
    summary:SetText(message)
    local reason
    timer, reason = model.Build(fee, function(profitable, totals)
        if current ~= generation then return end
        timer, message, allRows, counts = nil, nil, profitable, totals
        ApplyFilters(true)
    end)
    if timer then return end
    if reason == "loading" and retries > 0 then
        C_Timer.After(0.4, function()
            if page:IsVisible() and current == generation then Update(retries - 1) end
        end)
        return
    end
    allRows, counts = {}, {}
    message = reason == "missing" and L.missing or (reason == "none" and L.empty or L.loading)
    ApplyFilters(true)
end

local ids = {}
for id in pairs(professions) do ids[#ids + 1] = id end
table.sort(ids, function(a, b) return Profession(a) < Profession(b) end)
table.insert(ids, 1, 0)
for index, id in ipairs(ids) do
    local button = CreateFrame("Button", nil, categories)
    button:SetPoint("TOPLEFT", 4, -5 - (index - 1) * 24)
    button:SetSize(138, 23)
    Highlight(button)
    button.active = button:CreateTexture(nil, "BACKGROUND")
    button.active:SetAllPoints()
    button.active:SetColorTexture(0.20, 0.41, 0.38, 0.68)
    local titleText = Label(button, "GameFontHighlightSmall", 6, -6, 105)
    titleText:SetWordWrap(false)
    titleText:SetText(id == 0 and L.all or Profession(id))
    button.count = Label(button, "GameFontNormalSmall", 112, -6, 22, "RIGHT")
    button:SetScript("OnClick", function()
        if profession == id then return end
        profession = id
        selected = nil
        ApplyFilters(true)
    end)
    categoryButtons[id] = button
end

for index = 1, maxRows do
    local row = CreateFrame("Button", nil, catalog)
    row:SetPoint("TOPLEFT", 4, -33 - (index - 1) * 30)
    row:SetSize(422, 29)
    Highlight(row)
    row.active = row:CreateTexture(nil, "BACKGROUND")
    row.active:SetAllPoints()
    row.active:SetColorTexture(0.18, 0.35, 0.32, 0.74)
    row.icon = ItemIcon(row, 23, 4, -3)
    row.name = Label(row, "GameFontHighlightSmall", 33, -8, 151)
    row.name:SetWordWrap(false)
    row.cost = Label(row, "GameFontHighlightSmall", 185, -8, 70, "RIGHT")
    row.net = Label(row, "GameFontHighlightSmall", 263, -8, 73, "RIGHT")
    row.profit = Label(row, "GameFontHighlightSmall", 344, -8, 76, "RIGHT")
    row.profit:SetTextColor(0.48, 0.94, 0.71)
    row:SetScript("OnClick", function(self)
        if self.info and not LinkToChat(self.info.itemID) then Pick(self.info) end
    end)
    row:SetScript("OnEnter", function(self)
        if self.info then ShowItemTooltip(self, self.info.itemID) end
    end)
    row:SetScript("OnLeave", HideItemTooltip)
    rows[index] = row
end

scrollbar:SetScript("OnValueChanged", function(_, value)
    offset = math.floor(value + 0.5)
    DrawRows()
end)
catalog:EnableMouseWheel(true)
catalog:SetScript("OnMouseWheel", function(_, delta)
    local minimum, maximum = scrollbar:GetMinMaxValues()
    scrollbar:SetValue(math.max(minimum, math.min(maximum, offset - 3 * delta)))
end)
search:SetScript("OnTextChanged", function(_, userInput) if userInput then ApplyFilters(true) end end)
refresh:SetScript("OnClick", function() Update(5) end)
sortMenu:SetupMenu(function(_, menu)
    menu:CreateRadio(L.high, function() return not ascending end, function()
        ascending = false
        ApplyFilters(true)
    end)
    menu:CreateRadio(L.low, function() return ascending end, function()
        ascending = true
        ApplyFilters(true)
    end)
end)
feeMenu:SetupMenu(function(_, menu)
    for _, cut in ipairs({ 5, 15 }) do
        menu:CreateRadio(L.fee:format(cut), function(value) return fee == value end, function(value)
            fee = value
            Update(5)
        end, cut)
    end
end)

page:SetScript("OnShow", function()
    ApplyFilters(true)
    Update(5)
end)
page:SetScript("OnHide", function()
    generation = generation + 1
    detailGeneration = detailGeneration + 1
    if timer then
        timer:Cancel()
        timer = nil
    end
end)
local redrawQueued
page:RegisterEvent("GET_ITEM_INFO_RECEIVED")
page:SetScript("OnEvent", function(self, _, itemID, success)
    if not (success and model.NameArrived(itemID) and self:IsVisible()) or redrawQueued then return end
    redrawQueued = true
    C_Timer.After(0, function()
        redrawQueued = nil
        if not page:IsVisible() then return end
        if search:GetText() ~= "" then ApplyFilters(false) else DrawRows() end
        if selected then DrawDetails(selected, 0, detailGeneration) end
    end)
end)

addon.OnSettingsLoaded(function()
    local auctionator = Auctionator
    if not (auctionator and auctionator.EventBus and auctionator.EventBus.Register) then return end
    local events = {}
    for _, scan in pairs({ auctionator.FullScan, auctionator.IncrementalScan }) do
        if scan and scan.Events and scan.Events.ScanComplete then events[#events + 1] = scan.Events.ScanComplete end
    end
    if #events == 0 then return end
    local listener = { ReceiveEvent = function()
        if page:IsVisible() then C_Timer.After(0, function() if page:IsVisible() then Update(5) end end) end
    end }
    auctionator.EventBus:Register(listener, events)
end)

addon.RegisterSettingsPage(L.title, page, 438, 1146)
