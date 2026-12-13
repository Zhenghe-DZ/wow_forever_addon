local _, addon = ...
local panel = addon.settingsPanel
if not panel then return end

local translations = {
    enUS = {
        icon = "Show minimap button", quests = "Quests", interface = "Interface",
        locations = "Show quest objective and turn-in locations in Questie tooltips",
        tracker = "Open the map and quest details from the Questie tracker",
        pins = "Hide detached Questie map icons in the middle of the screen",
        font = "Fix missing glyphs in DungeonsForever",
        independentWindows = "Keep common windows open and raise them on click",
        tooltipStats = "Highlight attributes and values in item tooltips",
        alerts = "Alerts", dragonslayer = "Rallying Cry of the Dragonslayer",
        dragonslayerVolume = "Alert volume", previewAlert = "Preview",
        dragonslayerHelp = "Alerts you for up to 30 seconds when you get the buff in a capital city.",
        reloadHint = "Changes on this page take effect after reloading the UI.", reload = "Reload UI",
        iconTooltip = "Click to open settings. Drag to move.",
    },
    deDE = {
        icon = "Minikartensymbol anzeigen", quests = "Quests", interface = "Benutzeroberfläche",
        locations = "Questziele und Abgabeorte in Questie-Tooltips anzeigen",
        tracker = "Karte und Questdetails aus der Questie-Verfolgung öffnen",
        pins = "Verirrte Questie-Kartensymbole in der Bildschirmmitte ausblenden",
        font = "Fehlende Schriftzeichen in DungeonsForever korrigieren",
        independentWindows = "Häufige Fenster offen lassen und per Klick hervorheben",
        tooltipStats = "Attribute und Werte in Gegenstands-Tooltips hervorheben",
        alerts = "Hinweise", dragonslayer = "Schlachtruf der Drachentöter",
        dragonslayerVolume = "Lautstärke des Warntons", previewAlert = "Probehören",
        dragonslayerHelp = "Wenn du den Buff in einer Hauptstadt erhältst, ertönt der Warnton bis zu 30 Sekunden.",
        reloadHint = "Änderungen auf dieser Seite werden nach dem Neuladen der Benutzeroberfläche wirksam.",
        reload = "UI neu laden", iconTooltip = "Klicken für Einstellungen. Ziehen zum Verschieben.",
    },
    zhCN = {
        icon = "显示小地图按钮", quests = "任务", interface = "界面",
        locations = "在 Questie 提示中显示任务目标和交任务位置",
        tracker = "点击 Questie 任务追踪时打开地图和任务详情",
        pins = "隐藏残留在屏幕中央的 Questie 地图图标",
        font = "修复无限副本手册的字体缺字",
        independentWindows = "常用窗口独立显示，点击置顶",
        tooltipStats = "高亮物品提示中的属性和数值",
        alerts = "提示", dragonslayer = "奥尼克西亚龙头 Buff",
        dragonslayerVolume = "提示音量", previewAlert = "试听",
        dragonslayerHelp = "在主城获得增益时弹窗，提示音最多重复播放 30 秒。",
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
        switches[check] = feature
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
        for check, feature in pairs(switches) do
            if feature.defaultOff then
                check:SetChecked(addon.db.features[feature[1]] == true)
            else
                check:SetChecked(addon.FeatureEnabled(feature[1]))
            end
        end
    end)
    addon.RegisterSettingsPage(title, page)
end

RegisterFeaturePage(L.quests, {
    { "questLocations", L.locations },
    { "questTrackerDetails", L.tracker },
    { "questMapPins", L.pins },
})
RegisterFeaturePage(L.interface, {
    { "handbookFont", L.font },
    { "independentWindows", L.independentWindows, defaultOff = true },
    { "tooltipStats", L.tooltipStats },
})

if addon.UpdateDragonslayerAlert then
    local alerts = CreateFrame("Frame")
    Label(alerts, "GameFontNormalLarge", -24, L.alerts)
    local dragonslayer = CheckButton(alerts, -54, L.dragonslayer)
    Label(alerts, "GameFontHighlight", -88, L.dragonslayerHelp)
    dragonslayer:SetScript("OnClick", function(self)
        if not addon.db then return end
        addon.db.features.dragonslayerAlert = not not self:GetChecked()
        addon.UpdateDragonslayerAlert()
    end)
    local volume
    if addon.PreviewDragonslayerSound then
        volume = CreateFrame("Slider", nil, alerts, "OptionsSliderTemplate")
        volume:SetPoint("TOPLEFT", 28, -142)
        volume:SetWidth(240)
        volume:SetMinMaxValues(0, 100)
        volume:SetValueStep(5)
        volume:SetObeyStepOnDrag(true)
        volume.Low:SetText("0%")
        volume.High:SetText("100%")

        local preview = CreateFrame("Button", nil, alerts, "UIPanelButtonTemplate")
        preview:SetPoint("LEFT", volume, "RIGHT", 18, 0)
        preview:SetSize(112, 26)
        preview:SetText(L.previewAlert)
        preview:SetScript("OnClick", addon.PreviewDragonslayerSound)

        local function UpdateVolume(value)
            volume.Text:SetText(("%s  %d%%"):format(L.dragonslayerVolume, value))
            preview:SetEnabled(value > 0)
        end
        volume:SetScript("OnValueChanged", function(_, value)
            if not addon.db then return end
            addon.SetDragonslayerVolume(value)
            UpdateVolume(value)
        end)
        UpdateVolume(100)
    end
    alerts:SetScript("OnShow", function()
        if not addon.db then return end
        dragonslayer:SetChecked(addon.db.features.dragonslayerAlert == true)
        if volume then volume:SetValue(addon.GetDragonslayerVolume()) end
    end)
    addon.RegisterSettingsPage(L.alerts, alerts)
end

Label(panel, "GameFontNormalLarge", -24, addon.generalTitle)
local icon = CheckButton(panel, -54, L.icon)
icon:SetScript("OnClick", function(self)
    if not addon.db then return end
    addon.db.minimapHidden = not self:GetChecked()
    if addon.UpdateMinimap then addon.UpdateMinimap() end
end)

panel:SetScript("OnShow", function()
    if addon.db then icon:SetChecked(not addon.db.minimapHidden) end
end)
