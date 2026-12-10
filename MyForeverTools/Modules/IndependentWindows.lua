local _, addon = ...

-- Keep the map in Blizzard's layout so its maximize/restore logic can still find it.
local windows = {
    WorldMapFrame = false,
    AuctionHouseFrame = "LEFT",
    AuctionFrame = "LEFT",
    ProfessionsFrame = "RIGHT",
    TradeSkillFrame = "RIGHT",
    CraftFrame = "RIGHT",
}

local attached, waitingForHide = {}, {}
local front

local function KeepAboveParent(frame)
    if not frame then return end
    if InCombatLockdown() and frame:IsProtected() then return end
    local level = frame:GetParent():GetFrameLevel()
    if frame:GetFrameLevel() <= level then frame:SetFrameLevel(level + 1) end
end

local function FixProfessionRankBars(frame)
    local function FixBar(bar)
        if not bar then return end
        KeepAboveParent(bar)
        KeepAboveParent(bar.Rank)
    end

    FixBar(frame.CraftingPage and frame.CraftingPage.RankBar)
    local book = frame.BookPage and frame.BookPage.ProfessionsContentFrame
    if not book then return end
    for _, key in ipairs({ "PrimaryProfession1", "PrimaryProfession2",
        "SecondaryProfession1", "SecondaryProfession2", "SecondaryProfession3" }) do
        local card = book[key]
        FixBar(card and card.StatusBar)
    end
end

local function Raise(frame)
    if not frame or not frame:IsVisible() then return end
    if InCombatLockdown() and frame:IsProtected() then return end
    if frame:GetFrameStrata() ~= "HIGH" then frame:SetFrameStrata("HIGH") end
    frame:Raise()
    -- The native rank bars have their own HIGH strata and can lag behind a raised window.
    if frame == ProfessionsFrame then FixProfessionRankBars(frame) end
    front = frame
end

local function Attach(name, anchorSide)
    local frame = _G[name]
    if not frame or attached[frame] or InCombatLockdown() then return end

    -- Let the native manager finish closing any window it already owns before detaching it.
    if anchorSide and frame:IsShown() then
        if not waitingForHide[frame] then
            waitingForHide[frame] = true
            frame:HookScript("OnHide", function()
                if not attached[frame] then
                    C_Timer.After(0, function() Attach(name, anchorSide) end)
                end
            end)
        end
        return
    end

    if anchorSide then
        SetUIPanelAttribute(frame, "area", nil)
        if not frame:GetPoint() then
            local point = "TOP" .. anchorSide
            frame:SetPoint(point, UIParent, point, anchorSide == "LEFT" and 30 or -34, -104)
        end
        if not tContains(UISpecialFrames, name) then tinsert(UISpecialFrames, name) end
    end

    attached[frame] = true
    frame:HookScript("OnShow", Raise)
    if frame:IsVisible() then Raise(frame) end
end

local function AttachWindows()
    for name, anchorSide in pairs(windows) do Attach(name, anchorSide) end
end

local GetMouseFoci = GetMouseFoci
local GetMouseFocus = GetMouseFocus
local function RaiseClickedWindow()
    local focus = GetMouseFoci and GetMouseFoci()[1] or (GetMouseFocus and GetMouseFocus())
    while focus and not (focus.IsForbidden and focus:IsForbidden()) do
        if attached[focus] then
            Raise(focus)
            return
        end
        focus = focus:GetParent()
    end
end

addon.OnSettingsLoaded(function()
    if addon.db.features.independentWindows ~= true or type(SetUIPanelAttribute) ~= "function" then return end

    local events = CreateFrame("Frame")
    events:RegisterEvent("ADDON_LOADED")
    events:RegisterEvent("PLAYER_LOGIN")
    events:RegisterEvent("PLAYER_REGEN_ENABLED")
    events:RegisterEvent("GLOBAL_MOUSE_DOWN")
    events:SetScript("OnEvent", function(_, event)
        if event == "GLOBAL_MOUSE_DOWN" then RaiseClickedWindow() else AttachWindows() end
    end)

    -- A layout refresh can raise the managed map again even while working in another window.
    hooksecurefunc("UpdateUIPanelPositions", function()
        if front == WorldMapFrame then return end
        Raise(front)
    end)
    AttachWindows()
end)
