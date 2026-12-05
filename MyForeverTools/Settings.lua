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

if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterCanvasLayoutSubcategory
    and Settings.RegisterAddOnCategory and Settings.OpenToCategory) then return end

local panel = CreateFrame("Frame")
local root = Settings.RegisterCanvasLayoutCategory(panel, addonName)
Settings.RegisterAddOnCategory(root)
addon.settingsPanel = panel
addon.settingsPages = {}

function addon.RegisterSettingsPage(title, page)
    local category = Settings.RegisterCanvasLayoutSubcategory(root, page, title)
    Settings.RegisterAddOnCategory(category)
    addon.settingsPages[#addon.settingsPages + 1] = { title = title, category = category }
end

function addon.OpenSettings(category)
    if not InCombatLockdown() then Settings.OpenToCategory((category or root):GetID()) end
end

SLASH_MYFOREVERTOOLS1 = "/mft"
SlashCmdList.MYFOREVERTOOLS = function() addon.OpenSettings() end
