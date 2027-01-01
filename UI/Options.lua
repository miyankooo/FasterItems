local _, ns = ...

local function CreateText(parent, fontObject)
  local text = parent:CreateFontString(nil, "ARTWORK")
  text:SetFontObject(fontObject)
  text:SetJustifyH("LEFT")
  return text
end

-- An own canvas with the look of Blizzard_SettingsList.xml:14-30, since its pooled controls taint Blizzard's settings.
local ROW_HEIGHT, ROW_SPACING, LABEL_X, INTRO_Y, INTRO_GAP = 26, 9, 37, -64, 16
local categoryID

local function BuildPanel(introText, restoreDefaults)
  local panel = CreateFrame("Frame")
  local title = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightHuge")
  title:SetJustifyH("LEFT")
  title:SetPoint("TOPLEFT", 7, -22)
  title:SetText(ns.title)
  local divider = panel:CreateTexture(nil, "ARTWORK")
  divider:SetAtlas("Options_HorizontalDivider", true)
  divider:SetPoint("TOP", 0, -50)
  local defaults = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
  defaults:SetSize(96, 22)
  defaults:SetPoint("TOPRIGHT", -36, -16)
  defaults:SetText(SETTINGS_DEFAULTS)
  defaults:SetScript("OnClick", restoreDefaults)
  panel.intro = CreateText(panel, GameFontHighlight)
  panel.intro:SetPoint("TOPLEFT", LABEL_X, INTRO_Y)
  panel.intro:SetPoint("TOPRIGHT", -LABEL_X, INTRO_Y)
  panel.intro:SetSpacing(4)
  panel.intro:SetText(introText)
  return panel
end

-- Offsets from Blizzard_SettingControls.xml. `above` is panel.intro for the first row.
local CONTROL_X, DEPENDENT_INDENT = -40, 15
local function AddRow(panel, above, label, fillTooltip, dependent)
  local gap = above == panel.intro and INTRO_GAP or ROW_SPACING
  local row = CreateFrame("Frame", nil, panel)
  row:SetHeight(ROW_HEIGHT)
  row:SetPoint("TOPLEFT", above, "BOTTOMLEFT", above == panel.intro and -LABEL_X or 0, -gap)
  row:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", above == panel.intro and LABEL_X or 0, -gap)
  row:EnableMouse(true)
  ns.AttachTooltip(row, fillTooltip)
  -- Blizzard's row highlight (HoverBackgroundTemplate, Blizzard_SettingControls.xml:4-10). The checkbox brings its own.
  local highlight = row:CreateTexture(nil, "BACKGROUND")
  highlight:SetColorTexture(1, 1, 1, 0.1)
  highlight:SetPoint("TOPLEFT", -10, 0)
  highlight:SetPoint("BOTTOMRIGHT", -5, 0)
  highlight:Hide()
  row:HookScript("OnEnter", function() highlight:Show() end)
  row:HookScript("OnLeave", function() highlight:Hide() end)
  row.label = CreateText(row, GameFontNormal)
  row.label:SetPoint("LEFT", LABEL_X + (dependent and DEPENDENT_INDENT or 0), 0)
  row.label:SetPoint("RIGHT", row, "CENTER", -85, 0)
  row.label:SetText(label)
  return row
end

-- A dependent row greys out while its parent option is off, as Blizzard's settings list does.
local function SetRowEnabled(row, control, enabled)
  row.label:SetTextColor((enabled and NORMAL_FONT_COLOR or GRAY_FONT_COLOR):GetRGB())
  control:SetEnabled(enabled)
end

local function RegisterPanel(panel)
  local category = Settings.RegisterCanvasLayoutCategory(panel, ns.title)
  Settings.RegisterAddOnCategory(category)
  categoryID = category:GetID()
end

local INTRO = "Loots everything at once, sells your junk, repairs your gear and buys full stacks at vendors. "
  .. "Hover a setting to see how it works."

local checkboxes, rows = {}, {}

local function UpdateEnabled()
  for _, entry in ipairs(ns.SETTINGS) do
    if entry.parent then
      SetRowEnabled(rows[entry.key], checkboxes[entry.key], ns.db[entry.parent] and true or false)
    end
  end
end

local function SetValue(entry, value)
  ns.db[entry.key] = value
  if entry.onChange then entry.onChange() end
  UpdateEnabled()
end

-- The vendor window's checkbox writes the same setting, so the page rereads every value when it shows.
local function Refresh()
  for _, entry in ipairs(ns.SETTINGS) do checkboxes[entry.key]:SetValue(ns.db[entry.key]) end
  UpdateEnabled()
end

local function RestoreDefaults()
  for _, entry in ipairs(ns.SETTINGS) do
    ns.db[entry.key] = entry.default
    if entry.onChange then entry.onChange() end
  end
  Refresh()
end

-- Works like Blizzard's SettingsCheckboxControlMixin: a click on the row ticks it and each change plays a sound.
local function AddCheckboxRow(panel, above, entry)
  local function FillTooltip(tooltip)
    GameTooltip_SetTitle(tooltip, entry.label)
    GameTooltip_AddNormalLine(tooltip, entry.tooltip)
  end

  local row = AddRow(panel, above, entry.label, FillTooltip, entry.parent ~= nil)
  local checkbox = CreateFrame("CheckButton", nil, row, "SettingsCheckboxTemplate")
  checkbox:SetPoint("LEFT", row, "CENTER", CONTROL_X, 0)
  checkbox:Init(ns.db[entry.key], function() FillTooltip(SettingsTooltip) end)
  checkbox:RegisterCallback(SettingsCheckboxMixin.Event.OnValueChanged, function(_, checked)
    PlaySound(checked and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
    SetValue(entry, checked)
  end, row)
  row:SetScript("OnMouseUp", function()
    if checkbox:IsEnabled() then checkbox:Click() end
  end)

  checkboxes[entry.key], rows[entry.key] = checkbox, row
  return row
end

EventUtil.ContinueOnPlayerLogin(function()
  local panel = BuildPanel(INTRO, RestoreDefaults)
  local above = panel.intro
  for _, entry in ipairs(ns.SETTINGS) do above = AddCheckboxRow(panel, above, entry) end
  UpdateEnabled()
  -- Blizzard calls a canvas's OnRefresh each time it shows the page (Blizzard_SettingsPanel.lua:7-11).
  panel.OnRefresh = Refresh
  RegisterPanel(panel)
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
