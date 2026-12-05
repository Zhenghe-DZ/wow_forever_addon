local _, addon = ...
local panel = addon.settingsPanel
if not panel then return end

local translations = {
    enUS = {
        icon = "Show minimap button", quests = "Quests", interface = "Interface",
        locations = "Show quest objective and turn-in locations in Questie tooltips",
        tracker = "Open the map and quest details from the Questie tracker",
        pins = "Hide detached Questie map icons in the middle of the screen",
        font = "Fix Chinese text in DungeonsForever",
        reloadHint = "Changes on this page take effect after reloading the UI.", reload = "Reload UI",
        iconTooltip = "Click to open settings. Drag to move.",
    },
    deDE = {
        icon = "Minikartensymbol anzeigen", quests = "Quests", interface = "Benutzeroberfläche",
        locations = "Questziele und Abgabeorte in Questie-Tooltips anzeigen",
        tracker = "Karte und Questdetails aus der Questie-Verfolgung öffnen",
        pins = "Verirrte Questie-Kartensymbole in der Bildschirmmitte ausblenden",
        font = "Chinesische Schrift in DungeonsForever korrigieren",
        reloadHint = "Änderungen auf dieser Seite werden nach dem Neuladen der Benutzeroberfläche wirksam.",
        reload = "UI neu laden", iconTooltip = "Klicken für Einstellungen. Ziehen zum Verschieben.",
    },
    zhCN = {
        icon = "显示小地图按钮", quests = "任务", interface = "界面",
        locations = "在 Questie 提示中显示任务目标和交任务位置",
        tracker = "点击 Questie 任务追踪时打开地图和任务详情",
        pins = "隐藏残留在屏幕中央的 Questie 地图图标",
        font = "修复无限副本手册的中文字体",
        reloadHint = "本页的改动将在重载界面后生效。", reload = "重载界面",
        iconTooltip = "点击打开设置，拖动调整位置。",
    },
}
local L = translations[GetLocale()] or translations.enUS
addon.minimapTooltip = L.iconTooltip

local function Label(parent, font, y, text)
    local label = parent:CreateFontString(nil, "ARTWORK", font)
    label:SetPoint("TOPLEFT", 24, y)
    label:SetPoint("TOPRIGHT", -24, y)
    label:SetJustifyH("LEFT")
    label:SetText(text)
end

local function CheckButton(parent, y, text)
    local check = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    check:SetPoint("TOPLEFT", 22, y)
    check.Text:SetText(text)
    return check
end

local function Button(parent, y, title, action)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(210, 26)
    button:SetPoint("TOPLEFT", 24, y)
    button:SetText(title)
    button:SetScript("OnClick", action)
end

local function RegisterFeaturePage(title, features)
    local page = CreateFrame("Frame")
    Label(page, "GameFontNormalLarge", -24, title)
    local switches = {}
    for index, feature in ipairs(features) do
        local key, text = feature[1], feature[2]
        local check = CheckButton(page, -54 - (index - 1) * 32, text)
        switches[key] = check
        check:SetScript("OnClick", function(self)
            if not addon.db then return end
            addon.db.features[key] = not not self:GetChecked()
        end)
    end
    local bottom = -65 - #features * 32
    Label(page, "GameFontHighlight", bottom, L.reloadHint)
    Button(page, bottom - 44, L.reload, function()
        if not InCombatLockdown() then ReloadUI() end
    end)
    page:SetScript("OnShow", function()
        if not addon.db then return end
        for key, check in pairs(switches) do check:SetChecked(addon.FeatureEnabled(key)) end
    end)
    addon.RegisterSettingsPage(title, page)
end

RegisterFeaturePage(L.quests, {
    { "questLocations", L.locations },
    { "questTrackerDetails", L.tracker },
    { "questMapPins", L.pins },
})
RegisterFeaturePage(L.interface, { { "handbookFont", L.font } })

Label(panel, "GameFontNormalLarge", -24, "MyForeverTools")
local icon = CheckButton(panel, -54, L.icon)
icon:SetScript("OnClick", function(self)
    if not addon.db then return end
    addon.db.minimapHidden = not self:GetChecked()
    if addon.UpdateMinimap then addon.UpdateMinimap() end
end)

local buttonsAdded = 0
panel:SetScript("OnShow", function()
    if addon.db then icon:SetChecked(not addon.db.minimapHidden) end
    for i = buttonsAdded + 1, #addon.settingsPages do
        local page = addon.settingsPages[i]
        Button(panel, -104 - (i - 1) * 34, page.title, function() addon.OpenSettings(page.category) end)
    end
    buttonsAdded = #addon.settingsPages
end)
