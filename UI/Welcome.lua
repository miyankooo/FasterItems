local addonName, ns = ...

-- Blizzard sends every click on an addon link to all addons through SetItemRef, so nothing is hooked.
local LINK = LinkTypes.AddOn .. ":" .. addonName

local function SurfaceLink(label)
  return NORMAL_FONT_COLOR:WrapTextInColorCode(LinkUtil.FormatLink(LinkTypes.AddOn, "[" .. label .. "]", addonName))
end

-- The game ships with Auto Loot off, which leaves Fast Loot idle, so the line says so while it is off.
function ns.PrintWelcome()
  local autoLoot = GetCVarBool("autoLootDefault") and "" or " Fast Loot needs Auto Loot on (Options, Controls)."
  ns.Print("Loots fast, sells junk and repairs at vendors. Open the " .. SurfaceLink(SETTINGS)
    .. " or type /fi to turn each feature on or off." .. autoLoot)
end

-- `/fi intro` replays the welcome line now and the Buy Max Stack tip at its next chance.
function ns.ReplayIntro()
  ns.PrintWelcome()
  ns.ResetBuyMaxStackTip()
end

-- A link from restricted content can be secret, so it is checked before the comparison.
EventRegistry:RegisterCallback("SetItemRef", function(_, link)
  if ns.CanAccess(link) and link == LINK then ns.OpenSettings() end
end, ns)

EventUtil.ContinueOnPlayerLogin(function()
  if ns.firstRun then ns.PrintWelcome() end
end)
