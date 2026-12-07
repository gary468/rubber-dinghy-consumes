-- Rubber Dinghy Consumes - what each spec uses, from the WoWSims Forever sims' default settings
-- (wowsims.com/forever, Settings > Consumables, read 7 Dec 2026). Item IDs only; names come from the game.
--   F  flask & elixirs   M  other buffs (Blasted Lands, ZG...)   D  food & drink   H  holiday
--   O  stones and oils   I  weapon imbues (poisons, firestone)   P  potions   X  explosives
-- P and X aren't buffs: they show as icons with your bag count, to restock.
local ADDON, ns = ...

ns.PROFILES = {
  ["druid.balance"]        = { P = {250937, 13444, 12662}, F = {13512, 13454, 250343, 250337, 250341}, D = {13933}, X = {260814}, O = {20750}, M = {8423} },
  ["druid.feralcat"]       = { P = {13442, 13444, 12662}, F = {274274, 13452, 250329, 247755, 6373, 13454, 9088, 250341}, D = {250072, 12217, 21151}, X = {260817, 10646}, O = {12643}, M = {8412} },
  ["druid.feralbear"]      = { P = {13442, 13455, 9421}, F = {13510, 13452, 9088, 250329, 247755, 6373, 13454}, D = {250068, 12217, 21151}, X = {260817, 10646}, O = {12643}, M = {8411} },
  ["druid.restoration"]    = { D = {250066} },
  ["hunter.dps"]           = { P = {250943, 13444, 12662}, F = {274274, 9206, 13452, 250341}, D = {250072, 12217}, X = {18588, 10646}, O = {12404}, M = {8412} },
  ["mage.dps"]             = { P = {13444}, F = {13512, 13454, 250348, 250329, 250341}, D = {13933}, O = {20750} },
  ["paladin.holy"]         = { D = {250066} },
  ["paladin.protection"]   = { P = {13455, 12662}, F = {13512, 250350, 13452, 13454, 21546, 13445, 250335, 250341}, D = {13935}, X = {18588, 10646} },
  ["paladin.retribution"]  = { P = {250937, 13444, 12662}, F = {13512, 13452, 13454, 21546, 250341, 250329}, D = {13933, 12217, 18269}, X = {284868, 10646}, O = {3824}, M = {8410} },
  ["priest.dps"]           = { P = {250937, 13444, 12662}, F = {13512, 13454, 9264, 250337, 250341, 250335}, D = {13935}, O = {20750}, M = {8423} },
  ["priest.healer"]        = { F = {250333, 250351, 250341, 250328}, D = {249870} },
  ["rogue.dps"]            = { P = {250943, 7676}, F = {9206, 13452, 250335}, D = {250072, 12217}, O = {12643, 12404}, I = {8928, 8985}, M = {8412} },
  ["shaman.elemental"]     = { P = {13444, 12662}, F = {13512, 13454, 6373, 250343, 250338, 250341, 250335}, D = {13935}, O = {20750}, M = {8423} },
  ["shaman.enhancement"]   = { P = {13444, 12662}, F = {13512, 9187, 12820, 250351, 13454, 250343, 250341}, D = {20452, 12217}, O = {12404}, M = {8410} },
  ["shaman.restoration"]   = { F = {13511, 250333, 250337, 250341, 250329}, D = {249870} },
  ["warlock.dps"]          = { P = {250937, 12662}, F = {13512, 6373, 9264}, D = {13935}, X = {18588}, O = {20749}, I = {13701} },
  ["warrior.dps"]          = { P = {13442}, F = {13452}, D = {20452, 12217}, X = {260814, 10646}, O = {12643, 12404}, M = {8410} },
  ["warrior.protection"]   = { P = {250943, 9421}, F = {13452, 13445, 9088, 250335}, D = {20452, 12217, 17048}, X = {260814, 10646}, O = {3241}, M = {8410} },
}

-- Talent tree (1-3) with the most points -> profile. Feral picks cat; "/rdc spec feralbear" switches.
ns.SPEC_BY_TREE = {
  DRUID   = { "druid.balance", "druid.feralcat", "druid.restoration" },
  HUNTER  = { "hunter.dps", "hunter.dps", "hunter.dps" },
  MAGE    = { "mage.dps", "mage.dps", "mage.dps" },
  PALADIN = { "paladin.holy", "paladin.protection", "paladin.retribution" },
  PRIEST  = { "priest.healer", "priest.healer", "priest.dps" },
  ROGUE   = { "rogue.dps", "rogue.dps", "rogue.dps" },
  SHAMAN  = { "shaman.elemental", "shaman.enhancement", "shaman.restoration" },
  WARLOCK = { "warlock.dps", "warlock.dps", "warlock.dps" },
  WARRIOR = { "warrior.dps", "warrior.dps", "warrior.protection" },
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

ns.PHYSICAL = { ["druid.feralcat"] = true, ["druid.feralbear"] = true, ["hunter.dps"] = true, ["paladin.retribution"] = true,
  ["paladin.protection"] = true, ["rogue.dps"] = true, ["shaman.enhancement"] = true, ["warrior.dps"] = true, ["warrior.protection"] = true }
ns.TANK = { ["druid.feralbear"] = true, ["paladin.protection"] = true, ["warrior.protection"] = true }
ns.NO_MANA = { WARRIOR = true, ROGUE = true }
