local bags = C_Container
if not (bags and bags.GetContainerNumFreeSlots) then return end

local bagIndex = Enum and Enum.BagIndex
local backpack = BACKPACK_CONTAINER or (bagIndex and bagIndex.Backpack) or 0
local lastBag = backpack + (NUM_BAG_SLOTS or 4)
local reagentBag = bagIndex and bagIndex.ReagentBag
if not reagentBag and NUM_TOTAL_EQUIPPED_BAG_SLOTS and NUM_TOTAL_EQUIPPED_BAG_SLOTS > lastBag then
    reagentBag = NUM_TOTAL_EQUIPPED_BAG_SLOTS
end
if not reagentBag then return end

local function Attach(button)
    if not button then return end
    local count = button.FreeSlots or button.Count or _G.MainMenuBarBackpackButtonCount
    if not count then return end

    local function Update()
        local regular = 0
        for bag = backpack, lastBag do
            if bag ~= reagentBag then
                local free, family = bags.GetContainerNumFreeSlots(bag)
                if family == 0 then regular = regular + (free or 0) end
            end
        end
        local reagents = bags.GetContainerNumFreeSlots(reagentBag) or 0
        count:SetText(("%d / %d"):format(regular, reagents))
    end

    if type(button.UpdateFreeSlots) == "function" then
        hooksecurefunc(button, "UpdateFreeSlots", Update)
    end
    local listener = CreateFrame("Frame")
    listener:RegisterEvent("BAG_UPDATE_DELAYED")
    listener:RegisterEvent("PLAYER_ENTERING_WORLD")
    listener:SetScript("OnEvent", Update)
    Update()
end

local startup = CreateFrame("Frame")
startup:RegisterEvent("PLAYER_LOGIN")
startup:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    Attach(MainMenuBarBackpackButton)
end)
