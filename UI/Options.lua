local _, ns = ...

local categoryID

EventUtil.ContinueOnPlayerLogin(function()
  local category = Settings.RegisterVerticalLayoutCategory(ns.title)
  local rows = {}
  for _, entry in ipairs(ns.SETTINGS) do
    local setting = Settings.RegisterAddOnSetting(category, "FasterItems_" .. entry.key, entry.key, ns.db,
      Settings.VarType.Boolean, entry.label, entry.default)
    if entry.onChange then setting:SetValueChangedCallback(entry.onChange) end

    local row = Settings.CreateCheckboxInitializer(setting, nil, entry.tooltip)
    if entry.parent then
      row:SetParentInitializer(rows[entry.parent], function() return ns.db[entry.parent] end)
    end
    -- Settings.CreateCheckbox would insert the row from addon code, which taints the game's settings search.
    Settings.RegisterInitializer(category, row)
    rows[entry.key] = row
  end
  Settings.RegisterAddOnCategory(category)
  categoryID = category:GetID()
end)

-- The settings panel's open path is restricted in combat, so opening waits for its end.
local waitingForCombat = false
function ns.OpenSettings()
  if not categoryID then return end
  if InCombatLockdown() then
    ns.Print("Opens after combat.")
    if not waitingForCombat then
      waitingForCombat = true
      EventUtil.RegisterOnceFrameEventAndCallback("PLAYER_REGEN_ENABLED", function()
        waitingForCombat = false
        ns.OpenSettings()
      end)
    end
    return
  end
  Settings.OpenToCategory(categoryID)
end

SLASH_FASTERITEMS1, SLASH_FASTERITEMS2 = "/fasteritems", "/fi"
SlashCmdList.FASTERITEMS = function(message)
  local command = strtrim(message or ""):lower()
  if command == "" then
    ns.OpenSettings()
  elseif command == "help" or command == "?" then
    ns.Print("Type /fi for the settings, /fi intro to see the welcome line and the tip again, "
      .. "or /fi help for this list.")
  elseif command == "intro" then
    ns.ReplayIntro()
  else
    ns.Print("Unknown command. Type /fi help for the list.")
  end
end

-- Addon Compartment entry points named in the toc.
FasterItems_CompartmentClick = ns.OpenSettings

function FasterItems_CompartmentEnter(_, menuButton)
  GameTooltip:SetOwner(menuButton, "ANCHOR_LEFT")
  GameTooltip_SetTitle(GameTooltip, ns.title)

  for _, entry in ipairs(ns.SETTINGS) do
    GameTooltip_AddColoredDoubleLine(GameTooltip, entry.label,
      ns.db[entry.key] and VIDEO_OPTIONS_ENABLED or VIDEO_OPTIONS_DISABLED, HIGHLIGHT_FONT_COLOR, HIGHLIGHT_FONT_COLOR)
  end

  -- The game's Auto Loot is off by default, which leaves Fast Loot idle without any other hint.
  if ns.db.fastLoot and not GetCVarBool("autoLootDefault") then
    GameTooltip_AddNormalLine(GameTooltip, "Auto Loot is off, so Fast Loot waits for the Auto Loot key.")
  end
  GameTooltip_AddInstructionLine(GameTooltip, "Click to open the settings.")
  GameTooltip:Show()
end

FasterItems_CompartmentLeave = GameTooltip_Hide
