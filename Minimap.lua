-- Rubber Dinghy Consumes - minimap button (LibDataBroker + LibDBIcon, the standard addon button:
-- drag it round the minimap). Left-click: settings (spec, hide/show lines, add items). Right-click:
-- show/hide the checklist. Gary 7 Dec: "minimap icon for settings, show/hide/add new consumes etc".
local ADDON, ns = ...

local LDB = LibStub and LibStub("LibDataBroker-1.1", true)
local DBI = LibStub and LibStub("LibDBIcon-1.0", true)
local NAME = "RubberDinghyConsumes"
local ICON = "Interface\\Icons\\INV_Potion_97"

function ns.MinimapInit(db)
  if not (LDB and DBI) then return end
  db.minimap = db.minimap or {}
  local obj = LDB:NewDataObject(NAME, {
    type = "launcher",
    text = "Consumes",
    icon = ICON,
    OnClick = function(_, button)
      if button == "RightButton" then
        if ns.Toggle then ns.Toggle() end
      elseif ns.SettingsToggle then
        ns.SettingsToggle()
      end
    end,
    OnTooltipShow = function(tt)
      tt:AddLine("Rubber Dinghy Consumes")
      tt:AddLine("Your consumables and buffs, from the Wowhead guide for your spec.", 1, 1, 1, true)
      tt:AddLine(" ")
      tt:AddLine("Left-click: settings (spec, show/hide lines, add items)", 0.4, 0.8, 1)
      tt:AddLine("Right-click: show/hide the checklist", 0.4, 0.8, 1)
      tt:AddLine("Drag: move this button", 0.4, 0.8, 1)
    end,
  })
  DBI:Register(NAME, obj, db.minimap)
end

function ns.MinimapToggle()
  local db = RubberDinghyConsumesDB
  if not (DBI and db) then return end
  db.minimap = db.minimap or {}
  db.minimap.hide = not db.minimap.hide
  if db.minimap.hide then DBI:Hide(NAME) else DBI:Show(NAME) end
  DEFAULT_CHAT_FRAME:AddMessage("|cff33ccffConsumes:|r minimap button " .. (db.minimap.hide and "hidden (/rdc minimap brings it back)" or "shown"))
end
