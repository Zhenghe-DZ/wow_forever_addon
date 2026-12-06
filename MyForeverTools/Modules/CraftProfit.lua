local addonName, addon = ...
local model = {}
addon.CraftProfit = model
model.Professions = {
    [164] = { "Blacksmithing", "Schmiedekunst", "锻造" }, [165] = { "Leatherworking", "Lederverarbeitung", "制皮" },
    [171] = { "Alchemy", "Alchemie", "炼金术" }, [185] = { "Cooking", "Kochkunst", "烹饪" },
    [197] = { "Tailoring", "Schneiderei", "裁缝" },
    [202] = { "Engineering", "Ingenieurskunst", "工程学" }, [333] = { "Enchanting", "Verzauberkunst", "附魔" },
}

local BATCH_SIZE = 80

local function APIs()
    local recipes = SkillUpForever and SkillUpForever.API
    local prices = Auctionator and Auctionator.API and Auctionator.API.v1
    if not (recipes and recipes.Recipes and recipes.Recipe and prices and prices.GetAuctionPriceByItemID) then return end
    return recipes, prices
end

local function Positive(value)
    return type(value) == "number" and value > 0 and value < math.huge
end

local function ReadPrice(read, itemID)
    if not read then return end
    local ok, value = pcall(read, addonName, itemID)
    if ok and Positive(value) then return value end
end

local function NewPriceReader(api)
    local cache = {}
    return function(itemID)
        local entry = cache[itemID]
        if not entry then
            local buyout = ReadPrice(api.GetAuctionPriceByItemID, itemID)
            local vendor = ReadPrice(api.GetVendorPriceByItemID, itemID)
            local age
            if buyout and api.GetAuctionAgeByItemID then
                local ok, days = pcall(api.GetAuctionAgeByItemID, addonName, itemID)
                if ok and type(days) == "number" and days >= 0 then age = days end
            end
            entry = { buyout = buyout, vendor = vendor, age = age }
            cache[itemID] = entry
        end
        return entry
    end
end

local requestedNames = {}
function model.ItemName(itemID)
    local name = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(itemID)
    if name then return name end
    if C_Item and C_Item.RequestLoadItemDataByID and not requestedNames[itemID] then
        requestedNames[itemID] = true
        C_Item.RequestLoadItemDataByID(itemID)
    end
    return "#" .. itemID
end

function model.NameArrived(itemID)
    if not requestedNames[itemID] then return false end
    requestedNames[itemID] = nil
    return true
end

function model.RecipeName(row)
    return C_Spell and C_Spell.GetSpellName(row.recipeID) or model.ItemName(row.itemID)
end

local function Estimate(recipeID, recipe, price, cut)
    local output = recipe and recipe.output
    if not (output and Positive(output.itemID) and Positive(output.quantity) and recipe.skillLineID
        and recipe.reagents and #recipe.reagents > 0) then return nil, "unavailable" end
    local bind = C_Item and C_Item.GetItemInfo and select(14, C_Item.GetItemInfo(output.itemID))
    if bind == 1 or bind == 4 then return nil, "unavailable" end -- Bind on pickup or quest item.
    local outputPrice = price(output.itemID)
    if not outputPrice.buyout then return nil, "missingOutput" end
    local gross = math.floor(outputPrice.buyout * output.quantity)
    local net = gross - math.floor(gross * cut / 100)
    local age, cost = outputPrice.age, 0
    local reagents = {}
    for _, reagent in ipairs(recipe.reagents) do
        if not (Positive(reagent.itemID) and Positive(reagent.quantity)) then return nil, "unavailable" end
        local quote = price(reagent.itemID)
        local vendor = quote.vendor and (not quote.buyout or quote.vendor < quote.buyout)
        local unit = vendor and quote.vendor or quote.buyout
        if not unit then return nil, "missingMaterial" end
        cost = cost + unit * reagent.quantity
        if cost >= net then return nil, "unprofitable" end
        if not vendor and quote.age then age = math.max(age or 0, quote.age) end
        reagents[#reagents + 1] = { itemID = reagent.itemID, quantity = reagent.quantity, unit = unit, vendor = vendor }
    end
    return {
        recipeID = recipeID, itemID = output.itemID, quantity = output.quantity, profession = recipe.skillLineID,
        cost = cost, net = net, profit = net - cost, age = age, reagents = reagents,
    }
end

function model.Build(cut, callback)
    local recipes, prices = APIs()
    if not recipes then return nil, "missing" end
    local ids, reason = recipes.Recipes()
    if not ids then return nil, reason or "loading" end
    local result, read, offset = {}, NewPriceReader(prices), 1
    local function NewCounts()
        return { total = 0, profitable = 0, missingOutput = 0, missingMaterial = 0, unavailable = 0, unprofitable = 0 }
    end
    local counts = { [0] = NewCounts() }
    local timer
    timer = C_Timer.NewTicker(0, function()
        for index = offset, math.min(offset + BATCH_SIZE - 1, #ids) do
            local id = ids[index]
            local recipe = recipes.Recipe(id)
            local profession = recipe and recipe.skillLineID
            if model.Professions[profession] then
                local row, reason = Estimate(id, recipe, read, cut)
                local category = row and "profitable" or reason
                local all = counts[0]
                local group = counts[profession] or NewCounts()
                all.total, all[category] = all.total + 1, all[category] + 1
                group.total, group[category] = group.total + 1, group[category] + 1
                counts[profession] = group
                if row then result[#result + 1] = row end
            end
        end
        offset = offset + BATCH_SIZE
        if offset > #ids then
            timer:Cancel()
            callback(result, counts)
        end
    end)
    return timer
end

function model.Sources(recipeID)
    local api = APIs()
    if not api then return end
    local source, reason
    if api.RecipeSources then
        local ok, result, why = pcall(api.RecipeSources, recipeID)
        if ok then source, reason = result, why end
    end
    local requirement
    if api.RecipeRequirement then
        local ok, result = pcall(api.RecipeRequirement, recipeID)
        if ok then requirement = result end
    end
    local bestDrop
    if source then
        for _, drop in ipairs(source.drops or {}) do
            if drop.usable ~= false and type(drop.name) == "string" and Positive(drop.chance)
                and (not bestDrop or drop.chance > bestDrop.chance
                    or (drop.chance == bestDrop.chance and drop.name < bestDrop.name)) then
                bestDrop = drop
            end
        end
        if not bestDrop and source.drops and #source.drops == 1 and source.drops[1].usable ~= false then
            bestDrop = source.drops[1]
        end
    end
    return source, requirement, bestDrop, reason
end
