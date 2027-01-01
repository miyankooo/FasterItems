local addonName, ns = ...

ns.title = C_AddOns.GetAddOnMetadata(addonName, "Title")

-- Feeds the saved defaults and the settings page. A row with a parent greys out while that setting is off.
ns.SETTINGS = {
  { key = "fastLoot", default = true, label = "Fast Loot", tooltip = "Takes every item at once without showing the loot window. Needs Auto Loot on (Options, Controls), or hold the Auto Loot key. The window still shows when you have to act, such as with full bags or a roll.", onChange = function() ns.ApplyFastLoot() end },
  { key = "sellJunk", default = true, label = "Sell Junk", tooltip = "Sells your grey items when you open a vendor. Bags set to ignore junk selling keep theirs." },
  { key = "repairGear", default = true, label = "Repair Gear", tooltip = "Repairs your gear when you open a vendor who can repair." },
  { key = "guildRepair", default = false, label = "Guild Repair", tooltip = "Pays repairs from guild bank funds when your guild allows it. Your own money covers the rest.", parent = "repairGear" },
  { key = "buyMaxStack", default = false, label = "Buy Max Stack", tooltip = "Right-clicking an item at a vendor buys a full stack. The game still asks before a costly one. The vendor window has the same checkbox." },
}

-- False for a secret value, which addon code must not compare. A raise from issecretvalue counts as secret.
function ns.CanAccess(value)
  if value == nil then return true end

  local ok, secret = pcall(issecretvalue, value)
  return ok and not secret
end

-- Empty until ADDON_LOADED, so modules read it only when they run.
ns.db = {}

-- The title takes the gold of Blizzard's own chat links (ItemRef.lua).
function ns.Print(message)
  print(NORMAL_FONT_COLOR:WrapTextInColorCode("[" .. ns.title .. "]") .. ": " .. message)
end

function ns.AttachTooltip(frame, fill)
  frame:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    fill(GameTooltip)
    GameTooltip:Show()
  end)
  frame:SetScript("OnLeave", GameTooltip_Hide)
end

local function LoadSettings()
  -- No saved table means the account's first login, which gets the welcome line.
  ns.firstRun = FasterItemsDB == nil
  FasterItemsDB = FasterItemsDB or {}
  for _, entry in ipairs(ns.SETTINGS) do
    if FasterItemsDB[entry.key] == nil then
      FasterItemsDB[entry.key] = entry.default
    end
  end
  ns.db = FasterItemsDB
end

EventUtil.ContinueOnAddOnLoaded(addonName, LoadSettings)
