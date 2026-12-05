local _, addon = ...
if not (Minimap and addon.OpenSettings) then return end

local function Position(button)
    if button:GetParent() ~= Minimap then return end
    local radians = math.rad(addon.db.minimapAngle or 225)
    local x, y = math.cos(radians), math.sin(radians)
    local shape = GetMinimapShape and GetMinimapShape() or "ROUND"
    local horizontal = x < 0 and "LEFT" or "RIGHT"
    local vertical = y < 0 and "BOTTOM" or "TOP"
    local corner = vertical .. horizontal
    local round = shape == "ROUND" or shape == "CORNER-" .. corner
        or shape == "SIDE-" .. horizontal or shape == "SIDE-" .. vertical
        or (shape:sub(1, 10) == "TRICORNER-" and shape ~= "TRICORNER-" .. corner)
    local edge = round and 1 or math.max(math.abs(x), math.abs(y))
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x * (Minimap:GetWidth() / 2 + 5) / edge,
        y * (Minimap:GetHeight() / 2 + 5) / edge)
end

addon.OnSettingsLoaded(function()
    local button = CreateFrame("Button", "MyForeverToolsMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel() + 8)
    button:RegisterForClicks("LeftButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight", "ADD")

    local background = button:CreateTexture(nil, "BACKGROUND")
    background:SetSize(22, 22)
    background:SetPoint("CENTER")
    background:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER")
    icon:SetTexture("Interface\\Icons\\INV_Misc_Book_11")
    icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")

    button:SetScript("OnClick", function() addon.OpenSettings() end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine("MyForeverTools")
        GameTooltip:AddLine(addon.minimapTooltip, 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    local function Drag(self)
        local centerX, centerY = Minimap:GetCenter()
        if not centerX or not centerY then return end
        local x, y = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        addon.db.minimapAngle = math.deg(math.atan2(y / scale - centerY, x / scale - centerX))
        Position(self)
    end
    button:SetScript("OnDragStart", function(self)
        if self:GetParent() ~= Minimap then return end
        GameTooltip:Hide()
        self:SetScript("OnUpdate", Drag)
    end)
    button:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
    button:HookScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
    Minimap:HookScript("OnSizeChanged", function() Position(button) end)

    function addon.UpdateMinimap()
        Position(button)
        button:SetShown(not addon.db.minimapHidden)
    end
    addon.UpdateMinimap()
end)
