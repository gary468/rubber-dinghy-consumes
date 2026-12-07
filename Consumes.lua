-- Rubber Dinghy Consumes - a checklist beside the character window: your spec's consumables (from the
-- WoWSims Forever sims) and the raid buffs your group can give you, with time left. Missing ones are red;
-- click a missing consumable to drink / eat / apply it, or a buff you can cast to cast it on yourself.
-- Out of combat only: Forever hides auras in combat, and the click buttons are Blizzard secure buttons
-- whose actions can't be changed while you fight.
local ADDON, ns = ...

local ROW_H, WIDTH, MAX_ROWS = 18, 250, 48
local RED, GREEN, GREY, GOLD, WHITE = { 1, 0.25, 0.25 }, { 0.3, 1, 0.3 }, { 0.55, 0.55, 0.55 }, { 1, 0.82, 0 }, { 1, 1, 1 }
local REFRESH_SOON = 5 * 60     -- a buff with less than this left is clickable again, to top it up
local FOOD_SPELLS = { Food = true, Drink = true, ["Food & Drink"] = true, Refreshment = true }

local db                         -- RubberDinghyConsumesDB (per character)
local panel, rows, extras = nil, {}, {}
local pending = false

local function Print(msg) DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffConsumes:|r " .. msg) end
local function Secret(v) return issecretvalue and issecretvalue(v) end
local function InCombat() return InCombatLockdown and InCombatLockdown() end

---------------------------------------------------------------------------
-- What you are: class, spec (talent tree with most points, or /rdc spec), group
---------------------------------------------------------------------------
local function TreePoints(i)
  if not GetTalentTabInfo then return 0 end
  local r = { GetTalentTabInfo(i) }
  -- Classic Era: id, name, description, icon, pointsSpent ...; older: name, icon, pointsSpent
  local pts = (type(r[1]) == "number") and r[5] or r[3]
  return tonumber(pts) or 0
end

function ns.Spec()
  local _, class = UnitClass("player")
  if db and db.spec and ns.PROFILES[db.spec] then return db.spec, class end
  local list = ns.SPEC_BY_TREE[class]
  if not list then return nil, class end
  local best, bestPts = 1, -1
  for i = 1, 3 do
    local p = TreePoints(i)
    if p > bestPts then best, bestPts = i, p end
  end
  return list[best], class
end

local function GroupClasses()
  local have = {}
  local _, me = UnitClass("player")
  have[me] = true
  local n = GetNumGroupMembers and GetNumGroupMembers() or 0
  local prefix = (IsInRaid and IsInRaid()) and "raid" or "party"
  for i = 1, n do
    local unit = prefix .. i
    if UnitExists(unit) then
      local _, c = UnitClass(unit)
      if c and not Secret(c) then have[c] = true end
    end
  end
  return have
end

---------------------------------------------------------------------------
-- Your buffs, read out of combat: name -> expiry, spellId -> expiry
---------------------------------------------------------------------------
local auraIcon = {}   -- name -> icon of a buff you have now (last read)
local function ReadAuras()
  local byName, byId = {}, {}
  wipe(auraIcon)
  for i = 1, 60 do
    local name, spellId, expires
    if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
      local a = C_UnitAuras.GetAuraDataByIndex("player", i, "HELPFUL")
      if not a then break end
      name, spellId, expires = a.name, a.spellId, a.expirationTime
      if name and a.icon and not Secret(name) and not Secret(a.icon) then auraIcon[name] = a.icon end
    elseif UnitBuff then
      local n, _, _, _, _, exp, _, _, _, sid = UnitBuff("player", i)
      if not n then break end
      name, spellId, expires = n, sid, exp
    else
      break
    end
    if not (Secret(name) or Secret(spellId) or Secret(expires)) then
      local left = (expires and expires > 0) and (expires - GetTime()) or math.huge
      if name then byName[name] = math.max(byName[name] or -1, left) end
      if spellId then byId[spellId] = math.max(byId[spellId] or -1, left) end
    end
  end
  return byName, byId
end

local function SpellIcon(spell)
  if not spell then return nil end
  if C_Spell and C_Spell.GetSpellTexture then return C_Spell.GetSpellTexture(spell) end
  return GetSpellTexture and GetSpellTexture(spell)
end

-- The icon of whichever of these buffs you have, else the spell's own icon.
local function BuffIcon(names, fallback)
  for _, n in ipairs(names or {}) do if auraIcon[n] then return auraIcon[n] end end
  return SpellIcon(fallback) or 134400
end

local function Known(spell)
  if C_Spell and C_Spell.GetSpellInfo then return C_Spell.GetSpellInfo(spell) ~= nil end
  return GetSpellInfo and GetSpellInfo(spell) ~= nil
end

local function ItemCount(id)
  if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id) or 0 end
  return GetItemCount and GetItemCount(id) or 0
end

local function ItemName(id)
  local n = C_Item and C_Item.GetItemNameByID and C_Item.GetItemNameByID(id)
  if not n and GetItemInfo then n = GetItemInfo(id) end
  if not n and C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
  return n
end

local function ItemIcon(id)
  local icon = C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(id)
  if not icon and GetItemIcon then icon = GetItemIcon(id) end
  return icon or 134400
end

local function ItemSpell(id)
  local fn = (C_Item and C_Item.GetItemSpell) or GetItemSpell
  if not fn then return nil end
  return fn(id)
end

-- An item you equip rather than use up (Major Firestone): "active" means equipped.
local function Equippable(id)
  if not (C_Item and C_Item.GetItemInfoInstant) then return false end
  local _, _, _, equipLoc = C_Item.GetItemInfoInstant(id)
  return equipLoc and equipLoc ~= "" and equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE"
end

local function HasWeapon(slot)
  local id = GetInventoryItemID and GetInventoryItemID("player", slot)
  if not id then return false end
  if slot == 16 then return true end
  local _, _, _, _, _, classID = C_Item.GetItemInfoInstant(id)
  return classID == 2       -- an off-hand weapon, not a shield or held-in-off-hand item
end

-- Sharpening stones are for blades, weightstones for blunt weapons; everything else (oils, poisons)
-- goes on any weapon. Weapon subclasses: 0/1 axe, 4/5 mace, 6 polearm, 7/8 sword, 10 staff, 13 fist, 15 dagger.
local BLUNT = { [4] = true, [5] = true, [10] = true, [13] = true }
local BLADE = { [0] = true, [1] = true, [6] = true, [7] = true, [8] = true, [15] = true }
local function FitsWeapon(id, slot)
  local name = ItemName(id) or ""
  local weapon = GetInventoryItemID and GetInventoryItemID("player", slot)
  if not weapon or not (C_Item and C_Item.GetItemInfoInstant) then return true end
  local _, _, _, _, _, _, sub = C_Item.GetItemInfoInstant(weapon)
  if name:find("Sharpening Stone", 1, true) then return BLADE[sub] or sub == nil end
  if name:find("Weightstone", 1, true) then return BLUNT[sub] or sub == nil end
  return true
end

---------------------------------------------------------------------------
-- The checklist for your spec: { kind, id/names, label, ... }
---------------------------------------------------------------------------
-- Hidden lines (right-click a line, Gary 7 Dec: "add a way to hide items I don't use"), per spec:
-- db.hidden[spec][key]. A key names the line: an item, a group, a weapon slot's item, a buff, an Extra icon.
function ns.EntryKey(e)
  if e.kind == "any" or e.kind == "anyequip" then return "g:" .. e.label end
  if e.kind == "self" or e.kind == "raid" then return "b:" .. e.label end
  if e.kind == "extra" then return "x:" .. e.id end
  return "i:" .. tostring(e.id)
end

local function Hidden(spec, e)
  local h = db and db.hidden and db.hidden[spec or "none"]
  return h and h[ns.EntryKey(e)] or false
end

ns.IsHidden = Hidden
function ns.Unhide(spec, e)
  local h = db and db.hidden and db.hidden[spec or "none"]
  if h then h[ns.EntryKey(e)] = nil end
end

function ns.Hide(spec, e, label)
  db.hidden = db.hidden or {}
  local key = spec or "none"
  db.hidden[key] = db.hidden[key] or {}
  db.hidden[key][ns.EntryKey(e)] = label or true
end

-- all = true: every line, hidden ones too (the settings window lists them with tick boxes)
local function BuildList(all)
  local spec, class = ns.Spec()
  local prof = spec and ns.PROFILES[spec] or {}
  local list, extra = {}, {}
  local function shown(e) return all or not Hidden(spec, e) end
  local function add(e) if shown(e) then list[#list + 1] = e end end
  -- buffs: flask & elixirs, food, other buffs, holiday, plus anything you added
  -- an entry is an item ID, or { label = "...", any = { ids } } = any one of these counts (the guides'
  -- "pick the cheapest" elixirs: they don't stack with each other)
  for _, key in ipairs({ "F", "S", "D", "M", "H" }) do
    for _, v in ipairs(prof[key] or {}) do
      if type(v) == "table" then
        add({ kind = "any", ids = v.any, label = v.label, group = key })
      else
        add({ kind = "item", id = v, group = key })
      end
    end
  end
  for _, id in ipairs((db and db.added and db.added[spec or "none"]) or {}) do add({ kind = "item", id = id, group = "A" }) end
  -- weapons: imbues (poisons, firestone) first, then stones/oils, one per hand
  local hands = { 16, 17 }
  local used = {}
  local weaponItems = {}
  for _, id in ipairs(prof.I or {}) do weaponItems[#weaponItems + 1] = id end
  if #weaponItems == 0 then for _, id in ipairs(prof.O or {}) do weaponItems[#weaponItems + 1] = id end end
  -- Spellstone / Firestone: held in the off hand, only one at a time -> one "any one of" line
  local held = {}
  for _, id in ipairs(weaponItems) do if Equippable(id) then held[#held + 1] = id end end
  if #held == 1 then add({ kind = "equip", id = held[1] })
  elseif #held > 1 then add({ kind = "anyequip", ids = held, label = "Held stone" }) end
  -- oils, stones, poisons: one per hand; a sharpening stone only on a blade, a weightstone only on blunt
  for _, id in ipairs(weaponItems) do
    if not Equippable(id) then
      for _, slot in ipairs(hands) do
        if not used[slot] and HasWeapon(slot) and FitsWeapon(id, slot) then
          used[slot] = true
          add({ kind = "weapon", id = id, slot = slot })
          break
        end
      end
    end
  end
  -- buffs: your own self-buffs first (Gary 7 Dec: "armour is a buff"), then raid buffs your spec wants
  local raid = {}
  for _, sb in ipairs(ns.SELF_BUFFS[class] or {}) do
    if not sb.specs or sb.specs[spec] then
      local cast
      for _, n in ipairs(sb.names) do if Known(n) then cast = n; break end end
      local e = { kind = "self", label = sb.label, names = sb.names, cast = cast }
      if cast and shown(e) then raid[#raid + 1] = e end
    end
  end
  for _, rb in ipairs(ns.RAID_BUFFS) do
    local want = rb.want == "all"
      or (rb.want == "mana" and not ns.NO_MANA[class] and not ns.PHYSICAL[spec or ""])
      or (rb.want == "mana" and (class == "PALADIN" or class == "HUNTER" or class == "SHAMAN") )
      or (rb.want == "physical" and ns.PHYSICAL[spec or ""])
      or (rb.want == "nottank" and not ns.TANK[spec or ""])
    local e = { kind = "raid", label = rb.label, names = rb.names, who = rb.who, casts = rb.casts, icon = rb.icon }
    if want and shown(e) then raid[#raid + 1] = e end
  end
  for _, key in ipairs({ "P", "X" }) do
    for _, id in ipairs(prof[key] or {}) do
      if shown({ kind = "extra", id = id }) then extra[#extra + 1] = id end
    end
  end
  return spec, list, raid, extra
end

---------------------------------------------------------------------------
-- State of one entry: left (seconds, nil = missing), text, click action
---------------------------------------------------------------------------
local function Fmt(left)
  if not left then return "" end
  if left == math.huge then return "on" end
  if left >= 3600 then return string.format("%dh", math.floor(left / 3600)) end
  if left >= 60 then return string.format("%dm", math.floor(left / 60)) end
  return string.format("%ds", math.floor(left))
end

local function MaxLeft(byName, names)
  local best
  for _, n in ipairs(names) do
    local l = byName[n]
    if l and (not best or l > best) then best = l end
  end
  return best
end

local function ItemState(e, byName, byId)
  local name = ItemName(e.id) or ("item " .. e.id)
  local sName, sId = ItemSpell(e.id)
  local left
  if sName and FOOD_SPELLS[sName] then
    -- a meal: you're looking for the Well Fed buff it leaves, not "Food"
    for n, l in pairs(byName) do
      if type(n) == "string" and n:find("Well Fed", 1, true) and (not left or l > left) then left = l end
    end
  else
    left = (sId and byId[sId]) or (sName and byName[sName]) or byName[name]
  end
  return name, left
end

function ns.Evaluate()
  local spec, list, raid, extra = BuildList()
  local byName, byId = ReadAuras()
  local mh, mhExp, _, _, oh, ohExp = GetWeaponEnchantInfo()
  local group = GroupClasses()
  local out = {}
  for _, e in ipairs(list) do
    local label, left, action, count
    local options, icon
    if e.kind == "anyequip" then
      -- held stones: on when one is equipped; a click equips the first you carry
      label, count, options = e.label, 0, {}
      local useId, upId
      for _, id in ipairs(e.ids) do
        local n = ItemCount(id)
        local on = IsEquippedItem and IsEquippedItem(id)
        count = count + n
        options[#options + 1] = { name = ItemName(id) or ("item " .. id), count = n, left = on and math.huge or nil }
        if on then left, upId = math.huge, id end
        if n > 0 and not useId then useId = id end
      end
      if useId then action = { type = "item", item = "item:" .. useId } end
      icon = ItemIcon(upId or useId or e.ids[1])
    elseif e.kind == "any" then
      -- any one of these: up if any is up; a click uses the first one you carry (listed cheapest first)
      label, count, options = e.label, 0, {}
      local useId, upId
      for _, id in ipairs(e.ids) do
        local n = ItemCount(id)
        local name, l = ItemState({ id = id }, byName, byId)
        count = count + n
        options[#options + 1] = { name = name, count = n, left = l }
        if l and (not left or l > left) then left, upId = l, id end
        if n > 0 and not useId then useId = id end
      end
      if useId then action = { type = "item", item = "item:" .. useId } end
      icon = ItemIcon(upId or useId or e.ids[1])
    elseif e.kind == "item" then
      label, left = ItemState(e, byName, byId)
      count = ItemCount(e.id)
      action = { type = "item", item = "item:" .. e.id }
    elseif e.kind == "equip" then
      label = ItemName(e.id) or ("item " .. e.id)
      left = (IsEquippedItem and IsEquippedItem(e.id)) and math.huge or nil
      count = ItemCount(e.id)
      action = { type = "item", item = "item:" .. e.id }
    elseif e.kind == "weapon" then
      label = (ItemName(e.id) or ("item " .. e.id)) .. (e.slot == 17 and " (off hand)" or "")
      local has, exp
      if e.slot == 16 then has, exp = mh, mhExp else has, exp = oh, ohExp end
      left = (has and has ~= 0) and ((exp or 0) / 1000) or nil
      count = ItemCount(e.id)
      action = { type = "macro", macrotext = "/use item:" .. e.id .. "\n/use " .. e.slot }
    elseif e.kind == "self" then
      label = e.label
      left = MaxLeft(byName, e.names)
      action = { type = "spell", spell = e.cast, unit = "player" }
    end
    icon = icon or (e.id and ItemIcon(e.id)) or BuffIcon(e.names, e.cast)
    out[#out + 1] = { e = e, label = label, left = left, count = count, action = action, icon = icon, options = options }
  end
  local _, class = UnitClass("player")
  local raidOut = {}
  for _, e in ipairs(raid) do
    local left = MaxLeft(byName, e.names)
    -- what a click casts: the group version (Arcane Brilliance) when you know it and carry its
    -- reagent, else the single one (Gary 7 Dec: "it should prio brilliance")
    local cast = e.cast
    if not cast and class == e.who then
      for _, c in ipairs(e.casts or {}) do
        if Known(c[1]) and (not c[2] or ItemCount(c[2]) > 0) then cast = c[1]; break end
      end
    end
    local mine = e.kind == "self" or (cast ~= nil)
    local available = e.kind == "self" or group[e.who] or false
    raidOut[#raidOut + 1] = { e = e, label = e.label, left = left, available = available, icon = BuffIcon(e.names, e.icon),
      action = mine and { type = "spell", spell = cast, unit = "player" } or nil, castName = cast, who = e.who }
  end
  return spec, out, raidOut, extra
end

---------------------------------------------------------------------------
-- The panel
---------------------------------------------------------------------------
-- Looks like Forever's character window (Gary 7 Dec: "more in line with the forever default ui"): its
-- panel frame, the stats pane's section header bar ("General"), white header text and faint row stripes.
-- Every piece of Blizzard art is checked first, with a plain fallback, so a missing atlas never errors.
local function HasAtlas(a) return C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(a) ~= nil end
local HEADER_H = 22

local function Header(parent, text)
  local h = CreateFrame("Frame", nil, parent)
  h:SetSize(WIDTH - 16, HEADER_H)
  h.bg = h:CreateTexture(nil, "BACKGROUND")
  h.bg:SetAllPoints()
  if HasAtlas("UI-Character-Info-Title") then
    h.bg:SetAtlas("UI-Character-Info-Title")
  else
    h.bg:SetColorTexture(0.35, 0.27, 0.12, 0.6)
  end
  h.text = h:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  h.text:SetPoint("CENTER", 0, 0)
  h.text:SetText(text)
  return h
end

local SPEC_NAMES = { beastmastery = "Beast Mastery", feralcat = "Feral (cat)", feralbear = "Feral (bear)" }
local function SpecTitle(spec)
  if not spec then return "Consumables" end
  local class, sp = spec:match("^(%a+)%.(%a+)$")
  if not class then return spec end
  local function cap(s) return s:sub(1, 1):upper() .. s:sub(2) end
  return (SPEC_NAMES[sp] or cap(sp)) .. " " .. cap(class)
end

local HideLine        -- defined below, used by the rows' right-click
local function NewRow(i)
  local b = CreateFrame("Button", "RubberDinghyConsumesRow" .. i, panel, "SecureActionButtonTemplate")
  b:SetSize(WIDTH - 16, ROW_H)
  b:RegisterForClicks("AnyUp", "AnyDown")
  b.icon = b:CreateTexture(nil, "ARTWORK")
  b.icon:SetSize(ROW_H - 2, ROW_H - 2)
  b.icon:SetPoint("LEFT", 0, 0)
  b.text = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.text:SetPoint("LEFT", b.icon, "RIGHT", 4, 0)
  b.text:SetJustifyH("LEFT")
  b.text:SetWidth(WIDTH - 80)
  if b.text.SetWordWrap then b.text:SetWordWrap(false) end
  b.time = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  b.time:SetPoint("RIGHT", 0, 0)
  b.time:SetJustifyH("RIGHT")
  b.stripe = b:CreateTexture(nil, "BACKGROUND")
  b.stripe:SetAllPoints()
  b.stripe:SetColorTexture(1, 1, 1, 0.04)
  b.hl = b:CreateTexture(nil, "HIGHLIGHT")
  b.hl:SetAllPoints()
  b.hl:SetColorTexture(1, 0.82, 0, 0.12)
  b:SetScript("OnEnter", function(self)
    if not self.tip then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if self.itemId then GameTooltip:SetItemByID(self.itemId) else GameTooltip:AddLine(self.tip.title, 1, 1, 1) end
    for _, l in ipairs(self.tip.lines or {}) do GameTooltip:AddLine(l[1], l[2], l[3], l[4], true) end
    GameTooltip:Show()
  end)
  b:SetScript("OnLeave", function() GameTooltip:Hide() end)
  -- right-click: hide this line (on release, so it fires once)
  b:HookScript("PostClick", function(self, button, down)
    if button == "RightButton" and not down then HideLine(self.entry, self.hideLabel) end
  end)
  return b
end

-- The action goes on the LEFT button only ("type1"), so a right-click never uses anything: it hides
-- the line instead (OnHideClick).
local function SetAction(b, action)
  b:SetAttribute("type", nil); b:SetAttribute("type1", nil); b:SetAttribute("item", nil); b:SetAttribute("spell", nil)
  b:SetAttribute("unit", nil); b:SetAttribute("macrotext", nil)
  if action then
    for k, v in pairs(action) do b:SetAttribute(k == "type" and "type1" or k, v) end
  end
end

HideLine = function(e, label)
  if not e or InCombat() then return end
  local spec = ns.lastSpec
  ns.Hide(spec, e, label)
  Print(("hid %s for %s. /rdc unhide brings everything back."):format(label or "that line", SpecTitle(spec)))
  GameTooltip:Hide()
  ns.Refresh()
end

local TOP = -10        -- where the content starts; lower when the panel has a title bar
local function Build()
  -- the game's own panel frame (gold border + title bar, as the character window), else a plain backdrop
  for _, tmpl in ipairs({ "DefaultPanelTemplate", "BasicFrameTemplateWithInset" }) do
    local ok, f = pcall(CreateFrame, "Frame", "RubberDinghyConsumes", UIParent, tmpl)
    if ok and f then panel = f; panel.templated = true; break end
  end
  if not panel then
    panel = CreateFrame("Frame", "RubberDinghyConsumes", UIParent, "BackdropTemplate")
    if panel.SetBackdrop then
      panel:SetBackdrop({ bgFile = "Interface\\Tooltips\\UI-Tooltip-Background", edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        tile = true, tileSize = 16, edgeSize = 14, insets = { left = 4, right = 4, top = 4, bottom = 4 } })
      panel:SetBackdropColor(0, 0, 0, 0.85)
      panel:SetBackdropBorderColor(0.6, 0.6, 0.6, 1)
    end
  end
  if panel.templated then TOP = -30 end
  panel:SetWidth(WIDTH)
  panel:SetFrameStrata("HIGH")
  panel.title = Header(panel, "Consumables")
  panel.raidTitle = Header(panel, "Buffs")
  panel.extraTitle = Header(panel, "Extra")
  panel.spec = panel:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  -- Shift-drag to move it; the offset from the character window is remembered (/rdc reset clears it)
  panel:SetMovable(true)
  panel:EnableMouse(true)
  panel:RegisterForDrag("LeftButton")
  panel:SetClampedToScreen(true)
  panel:SetScript("OnDragStart", function(self)
    if IsShiftKeyDown() and not InCombat() then self:StartMoving(); self.moving = true end
  end)
  panel:SetScript("OnDragStop", function(self)
    if not self.moving then return end
    self.moving = false
    self:StopMovingOrSizing()
    if baseX and self:GetLeft() and self:GetTop() then
      db.dx, db.dy = self:GetLeft() - baseX, self:GetTop() - baseY
    end
  end)
  panel:Hide()
  for i = 1, MAX_ROWS do rows[i] = NewRow(i); rows[i]:Hide() end
end

-- Beside the character window: right of whatever part of it reaches furthest right. Forever's
-- character window draws its stats panel, border and close button past CharacterFrame's own edge
-- (Gary 7 Dec: the panel sat on top of them), so its shown children are measured too.
local GAP = 6
-- The side tabs (Statistics...) hang off a child of a child, so look three levels down.
local function RightEdge(frame)
  local right, top = frame:GetRight(), frame:GetTop()
  if not right or not top then return nil end
  local scale = frame:GetEffectiveScale() or 1
  right, top = right * scale, top * scale
  local limit = right + 600 * scale
  local function scan(f, depth)
    if depth > 3 then return end
    for _, child in ipairs({ f:GetChildren() }) do
      if child ~= panel and child.IsVisible and child:IsVisible() and child.GetRight then
        local r = child:GetRight()
        local cs = child.GetEffectiveScale and child:GetEffectiveScale() or scale
        if r and r * cs > right and r * cs < limit then right = r * cs end
        scan(child, depth + 1)
      end
    end
  end
  scan(frame, 1)
  return right, top
end

local baseX, baseY
local function Place()
  panel:ClearAllPoints()
  local anchor = CharacterFrame
  if anchor and anchor:IsShown() then
    local right, top = RightEdge(anchor)
    local ui = UIParent:GetEffectiveScale() or 1
    if right and top then
      baseX, baseY = right / ui + GAP, top / ui
      -- plus wherever you Shift-dragged it to, kept as an offset from the character window
      panel:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", baseX + (db.dx or 0), baseY + (db.dy or 0))
    else
      panel:SetPoint("TOPLEFT", anchor, "TOPRIGHT", GAP, 0)
    end
  else
    panel:SetPoint("CENTER", UIParent, "CENTER", 300, 0)
  end
end

local function Paint(b, label, color, timeText, timeColor, icon)
  b.text:SetText(label)
  b.text:SetTextColor(color[1], color[2], color[3])
  b.time:SetText(timeText or "")
  local tc = timeColor or color
  b.time:SetTextColor(tc[1], tc[2], tc[3])
  b.icon:SetTexture(icon or 134400)
end

function ns.Refresh()
  if not panel or not panel:IsShown() then return end
  if InCombat() then pending = true; return end
  local spec, list, raid, extra = ns.Evaluate()
  ns.lastSpec = spec
  local y, used, stripe = TOP, 0, 0
  -- the spec goes in the title bar ("Arcane Mage"), or top right without one
  local title = SpecTitle(spec)
  if panel.SetTitle then pcall(panel.SetTitle, panel, title); panel.spec:SetText("")
  elseif panel.TitleText then panel.TitleText:SetText(title); panel.spec:SetText("")
  elseif panel.TitleContainer and panel.TitleContainer.TitleText then panel.TitleContainer.TitleText:SetText(title); panel.spec:SetText("")
  else
    panel.spec:ClearAllPoints()
    panel.spec:SetPoint("TOPRIGHT", -10, -11)
    panel.spec:SetText(title)
  end
  local function header(h)
    h:ClearAllPoints()
    h:SetPoint("TOPLEFT", 8, y)
    h:Show()
    y = y - HEADER_H - 2
    stripe = 0
  end
  header(panel.title)
  local function row()
    used = used + 1
    local b = rows[used]
    if not b then return nil end
    b:ClearAllPoints()
    b:SetPoint("TOPLEFT", 8, y)
    b:Show()
    stripe = stripe + 1
    b.stripe:SetShown(stripe % 2 == 1)
    y = y - ROW_H
    return b
  end
  for _, s in ipairs(list) do
    local b = row(); if not b then break end
    local missing = not s.left
    local low = s.left and s.left ~= math.huge and s.left < REFRESH_SOON
    local countText = s.count and (" |cff999999x" .. s.count .. "|r") or ""
    local color = missing and ((s.count == 0) and GREY or RED) or WHITE
    Paint(b, (s.label or "?") .. countText, color, missing and "missing" or Fmt(s.left), missing and color or (low and GOLD or GREEN), s.icon)
    b.icon:SetDesaturated(false)
    b.itemId = s.e.id
    local canUse = (missing or low) and (s.count == nil or s.count > 0) and s.action ~= nil
    SetAction(b, canUse and s.action or nil)
    local lines = {}
    if s.options then
      lines[#lines + 1] = { "Any one of these (they don't stack):", 0.8, 0.8, 0.8 }
      for _, o in ipairs(s.options) do
        lines[#lines + 1] = { string.format("  %s  x%d%s", o.name, o.count, o.left and ("  - up, " .. Fmt(o.left)) or ""),
          o.left and 0.3 or 1, o.left and 1 or 1, o.left and 0.3 or 1 }
      end
    end
    if canUse then
      lines[#lines + 1] = { "Click to " .. ((s.e.kind == "self") and "cast it." or "use it."), 0.3, 1, 0.3 }
    elseif missing and s.count == 0 then
      lines[#lines + 1] = { "None in your bags.", 1, 0.3, 0.3 }
    end
    lines[#lines + 1] = { "Right-click: hide this line", 0.6, 0.6, 0.6 }
    b.tip = { title = s.label, lines = lines }
    b.entry, b.hideLabel = s.e, s.label
  end
  y = y - 6
  header(panel.raidTitle)
  for _, s in ipairs(raid) do
    local b = row(); if not b then break end
    local color, timeText
    if s.left then
      color, timeText = WHITE, Fmt(s.left)
    elseif s.available then
      color, timeText = RED, "missing"
    else
      color, timeText = GREY, "no " .. s.who:lower()
    end
    Paint(b, s.label, color, timeText, s.left and ((s.left < REFRESH_SOON) and GOLD or GREEN) or color, s.icon)
    b.icon:SetDesaturated(not s.left)
    b.itemId = nil
    -- a buff you can cast: always clickable, to put it up or refresh it (Gary 7 Dec)
    SetAction(b, s.action)
    local lines = {}
    if s.action then lines[#lines + 1] = { "Click to cast " .. (s.castName or s.e.cast or "it") .. " on yourself.", 0.3, 1, 0.3 } end
    lines[#lines + 1] = { "Right-click: hide this line", 0.6, 0.6, 0.6 }
    b.tip = { title = s.label, lines = lines }
    b.entry, b.hideLabel = s.e, s.label
  end
  for i = used + 1, #rows do rows[i]:Hide(); SetAction(rows[i], nil) end
  -- Extra: potions and explosives you carry
  y = y - 6
  for _, t in ipairs(extras) do t:Hide() end
  if #extra > 0 then
    header(panel.extraTitle)
    for i, id in ipairs(extra) do
      local t = extras[i]
      if not t then
        t = CreateFrame("Frame", nil, panel)
        t:SetSize(22, 22)
        t.tex = t:CreateTexture(nil, "ARTWORK"); t.tex:SetAllPoints()
        t.count = t:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        t.count:SetPoint("BOTTOMRIGHT", 2, -2)
        t:EnableMouse(true)
        t:SetScript("OnEnter", function(self)
          GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetItemByID(self.id)
          GameTooltip:AddLine("Right-click: hide this icon", 0.6, 0.6, 0.6)
          GameTooltip:Show()
        end)
        t:SetScript("OnLeave", function() GameTooltip:Hide() end)
        t:SetScript("OnMouseUp", function(self, button)
          if button == "RightButton" then HideLine({ kind = "extra", id = self.id }, ItemName(self.id)) end
        end)
        extras[i] = t
      end
      t.id = id
      t:ClearAllPoints()
      t:SetPoint("TOPLEFT", 10 + ((i - 1) % 8) * 26, y - math.floor((i - 1) / 8) * 26)
      t.tex:SetTexture(ItemIcon(id))
      local n = ItemCount(id)
      t.count:SetText(n)
      t.tex:SetDesaturated(n == 0)
      t:Show()
    end
    y = y - math.ceil(#extra / 8) * 26
  else
    panel.extraTitle:Hide()
  end
  panel:SetHeight(-y + 8)
end

-- The click buttons are secure, so the panel can't be hidden by addon code in combat (Gary 7 Dec: it
-- stayed up through a fight after he closed the character window). Blizzard's state driver can:
-- while the panel is up it hides it the moment combat starts and brings it back after.
local driven = false
local function Show()
  if InCombat() then pending = true; return end
  Place()
  if RegisterStateDriver and not driven then
    RegisterStateDriver(panel, "visibility", "[combat] hide; show")
    driven = true
  end
  panel:Show()
  ns.Refresh()
end

local function Hide()
  if InCombat() then pending = true; return end
  if UnregisterStateDriver and driven then
    UnregisterStateDriver(panel, "visibility")
    driven = false
  end
  panel:Hide()
end

-- the minimap button and /rdc: open or close it without the character window
function ns.Toggle()
  if not panel then return end
  if InCombat() then Print("not in combat - your buffs can't be read until it ends."); return end
  if panel:IsShown() then Hide() else Show() end
end

---------------------------------------------------------------------------
-- Events and commands
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("UNIT_AURA")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:RegisterEvent("UNIT_INVENTORY_CHANGED")
ev:RegisterEvent("GROUP_ROSTER_UPDATE")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
ev:RegisterEvent("CHARACTER_POINTS_CHANGED")
local queued = false
local function Queue()
  if queued then return end
  queued = true
  C_Timer.After(0.25, function() queued = false; ns.Refresh(); if ns.SettingsRefresh then ns.SettingsRefresh() end end)
end
-- for the settings window (Settings.lua)
ns.BuildList, ns.SpecTitle, ns.ItemName, ns.ItemIcon, ns.Print, ns.Queue = BuildList, SpecTitle, ItemName, ItemIcon, Print, Queue
ns.Db = function() return db end
ev:SetScript("OnEvent", function(_, event, unit)
  if event == "PLAYER_LOGIN" then
    RubberDinghyConsumesDB = RubberDinghyConsumesDB or {}
    db = RubberDinghyConsumesDB
    Build()
    if ns.MinimapInit then ns.MinimapInit(db) end
    if CharacterFrame then
      CharacterFrame:HookScript("OnShow", function() if db.auto ~= false then Show() end end)
      CharacterFrame:HookScript("OnHide", function() if db.auto ~= false then Hide() end end)
    end
    -- refresh the time-left numbers while it's open
    C_Timer.NewTicker(5, function() if panel:IsShown() then ns.Refresh() end end)
    return
  end
  if not panel then return end
  if event == "PLAYER_REGEN_ENABLED" then
    -- the state driver brings the panel back after combat: keep it only if the character window is open
    if pending or driven then
      pending = false
      if CharacterFrame and CharacterFrame:IsShown() and db.auto ~= false then Show() else Hide() end
    end
    return
  end
  if event == "UNIT_AURA" and unit ~= "player" then return end
  if event == "UNIT_INVENTORY_CHANGED" and unit ~= "player" then return end
  Queue()
end)

SLASH_RUBBERDINGHYCONSUMES1 = "/rdc"
SLASH_RUBBERDINGHYCONSUMES2 = "/consumes"
SlashCmdList.RUBBERDINGHYCONSUMES = function(msg)
  msg = (msg or ""):match("^%s*(.-)%s*$")
  local cmd, rest = msg:match("^(%S*)%s*(.*)$")
  cmd = (cmd or ""):lower()
  if not db then return end
  local spec = ns.Spec()
  if cmd == "" then
    ns.Toggle()
  elseif cmd == "spec" then
    if rest == "" or rest == "auto" then
      db.spec = nil
      Print("spec follows your talents again: " .. tostring(ns.Spec()))
    elseif ns.PROFILES[rest] then
      db.spec = rest
      Print("spec set to " .. rest)
    else
      local names = {}
      for k in pairs(ns.PROFILES) do names[#names + 1] = k end
      table.sort(names)
      Print("unknown spec. Choose one of: " .. table.concat(names, ", "))
    end
    Queue()
  elseif cmd == "add" or cmd == "remove" then
    local id = tonumber(rest:match("item:(%d+)") or rest:match("^(%d+)$"))
    if not id then Print("usage: /rdc " .. cmd .. " [shift-click the item]"); return end
    db.added = db.added or {}
    local key = spec or "none"
    db.added[key] = db.added[key] or {}
    local list = db.added[key]
    for i = #list, 1, -1 do if list[i] == id then table.remove(list, i) end end
    if cmd == "add" then list[#list + 1] = id end
    Print((cmd == "add" and "added " or "removed ") .. (ItemName(id) or id) .. " for " .. key)
    Queue()
  elseif cmd == "unhide" then
    -- "/rdc unhide" = this spec's hidden lines back; "/rdc unhide all" = every spec's
    if rest == "all" then db.hidden = nil else if db.hidden then db.hidden[spec or "none"] = nil end end
    Print("hidden lines shown again" .. (rest == "all" and " (every spec)" or " for " .. SpecTitle(spec)))
    Queue()
  elseif cmd == "hidden" then
    local h = db.hidden and db.hidden[spec or "none"]
    local names = {}
    for _, label in pairs(h or {}) do names[#names + 1] = (type(label) == "string") and label or "?" end
    table.sort(names)
    Print(#names == 0 and "nothing hidden for " .. SpecTitle(spec) or ("hidden for %s: %s"):format(SpecTitle(spec), table.concat(names, ", ")))
  elseif cmd == "settings" or cmd == "config" or cmd == "options" then
    if ns.SettingsToggle then ns.SettingsToggle() end
  elseif cmd == "minimap" then
    if ns.MinimapToggle then ns.MinimapToggle() end
  elseif cmd == "reset" then
    db.dx, db.dy = nil, nil
    Print("panel back beside the character window")
    if panel:IsShown() then Show() end
  elseif cmd == "auto" then
    db.auto = (db.auto == false)
    Print("open with the character window: " .. (db.auto ~= false and "on" or "off"))
  else
    Print("/rdc - show/hide | /rdc spec <name|auto> - which sim's list (now " .. tostring(spec) .. ")"
      .. " | /rdc add / remove [item] - your own extra items | /rdc auto - open with the character window on/off"
      .. " | Shift-drag the panel to move it, /rdc reset to put it back"
      .. " | right-click a line to hide it: /rdc hidden lists them, /rdc unhide (all) brings them back"
      .. " | /rdc minimap - show/hide the minimap button")
  end
end
