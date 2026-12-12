local _, addon = ...

local attributes = {
    { "75dfff", deDE = { "Zaubermacht", "Zauberschaden", "Heilkraft", "Zauberheilung" },
        enUS = { "spell power", "spell damage", "healing power", "damage and healing done", "healing done" },
        zhCN = { "法术强度", "法术伤害", "治疗强度", "治疗效果" },
        zhTW = { "法術強度", "法術傷害", "治療強度", "治療效果" } },
    { "ffd176", deDE = { "Rüstungswert", "Rüstung", "Verteidigung" },
        enUS = { "armor", "armour", "defense", "defence" },
        zhCN = { "护甲值", "护甲", "防御技能", "防御等级" },
        zhTW = { "護甲值", "護甲", "防禦技能", "防禦等級" } },
    { "ff9e86", deDE = { "Angriffskraft", "Fernkampfangriffskraft", "Waffenschaden", "Stärke", "Beweglichkeit" },
        enUS = { "ranged attack power", "attack power", "weapon damage", "strength", "agility" },
        zhCN = { "远程攻击强度", "攻击强度", "武器伤害", "力量", "敏捷" },
        zhTW = { "遠程攻擊強度", "攻擊強度", "武器傷害", "力量", "敏捷" } },
    { "e0b0ff", deDE = { "Intelligenz", "Willenskraft", "kritische Trefferchance", "kritischer Trefferwert", "Trefferwertung", "Tempowertung" },
        enUS = { "intellect", "spirit", "critical strike chance", "critical strike rating", "critical strike", "hit rating", "haste rating" },
        zhCN = { "智力", "精神", "爆击几率", "暴击几率", "爆击等级", "暴击等级", "命中等级", "急速等级" },
        zhTW = { "智力", "精神", "致命一擊機率", "致命一擊等級", "命中等級", "加速等級" } },
    { "8de8a1", deDE = { "Ausdauer", "Gesundheit", "Lebenspunkte", "Heilung" },
        enUS = { "stamina", "health", "healing" },
        zhCN = { "耐力", "生命值", "生命", "回血", "治疗" },
        zhTW = { "耐力", "生命值", "生命", "回血", "治療" } },
    { "86aaff", deDE = { "Mana", "Manaregeneration" },
        enUS = { "mana", "mana regeneration" },
        zhCN = { "法力值", "法力", "回蓝" },
        zhTW = { "法力值", "法力", "回魔" } },
}

local locale = GetLocale()
local chinese = locale == "zhCN" or locale == "zhTW"
local connectors = ({
    deDE = { "%f[%a]um%s+bis%s+zu%s+", "%f[%a]um%s+" },
    zhCN = { "提高%s*", "增加%s*", "恢复%s*" },
    zhTW = { "提高%s*", "增加%s*", "恢復%s*" },
})[locale] or { "%f[%a]by%s+up%s+to%s+", "%f[%a]by%s+" }
local number = "([+%-]?%d[%d.,]*%%?)"
local isSecret = issecretvalue or function() return false end
local effectFormats = ({
    deDE = {
        time = { "millisekunden", "millisekunde", "ms", "sekunden", "sekunde", "sek", "s", "minuten", "minute", "min", "m", "stunden", "stunde", "std" },
        points = { "punkt%(e%)", "punkte?" }, ranges = { "bis", "–", "%-" },
        cues = { "benutzen:", "anlegen:", "ausrüsten:", "trefferchance:", "stellt", "wieder her", "gut genährt", "erhöht" },
        chance = { "procchance", "trefferchance", "chance", "wahrscheinlichkeit" }, chanceFrom = "von", food = "gut genährt", cooldown = { "abklingzeit" },
        cooldownLimit = { "nur einmal alle%s*$", "höchstens einmal alle%s*$", "maximal einmal alle%s*$" },
        conjunction = "^%s+und%s+$",
    },
    zhCN = {
        time = { "毫秒", "秒钟", "分钟", "小时", "秒", "分" }, points = { "点" }, ranges = { "至", "到", "～", "~", "–", "%-" },
        cues = { "使用", "装备", "命中时", "击中时", "恢复", "进食", "进食充分", "提高", "增加", "几率" },
        chance = { "触发几率", "几率", "概率" }, food = "进食充分", cooldown = { "内置冷却时间", "内置冷却", "冷却时间", "冷却" },
        cooldownLimit = { "每%s*$" }, cooldownLimitSuffix = { "最多触发一次", "只能触发一次" },
        conjunction = "^%s*和%s*$",
    },
    zhTW = {
        time = { "毫秒", "秒鐘", "分鐘", "小時", "秒", "分" }, points = { "點" }, ranges = { "至", "到", "～", "~", "–", "%-" },
        cues = { "使用", "裝備", "命中時", "擊中時", "恢復", "進食", "充分進食", "提高", "增加", "機率" },
        chance = { "觸發機率", "機率", "機會" }, food = "充分進食", cooldown = { "內置冷卻時間", "內置冷卻", "冷卻時間", "冷卻" },
        cooldownLimit = { "每%s*$" }, cooldownLimitSuffix = { "最多觸發一次", "只能觸發一次" },
        conjunction = "^%s*和%s*$",
    },
})[locale] or {
    time = { "milliseconds", "millisecond", "ms", "seconds", "second", "secs", "sec", "s", "minutes", "minute", "mins", "min", "m", "hours", "hour", "hrs", "hr" },
    points = { "points?%s+of", "points?" }, ranges = { "to", "–", "%-" },
    cues = { "use:", "equip:", "chance on hit:", "restores", "restoring", "well fed", "increases", "chance to" },
    chance = { "proc chance", "chance on hit", "chance", "probability" }, chanceFrom = "of", food = "well fed", cooldown = { "internal cooldown", "cooldown" },
    cooldownLimit = { "cannot occur more than once every%s*$", "can only occur once every%s*$" },
    conjunction = "^%s+and%s+$",
}

local function Overlaps(spans, first, last)
    for _, span in ipairs(spans) do
        if first <= span.finish and last >= span.start then return true end
    end
    return false
end

local function AddSpan(spans, first, last, color)
    if not Overlaps(spans, first, last) then
        spans[#spans + 1] = { start = first, finish = last, color = color }
    end
end

local function IsEffect(text)
    for _, cue in ipairs(effectFormats.cues) do
        if text:find(cue, 1, true) then return true end
    end
    return false
end

local function Lower(text)
    return (text:gsub("[A-Z]", string.lower))
end

local function FindCooldownLabel(text, first, after)
    local left = text:sub(1, first - 1)
    local right = text:sub(after)
    for _, label in ipairs(effectFormats.cooldown) do
        local _, finish = right:find("^%s*" .. label)
        if finish then return after + finish - #label, after + finish - 1 end

        local position = left:match("()" .. label .. "%s*:?%s*$")
        if chinese and not position then position = left:match("()" .. label .. "%s*：%s*$") end
        if position then return position, position + #label - 1 end
    end
    for _, limit in ipairs(effectFormats.cooldownLimit) do
        local position = left:find(limit)
        if position then
            if not effectFormats.cooldownLimitSuffix then return position, first - 1 end
            for _, ending in ipairs(effectFormats.cooldownLimitSuffix) do
                local start, finish = right:find("^%s*" .. ending)
                if start then return after + start - 1, after + finish - 1 end
            end
        end
    end
end

local function ReadTimes(text, spans, effect)
    local times, hasCooldown = {}, false
    for _, unit in ipairs(effectFormats.time) do
        local suffix = chinese and "" or "%f[^%a]"
        local pattern = "()" .. number .. "%s*" .. unit .. suffix .. "%.?" .. "()"
        for first, _, after in text:gmatch(pattern) do
            local labelStart, labelEnd = FindCooldownLabel(text, first, after)
            if (unit ~= "m" or labelStart) and not Overlaps(times, first, after - 1) then
                AddSpan(times, first, after - 1)
                if labelStart then
                    local cooldownColor = "|cffffc895"
                    AddSpan(spans, first, after - 1, cooldownColor)
                    AddSpan(spans, labelStart, labelEnd, cooldownColor)
                    hasCooldown = true
                elseif effect then
                    AddSpan(spans, first, after - 1, "|cffb4becf")
                end
            end
        end
    end
    return times, hasCooldown
end

local function ReadColorRuns(text)
    local runs, pieces = {}, {}
    local offset, from, color = 0, 1, nil
    while from <= #text do
        local pipe = text:find("|", from, true) or (#text + 1)
        if pipe > from then
            local piece = text:sub(from, pipe - 1)
            runs[#runs + 1] = { start = offset + 1, finish = offset + #piece, color = color }
            pieces[#pieces + 1] = piece
            offset = offset + #piece
        end
        if pipe > #text then break end
        local code = text:sub(pipe, pipe + 1)
        if code == "|r" then
            color, from = nil, pipe + 2
        else
            local tail = text:sub(pipe)
            local tag = tail:match("^|cn[%w_]+:") or tail:match("^|c%x%x%x%x%x%x%x%x")
            if not tag then return end
            color, from = tag, pipe + #tag
        end
    end
    return table.concat(pieces), runs
end

local function FindValue(text, first, last, nextStart, times, effect)
    local before = text:sub(1, first - 1)
    for _, unit in ipairs(effectFormats.points) do
        local stripped, removed = before:gsub("%s*" .. unit .. "%s*$", "")
        if removed > 0 then before = stripped; break end
    end
    local start, value = before:match("()" .. number .. "%s*$")
    if start and (effect or value:match("^[+%-]") or not before:sub(1, start - 1):find("%S")) then
        local finish = start + #value - 1
        if value:sub(1, 1) == "-" and before:sub(start - 1, start - 1):match("%d") then start = start + 1 end
        for _, separator in ipairs(effectFormats.ranges) do
            local rangeStart = before:sub(1, start - 1):match("()" .. number .. "%s*" .. separator .. "%s*$")
            if rangeStart then start = rangeStart; break end
        end
        if not Overlaps(times, start, finish) then return start, finish end
    end

    local after = text:sub(last + 1, (nextStart or (#text + 1)) - 1)
    local sentenceEnd = after:find("[!?;\n]") or (#after + 1)
    for period in after:gmatch("()%.%s") do
        if not Overlaps(times, last + period, last + period) and not after:sub(1, period - 1):match("punkt%(e%)$") then
            sentenceEnd = math.min(sentenceEnd, period)
            break
        end
    end
    for _, mark in ipairs({ "。", "！", "？", "；" }) do
        local position = after:find(mark, 1, true)
        if position then sentenceEnd = math.min(sentenceEnd, position) end
    end
    after = after:sub(1, sentenceEnd - 1)
    local function Accept(position, amount)
        if not position then return end
        amount = amount:gsub("[.,]+$", "")
        local finish = position + #amount - 1
        for _, separator in ipairs(effectFormats.ranges) do
            local second, secondAmount = after:sub(finish + 1):match("^%s*" .. separator .. "%s*()" .. number)
            if second then finish = finish + second + #secondAmount:gsub("[.,]+$", "") - 1; break end
        end
        if not Overlaps(times, last + position, last + finish) then return last + position, last + finish end
    end
    start, value = Accept(after:match("^%s*:?%s*()" .. number))
    if start then return start, value end
    for _, pattern in ipairs(connectors) do
        for position, amount in after:gmatch(pattern .. "()" .. number) do
            start, value = Accept(position, amount)
            if start then return start, value end
        end
    end
end

local function ReadEffectKeywords(text, matches, spans)
    local hasChance = false
    local foodStart, foodEnd = text:find(effectFormats.food, 1, true)
    if foodStart then AddSpan(spans, foodStart, foodEnd, "|cff8de8a1") end
    for _, keyword in ipairs(effectFormats.chance) do
        local pattern = chinese and keyword or ("%f[%a]" .. keyword .. "%f[^%a]")
        for first, last in text:gmatch("()" .. pattern .. "()") do
            if not Overlaps(matches, first, last - 1) and not Overlaps(spans, first, last - 1) then
                local color = "|cffffafda"
                AddSpan(spans, first, last - 1, color)
                local before = text:sub(1, first - 1)
                local position, value = before:match("()(%d[%d.,]*%s*%%)%s*$")
                if chinese and not position then position, value = before:match("()(%d[%d.,]*%s*%%)的%s*$") end
                if not position then
                    local tail = text:sub(last)
                    position, value = tail:match("^%s*:?%s*()(%d[%d.,]*%s*%%)")
                    if not position and effectFormats.chanceFrom then
                        position, value = tail:match("^%s+" .. effectFormats.chanceFrom .. "%s+()(%d[%d.,]*%s*%%)")
                    end
                    if position then position = last + position - 1 end
                end
                if position then
                    AddSpan(spans, position, position + #value - 1, color)
                    hasChance = true
                end
            end
        end
    end
    return hasChance
end

local function Highlight(text)
    local plain, runs = ReadColorRuns(text)
    if not plain then return end
    local lower, matches, spans = Lower(plain), {}, {}
    local effect = IsEffect(lower)
    local times, hasCooldown = ReadTimes(lower, spans, effect)
    for _, group in ipairs(attributes) do
        for _, term in ipairs(group[locale] or group.enUS) do
            local offset, keyword = 1, Lower(term)
            while true do
                local first, last = lower:find(keyword, offset, true)
                if not first then break end
                if chinese or (not lower:sub(first - 1, first - 1):find("[%w_\128-\255]")
                    and not lower:sub(last + 1, last + 1):find("[%w_\128-\255]")) then
                    matches[#matches + 1] = { start = first, finish = last, color = "|cff" .. group[1] }
                end
                offset = last + 1
            end
        end
    end
    table.sort(matches, function(a, b)
        if a.start == b.start then return a.finish > b.finish end
        return a.start < b.start
    end)

    local hasChance = effect and ReadEffectKeywords(lower, matches, spans)

    local index, previous, previousValue = 1, nil, nil
    while index <= #matches do
        local match = matches[index]
        index = index + 1
        while matches[index] and matches[index].start <= match.finish do index = index + 1 end
        local nextMatch = matches[index]
        local limit = nextMatch and nextMatch.start
        if limit and lower:sub(match.finish + 1, limit - 1):match(effectFormats.conjunction) then
            limit = matches[index + 1] and matches[index + 1].start
        end
        local first, last = FindValue(lower, match.start, match.finish, limit, times, effect)
        if first and not Overlaps(spans, first, last) then
            AddSpan(spans, match.start, match.finish, match.color)
            AddSpan(spans, first, last, match.color)
        elseif first and effect then
            AddSpan(spans, match.start, match.finish, match.color)
        elseif previousValue and lower:sub(previous.finish + 1, match.start - 1):match(effectFormats.conjunction) then
            AddSpan(spans, match.start, match.finish, match.color)
        end
        previous, previousValue = match, first
    end
    if #spans == 0 then return end
    table.sort(spans, function(a, b) return a.start < b.start end)

    local result, spanIndex = {}, 1
    for _, run in ipairs(runs) do
        local position = run.start
        while position <= run.finish do
            local span = spans[spanIndex]
            local finish, color = run.finish, run.color
            if span and span.start <= position then
                finish, color = math.min(finish, span.finish), span.color
                if finish == span.finish then spanIndex = spanIndex + 1 end
            elseif span then
                finish = math.min(finish, span.start - 1)
            end
            local piece = plain:sub(position, finish)
            result[#result + 1] = color and (color .. piece .. "|r") or piece
            position = finish + 1
        end
    end
    return table.concat(result), hasChance, hasCooldown
end

local procText = ({
    deDE = { chance = "Procchance", cooldown = "Interne Abklingzeit", seconds = " Sek.", milliseconds = " ms",
        rate = "≈%s Auslösungen/Min. (PPM)", nativeRate = { "%d%s+auslösungen%s+pro%s+minute", "%d%s+procs?%s+pro%s+minute" } },
    zhCN = { chance = "触发几率", cooldown = "内置冷却", seconds = "秒", milliseconds = "毫秒",
        rate = "≈%s 次/分钟（PPM）", nativeRate = { "每分钟触发%s*%d", "%d%s*次/分钟" } },
    zhTW = { chance = "觸發機率", cooldown = "內置冷卻", seconds = "秒", milliseconds = "毫秒",
        rate = "≈%s 次/分鐘（PPM）", nativeRate = { "每分鐘觸發%s*%d", "%d%s*次/分鐘" } },
})[locale] or { chance = "Proc chance", cooldown = "Internal cooldown", seconds = " sec", milliseconds = " ms",
    rate = "≈%s procs/min (PPM)", nativeRate = { "%d%s+procs?%s+per%s+minute", "%d%s+procs?/min" } }

local procSources = {
    client = "WoW Forever DB2",
    wowhead = "Wowhead (WoW Forever)",
    sim = "WoWSims Forever",
    logs = "WoWSims Forever / Warcraft Logs",
}
local itemTooltips = {
    GameTooltip = true, ItemRefTooltip = true, ShoppingTooltip1 = true, ShoppingTooltip2 = true,
    ItemRefShoppingTooltip1 = true, ItemRefShoppingTooltip2 = true,
}

local function HasProcRate(text)
    if text:find("[" .. procSources.logs .. "]", 1, true) then return true end
    local plain = ReadColorRuns(text)
    if not plain then return false end
    local lower = Lower(plain)
    if lower:find("%d%s*ppm%f[^%a]") or lower:find("%f[%a]ppm%s*[:=]?%s*%d") then return true end
    for _, pattern in ipairs(procText.nativeRate) do
        if lower:find(pattern) then return true end
    end
    return false
end

local function ColorLine(line, source, checkRate)
    if not line then return end
    local text = line:GetText()
    if isSecret(text) or type(text) ~= "string" then return end
    local hasRate = checkRate and HasProcRate(text)
    if source and text:find("[" .. source .. "]", 1, true) then return nil, nil, true, hasRate end
    if not text:find("%d") and not IsEffect(Lower(text)) then return nil, nil, nil, hasRate end
    local colored, hasChance, hasCooldown = Highlight(text)
    if colored and colored ~= text then line:SetText(colored) end
    return hasChance, hasCooldown, nil, hasRate
end

local function AddProcDetails(tooltip, proc, source, hasChance, hasCooldown)
    local fields = {}
    if proc.chance and not hasChance then
        local approximation = proc.estimated and "≈" or ""
        fields[#fields + 1] = "|cffffafda" .. procText.chance .. " " .. approximation .. proc.chance .. "%|r"
    end
    if proc.cooldownMs and not hasCooldown then
        local seconds = proc.cooldownMs % 1000 == 0
        local duration = seconds and (proc.cooldownMs / 1000 .. procText.seconds) or (proc.cooldownMs .. procText.milliseconds)
        fields[#fields + 1] = "|cffffc895" .. procText.cooldown .. " " .. duration .. "|r"
    end
    if #fields == 0 then return end
    tooltip:AddLine(table.concat(fields, "  ·  ") .. "  |cffb4becf[" .. source .. "]|r", 1, 1, 1, true)
    return true
end

local function ColorTooltip(tooltip, itemID)
    if not tooltip or tooltip:IsForbidden() or not tooltip.NumLines then return end
    local name = tooltip:GetName()
    local proc = itemTooltips[name] and addon.TooltipProcData[itemID]
    local rate = itemTooltips[name] and addon.TooltipProcRates[itemID]
    local source = proc and procSources[proc.source or "client"]
    local hasChance, hasCooldown, hasSource, hasRate
    for index = 2, tooltip:NumLines() do
        local left = tooltip.GetLeftLine and tooltip:GetLeftLine(index)
        local right = tooltip.GetRightLine and tooltip:GetRightLine(index)
        local leftChance, leftCooldown, leftSource, leftRate =
            ColorLine(left or (name and _G[name .. "TextLeft" .. index]), source, rate and not hasRate)
        local rightChance, rightCooldown, rightSource, rightRate =
            ColorLine(right or (name and _G[name .. "TextRight" .. index]), source, rate and not hasRate and not leftRate)
        hasChance = hasChance or leftChance or rightChance
        hasCooldown = hasCooldown or leftCooldown or rightCooldown
        hasSource = hasSource or leftSource or rightSource
        hasRate = hasRate or leftRate or rightRate
    end
    local added
    if proc and not hasSource then
        added = AddProcDetails(tooltip, proc, source, hasChance, hasCooldown)
    end
    if rate and not hasRate then
        local value = tostring(rate)
        if locale == "deDE" then value = value:gsub("%.", ",") end
        local detail = procText.rate:format(value)
        tooltip:AddLine("|cffffafda" .. detail .. "|r  |cffb4becf[" .. procSources.logs .. "]|r", 1, 1, 1, true)
        added = true
    end
    if added and tooltip:IsShown() then tooltip:Show() end
end

local function GetLinkItemID(link)
    if isSecret(link) or type(link) ~= "string" then return end
    return tonumber(link:match("^item:(%d+)") or link:match("|Hitem:(%d+)"))
end

local function ColorItemLink(tooltip, link)
    local itemID = GetLinkItemID(link)
    if itemID then ColorTooltip(tooltip, itemID) end
end

local function ColorDisplayedItem(tooltip)
    if tooltip:IsForbidden() then return end
    local link
    if tooltip.GetItem then
        local _
        _, link = tooltip:GetItem()
    end
    ColorTooltip(tooltip, GetLinkItemID(link))
end

local function ColorItemData(tooltip, data)
    local itemID = data and data.id
    if isSecret(itemID) or type(itemID) ~= "number" then
        ColorDisplayedItem(tooltip)
        return
    end
    ColorTooltip(tooltip, itemID)
end

local function HookItemTooltips()
    local itemMethods = { "SetBagItem", "SetInventoryItem", "SetAuctionItem", "SetAuctionSellItem", "SetItemKey", "SetItemByID" }
    for name in pairs(itemTooltips) do
        local tooltip = _G[name]
        if tooltip and not tooltip:IsForbidden() then
            if tooltip.SetHyperlink then hooksecurefunc(tooltip, "SetHyperlink", ColorItemLink) end
            for _, method in ipairs(itemMethods) do
                if tooltip[method] then hooksecurefunc(tooltip, method, ColorDisplayedItem) end
            end
        end
    end
end

addon.OnSettingsLoaded(function()
    if not addon.FeatureEnabled("tooltipStats") then return end
    local types = Enum and Enum.TooltipDataType
    if TooltipDataProcessor and types and types.Item then
        TooltipDataProcessor.AddTooltipPostCall(types.Item, ColorItemData)
        if types.RecipeRankInfo then
            TooltipDataProcessor.AddTooltipPostCall(types.RecipeRankInfo, function(tooltip) ColorTooltip(tooltip) end)
        end
    end
    HookItemTooltips()

    -- Recipe rows can add their effects after the primary tooltip data has been processed.
    if EventRegistry then
        EventRegistry:RegisterCallback("Professions.RecipeListOnEnter", function(_, row)
            C_Timer.After(0, function()
                for _, name in ipairs({ "GameTooltip", "SkillUpForeverTooltip" }) do
                    local tooltip = _G[name]
                    local owner = tooltip and not tooltip:IsForbidden() and tooltip:GetOwner()
                    if owner and (owner == row or owner == row.Label) and tooltip:IsShown() then
                        ColorTooltip(tooltip)
                    end
                end
            end)
        end, addon)
    end
end)
