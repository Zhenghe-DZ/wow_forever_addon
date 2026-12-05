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
local professions = {
    [40] = { "Poisons", "Gifte", "制毒" }, [129] = { "First Aid", "Erste Hilfe", "急救" },
    [164] = { "Blacksmithing", "Schmiedekunst", "锻造" }, [165] = { "Leatherworking", "Lederverarbeitung", "制皮" },
    [171] = { "Alchemy", "Alchemie", "炼金术" }, [182] = { "Herbalism", "Kräuterkunde", "草药学" },
    [185] = { "Cooking", "Kochkunst", "烹饪" }, [186] = { "Mining", "Bergbau", "采矿" },
    [197] = { "Tailoring", "Schneiderei", "裁缝" }, [202] = { "Engineering", "Ingenieurskunst", "工程学" },
    [333] = { "Enchanting", "Verzauberkunst", "附魔" }, [356] = { "Fishing", "Angeln", "钓鱼" },
    [393] = { "Skinning", "Kürschnerei", "剥皮" },
}

local function Profession(id)
    local names = professions[id]
    return names and names[locale == "deDE" and 2 or locale == "zhCN" and 3 or 1] or ("#" .. id)
end

local function Coins(copper)
    return GetCoinTextureString(math.floor(copper), 11)
end

local function Label(parent, font, x, y, width, align)
    local text = parent:CreateFontString(nil, "ARTWORK", font)
    text:SetPoint("TOPLEFT", x, y)
    text:SetWidth(width)
    text:SetJustifyH(align or "LEFT")
    return text
end

local function Button(parent, x, y, width, text, click)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 24)
    button:SetPoint("TOPLEFT", x, y)
    button:SetText(text)
    button:SetScript("OnClick", click)
    return button
end

local function Dropdown(parent, x, width)
    local menu = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
    menu:SetPoint("TOPLEFT", x, -60)
    menu:SetWidth(width)
    return menu
end

local page = CreateFrame("Frame")
local list, details = CreateFrame("Frame", nil, page), CreateFrame("Frame", nil, page)
list:SetAllPoints(page)
details:SetAllPoints(page)
details:Hide()
local professionMenu, sortMenu, feeMenu = Dropdown(list, 24, 184), Dropdown(list, 214, 162), Dropdown(list, 382, 160)
local summary = Label(list, "GameFontHighlight", 24, -410, 360)
Label(list, "GameFontNormalLarge", 24, -24, 350):SetText(L.title)
Label(list, "GameFontNormal", 24, -110, 211):SetText(L.recipe)
Label(list, "GameFontNormal", 232, -110, 98, "RIGHT"):SetText(L.cost)
Label(list, "GameFontNormal", 337, -110, 98, "RIGHT"):SetText(L.net)
Label(list, "GameFontNormal", 444, -110, 98, "RIGHT"):SetText(L.profit)

local results, visible, rows = {}, {}, {}
local activeProfession, ascending, fee, pageNumber = 0, false, 5, 1
local timer, message, selected, resizePage
local maxRows = 9
local previous, nextPage

local function Draw()
    local pages = math.max(1, math.ceil(#visible / maxRows))
    pageNumber = math.min(pageNumber, pages)
    for index, row in ipairs(rows) do
        local info = visible[(pageNumber - 1) * maxRows + index]
        row.info = info
        row:SetShown(info ~= nil)
        if info then
            row.name:SetText(model.RecipeName(info))
            row.cost:SetText(Coins(info.cost))
            row.net:SetText(Coins(info.net))
            row.profit:SetText(Coins(info.profit))
        end
    end
    summary:SetText(message or (#visible == 0 and L.empty or L.count:format(#visible, pageNumber, pages)))
    previous:SetEnabled(pageNumber > 1)
    nextPage:SetEnabled(pageNumber < pages)
end

local function ApplyFilters()
    visible = {}
    for _, info in ipairs(results) do
        if activeProfession == 0 or activeProfession == info.profession then visible[#visible + 1] = info end
    end
    table.sort(visible, function(a, b)
        if a.profit == b.profit then return a.recipeID < b.recipeID end
        if ascending then return a.profit < b.profit end
        return a.profit > b.profit
    end)
    pageNumber = 1
    Draw()
end

local function Update()
    if timer then timer:Cancel() end
    results = {}
    message = L.loading
    ApplyFilters()
    local reason
    timer, reason = model.Build(fee, function(profitable)
        timer, message, results = nil, nil, profitable
        ApplyFilters()
    end)
    if not timer then
        message = reason == "missing" and L.missing or (reason == "none" and L.empty or L.loading)
        Draw()
    end
end

Button(list, 418, -20, 124, L.refresh, Update)
previous = Button(list, 444, -402, 44, "<", function()
    pageNumber = pageNumber - 1
    Draw()
end)
nextPage = Button(list, 498, -402, 44, ">", function()
    pageNumber = pageNumber + 1
    Draw()
end)

local function ChooseProfession(id)
    activeProfession = id
    ApplyFilters()
end
professionMenu:SetDefaultText(L.all)
professionMenu:SetupMenu(function(_, menu)
    menu:CreateRadio(L.all, function(id) return activeProfession == id end, ChooseProfession, 0)
    local ids = {}
    for id in pairs(professions) do ids[#ids + 1] = id end
    table.sort(ids, function(a, b) return Profession(a) < Profession(b) end)
    for _, id in ipairs(ids) do
        menu:CreateRadio(Profession(id), function(value) return activeProfession == value end, ChooseProfession, id)
    end
end)
sortMenu:SetDefaultText(L.high)
sortMenu:SetupMenu(function(_, menu)
    menu:CreateRadio(L.high, function() return not ascending end, function()
        ascending = false
        ApplyFilters()
    end)
    menu:CreateRadio(L.low, function() return ascending end, function()
        ascending = true
        ApplyFilters()
    end)
end)
feeMenu:SetDefaultText(L.fee:format(fee))
feeMenu:SetupMenu(function(_, menu)
    for _, cut in ipairs({ 5, 15 }) do
        menu:CreateRadio(L.fee:format(cut), function(value) return fee == value end, function(value)
            fee = value
            Update()
        end, cut)
    end
end)

local detailsTitle = Label(details, "GameFontNormalLarge", 24, -24, 397)
local detailsText = Label(details, "GameFontHighlight", 24, -61, 514)
detailsText:SetSpacing(3)
Button(details, 438, -20, 104, L.back, function()
    selected = nil
    details:Hide()
    list:Show()
    resizePage(438)
end)

local function Location(npc)
    if type(npc.zone) == "string" and npc.zone ~= "" then return npc.name .. " · " .. npc.zone end
    return npc.name
end

local function DrawDetails(info, retries)
    if selected ~= info or not page:IsVisible() then return end
    detailsTitle:SetText(model.RecipeName(info))
    local lines = {
        Profession(info.profession), L.output:format(tostring(info.quantity), model.ItemName(info.itemID)),
        L.costLine:format(Coins(info.cost), Coins(info.net), Coins(info.profit)),
    }
    if info.age then lines[#lines + 1] = L.age:format(info.age) end
    lines[#lines + 1] = L.detailHint
    lines[#lines + 1] = ""
    for _, material in ipairs(info.reagents) do
        local vendor = material.vendor and (" · " .. L.vendorPrice) or ""
        lines[#lines + 1] = ("%s × %s  %s%s"):format(material.quantity, model.ItemName(material.itemID),
            Coins(material.unit * material.quantity), vendor)
    end
    lines[#lines + 1] = ""
    lines[#lines + 1] = "|cfff5c971" .. L.sources .. "|r"
    local start = #lines
    local data, requirement, best, reason = model.Sources(info.recipeID)
    if requirement and requirement.source == "trainer" then
        lines[#lines + 1] = L.trainer .. (requirement.skill and (" · " .. L.skill:format(requirement.skill)) or "")
    end
    local pattern = data and data.itemID or requirement and requirement.recipeItem
    if pattern then lines[#lines + 1] = L.pattern:format(model.ItemName(pattern)) end
    local beforeSources = #lines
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
        elseif data.world then
            lines[#lines + 1] = L.world
        end
    end
    if reason == "loading" and retries > 0 then
        lines[#lines + 1] = L.loading
        C_Timer.After(0.35, function() DrawDetails(info, retries - 1) end)
    elseif #lines == start or (pattern and #lines == beforeSources) then
        lines[#lines + 1] = L.unknown
    end
    detailsText:SetText(table.concat(lines, "\n"))
    resizePage(85 + detailsText:GetStringHeight())
end

for index = 1, maxRows do
    local row = CreateFrame("Button", nil, list)
    row:SetPoint("TOPLEFT", 20, -134 - (index - 1) * 29)
    row:SetSize(526, 27)
    row:SetHighlightTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
    row.name = Label(row, "GameFontHighlight", 4, -7, 199)
    row.name:SetWordWrap(false)
    row.cost = Label(row, "GameFontHighlightSmall", 212, -8, 98, "RIGHT")
    row.net = Label(row, "GameFontHighlightSmall", 317, -8, 98, "RIGHT")
    row.profit = Label(row, "GameFontHighlightSmall", 424, -8, 98, "RIGHT")
    row.profit:SetTextColor(0.48, 0.94, 0.71)
    row:SetScript("OnClick", function(self)
        if not self.info then return end
        selected = self.info
        list:Hide()
        details:Show()
        DrawDetails(selected, 10)
    end)
    rows[index] = row
end

page:SetScript("OnShow", function()
    details:Hide()
    list:Show()
    resizePage(438)
    Update()
end)
page:SetScript("OnHide", function()
    selected = nil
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
        if selected then DrawDetails(selected, 0) else Draw() end
    end)
end)
resizePage = addon.RegisterSettingsPage(L.title, page, 438)
