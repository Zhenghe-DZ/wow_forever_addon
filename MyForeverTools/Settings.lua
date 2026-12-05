local addonName, addon = ...
local callbacks = {}

function addon.OnSettingsLoaded(callback)
    if addon.db then callback() else callbacks[#callbacks + 1] = callback end
end

function addon.FeatureEnabled(key)
    return addon.db.features[key] ~= false
end

local startup = CreateFrame("Frame")
startup:RegisterEvent("ADDON_LOADED")
startup:SetScript("OnEvent", function(self, _, name)
    if name ~= addonName then return end
    self:UnregisterEvent("ADDON_LOADED")
    if type(MyForeverToolsDB) ~= "table" then MyForeverToolsDB = {} end
    if type(MyForeverToolsDB.features) ~= "table" then MyForeverToolsDB.features = {} end
    addon.db = MyForeverToolsDB
    for _, callback in ipairs(callbacks) do xpcall(callback, geterrorhandler()) end
    callbacks = nil
end)

local width, height = 782, 516
local sidebarWidth, top = 172, 58
local window = CreateFrame("Frame", "MyForeverToolsWindow", UIParent, "BackdropTemplate")
window:Hide()
window:SetSize(width, height)
window:SetPoint("CENTER")
window:SetFrameStrata("DIALOG")
window:SetToplevel(true)
window:SetClampedToScreen(true)
window:SetMovable(true)
window:EnableMouse(true)
window:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
window:SetBackdropColor(0.055, 0.070, 0.086, 0.99)
window:SetBackdropBorderColor(0.30, 0.39, 0.43, 1)
table.insert(UISpecialFrames, window:GetName())

local header = CreateFrame("Frame", nil, window)
header:SetPoint("TOPLEFT", 1, -1)
header:SetPoint("TOPRIGHT", -1, -1)
header:SetHeight(top - 1)
header:EnableMouse(true)
header:RegisterForDrag("LeftButton")
header:SetScript("OnDragStart", function() window:StartMoving() end)
header:SetScript("OnDragStop", function() window:StopMovingOrSizing() end)
window:SetScript("OnHide", function(self) self:StopMovingOrSizing() end)

local title = header:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
title:SetPoint("LEFT", 48, 0)
title:SetText(addonName)
title:SetTextColor(0.88, 0.95, 0.94)
local mark = header:CreateTexture(nil, "ARTWORK")
mark:SetSize(22, 22)
mark:SetPoint("LEFT", 16, 0)
mark:SetTexture("Interface\\Icons\\INV_Misc_Book_11")
mark:SetTexCoord(0.08, 0.92, 0.08, 0.92)

local close = CreateFrame("Button", nil, window, "UIPanelCloseButton")
close:SetPoint("TOPRIGHT", -7, -9)
close:SetScript("OnClick", function() window:Hide() end)

local divider = window:CreateTexture(nil, "BORDER")
divider:SetPoint("TOPLEFT", 1, -top)
divider:SetPoint("TOPRIGHT", -1, -top)
divider:SetHeight(1)
divider:SetColorTexture(0.24, 0.33, 0.37, 1)

local sidebar = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
sidebar:SetPoint("TOPLEFT", 1, -top - 1)
sidebar:SetPoint("BOTTOMLEFT", 1, 1)
sidebar:SetWidth(sidebarWidth - 20)
local navigation = CreateFrame("Frame", nil, sidebar)
navigation:SetSize(sidebarWidth - 20, height - top - 2)
sidebar:SetScrollChild(navigation)

local dividerSide = window:CreateTexture(nil, "BORDER")
dividerSide:SetPoint("TOPLEFT", sidebarWidth + 3, -top - 1)
dividerSide:SetPoint("BOTTOMLEFT", sidebarWidth + 3, 1)
dividerSide:SetWidth(1)
dividerSide:SetColorTexture(0.24, 0.33, 0.37, 1)

local content = CreateFrame("ScrollFrame", nil, window, "UIPanelScrollFrameTemplate")
content:SetPoint("TOPLEFT", sidebarWidth + 4, -top - 1)
content:SetPoint("BOTTOMRIGHT", -28, 8)
local pageHost = CreateFrame("Frame", nil, content)
local contentHeight = height - top - 9
pageHost:SetSize(width - sidebarWidth - 32, contentHeight)
content:SetScrollChild(pageHost)

local firstPage, selectedPage, pageCount = nil, nil, 0
local function FitWindow()
    local scale = math.min(1, (UIParent:GetWidth() - 24) / window:GetWidth(), (UIParent:GetHeight() - 24) / height)
    if scale > 0 then window:SetScale(scale) end
end

local function SelectPage(entry)
    if selectedPage == entry then return end
    if selectedPage then
        selectedPage.frame:Hide()
        selectedPage.indicator:Hide()
        selectedPage.button:UnlockHighlight()
        selectedPage.label:SetTextColor(0.76, 0.81, 0.83)
    end
    selectedPage = entry
    window:SetWidth(entry.width)
    pageHost:SetWidth(entry.width - sidebarWidth - 32)
    FitWindow()
    pageHost:SetHeight(math.max(contentHeight, entry.height))
    content:SetVerticalScroll(0)
    entry.frame:Show()
    entry.indicator:Show()
    entry.button:LockHighlight()
    entry.label:SetTextColor(0.88, 1, 0.97)
end

function addon.RegisterSettingsPage(titleText, page, pageHeight, pageWidth)
    page:Hide()
    page:SetParent(pageHost)
    page:SetAllPoints(pageHost)

    local button = CreateFrame("Button", nil, navigation)
    button:SetSize(sidebarWidth - 34, 33)
    button:SetPoint("TOPLEFT", 8, -12 - pageCount * 38)
    button:SetHighlightTexture("Interface\\Buttons\\WHITE8X8")
    button:GetHighlightTexture():SetVertexColor(0.19, 0.39, 0.37, 0.55)

    local indicator = button:CreateTexture(nil, "ARTWORK")
    indicator:SetPoint("TOPLEFT")
    indicator:SetPoint("BOTTOMLEFT")
    indicator:SetWidth(3)
    indicator:SetColorTexture(0.40, 0.83, 0.73, 1)
    indicator:Hide()
    local label = button:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    label:SetPoint("LEFT", 12, 0)
    label:SetPoint("RIGHT", -4, 0)
    label:SetJustifyH("LEFT")
    label:SetText(titleText)
    label:SetTextColor(0.76, 0.81, 0.83)

    local entry = { frame = page, height = pageHeight or contentHeight, width = pageWidth or width,
        button = button, indicator = indicator, label = label }
    firstPage = firstPage or entry
    pageCount = pageCount + 1
    navigation:SetHeight(math.max(height - top - 2, 22 + pageCount * 38))
    button:SetScript("OnClick", function() SelectPage(entry) end)
    return function(newHeight)
        entry.height = newHeight
        if selectedPage == entry then pageHost:SetHeight(math.max(contentHeight, newHeight)) end
    end
end

local generalTitles = { deDE = "Allgemein", zhCN = "常规", zhTW = "一般" }
addon.generalTitle = generalTitles[GetLocale()] or "General"
addon.settingsPanel = CreateFrame("Frame", nil, pageHost)
addon.RegisterSettingsPage(addon.generalTitle, addon.settingsPanel)

window:RegisterEvent("UI_SCALE_CHANGED")
window:RegisterEvent("DISPLAY_SIZE_CHANGED")
window:SetScript("OnEvent", FitWindow)

function addon.OpenSettings()
    if window:IsShown() then
        window:Hide()
        return
    end
    FitWindow()
    if not selectedPage then SelectPage(firstPage) end
    window:Show()
    window:Raise()
end

SLASH_MYFOREVERTOOLS1 = "/mft"
SlashCmdList.MYFOREVERTOOLS = function() addon.OpenSettings() end
