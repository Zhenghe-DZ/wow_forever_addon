local _, addon = ...

-- Checked 2026-12-12. The default source is WoW Forever DB2 build 1.60.1.71346:
-- https://wago.tools/db2/SpellAuraOptions?build=1.60.1.71346
-- The comments identify the relevant spell. Wowhead item pages use the item ID.
-- A missing field means the available data did not establish its value.
addon.TooltipProcData = {
    [5243] = { cooldownMs = 10 }, -- Firebelcher, 1291686
    [9419] = { cooldownMs = 100 }, -- Galgann's Firehammer, 1293980
    [9483] = { cooldownMs = 10 }, -- Flaming Incinerator, 1294530
    [10844] = { cooldownMs = 10 }, -- Spire of Hakkar, 1299948
    [11302] = { chance = 2 }, -- Uther's Strength, spell 8397 effect 1
    [11684] = { chance = 3, cooldownMs = 100, source = "sim" }, -- Ironfoe, 1301046 and EV-0119
    [11750] = { cooldownMs = 10 }, -- Kindling Stave, 1300781
    [11810] = { cooldownMs = 30000 }, -- Force of Will, 15594
    [11815] = { chance = 1, cooldownMs = 2000 }, -- Hand of Justice, spell 15600 description ($h/3)
    [12802] = { chance = 5, cooldownMs = 60000 }, -- Darkspear, 1314143
    [12805] = { chance = 1, cooldownMs = 8000, source = "sim" }, -- Orb of Fire, 16982 and triggered spell 13441
    [13243] = { cooldownMs = 20000, source = "sim" }, -- Argent Defender, 17350 and triggered spell 17351
    [14557] = { chance = 5, cooldownMs = 60000 }, -- The Lion Horn of Stormwind, spell 20847 description ($h/2)
    [17064] = { cooldownMs = 10000 }, -- Shard of the Scale, 1305424
    [17774] = { chance = 2, cooldownMs = 120000 }, -- Mark of the Chosen, 21969
    [17780] = { cooldownMs = 100 }, -- Blade of Eternal Darkness, 21978
    [18082] = { cooldownMs = 60000 }, -- Zum'rah's Vexing Cane, 1294255
    [18483] = { cooldownMs = 10 }, -- Mana Channeling Wand, 1302348
    [19288] = { chance = 3 }, -- Darkmoon Card: Blue Dragon, 23688
    [19290] = { chance = 10 }, -- Darkmoon Card: Twisting Nether, spell 23701 description
    [20035] = { chance = 6 }, -- Glacial Spike, spell 24392 effect 1
    [22268] = { chance = 8, estimated = true, source = "logs" }, -- Draconic Infused Emblem, 1318931, EV-0115
    [22332] = { chance = 5, cooldownMs = 120000 }, -- Blade of Necromancy, 1302108
    [22458] = { cooldownMs = 10 }, -- Moonshadow Stave, 1300435
    [219326] = { chance = 40, cooldownMs = 120000 }, -- Seed of Renewal, 443278
    [273003] = { cooldownMs = 10 }, -- Searing Dagger, 1291568
    [273046] = { chance = 33, cooldownMs = 60000 }, -- Guardian's Dualblade, 1293342
    [274425] = { cooldownMs = 10 }, -- White Obsidian Wand, 1294055
    [274608] = { chance = 10, cooldownMs = 3000 }, -- Maw of Min'loth, 1295064
    [274647] = { cooldownMs = 100 }, -- Farraki Kris, 1294644
    [275647] = { chance = 5, cooldownMs = 100 }, -- Cleansed Ritual Kris, 1297370
    [276632] = { chance = 15 }, -- Wit's Edge, 1300141
    [278218] = { chance = 50, cooldownMs = 6000 }, -- Rumination, 1306682
    [278229] = { cooldownMs = 1000 }, -- Soulrip Staff, 1307315
    [278304] = { cooldownMs = 100 }, -- Prism of Duality, 1308128
    [278476] = { cooldownMs = 10000 }, -- Bark of the Scale, 1307792
    [278551] = { cooldownMs = 45000 }, -- Matron's Call, 1305732
    [279251] = { chance = 10, source = "wowhead" }, -- Idol of the Ursine Twins
    [280032] = { chance = 15, cooldownMs = 3000 }, -- Bolt's Charged Eyeball, 1311505
    [284262] = { chance = 10, cooldownMs = 20000, source = "wowhead" }, -- Howling Hide
    [286430] = { cooldownMs = 100, source = "sim" }, -- Toofbreaker, triggered spell 1320269
}
