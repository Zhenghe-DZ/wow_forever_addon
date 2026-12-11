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
    { "8de8a1", deDE = { "Ausdauer", "Gesundheit", "Mana" },
        enUS = { "stamina", "health", "mana" },
        zhCN = { "耐力", "生命值", "法力值", "法力" },
        zhTW = { "耐力", "生命值", "法力值", "法力" } },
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

local function FindValue(text, first, last, nextStart)
    local before = text:sub(1, first - 1)
    local start, value = before:match("()" .. number .. "%s*$")
    if start and (value:match("^[+%-]") or not before:sub(1, start - 1):find("%S")) then
        return start, value
    end

    local after = text:sub(last + 1, (nextStart or (#text + 1)) - 1)
    local sentenceEnd = after:find("[!?;\n]") or (#after + 1)
    local period = after:find("%.%s")
    if period then sentenceEnd = math.min(sentenceEnd, period) end
    for _, mark in ipairs({ "。", "！", "？", "；" }) do
        local position = after:find(mark, 1, true)
        if position then sentenceEnd = math.min(sentenceEnd, position) end
    end
    after = after:sub(1, sentenceEnd - 1)
    start, value = after:match("^%s*:?%s*()" .. number)
    if not start then
        for _, pattern in ipairs(connectors) do
            start, value = after:match(pattern .. "()" .. number)
            if start then break end
        end
    end
    if start then return last + start, value end
end

local function Highlight(text)
    local plain, runs = ReadColorRuns(text)
    if not plain then return end
    local lower, matches, spans = plain:lower(), {}, {}
    for _, group in ipairs(attributes) do
        for _, term in ipairs(group[locale] or group.enUS) do
            local offset, keyword = 1, term:lower()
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

    local index, usedValues = 1, {}
    while index <= #matches do
        local match = matches[index]
        index = index + 1
        while matches[index] and matches[index].start <= match.finish do index = index + 1 end
        local nextMatch = matches[index]
        local position, value = FindValue(lower, match.start, match.finish, nextMatch and nextMatch.start)
        if position and not usedValues[position] then
            value = value:gsub("[.,]+$", "")
            usedValues[position] = true
            spans[#spans + 1] = match
            spans[#spans + 1] = { start = position, finish = position + #value - 1, color = match.color }
        end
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
    return table.concat(result)
end

local function ColorLine(line)
    if not line then return end
    local text = line:GetText()
    if isSecret(text) or type(text) ~= "string" or not text:find("%d") then return end
    local colored = Highlight(text)
    if colored and colored ~= text then line:SetText(colored) end
end

local function ColorTooltip(tooltip)
    if not tooltip or tooltip:IsForbidden() or not tooltip.GetLeftLine then return end
    for index = 2, tooltip:NumLines() do
        ColorLine(tooltip:GetLeftLine(index))
        if tooltip.GetRightLine then ColorLine(tooltip:GetRightLine(index)) end
    end
end

addon.OnSettingsLoaded(function()
    if not addon.FeatureEnabled("tooltipStats") then return end
    local types = Enum and Enum.TooltipDataType
    if TooltipDataProcessor and types then
        TooltipDataProcessor.AddTooltipPostCall(types.Item, ColorTooltip)
        if types.RecipeRankInfo then TooltipDataProcessor.AddTooltipPostCall(types.RecipeRankInfo, ColorTooltip) end
    end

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
