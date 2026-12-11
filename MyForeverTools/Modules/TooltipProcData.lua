local _, addon = ...

-- WoW Forever item pages, checked 2026-12-12. Item IDs also identify
-- the source pages at https://www.wowhead.com/forever/item=<id>.
-- A missing field means the available data did not establish its value.
addon.TooltipProcData = {
    [11684] = { chance = 6, cooldownMs = 100, condition = "orc" }, -- Ironfoe
    [11810] = { cooldownMs = 30000 }, -- Force of Will
    -- The effect description for spell 15600 specifies 1% normally and three
    -- times that against Dwarves. Its raw 3% field is not the general rate.
    [11815] = { chance = 1, cooldownMs = 2000, condition = "dwarf" }, -- Hand of Justice
    [219326] = { chance = 40, cooldownMs = 120000 }, -- Seed of Renewal
    [273046] = { chance = 33, cooldownMs = 60000 }, -- Guardian's Dualblade
    [274608] = { chance = 10, cooldownMs = 3000 }, -- Maw of Min'loth
    [275647] = { chance = 5, cooldownMs = 100 }, -- Cleansed Ritual Kris
    [279251] = { chance = 10 }, -- Idol of the Ursine Twins
    [280032] = { chance = 15, cooldownMs = 3000 }, -- Bolt's Charged Eyeball
    [284262] = { chance = 10, cooldownMs = 20000 }, -- Howling Hide
}
