local _, ns = ...

-- Tops a right-click purchase up to a full stack. Purchases the game confirms first stay untouched.
local function TopUp(button, mouseButton)
  if not ns.db.buyMaxStack or mouseButton ~= "RightButton" or MerchantFrame.selectedTab ~= 1 then return end
  if button.extendedCost then return end

  local index = button:GetID()
  local info = C_MerchantFrame.GetItemInfo(index)
  if not (info and info.isPurchasable and info.stackCount > 0) then return end

  -- GetMerchantItemMaxStack is the most one purchase may hold, not the item's stack size.
  local perPurchase = GetMerchantItemMaxStack(index)
  local wanted = C_Item.GetItemMaxStackSizeByID(GetMerchantItemID(index)) or perPurchase
  if info.numAvailable > 0 then
    wanted = math.min(wanted, info.numAvailable)
  end

  if info.price > 0 then
    -- A stack at the price where the game asks first is never bought unasked.
    local unitPrice = info.price / info.stackCount
    if unitPrice * wanted >= MERCHANT_HIGH_PRICE_COST then return end

    -- The first purchase has not left the money yet, so this count still includes it.
    wanted = math.min(wanted, math.floor(GetMoney() / unitPrice))
  end

  -- Items sold in bundles are bought in whole bundles, as Blizzard's stack split does.
  local bundle = info.stackCount
  local extra = wanted - bundle
  extra = extra - extra % bundle
  perPurchase = math.max(perPurchase - perPurchase % bundle, bundle)
  while extra > 0 do
    local quantity = math.min(extra, perPurchase)
    BuyMerchantItem(index, quantity)
    extra = extra - quantity
  end
end

hooksecurefunc("MerchantItemButton_OnClick", TopUp)

-- 24 px as in Blizzard_AddOnList/AddonList.xml:73. The hit rect takes in the label, so a click on it ticks the box.
local checkbox = CreateFrame("CheckButton", nil, MerchantFrame, "CheckboxWithLabelTemplate")
checkbox:SetSize(24, 24)
checkbox.Text:SetFontObject(GameFontHighlight)
checkbox.Text:ClearAllPoints()
checkbox.Text:SetPoint("LEFT", checkbox, "RIGHT", 4, 0)
checkbox.Text:SetText("Buy Max Stack")
local labelWidth = checkbox.Text:GetUnboundedStringWidth() + 4
checkbox:SetHitRectInsets(0, -labelWidth, 0, 0)

-- Left of the filter dropdown, or in its place where a game rule hides it, as MerchantFrame_Update does.
if C_GameRules.IsGameRuleActive(Enum.GameRule.MerchantFilterDisabled) then
  checkbox:SetPoint("RIGHT", MerchantFrame.FilterDropdown, "RIGHT", -labelWidth, 0)
else
  checkbox:SetPoint("RIGHT", MerchantFrame.FilterDropdown, "LEFT", -(labelWidth + 8), 0)
end
ns.AttachTooltip(checkbox, function(tooltip)
  GameTooltip_SetTitle(tooltip, "Buy Max Stack")
  GameTooltip_AddNormalLine(tooltip, "Right-clicking an item buys a full stack.")
end)

local tip
local tipInfo = {
  text = "Tick Buy Max Stack, then right-click an item to buy a full stack.",
  buttonStyle = HelpTip.ButtonStyle.Close,
  targetPoint = HelpTip.Point.RightEdgeCenter,
  onAcknowledgeCallback = function() ns.db.buyMaxStackTipSeen = true end,
}

-- Shows at each vendor until closed or used once. An own frame, since HelpTip:Show would taint Blizzard's pool.
local function ShowTip()
  if ns.db.buyMaxStackTipSeen or (tip and tip:IsShown()) then return end
  if not tip then
    tip = CreateFrame("Frame", nil, checkbox, "HelpTipTemplate")
    tip.width = HelpTip.width
    tip:SetWidth(tip.width)
  end
  -- Clears the last close, which would count a replayed tip as seen once it hides.
  tip:Reset()
  tip:Init(checkbox, tipInfo, checkbox.Text)
  tip:Show()
end

checkbox:SetScript("OnShow", function(self)
  self:SetChecked(ns.db.buyMaxStack)

  -- Players who already use Buy Max Stack count as having seen the tip.
  if ns.db.buyMaxStackTipSeen == nil then ns.db.buyMaxStackTipSeen = ns.db.buyMaxStack end
  ShowTip()
end)

checkbox:SetScript("OnClick", function(self)
  ns.db.buyMaxStack = self:GetChecked()
  PlaySound(ns.db.buyMaxStack and SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_OFF)
  if tip and tip.info then tip:Acknowledge() else ns.db.buyMaxStackTipSeen = true end
end)

-- `/fi intro` replays the tip, now at an open vendor or at the next one.
function ns.ResetBuyMaxStackTip()
  ns.db.buyMaxStackTipSeen = false
  if checkbox:IsVisible() then ShowTip() end
end
