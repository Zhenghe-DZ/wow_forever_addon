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
local playWithVolume = C_Sound and C_Sound.PlaySoundWithOptions

local function StopAlertSound()
    if soundHandle then StopSound(soundHandle, 0) end
    soundHandle = nil
end

function addon.GetDragonslayerVolume()
    local volume = tonumber(addon.db.dragonslayerVolume) or 100
    return math.max(0, math.min(100, math.floor(volume + 0.5)))
end

function addon.SetDragonslayerVolume(volume)
    addon.db.dragonslayerVolume = volume
    if volume == 0 then StopAlertSound() end
end

local function StopAlarm()
    if ticker then ticker:Cancel() end
    if cutoff then cutoff:Cancel() end
    ticker, cutoff = nil, nil
    StopAlertSound()
end

local function PlayAlarmSound()
    StopAlertSound()
    local soundKit = SOUNDKIT and SOUNDKIT.RAID_WARNING or 8959
    if not playWithVolume then
        local _, handle = PlaySound(soundKit, "Master")
        soundHandle = handle
        return
    end

    local volume = addon.GetDragonslayerVolume()
    if volume == 0 then return end
    local _, handle = playWithVolume({
        soundKitID = soundKit,
        uiSoundSubType = "Master",
        volumeOverride = volume / 100,
    })
    soundHandle = handle
end

if playWithVolume then addon.PreviewDragonslayerSound = PlayAlarmSound end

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
local inWorld, lastApplication
local isSecret = issecretvalue or function() return false end

-- UiMapIDs for the six capital cities, including their Classic map IDs.
local capitalMaps = {
    [84] = true, [85] = true, [87] = true, [88] = true, [89] = true, [90] = true,
    [1453] = true, [1454] = true, [1455] = true, [1456] = true, [1457] = true, [1458] = true,
}
local freshSeconds = 5

local function InCapital()
    local mapID = C_Map.GetBestMapForUnit("player")
    while mapID and mapID > 0 do
        if capitalMaps[mapID] then return true end
        local map = C_Map.GetMapInfo(mapID)
        mapID = map and map.parentMapID
    end
    return false
end

local function ReadApplication(spellID)
    local aura = getAura(spellID)
    if isSecret(aura) or not aura then return end
    local id, duration, expires = aura.auraInstanceID, aura.duration, aura.expirationTime
    if isSecret(id) or isSecret(duration) or isSecret(expires) then return end
    if type(id) == "number" and type(duration) == "number" and duration > 0 and type(expires) == "number" and expires > 0 then
        return id, expires - duration
    end
end

local function ReadDragonslayer()
    local id, applied = ReadApplication(22888)
    if id then return id, applied end
    return ReadApplication(355363)
end

local function ObserveApplication(update)
    if IsInInstance() or isSecret(update) then return end
    local id, applied = ReadDragonslayer()
    if not id then return end

    -- World entry and full aura updates can include buffs already on the character.
    if not update or update.isFullUpdate then
        lastApplication = math.max(lastApplication or applied, applied)
        return
    end

    local changed = update.updatedAuraInstanceIDs and tContains(update.updatedAuraInstanceIDs, id)
    if not changed and update.addedAuras then
        for _, aura in ipairs(update.addedAuras) do
            if not isSecret(aura) and not isSecret(aura.auraInstanceID) and aura.auraInstanceID == id then
                changed = true
                break
            end
        end
    end
    if not changed then return end

    local age = GetTime() - applied
    local fresh = age >= -1 and age <= freshSeconds
        and (not lastApplication or applied > lastApplication + freshSeconds)
    lastApplication = math.max(lastApplication or applied, applied)
    if fresh and InCapital() then StartAlarm() end
end

function addon.UpdateDragonslayerAlert()
    if not inWorld then return end
    if addon.db.features.dragonslayerAlert == true then
        if IsInInstance() then StaticPopup_Hide(popup) end
        ObserveApplication()
        events:RegisterUnitEvent("UNIT_AURA", "player")
    else
        events:UnregisterEvent("UNIT_AURA")
        lastApplication = nil
        StaticPopup_Hide(popup)
    end
end

events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(_, event, _, update)
    if event == "PLAYER_ENTERING_WORLD" then
        inWorld = true
        addon.OnSettingsLoaded(addon.UpdateDragonslayerAlert)
    else
        ObserveApplication(update)
    end
end)
