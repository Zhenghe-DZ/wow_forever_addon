local _, addon = ...
if not (Questie and Questie.IsForever and QuestieLoader and QuestieLoader.ImportModule) then return end

local pins = QuestieLoader:ImportModule("HBDPins")
local provider = pins and pins.worldmapProvider
if not (provider and type(provider.HandlePin) == "function") then return end

local function HideDetachedWorldMapIcon(icon)
    if icon.miniMapIcon == false and icon:GetParent() == UIParent and icon:IsShown() then
        icon:Hide()
    end
end

addon.OnSettingsLoaded(function()
    if not addon.FeatureEnabled("questMapPins") then return end

    -- Questie can show the icon before coordinate conversion. If placement fails,
    -- the icon can stay visible on UIParent.
    hooksecurefunc(provider, "HandlePin", function(_, icon)
        HideDetachedWorldMapIcon(icon)
    end)

    if pins.worldmapPins then
        for icon in pairs(pins.worldmapPins) do
            HideDetachedWorldMapIcon(icon)
        end
    end
end)
