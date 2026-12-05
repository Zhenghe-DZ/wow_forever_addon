local _, addon = ...
local filter = {}
addon.AuctionPriceFilter = filter

local MAX_LOW_PRICE_RATIO = 0.80
local MAX_SUPPORT_PRICE_RATIO = 1.15
local PROCESS_STEP = 200

local function ReferencePrice(rows)
    local valid, quantity = {}, 0
    for _, row in ipairs(rows) do
        if type(row.price) == "number" and row.price > 0 and row.price < math.huge
            and type(row.available) == "number" and row.available >= 1 and row.available < math.huge then
            valid[#valid + 1] = row
            quantity = quantity + row.available
        end
    end
    if #valid < 2 then return end

    table.sort(valid, function(a, b) return a.price < b.price end)
    local quantities = { 0 }
    for index, row in ipairs(valid) do
        quantities[index + 1] = quantities[index] + row.available
    end

    local supportEnd, uncertain = 1, false
    for index = 2, #valid do
        local previous, current = valid[index - 1], valid[index]
        if previous.price <= current.price * MAX_LOW_PRICE_RATIO then
            supportEnd = math.max(supportEnd, index)
            while valid[supportEnd + 1] and valid[supportEnd + 1].price <= current.price * MAX_SUPPORT_PRICE_RATIO do
                supportEnd = supportEnd + 1
            end
            local cheapListings, cheapUnits = index - 1, quantities[index]
            local supportListings = supportEnd - index + 1
            local supportUnits = quantities[supportEnd + 1] - cheapUnits
            -- Price gaps alone also occur in thin markets. Compare both listing count and stock
            -- inside the next price band so an unrelated expensive tier cannot justify the jump.
            local strongDepth = supportListings >= 3 * cheapListings or supportUnits >= 8 * cheapUnits
            if supportListings >= 2 and supportUnits >= 4 * cheapUnits and (cheapListings == 1 or strongDepth) then
                return math.ceil(current.price), quantity, true
            end
            if supportListings < 2 and (cheapListings == 1 and cheapUnits <= quantity - cheapUnits
                or cheapListings <= 3 and 4 * cheapUnits <= quantity - cheapUnits) then
                uncertain = true
            end
        end
    end
    if uncertain then return end
    return math.ceil(valid[1].price), quantity, false
end

local function Enabled()
    return addon.FeatureEnabled("auctionPriceFilter")
end

addon.OnSettingsLoaded(function()
    local auctionator = Auctionator
    local version = auctionator and C_AddOns and C_AddOns.GetAddOnMetadata("Auctionator", "Version")
    local constants = auctionator and auctionator.Constants
    local bus = auctionator and auctionator.EventBus
    local events = auctionator and auctionator.FullScan and auctionator.FullScan.Events
    local config = auctionator and auctionator.Config
    local variables = auctionator and auctionator.Variables
    -- This integration depends on the order of the detailed scan's progress event and DB write.
    if not (version == "358" and constants and constants.IsForever and not constants.IsLegacyAH
        and bus and bus.Fire and events and events.ScanProgress and config and config.Get
        and config.Options and config.Options.REPLICATE_SCAN and variables and variables.InitializeDatabase) then return end

    local detailed, batch, attached
    local function AttachDatabase()
        local db = auctionator.Database
        if not (db and db.ProcessScan and db.SetPrice) or attached == db then return end
        attached = db
        local processScan, setPrice = db.ProcessScan, db.SetPrice

        function db:SetPrice(key, price, quantity)
            if not Enabled() then return setPrice(self, key, price, quantity) end
        end

        function db:ProcessScan(indexes, callback)
            local verified = detailed and detailed.db == self
            detailed = nil
            if not Enabled() then return processScan(self, indexes, callback) end
            if not verified then
                -- Browse summaries and individual selling updates do not prove the price distribution.
                if callback then callback(0) end
                return
            end

            if self.ticker then
                self.ticker:Cancel()
                self.ticker = nil
            end
            if batch then batch:Cancel() end
            local keys = {}
            for key in pairs(indexes) do keys[#keys + 1] = key end
            local offset, written, filtered, skipped = 1, 0, 0, 0
            local ticker
            ticker = C_Timer.NewTicker(0, function()
                if not Enabled() or auctionator.Database ~= self then
                    ticker:Cancel()
                    batch = nil
                    if callback then callback(written) end
                    return
                end
                for index = offset, math.min(offset + PROCESS_STEP - 1, #keys) do
                    local key = keys[index]
                    local price, quantity, adjusted = ReferencePrice(indexes[key])
                    if price then
                        setPrice(self, key, price, quantity)
                        written = written + 1
                        if adjusted then filtered = filtered + 1 end
                    else
                        skipped = skipped + 1
                    end
                end
                offset = offset + PROCESS_STEP
                if offset <= #keys then return end
                ticker:Cancel()
                batch = nil
                filter.lastScan = { written = written, filtered = filtered, skipped = skipped }
                if filter.OnScanComplete then filter.OnScanComplete() end
                if callback then callback(written) end
            end)
            batch = ticker
        end
        filter.available = true
    end

    hooksecurefunc(variables, "InitializeDatabase", AttachDatabase)
    AttachDatabase()

    hooksecurefunc(bus, "Fire", function(_, source, event, progress)
        if not (filter.available and event == events.ScanProgress and progress == 0.99
            and auctionator.State and source == auctionator.State.FullScanFrameRef) then return end
        local marker = { db = auctionator.Database }
        detailed = marker
        -- Only the synchronous ProcessScan immediately following this event may consume the marker.
        C_Timer.After(0, function()
            if detailed == marker then detailed = nil end
        end)
    end)

    local get = config.Get
    config.Get = function(key, ...)
        if filter.available and key == config.Options.REPLICATE_SCAN and Enabled() then return true end
        return get(key, ...)
    end
end)
