local addonName, ns = ...

-- After SpeedyAutoLoot by Yuyuli: LootFrame opens under a hidden parent and returns when the player has to act.

-- Errors that leave an item behind, so the player has to see the window.
local STUCK_ERRORS = {
  [ERR_INV_FULL] = true,
  [ERR_ITEM_MAX_COUNT] = true,
  [ERR_LOOT_ROLL_PENDING] = true,
}

local hiddenParent = CreateFrame("Frame", nil, UIParent)
hiddenParent:Hide()

local isLooting, isHidden, lastNumLoot, initialAutoLoot = false, true, nil, false

-- The window opened under the hidden parent, so its open position is set again before it shows.
local function AnchorLootFrame()
  local frame = LootFrame
  if GetCVarBool("lootUnderMouse") then
    local x, y = GetCursorPosition()
    frame:ClearAllPoints()
    x = x / frame:GetEffectiveScale() - 30
    y = math.max(y / frame:GetEffectiveScale() + 50, 350)
    frame:SetPoint("TOPLEFT", nil, "BOTTOMLEFT", x, y)
    frame:Raise()
  else
    local anchor, scale = frame.systemInfo.anchorInfo, frame:GetScale()
    frame:SetPoint(anchor.point, anchor.relativeTo, anchor.relativePoint, anchor.offsetX / scale, anchor.offsetY / scale)
  end
end

local function ShowLootFrame()
  isHidden = false
  LootFrame:SetParent(UIParent)
  LootFrame:SetFrameStrata("HIGH")
  AnchorLootFrame()
end

-- With Fast Loot off the window stays on UIParent like any other.
local function ParkLootFrame()
  LootFrame:SetParent(ns.db.fastLoot and hiddenParent or UIParent)
end

-- Loots every slot in one frame, last first. A slot without room comes back as a stuck error, which shows the window.
local function StartLooting(numItems)
  local hasLockedSlot = false
  for slot = numItems, 1, -1 do
    if GetLootSlotType(slot) ~= Enum.LootSlotType.None then
      if select(6, GetLootSlotInfo(slot)) then
        hasLockedSlot = true
      else
        LootSlot(slot)
      end
    end
  end
  if hasLockedSlot then ShowLootFrame() end
end

-- A spammed interact can flip isAutoLoot, so the first event of a loot decides and repeats change nothing.
local function OnLootReady(isAutoLoot)
  isLooting = true
  if not ns.db.fastLoot then
    isHidden = false
    return
  end
  if not initialAutoLoot then
    initialAutoLoot = isAutoLoot or GetCVarBool("autoLootDefault") ~= IsModifiedClick("AUTOLOOTTOGGLE")
  end

  local numItems = GetNumLootItems()
  if numItems == 0 or numItems == lastNumLoot then return end

  if initialAutoLoot then
    StartLooting(numItems)
  else
    ShowLootFrame()
  end
  lastNumLoot = numItems
end

-- Blizzard's popup asks about a bind on pickup item, so the window shows with it.
local function OnBindConfirm(slot)
  if isLooting and isHidden and LootSlotHasItem(slot) then ShowLootFrame() end
end

local function OnLootClosed()
  isLooting, isHidden, lastNumLoot, initialAutoLoot = false, true, nil, false
  ParkLootFrame()
end

ns.ApplyFastLoot = ParkLootFrame

-- Edit Mode shows the window to move it. Leaving Edit Mode parks it again.
hooksecurefunc(LootFrame, "UpdateShownState", function(frame)
  if frame.isInEditMode or not ns.db.fastLoot then
    frame:SetParent(UIParent)
  else
    frame:SetParent(hiddenParent)
  end
end)

local events = CreateFrame("Frame")
events:RegisterEvent("LOOT_READY")
events:RegisterEvent("LOOT_OPENED")
events:RegisterEvent("LOOT_CLOSED")
events:RegisterEvent("LOOT_BIND_CONFIRM")
events:RegisterEvent("UI_ERROR_MESSAGE")
events:SetScript("OnEvent", function(_, event, ...)
  if event == "LOOT_READY" or event == "LOOT_OPENED" then
    OnLootReady(...)
  elseif event == "LOOT_CLOSED" then
    OnLootClosed()
  elseif event == "LOOT_BIND_CONFIRM" then
    OnBindConfirm(...)
  elseif STUCK_ERRORS[select(2, ...)] and isLooting and isHidden then
    ShowLootFrame()
  end
end)

-- SpeedyAutoLoot parks the window 6 seconds after its ADDON_LOADED, once the UI has placed it.
EventUtil.ContinueOnAddOnLoaded(addonName, function() C_Timer.After(6, ParkLootFrame) end)
