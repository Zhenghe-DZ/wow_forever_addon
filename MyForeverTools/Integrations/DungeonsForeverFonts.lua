local _, addon = ...
local locale = GetLocale()
if locale == "zhCN" or locale == "zhTW" then return end

-- Subset of LXGW WenKai Regular v1.530, distributed under SIL OFL 1.1.
local fontPath = "Interface\\AddOns\\MyForeverTools\\Media\\HandbookCJK.ttf"
local normalizedFontPath = fontPath:lower()
local fontProbe, fontReady

local function PrepareFont()
    if fontReady then return true end
    fontProbe = fontProbe or CreateFont("MyForeverToolsHandbookFontProbe")
    local ok, result = pcall(fontProbe.SetFont, fontProbe, fontPath, 14, "")
    local file = ok and result ~= false and fontProbe:GetFont()
    fontReady = type(file) == "string" and file:lower() == normalizedFontPath
    return fontReady
end

local function IsReadableText(text)
    return not (issecretvalue and issecretvalue(text)) and type(text) == "string"
end

local function NeedsFont(text)
    if not IsReadableText(text) then return false end
    -- Han ideographs and German letters that may be missing from the selected font.
    return text:find("[\228-\233][\128-\191]")
        or text:find("\227[\144-\191]")
        or text:find("\239[\164-\171]")
        or text:find("\240[\160-\175]")
        or (locale == "deDE" and text:find("\195[\132\150\156\159\164\182\188]"))
end

local function FixFont(region, originals)
    if not region or (region.IsForbidden and region:IsForbidden()) then return end
    local file, size, flags = region:GetFont()
    if not file or not size or size <= 0 or file:lower() == normalizedFontPath then return end
    local ok, changed = pcall(region.SetFont, region, fontPath, size, flags or "")
    if originals and ok and changed ~= false and not originals[region] then
        originals[region] = { file, size, flags or "" }
    end
end

local function FixVisibleFonts(frame)
    if (frame.IsForbidden and frame:IsForbidden()) or not frame:IsVisible() or frame:IsObjectType("GameTooltip") then return end
    for _, region in ipairs({ frame:GetRegions() }) do
        if not (region.IsForbidden and region:IsForbidden()) and region:IsObjectType("FontString")
            and region:IsVisible() and NeedsFont(region:GetText()) then
            FixFont(region)
        end
    end
    for _, child in ipairs({ frame:GetChildren() }) do
        FixVisibleFonts(child)
    end
end

local function AttachToWindow(frame)
    local ticker
    local function Refresh()
        if frame:IsVisible() and not InCombatLockdown() and PrepareFont() then
            FixVisibleFonts(frame)
        end
    end
    local function OnShow()
        Refresh()
        -- The handbook can populate the page after the root's OnShow handlers.
        C_Timer.After(0, Refresh)
        -- Page switches, scrolling and pooled rows can introduce labels after OnShow.
        if not ticker then ticker = C_Timer.NewTicker(0.5, Refresh) end
    end
    local function OnHide()
        if not ticker then return end
        ticker:Cancel()
        ticker = nil
    end
    frame:HookScript("OnShow", OnShow)
    frame:HookScript("OnHide", OnHide)
    if frame:IsVisible() then OnShow() end
    return Refresh
end

local tooltipNames = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2",
    "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2" }
local attachedTooltips = {}
local handbookBrand = "|tinterface\\addons\\dungeonsforever\\media\\brand\\"

local function AttachToTooltip(tooltip)
    if attachedTooltips[tooltip] or tooltip:IsForbidden() then return end
    attachedTooltips[tooltip] = true
    local originals = {}
    local name = tooltip:GetName()
    local function FixAddedLine(self, left, right)
        if self:IsForbidden() or not IsReadableText(left) then return end
        if left:sub(1, #handbookBrand):lower() ~= handbookBrand then return end
        local fixLeft, fixRight = NeedsFont(left), NeedsFont(right)
        if not (fixLeft or fixRight) or not PrepareFont() then return end
        local index = self:NumLines()
        if fixLeft then
            local line = self.GetLeftLine and self:GetLeftLine(index)
            FixFont(line or _G[name .. "TextLeft" .. index], originals)
        end
        if fixRight then
            local line = self.GetRightLine and self:GetRightLine(index)
            FixFont(line or _G[name .. "TextRight" .. index], originals)
        end
    end
    local function Restore()
        for line, original in pairs(originals) do
            if not (line.IsForbidden and line:IsForbidden()) then
                local file = line:GetFont()
                if file and file:lower() == normalizedFontPath then
                    pcall(line.SetFont, line, unpack(original))
                end
            end
            originals[line] = nil
        end
    end
    tooltip:HookScript("OnTooltipCleared", Restore)
    if tooltip.ClearLines then hooksecurefunc(tooltip, "ClearLines", Restore) end
    hooksecurefunc(tooltip, "AddLine", function(self, left) FixAddedLine(self, left) end)
    hooksecurefunc(tooltip, "AddDoubleLine", FixAddedLine)
end

local window, refreshWindow
local function Initialize()
    local current = DungeonsForever_MainFrame
    if not current then return end
    PrepareFont()
    for _, name in ipairs(tooltipNames) do
        local tooltip = _G[name]
        if tooltip then AttachToTooltip(tooltip) end
    end
    if current ~= window then
        window, refreshWindow = current, AttachToWindow(current)
    else
        refreshWindow()
    end
end

addon.OnSettingsLoaded(function()
    if not addon.FeatureEnabled("handbookFont") then return end

    local listener = CreateFrame("Frame")
    listener:RegisterEvent("ADDON_LOADED")
    listener:RegisterEvent("PLAYER_LOGIN")
    listener:RegisterEvent("PLAYER_ENTERING_WORLD")
    listener:SetScript("OnEvent", function(self, event, addonName)
        if event == "ADDON_LOADED" then
            if addonName ~= "DungeonsForever" then return end
        else
            self:UnregisterEvent(event)
        end
        Initialize()
        C_Timer.After(0, Initialize)
    end)
    Initialize()
end)
