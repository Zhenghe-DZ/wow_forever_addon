local _, addon = ...
local getAura = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
if not getAura then return end

local message = ({
    deDE = "Du hast den Schlachtruf der Drachentöter erhalten.",
    zhCN = "你已获得龙头 Buff：屠龙者的咆哮。",
    zhTW = "你已獲得龍頭 Buff：屠龍者的咆哮。",
})[GetLocale()] or "You received Rallying Cry of the Dragonslayer."

local popup = "MYFOREVERTOOLS_DRAGONSLAYER_ALERT"
local alarmDuration, repeatInterval = 30, 2
local ticker, cutoff, soundHandle

local function StopAlarm()
    if ticker then ticker:Cancel() end
    if cutoff then cutoff:Cancel() end
    if soundHandle then StopSound(soundHandle, 0) end
    ticker, cutoff, soundHandle = nil, nil, nil
end

local function PlayAlarmSound()
    if soundHandle then StopSound(soundHandle, 0) end
    local _, handle = PlaySound(SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959, "Master")
    soundHandle = handle
end

local function StartAlarm()
    StopAlarm()
    if not StaticPopup_Show(popup) then return end

    local deadline = GetTime() + alarmDuration
    PlayAlarmSound()
    ticker = C_Timer.NewTicker(repeatInterval, function()
        if GetTime() >= deadline then
            StopAlarm()
        else
            PlayAlarmSound()
        end
    end)
    cutoff = C_Timer.NewTimer(alarmDuration, StopAlarm)
end

StaticPopupDialogs[popup] = {
    text = message,
    button1 = OKAY,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    OnHide = StopAlarm,
}

local events = CreateFrame("Frame")
local inWorld, hadBuff, previousExpiration
local isSecret = issecretvalue or function() return false end

local function ReadBuff(notify)
    local aura = getAura(355363)
    if isSecret(aura) then return end
    if not aura then aura = getAura(22888) end
    if isSecret(aura) then return end
    local expiration = aura and aura.expirationTime
    if isSecret(expiration) then expiration = nil end
    local refreshed = previousExpiration and previousExpiration > 0
        and expiration and expiration > previousExpiration + 2
    local received = aura and (not hadBuff or refreshed)
    hadBuff, previousExpiration = aura ~= nil, expiration
    if notify and received then StartAlarm() end
end

function addon.UpdateDragonslayerAlert()
    if not inWorld then return end
    if addon.db.features.dragonslayerAlert == true then
        ReadBuff(false)
        events:RegisterUnitEvent("UNIT_AURA", "player")
    else
        events:UnregisterEvent("UNIT_AURA")
        hadBuff, previousExpiration = nil, nil
        StaticPopup_Hide(popup)
    end
end

events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_ENTERING_WORLD" then
        inWorld = true
        self:UnregisterEvent(event)
        addon.OnSettingsLoaded(addon.UpdateDragonslayerAlert)
    else
        ReadBuff(true)
    end
end)
