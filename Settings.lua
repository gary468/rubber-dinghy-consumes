-- Rubber Dinghy Consumes - settings window: /rdc. Everything is here (Gary 7 Dec: "I just want command,
-- and to handle all show/hide settings in there").
--   Spec: which guide's list to use (< > to pick, Auto = from your talents).
--   Lines: every line of that spec's list with a tick box - untick to hide it, tick to show it again.
--   Add an item: shift-click an item into the box (or type its item ID) and press Add.
--   Open with the character window switch, Open checklist, Reset position.
local ADDON, ns = ...

local W, H, LINE_H = 360, 520, 20
local frame, scroll, child, lines = nil, nil, nil, {}

local function SpecList()
  local t = {}
  for k in pairs(ns.PROFILES) do t[#t + 1] = k end
  table.sort(t)
  return t
end

-- every line of the current spec, hidden ones too: { e = entry, label = text, icon = texture, added = bool }
local function AllLines()
  local spec, list, raid, extra = ns.BuildList(true)
  local out = {}
  local function label(e)
    if e.label then return e.label end
    return (ns.ItemName(e.id) or ("item " .. tostring(e.id))) .. (e.slot == 17 and " (off hand)" or "")
  end
  for _, e in ipairs(list) do
    out[#out + 1] = { e = e, label = label(e), icon = e.id and ns.ItemIcon(e.id) or (e.ids and ns.ItemIcon(e.ids[1])), added = e.group == "A" }
  end
  local function spellIcon(s)
    if not s then return nil end
    if C_Spell and C_Spell.GetSpellTexture then return C_Spell.GetSpellTexture(s) end
    return GetSpellTexture and GetSpellTexture(s)
  end
  for _, e in ipairs(raid) do out[#out + 1] = { e = e, label = e.label, icon = spellIcon(e.icon or e.cast) } end
  for _, id in ipairs(extra) do
    out[#out + 1] = { e = { kind = "extra", id = id }, label = (ns.ItemName(id) or ("item " .. id)) .. " (Extra)", icon = ns.ItemIcon(id) }
  end
  return spec, out
end

local function NewLine(i)
  local l = CreateFrame("Frame", nil, child)
  l:SetSize(W - 50, LINE_H)
  l.check = CreateFrame("CheckButton", nil, l, "UICheckButtonTemplate")
  l.check:SetSize(22, 22)
  l.check:SetPoint("LEFT", 0, 0)
  l.icon = l:CreateTexture(nil, "ARTWORK")
  l.icon:SetSize(16, 16)
  l.icon:SetPoint("LEFT", l.check, "RIGHT", 2, 0)
  l.text = l:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  l.text:SetPoint("LEFT", l.icon, "RIGHT", 6, 0)
  l.text:SetJustifyH("LEFT")
  l.text:SetWidth(W - 140)
  if l.text.SetWordWrap then l.text:SetWordWrap(false) end
  l.remove = CreateFrame("Button", nil, l, "UIPanelButtonTemplate")
  l.remove:SetSize(60, 18)
  l.remove:SetPoint("RIGHT", 0, 0)
  l.remove:SetText("Remove")
  l.check:SetScript("OnClick", function(self)
    local spec = ns.Spec()
    if self:GetChecked() then ns.Unhide(spec, l.entry) else ns.Hide(spec, l.entry, l.label) end
    ns.Queue()
  end)
  l.remove:SetScript("OnClick", function()
    SlashCmdList.RUBBERDINGHYCONSUMES("remove " .. tostring(l.entry.id))
  end)
  return l
end

function ns.SettingsRefresh()
  if not (frame and frame:IsShown()) then return end
  local db = ns.Db()
  local spec, all = AllLines()
  frame.specText:SetText(ns.SpecTitle(spec) .. ((db.spec and "") or "  |cff999999(from your talents)|r"))
  frame.auto:SetChecked(db.auto ~= false)
  frame.mini:SetChecked(not (db.minimap and db.minimap.hide))
  local y = 0
  for i, item in ipairs(all) do
    local l = lines[i] or NewLine(i)
    lines[i] = l
    l:ClearAllPoints()
    l:SetPoint("TOPLEFT", 4, -y)
    l.entry, l.label = item.e, item.label
    l.check:SetChecked(not ns.IsHidden(spec, item.e))
    l.icon:SetTexture(item.icon or 134400)
    l.text:SetText(item.label .. (item.added and "  |cff33ccff(added)|r" or ""))
    l.remove:SetShown(item.added == true)
    l:Show()
    y = y + LINE_H
  end
  for i = #all + 1, #lines do lines[i]:Hide() end
  child:SetHeight(math.max(y, 1))
end

local function Button(parent, text, w, onClick)
  local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
  b:SetSize(w, 22)
  b:SetText(text)
  b:SetScript("OnClick", onClick)
  return b
end

local function Build()
  for _, tmpl in ipairs({ "DefaultPanelTemplate", "BasicFrameTemplateWithInset" }) do
    local ok, f = pcall(CreateFrame, "Frame", "RubberDinghyConsumesSettings", UIParent, tmpl)
    if ok and f then frame = f; break end
  end
  frame = frame or CreateFrame("Frame", "RubberDinghyConsumesSettings", UIParent, "BackdropTemplate")
  frame:SetSize(W, H)
  frame:SetPoint("CENTER")
  frame:SetFrameStrata("DIALOG")
  frame:SetMovable(true)
  frame:EnableMouse(true)
  frame:RegisterForDrag("LeftButton")
  frame:SetScript("OnDragStart", frame.StartMoving)
  frame:SetScript("OnDragStop", frame.StopMovingOrSizing)
  frame:SetClampedToScreen(true)
  tinsert(UISpecialFrames, "RubberDinghyConsumesSettings")   -- Escape closes it
  if frame.SetTitle then pcall(frame.SetTitle, frame, "Consumes - settings")
  elseif frame.TitleText then frame.TitleText:SetText("Consumes - settings") end
  if not frame.CloseButton then
    local close = CreateFrame("Button", nil, frame, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
  end

  local y = -32
  local specLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  specLabel:SetPoint("TOPLEFT", 14, y)
  specLabel:SetText("Spec:")
  frame.specText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
  frame.specText:SetPoint("LEFT", specLabel, "RIGHT", 6, 0)
  y = y - 22
  local function step(d)
    local list, db = SpecList(), ns.Db()
    local cur = db.spec or ns.Spec()
    local i = 1
    for k, v in ipairs(list) do if v == cur then i = k end end
    i = ((i - 1 + d) % #list) + 1
    db.spec = list[i]
    ns.Queue()
  end
  Button(frame, "<", 28, function() step(-1) end):SetPoint("TOPLEFT", 12, y)
  Button(frame, ">", 28, function() step(1) end):SetPoint("TOPLEFT", 44, y)
  Button(frame, "Auto (talents)", 110, function() SlashCmdList.RUBBERDINGHYCONSUMES("spec auto") end):SetPoint("TOPLEFT", 78, y)
  y = y - 30

  frame.auto = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
  frame.auto:SetPoint("TOPLEFT", 10, y)
  frame.auto:SetSize(24, 24)
  local autoText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  autoText:SetPoint("LEFT", frame.auto, "RIGHT", 2, 0)
  autoText:SetText("Open with the character window")
  frame.auto:SetScript("OnClick", function(self) ns.Db().auto = self:GetChecked() and true or false end)
  -- the panel's Shift-drag offset back to zero (it sits beside the character window again)
  Button(frame, "Reset position", 110, function() SlashCmdList.RUBBERDINGHYCONSUMES("reset") end):SetPoint("TOPLEFT", 232, y)
  y = y - 26
  -- the minimap button: left-click settings, right-click the checklist (Gary 7 Dec: "i still want the minimap button")
  frame.mini = CreateFrame("CheckButton", nil, frame, "UICheckButtonTemplate")
  frame.mini:SetPoint("TOPLEFT", 10, y)
  frame.mini:SetSize(24, 24)
  local miniText = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
  miniText:SetPoint("LEFT", frame.mini, "RIGHT", 2, 0)
  miniText:SetText("Minimap button")
  frame.mini:SetScript("OnClick", function() if ns.MinimapToggle then ns.MinimapToggle() end end)
  y = y - 30

  local addLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  addLabel:SetPoint("TOPLEFT", 14, y)
  addLabel:SetText("Add an item:")
  frame.add = CreateFrame("EditBox", "RubberDinghyConsumesAddBox", frame, "InputBoxTemplate")
  frame.add:SetSize(170, 20)
  frame.add:SetPoint("LEFT", addLabel, "RIGHT", 10, 0)
  frame.add:SetAutoFocus(false)
  local function doAdd()
    local text = frame.add:GetText() or ""
    if text ~= "" then SlashCmdList.RUBBERDINGHYCONSUMES("add " .. text) end
    frame.add:SetText("")
    frame.add:ClearFocus()
  end
  frame.add:SetScript("OnEnterPressed", doAdd)
  frame.add:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
  Button(frame, "Add", 50, doAdd):SetPoint("LEFT", frame.add, "RIGHT", 6, 0)
  y = y - 18
  local hint = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
  hint:SetPoint("TOPLEFT", 14, y)
  hint:SetText("Click the box, then shift-click an item in your bags (or type its item ID).")
  y = y - 22

  local listLabel = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
  listLabel:SetPoint("TOPLEFT", 14, y)
  listLabel:SetText("Lines for this spec - untick to hide")
  y = y - 18

  scroll = CreateFrame("ScrollFrame", nil, frame, "UIPanelScrollFrameTemplate")
  scroll:SetPoint("TOPLEFT", 10, y)
  scroll:SetPoint("BOTTOMRIGHT", -32, 44)
  child = CreateFrame("Frame", nil, scroll)
  child:SetSize(W - 50, 10)
  scroll:SetScrollChild(child)

  Button(frame, "Show all", 90, function() SlashCmdList.RUBBERDINGHYCONSUMES("unhide") end):SetPoint("BOTTOMLEFT", 12, 14)
  Button(frame, "Open checklist", 120, function() if ns.Toggle then ns.Toggle() end end):SetPoint("BOTTOMRIGHT", -12, 14)
  frame:SetScript("OnShow", function() ns.SettingsRefresh() end)
  frame:Hide()
end

-- shift-clicking an item while the Add box has focus puts its link in the box
if hooksecurefunc and ChatEdit_InsertLink then
  hooksecurefunc("ChatEdit_InsertLink", function(link)
    local box = frame and frame.add
    if box and box:HasFocus() and link then box:SetText(link) end
  end)
end

function ns.SettingsToggle()
  if not frame then Build() end
  if frame:IsShown() then frame:Hide() else frame:Show(); ns.SettingsRefresh() end
end
