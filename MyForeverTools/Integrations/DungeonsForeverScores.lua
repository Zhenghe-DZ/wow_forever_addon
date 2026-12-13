local _, addon = ...

-- DungeonsForever uses row[6] to decide whether to retry loading scores.
-- Some versions return populated multi-spec score rows with that flag unset.
local function IsUnmarkedScore(row)
    if type(row) ~= "table" or row[6] ~= false or row[7] ~= nil then return false end
    local text = row[1]
    if type(text) ~= "string" then return false end
    local scoreColor = (row[2] == 0.47 and row[3] == 0.85 and row[4] == 0.45)
        or (row[2] == 0.92 and row[3] == 0.42 and row[4] == 0.38)
    return scoreColor and (text:match("[+-]%d+%%$") or text:match("[+-]%d+%%|r$"))
end

local function MarkLegacyRows(rows, scoreCount, ...)
    -- Newer handbooks return the score count separately and use it to skip retries.
    if scoreCount == nil and type(rows) == "table" then
        for _, row in ipairs(rows) do
            if IsUnmarkedScore(row) then row[6] = true end
        end
    end
    return rows, scoreCount, ...
end

local patched
local function Install()
    local handbook = _G.DF_NS
    local lines = type(handbook) == "table" and handbook.TipLines
    if type(lines) ~= "table" or type(lines.TipLines) ~= "function" then return false end
    if patched == lines then return true end

    local getLines = lines.TipLines
    lines.TipLines = function(...)
        return MarkLegacyRows(getLines(...))
    end
    patched = lines
    return true
end

addon.OnSettingsLoaded(function()
    if Install() then return end
    local listener = CreateFrame("Frame")
    listener:RegisterEvent("ADDON_LOADED")
    listener:SetScript("OnEvent", function(self, _, name)
        if name == "DungeonsForever" and Install() then self:UnregisterEvent("ADDON_LOADED") end
    end)
end)
