-- Rubber Dinghy Consumes - what each spec uses, from Wowhead's WoW Forever class guides
-- ("Enchants & Consumables", the raid section; 29 guides read 7 Dec 2026, Fury uses Arms' list because
-- its guide only covers leveling). Item IDs only; names come from the game.
--   F  flask & elixirs   S  scrolls   D  food   M  other buffs (Blasted Lands, Juju, ZG...)
--   O  oils and stones   I  weapon imbues / held stones (poisons, spellstone, firestone)
--   P  potions, runes, healthstones   X  explosives
-- P and X aren't buffs: they show as icons with your bag count, to restock.
-- { label = "...", any = { ids } } = any one of these counts: they don't stack with each other
-- (the guides' "pick the cheapest" elixirs, one flask, one Well Fed food, Juju/elixir pairs, drinks).
-- Kept from the guide data: only the highest rank of each item, Intellect elixirs left out
-- (Arcane Intellect overwrites them, per the Arcane guide's comments).
local ADDON, ns = ...

ns.PROFILES = {
  ["druid.balance"] = { F = {{ label = "Flask", any = {13512, 274273, 274274, 274276, 13511, 13510, 13513} }, 13454, 250343, 250341, { label = "Elixir (+2% crit)", any = {250337, 250338, 250348} }}, D = {{ label = "Food", any = {21072, 274971, 13931, 13935, 250066} }}, O = {20750}, P = {250937, 13444, 20520, 12662, 2459, 5634, 20008} },
  ["druid.feralcat"] = { F = {9187, 250341, 13452, { label = "Elixir (survival)", any = {250329, 250335} }, { label = "Strength (Juju Power / Giants)", any = {9206, 12451} }, { label = "Attack power (Juju Might / Firewater)", any = {12460, 12820} }, { label = "Drink (Rum / Grog / Stout)", any = {18284, 21151, 18269} }}, D = {{ label = "Food", any = {250072, 250069, 250070, 250071, 20452} }}, M = {8412, 8410, 9088, 12217}, O = {12643, 12404, 3829}, P = {13442, 13444, 250955, 9224, 250943, 13446, 7676, 12662, 9421, 20520, 11951}, X = {10646, 260814, 260817} },
  ["druid.feralbear"] = { F = {{ label = "Flask", any = {13510, 274275, 13513, 13506} }, 9187, 250328, 13445, 247755, 250341, 250336, { label = "Elixir (+2% crit)", any = {250351, 13452} }, { label = "Elixir (survival)", any = {250329, 250335} }, { label = "Strength (Juju Power / Giants)", any = {9206, 12451} }, { label = "Attack power (Juju Might / Firewater)", any = {12460, 12820} }, { label = "Drink (Rum / Grog / Stout)", any = {21151, 18269} }}, D = {{ label = "Food", any = {286152, 250081, 250068, 250070, 250071, 13810, 267341} }}, M = {246948, 9088, 5206, 12217, 227286, 21114, 8411, 8412, 8410, 16023, 22261}, O = {12643, 12404}, P = {13455, 13442, 5633, 250951, 250950, 250953, 13446, 241650, 9224, 250955, 3387, 2459, 5634, 20008, 13457, 13456, 13458, 13459, 13461, 13460, 9421, 11951, 20520, 12662, 11952, 7676}, X = {16005, 15993, 260816, 10646, 18641, 16040, 260818} },
  ["druid.restoration"] = { F = {{ label = "Flask", any = {13511, 274274, 274276} }, 13445, 250347, 13447, 250336, 3826, 250341, 250333, { label = "Elixir (+2% crit)", any = {250338, 250337, 250348} }, { label = "Elixir (survival)", any = {250329, 250335} }, { label = "Drink (Rum / Grog / Stout)", any = {18284, 21151} }}, D = {{ label = "Food", any = {249870, 8766, 249876, 21537, 19301} }}, M = {8424, 8423, 10724, 18587, 16023, 260830, 238786, 260825}, O = {13423, 20747, 20750}, P = {13444, 20520, 12662, 250949}, X = {260817, 260815, 10646} },
  ["hunter.beastmastery"] = { F = {{ label = "Flask", any = {274274, 13511} }, 250341, { label = "Elixir (+2% crit)", any = {13452, 250338} }, 250335}, D = {250072}, M = {8412, 12217, 12460}, O = {20748}, P = {250943, 13444, 12662}, X = {18588, 10646} },
  ["hunter.marksmanship"] = { F = {{ label = "Flask", any = {274274, 13511} }, 250341, { label = "Elixir (+2% crit)", any = {13452, 250338} }, 250335}, D = {250072}, M = {8412, 12217, 12460}, O = {20748}, P = {250943, 13444, 12662}, X = {18588, 10646} },
  ["hunter.survival"] = { F = {{ label = "Flask", any = {274274, 274275, 13511} }, 250341, { label = "Elixir (+2% crit)", any = {13452, 250338} }, 250335, 9206}, D = {250072}, M = {8412, 12217, 12460}, O = {18262, 12404}, P = {250943, 13444, 12662}, X = {18588, 10646} },
  ["mage.arcane"] = { F = {13512, 13454, 250341, 6373, { label = "Elixir (+2% crit)", any = {250338, 250351, 250337, 250348, 13452} }, { label = "Elixir (survival)", any = {250329, 250335} }}, S = {277502, 10305, 277493}, D = {{ label = "Food", any = {13933, 13935} }}, M = {8423}, O = {20750}, P = {13444, 250954, 250937, 3387, 5634, 8008, 20520, 12662, 8007, 5513, 5514, 9421}, X = {10646, 18641, 260814, 277499, 13180} },
  ["mage.fire"] = { F = {13512, 13454, 250341, 6373, { label = "Elixir (+2% crit)", any = {250338, 250351, 250337, 250348, 13452} }, { label = "Elixir (survival)", any = {250329, 250335} }}, S = {277500, 10305, 277493}, D = {{ label = "Food", any = {13933, 13935} }}, M = {8423}, O = {20750}, P = {13444, 250954, 250937, 3387, 5634, 8008, 20520, 12662, 8007, 5513, 5514, 9421}, X = {10646, 18641, 260814, 277499, 13180} },
  ["mage.frost"] = { F = {13512, 13454, 250341, 17708, { label = "Elixir (+2% crit)", any = {250338, 250351, 250337, 250348, 13452} }, { label = "Elixir (survival)", any = {250329, 250335} }}, S = {277502, 10305, 277493}, D = {{ label = "Food", any = {13933, 13935} }}, O = {20750}, P = {13444, 250937, 3387, 5634, 2459, 9172, 8008, 20520, 12662, 8007, 5513, 5514, 9421}, X = {10646, 18641, 260814, 277499, 13180} },
  ["paladin.holy"] = { F = {13511, 250333, 250341, 250337}, D = {249870}, O = {20747}, P = {13444, 20520, 12662} },
  ["paladin.protection"] = { F = {{ label = "Flask", any = {13510, 274275, 13512, 13513} }, 13454, 21546, 9187, 250328, 13445, 247755, 250341, 250336, { label = "Elixir (+2% crit)", any = {250351, 13452} }, { label = "Elixir (survival)", any = {250329, 250335} }, { label = "Strength (Juju Power / Giants)", any = {9206, 12451} }, { label = "Attack power (Juju Might / Firewater)", any = {12460, 12820} }, { label = "Drink (Rum / Grog / Stout)", any = {21151, 18269} }}, D = {{ label = "Food", any = {250081, 250068, 16766, 17222, 13933, 13935, 6887} }}, M = {246948, 9088, 5206, 12217, 227286, 21114, 8411, 8412, 8410, 16023, 22261}, O = {3829, 3824, 20750}, P = {13455, 13444, 282013, 18253, 250937, 250951, 250950, 250953, 13446, 241650, 9224, 250955, 3387, 2459, 5634, 20008, 13457, 13456, 13458, 13459, 13461, 13460, 9421, 15723, 11951, 20520, 12662, 11952}, X = {16005, 15993, 260816, 10646, 18641, 260814, 16040, 260818} },
  ["paladin.retribution"] = { F = {13512, 21546, 13454, 250351, 250329, { label = "Attack power (Juju Might / Firewater)", any = {12460, 12820} }, { label = "Drink (Rum / Grog / Stout)", any = {21151, 18269} }}, D = {13933}, M = {12217, 8410, 8412, 8423}, O = {3824, 3829, 20749, 12404, 18262, 12643}, P = {250937, 13446, 13444, 12662, 20520} },
  ["priest.discipline"] = { F = {{ label = "Flask", any = {13511, 274274} }, 250333, 250341, 250348}, D = {{ label = "Food", any = {249870, 249876} }}, M = {18284}, O = {20747, 20746}, P = {13444, 250949, 20520, 12662} },
  ["priest.holy"] = { F = {13511, 20007}, D = {{ label = "Food", any = {18254, 8766} }}, O = {20748}, P = {13444, 20520, 12662, 13446} },
  ["priest.shadow"] = { F = {13512, 13454, 250341, 9264, 250337, 250335}, D = {{ label = "Food", any = {13933, 13935, 13724, 8079} }}, O = {20750}, P = {13446, 13444, 250937, 20520, 12662} },
  ["rogue.assassination"] = { F = {{ label = "Flask", any = {274275, 274274, 274273, 274276, 13510} }, 9187, 13452, { label = "Elixir (survival)", any = {250335, 250329} }, { label = "Strength (Juju Power / Giants)", any = {9206, 12451} }, { label = "Attack power (Juju Might / Firewater)", any = {12460, 12820} }}, D = {{ label = "Food", any = {13932, 13934, 250069, 250072} }}, M = {246948, 8412, 8410, 12217}, I = {8928, 8985}, P = {250943, 250953, 250951, 250955, 9224, 13458, 13459, 5634, 7676}, X = {260814, 18641, 10646} },
  ["rogue.combat"] = { F = {{ label = "Flask", any = {274275, 274274, 274273, 274276, 13510} }, 9187, 13452, { label = "Elixir (survival)", any = {250335, 250329} }, { label = "Strength (Juju Power / Giants)", any = {9206, 12451} }, { label = "Attack power (Juju Might / Firewater)", any = {12460, 12820} }}, D = {{ label = "Food", any = {13932, 13934, 250069, 250072} }}, M = {246948, 8412, 8410, 12217}, I = {8928, 8985}, P = {250943, 250953, 250951, 250955, 9224, 13458, 13459, 5634, 7676}, X = {260814, 18641, 10646} },
  ["rogue.subtlety"] = { F = {{ label = "Flask", any = {274275, 274274, 274273, 274276, 13510} }, 9187, 13452, { label = "Elixir (survival)", any = {250335, 250329} }, { label = "Strength (Juju Power / Giants)", any = {9206, 12451} }, { label = "Attack power (Juju Might / Firewater)", any = {12460, 12820} }}, D = {{ label = "Food", any = {13932, 13934, 250069, 250072} }}, M = {246948, 8412, 8410, 12217}, I = {8928, 8985}, P = {250943, 250953, 250951, 250955, 9224, 13458, 13459, 5634, 7676}, X = {260814, 18641, 10646} },
  ["shaman.elemental"] = { F = {13512, 13454, 250343, 6373, 250341, 250347}, D = {{ label = "Food", any = {13935, 13933} }}, M = {8423}, O = {20750}, P = {250937, 13444, 12662} },
  ["shaman.enhancement"] = { F = {13512, 9187, 13454, 250341, 250351, 250329, { label = "Attack power (Juju Might / Firewater)", any = {12820, 12460} }}, D = {{ label = "Food", any = {13928, 250067} }}, M = {246948, 8410, 12217}, O = {3824}, P = {13444, 12662, 20520} },
  ["shaman.restoration"] = { F = {{ label = "Flask", any = {13511, 274274, 274276} }, 13445, 250347, 13447, 250336, 3826, 250341, 250333, { label = "Elixir (+2% crit)", any = {250338, 250337, 250348} }, { label = "Elixir (survival)", any = {250329, 250335} }, { label = "Drink (Rum / Grog / Stout)", any = {18284, 21151} }}, D = {{ label = "Food", any = {249870, 8766, 249876, 21537, 19301} }}, M = {8424, 8423, 10724, 18587, 16023, 260830, 238786, 260825}, O = {13423, 20747, 20750}, P = {13444, 20520, 12662, 250949}, X = {260817, 260815, 10646} },
  ["warlock.affliction"] = { F = {13512, 13454, 9264, 250341, 250337, 250335}, D = {{ label = "Food", any = {13935, 13933} }}, M = {8423}, O = {20750}, I = {13603}, P = {250937, 9421, 12662, 20520, 13444}, X = {18588, 10646, 18641} },
  ["warlock.demonology"] = { F = {13512, 13454, 9264, 6373, 250341, 250337, 250335}, D = {{ label = "Food", any = {13935, 13933} }}, M = {8423}, O = {20750}, I = {13603, 13701}, P = {250937, 9421, 12662, 20520, 13444}, X = {18588, 10646, 18641} },
  ["warlock.destruction"] = { F = {13512, 13454, 9264, 6373, 250341, 250337, 250335}, D = {{ label = "Food", any = {13935, 13933} }}, M = {8423}, O = {20750}, I = {13701}, P = {250937, 9421, 12662, 20520, 13444}, X = {18588, 10646, 18641} },
  ["warrior.arms"] = { F = {13510, 9187, 250328, 247755, 13445, 3826, 13454, 6373, { label = "Elixir (+2% crit)", any = {250351, 13452} }, { label = "Elixir (survival)", any = {250329, 250335} }, { label = "Strength (Juju Power / Giants)", any = {9206, 12451} }, { label = "Attack power (Juju Might / Firewater)", any = {12460, 12820} }, { label = "Drink (Rum / Grog / Stout)", any = {21151, 18269} }}, D = {{ label = "Food", any = {20452, 250070, 250071, 250065, 13810} }}, M = {246948, 5206, 8412, 8410, 227286, 21114, 12217, 16023, 22261}, O = {12643, 12404, 3829, 3824}, P = {13442, 5633, 250943, 250951, 250950, 250953, 9224, 250955, 3387, 2459, 5634, 20008, 13446, 241650, 13457, 13456, 13458, 13459, 13461, 13460, 9421, 15723, 11951}, X = {10646, 18641, 260814, 16005, 15993, 260816, 16040, 260818} },
  ["warrior.protection"] = { F = {{ label = "Flask", any = {13510, 274275, 13513} }, 9187, 250328, 13445, 247755, 3826, 13454, 6373, { label = "Elixir (+2% crit)", any = {250351, 13452} }, { label = "Elixir (survival)", any = {250329, 250335} }, { label = "Strength (Juju Power / Giants)", any = {9206, 12451} }, { label = "Attack power (Juju Might / Firewater)", any = {12460, 12820} }, { label = "Drink (Rum / Grog / Stout)", any = {21151, 18269} }}, D = {{ label = "Food", any = {250081, 250068, 16766, 17222, 250070, 250071, 250065, 13810} }}, M = {246948, 9088, 5206, 12217, 227286, 21114, 8411, 8412, 8410, 16023, 22261}, O = {12643, 12404, 3829, 3824}, P = {13455, 13442, 5633, 250943, 250951, 250950, 250953, 13446, 241650, 9224, 250955, 3387, 2459, 5634, 20008, 13457, 13456, 13458, 13459, 13461, 13460, 9421, 15723, 11951}, X = {16005, 15993, 260816, 10646, 18641, 260814, 16040, 260818} },
}
ns.PROFILES["warrior.fury"] = ns.PROFILES["warrior.arms"]

-- Talent tree (1-3) with the most points -> profile. Feral picks cat; "/rdc spec druid.feralbear" switches.
ns.SPEC_BY_TREE = {
  DRUID   = { "druid.balance", "druid.feralcat", "druid.restoration" },
  HUNTER  = { "hunter.beastmastery", "hunter.marksmanship", "hunter.survival" },
  MAGE    = { "mage.arcane", "mage.fire", "mage.frost" },
  PALADIN = { "paladin.holy", "paladin.protection", "paladin.retribution" },
  PRIEST  = { "priest.discipline", "priest.holy", "priest.shadow" },
  ROGUE   = { "rogue.assassination", "rogue.combat", "rogue.subtlety" },
  SHAMAN  = { "shaman.elemental", "shaman.enhancement", "shaman.restoration" },
  WARLOCK = { "warlock.affliction", "warlock.demonology", "warlock.destruction" },
  WARRIOR = { "warrior.arms", "warrior.fury", "warrior.protection" },
}

-- Raid buffs. who = classes that give it; casts = what a click casts, best first: the group version
-- when you know it and carry its reagent (item ID), else the single one (Gary 7 Dec: "prio brilliance").
-- want = which specs want it:
--   "all", "mana" (anyone with a mana bar), "physical" (melee/hunter), "nottank".
ns.RAID_BUFFS = {
  { label = "Arcane Intellect", icon = 1459, names = { "Arcane Intellect", "Arcane Brilliance" }, who = "MAGE", casts = { { "Arcane Brilliance", 17020 }, { "Arcane Intellect" } }, want = "mana" },
  { label = "Fortitude", icon = 1243, names = { "Power Word: Fortitude", "Prayer of Fortitude" }, who = "PRIEST", casts = { { "Prayer of Fortitude", 17029 }, { "Power Word: Fortitude" } }, want = "all" },
  { label = "Spirit", icon = 14752, names = { "Divine Spirit", "Prayer of Spirit" }, who = "PRIEST", casts = { { "Prayer of Spirit", 17029 }, { "Divine Spirit" } }, want = "mana" },
  { label = "Gift of the Wild", icon = 1126, names = { "Mark of the Wild", "Gift of the Wild" }, who = "DRUID", casts = { { "Gift of the Wild", 17026 }, { "Mark of the Wild" } }, want = "all" },
  { label = "Blessing of Kings", icon = 20217, names = { "Blessing of Kings", "Greater Blessing of Kings" }, who = "PALADIN", casts = { { "Greater Blessing of Kings", 21177 }, { "Blessing of Kings" } }, want = "all" },
  { label = "Blessing of Wisdom", icon = 19742, names = { "Blessing of Wisdom", "Greater Blessing of Wisdom" }, who = "PALADIN", casts = { { "Greater Blessing of Wisdom", 21177 }, { "Blessing of Wisdom" } }, want = "mana" },
  { label = "Blessing of Might", icon = 19740, names = { "Blessing of Might", "Greater Blessing of Might" }, who = "PALADIN", casts = { { "Greater Blessing of Might", 21177 }, { "Blessing of Might" } }, want = "physical" },
  { label = "Blessing of Salvation", icon = 1038, names = { "Blessing of Salvation", "Greater Blessing of Salvation" }, who = "PALADIN", casts = { { "Greater Blessing of Salvation", 21177 }, { "Blessing of Salvation" } }, want = "nottank" },
}

-- Your own class's self-buffs: shown only when you know one of the spells; click casts the first you know.
ns.SELF_BUFFS = {
  MAGE    = { { label = "Armor", names = { "Molten Armor", "Mage Armor", "Ice Armor", "Frost Armor" } } },
  PRIEST  = { { label = "Inner Fire", names = { "Inner Fire" } } },
  WARLOCK = { { label = "Demon Armor", names = { "Demon Armor", "Demon Skin" } } },
  WARRIOR = { { label = "Battle Shout", names = { "Battle Shout" } } },
  HUNTER  = { { label = "Aspect", names = { "Aspect of the Hawk" } } },
  DRUID   = { { label = "Omen of Clarity", names = { "Omen of Clarity" } } },
  PALADIN = { { label = "Righteous Fury", names = { "Righteous Fury" }, specs = { ["paladin.protection"] = true } } },
}

ns.PHYSICAL = { ["druid.feralcat"] = true, ["druid.feralbear"] = true, ["hunter.beastmastery"] = true,
  ["hunter.marksmanship"] = true, ["hunter.survival"] = true, ["paladin.retribution"] = true, ["paladin.protection"] = true,
  ["rogue.assassination"] = true, ["rogue.combat"] = true, ["rogue.subtlety"] = true, ["shaman.enhancement"] = true,
  ["warrior.arms"] = true, ["warrior.fury"] = true, ["warrior.protection"] = true }
ns.TANK = { ["druid.feralbear"] = true, ["paladin.protection"] = true, ["warrior.protection"] = true }
ns.NO_MANA = { WARRIOR = true, ROGUE = true }
