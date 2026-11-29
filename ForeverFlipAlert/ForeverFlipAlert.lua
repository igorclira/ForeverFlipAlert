-- ForeverFlipAlert v2.2.0
-- 100% Blizzard ToS-compliant REAL-TIME (0-second) AH Order-Book Scanner for WoW: Forever (PvP-Horde).
-- v2.2 Upgrades:
--   1. Synced with canonical 43-item watchlist.json (Dec 9 Raid Flasks, Potions, Herbs, Enchant Mats & Forever Custom).
--   2. [TAKE PROFIT] alerts using personal cost basis (TSM smartavgbuy +25% net after 5% AH cut).
--   3. [OWNED KNIFE] warnings when you hold bleeding stock vs [FALLING KNIFE] on unowned traps.
--   4. [My Stock] toolbar button: scans & ranks only items you own across bags/bank/AH/mail by unrealized P&L.
--   5. Exact-item-key 1-click AH Search (SelectBrowseResult + fallback SearchBar) + output spd liquidity on Arbitrage.

local f = CreateFrame("Frame", "ForeverFlipAlertFrame", UIParent, "BackdropTemplate")
f:SetSize(560, 430)
f:SetPoint("RIGHT", UIParent, "RIGHT", -30, 40)
f:SetBackdrop({
    bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
    edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
    tile = true, tileSize = 16, edgeSize = 14,
    insets = { left = 3, right = 3, top = 3, bottom = 3 },
})
f:SetBackdropColor(0.06, 0.07, 0.10, 0.94)
f:SetBackdropBorderColor(0.20, 0.75, 0.55, 0.90)
f:SetMovable(true)
f:EnableMouse(true)
f:RegisterForDrag("LeftButton")
f:SetScript("OnDragStart", f.StartMoving)
f:SetScript("OnDragStop", f.StopMovingOrSizing)
f:SetClampedToScreen(true)
f:Hide()

-- ============================================================================
-- CANONICAL WATCHLIST (Synced with watchlist.json — 43 Items)
-- ============================================================================
local WATCH_ITEMS = {
    -- Dec 9 Raid Flasks
    { id = 13510, fallback = "Flask of the Titans",         buyPct = 0.88, sellPct = 1.25 },
    { id = 13512, fallback = "Flask of Supreme Power",      buyPct = 0.88, sellPct = 1.25 },
    { id = 13511, fallback = "Flask of Distilled Wisdom",   buyPct = 0.88, sellPct = 1.25 },
    { id = 13513, fallback = "Flask of Chromatic Resist",   buyPct = 0.85, sellPct = 1.25 },
    -- Raid Consumables & Prot Potions
    { id = 13458, fallback = "Greater Nature Prot Pot",     buyPct = 0.85, sellPct = 1.30 },
    { id = 13457, fallback = "Greater Fire Prot Pot",       buyPct = 0.85, sellPct = 1.30 },
    { id = 13444, fallback = "Major Mana Potion",           buyPct = 0.85, sellPct = 1.30 },
    { id = 13454, fallback = "Greater Arcane Elixir",       buyPct = 0.85, sellPct = 1.30 },
    { id = 13452, fallback = "Elixir of the Mongoose",      buyPct = 0.85, sellPct = 1.30 },
    { id = 12820, fallback = "Winterfall Firewater",        buyPct = 0.85, sellPct = 1.30 },
    { id = 20520, fallback = "Dark Rune",                   buyPct = 0.85, sellPct = 1.30 },
    { id = 12645, fallback = "Thorium Shield Spike",        buyPct = 0.85, sellPct = 1.25 },
    -- Raid Herbs & Craft Mats
    { id = 13468, fallback = "Black Lotus",                 buyPct = 0.88, sellPct = 1.25 },
    { id = 13466, fallback = "Plaguebloom",                 buyPct = 0.85, sellPct = 1.30 },
    { id = 13463, fallback = "Dreamfoil",                   buyPct = 0.85, sellPct = 1.30 },
    { id = 13465, fallback = "Mountain Silversage",         buyPct = 0.85, sellPct = 1.30 },
    { id = 13464, fallback = "Golden Sansam",               buyPct = 0.85, sellPct = 1.30 },
    { id = 7067,  fallback = "Elemental Earth",             buyPct = 0.85, sellPct = 1.30 },
    -- Enchanting & High-Value Mats
    { id = 14344, fallback = "Large Brilliant Shard",       buyPct = 0.86, sellPct = 1.25 },
    { id = 16203, fallback = "Greater Eternal Essence",     buyPct = 0.86, sellPct = 1.25 },
    { id = 16204, fallback = "Illusion Dust",               buyPct = 0.82, sellPct = 1.30 },
    { id = 12811, fallback = "Righteous Orb",               buyPct = 0.86, sellPct = 1.30 },
    { id = 18335, fallback = "Pristine Black Diamond",      buyPct = 0.85, sellPct = 1.35 },
    { id = 12361, fallback = "Blue Sapphire",               buyPct = 0.85, sellPct = 1.30 },
    { id = 7082,  fallback = "Essence of Air",              buyPct = 0.85, sellPct = 1.30 },
    { id = 7076,  fallback = "Essence of Earth",            buyPct = 0.85, sellPct = 1.30 },
    { id = 7078,  fallback = "Essence of Fire",             buyPct = 0.85, sellPct = 1.30 },
    { id = 7080,  fallback = "Essence of Water",            buyPct = 0.85, sellPct = 1.30 },
    { id = 12808, fallback = "Essence of Undeath",          buyPct = 0.82, sellPct = 1.35 },
    -- Verified WoW: Forever Custom Endgame Markets
    { id = 248822, fallback = "Death Lotus",                buyPct = 0.86, sellPct = 1.25 },
    { id = 251290, fallback = "Legionite Bar",              buyPct = 0.86, sellPct = 1.25 },
    { id = 249399, fallback = "Frilled Lichen",             buyPct = 0.85, sellPct = 1.30 },
    { id = 249409, fallback = "Cerulean Dye",               buyPct = 0.85, sellPct = 1.30 },
    { id = 249425, fallback = "Bauxite",                    buyPct = 0.85, sellPct = 1.30 },
    { id = 279450, fallback = "Fractured Insignia",         buyPct = 0.85, sellPct = 1.30 },
    { id = 250072, fallback = "Forever Agi Raid Food",      buyPct = 0.85, sellPct = 1.30 },
    { id = 249870, fallback = "Forever Heal Raid Food",     buyPct = 0.85, sellPct = 1.30 },
    { id = 250337, fallback = "Forever Int Elixir",         buyPct = 0.85, sellPct = 1.30 },
    { id = 250351, fallback = "Forever Str Elixir",         buyPct = 0.85, sellPct = 1.30 },
    { id = 250349, fallback = "Forever Elixir #250349",     buyPct = 0.85, sellPct = 1.30 },
    { id = 248819, fallback = "Forever Mat #248819",        buyPct = 0.85, sellPct = 1.25 },
    { id = 248824, fallback = "Forever Mat #248824",        buyPct = 0.85, sellPct = 1.30 },
    { id = 249431, fallback = "Scarce Mat #249431",         buyPct = 0.85, sellPct = 1.30 },
}

local ARBITRAGE_RECIPES = {
    {
        name = "Bronze Bar (x2)", tag = "SMELT", outId = 2841, yield = 2, batch = 20, minRoi = 15, minProfit = 60,
        mats = { { id = 2770, qty = 1 }, { id = 2771, qty = 1 } },
        action = "Buy 20x Cu+Sn Ore -> Smelt -> Post 40 Bronze Bars (0c)",
        clickId = 2770,
    },
    {
        name = "Iron Bar", tag = "SMELT", outId = 3575, yield = 1, batch = 20, minRoi = 8, minProfit = 20,
        mats = { { id = 2772, qty = 1 } },
        action = "Buy 20x Iron Ore -> Smelt -> Post 20 Iron Bars (0c)",
        clickId = 2772,
    },
    {
        name = "Mithril Bar", tag = "SMELT", outId = 3860, yield = 1, batch = 20, minRoi = 6, minProfit = 50,
        mats = { { id = 3858, qty = 1 } },
        action = "Buy 20x Mithril Ore -> Smelt -> Post 20 Mithril Bars (0c)",
        clickId = 3858,
    },
    {
        name = "Truesilver Bar", tag = "SMELT", outId = 6037, yield = 1, batch = 20, minRoi = 10, minProfit = 100,
        mats = { { id = 7911, qty = 1 } },
        action = "Buy 20x Truesilver Ore -> Smelt -> Post 20 Bars (0c)",
        clickId = 7911,
    },
    {
        name = "Thorium Bar", tag = "SMELT", outId = 12359, yield = 1, batch = 20, minRoi = 8, minProfit = 120,
        mats = { { id = 10620, qty = 1 } },
        action = "Buy 20x Thorium Ore -> Smelt -> Post 20 Bars (0c)",
        clickId = 10620,
    },
    {
        name = "Dark Iron Bar", tag = "SMELT", outId = 11371, yield = 1, batch = 10, minRoi = 12, minProfit = 1500,
        mats = { { id = 11370, qty = 8 } },
        action = "Buy 80x Dark Iron Ore -> BRD Black Forge -> Post 10 Bars",
        clickId = 11370,
    },
    {
        name = "Dense Sharpening Stone", tag = "BS", outId = 12404, yield = 1, batch = 20, minRoi = 20, minProfit = 80,
        mats = { { id = 12365, qty = 1 } },
        action = "Buy 20x Dense Stone -> Craft 20 Stones -> Post (0c)",
        clickId = 12365,
    },
    {
        name = "Solid Grinding Stone", tag = "BS", outId = 7966, yield = 1, batch = 10, minRoi = 20, minProfit = 150,
        mats = { { id = 7912, qty = 4 } },
        action = "Buy 40x Solid Stone -> Craft 10 Stones -> Post (0c)",
        clickId = 7912,
    },
}

local function BuildIdList(onlySmelt)
    local list, seen = {}, {}
    local function Add(id)
        if not seen[id] then seen[id] = true; table.insert(list, id) end
    end
    for _, rec in ipairs(ARBITRAGE_RECIPES) do
        Add(rec.outId)
        for _, m in ipairs(rec.mats) do Add(m.id) end
    end
    if not onlySmelt then
        for _, r in ipairs(WATCH_ITEMS) do Add(r.id) end
    end
    return list
end

local SMELT_IDS = BuildIdList(true)
local FULL_IDS  = BuildIdList(false)

-- ============================================================================
-- STATE & HELPERS
-- ============================================================================
local state = {
    ahOpen = false,
    autoEnabled = false,
    myStockMode = false,
    interval = 120,
    scanning = false,
    activeList = FULL_IDS,
    queueIdx = 0,
    waitingItemId = nil,
    timeoutTimer = nil,
    paceTimer = nil,
    lastPrices = {},
    scanStats = nil,
    lastScanStats = nil,
    alertCooldown = {},
    ticker = nil,
}

local function CancelTimeout()
    if state.timeoutTimer then
        state.timeoutTimer:Cancel()
        state.timeoutTimer = nil
    end
end

local function StopLiveScan()
    state.scanning = false
    state.waitingItemId = nil
    CancelTimeout()
    if state.paceTimer then
        state.paceTimer:Cancel()
        state.paceTimer = nil
    end
end

local function FormatGold(copper)
    if not copper then return "?" end
    local neg = copper < 0
    copper = math.floor(math.abs(copper) + 0.5)
    local g = math.floor(copper / 10000)
    local s = math.floor((copper % 10000) / 100)
    local c = copper % 100
    local str = ""
    if g > 0 then str = str .. g .. "|cffffd700g|r " end
    if s > 0 or g > 0 then str = str .. s .. "|cffc7c7cfs|r " end
    str = str .. c .. "|cffeda55fc|r"
    if neg then str = "-" .. str end
    return str
end

local function MakeKey(itemID)
    return { itemID = itemID, itemLevel = 0, itemSuffix = 0, battlePetSpeciesID = 0 }
end

local function GetItemNameSafe(itemID, fallback)
    if TSM_API and TSM_API.GetItemName then
        local ok, n = pcall(TSM_API.GetItemName, "i:" .. itemID)
        if ok and n and n ~= "" then return n end
    end
    if C_Item and C_Item.GetItemNameByID then
        local n = C_Item.GetItemNameByID(itemID)
        if n and n ~= "" then return n end
    end
    return fallback or ("Item #" .. itemID)
end

local function GetTSMPrice(expr, itemID)
    if TSM_API and TSM_API.GetCustomPriceValue then
        local ok, val = pcall(TSM_API.GetCustomPriceValue, expr, "i:" .. itemID)
        if ok and type(val) == "number" and val > 0 then return val end
    end
    return nil
end

local function GetTSMDecimal(sourceName, itemID)
    local raw = GetTSMPrice(sourceName .. " * 1000", itemID)
    return raw and (raw / 1000) or 0
end

local function GetOwnedTotal(itemID)
    if TSM_API and TSM_API.GetPlayerTotals then
        local ok, bag, bank, ah, mail = pcall(TSM_API.GetPlayerTotals, "i:" .. itemID)
        if ok then
            return (bag or 0) + (bank or 0) + (ah or 0) + (mail or 0)
        end
    end
    return C_Item and C_Item.GetItemCount and (C_Item.GetItemCount(itemID, true) or 0) or 0
end

local function BuildOwnedIdList()
    local list, seen = {}, {}
    for _, id in ipairs(FULL_IDS) do
        if not seen[id] and GetOwnedTotal(id) > 0 then
            seen[id] = true
            table.insert(list, id)
        end
    end
    return list
end

local function ComputeBatchBuyCost(itemID, qtyNeeded)
    local info = state.lastPrices[itemID]
    if not info or not info.tiers or #info.tiers == 0 then return nil end
    local rem = qtyNeeded
    local total = 0
    for _, t in ipairs(info.tiers) do
        local take = math.min(rem, t.q)
        total = total + (take * t.p)
        rem = rem - take
        if rem <= 0 then return total end
    end
    return nil
end

local function GetBuyBudget()
    return math.min(250000, math.floor((GetMoney() or 0) * 0.25))
end

local function SuggestBuyQty(unitPrice, availableQty, spd, budget)
    local byBudget = math.floor(budget / unitPrice)
    local byVolume = spd > 0 and math.floor(spd * 0.5) or availableQty
    return math.min(byBudget, availableQty, byVolume)
end

-- ============================================================================
-- UI ELEMENTS
-- ============================================================================
local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 12, -10)
title:SetText("|cff00ff88ForeverFlipAlert|r  |cffaaaaaav2.2 SmartQty + TakeProfit + MyStock|r")

local statusText = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
statusText:SetPoint("TOPLEFT", 12, -30)
statusText:SetText("Open AH -> click 'Smelt', 'Full', or 'My Stock' (1-click exact AH open!).")

local closeBtn = CreateFrame("Button", nil, f, "UIPanelCloseButton")
closeBtn:SetPoint("TOPRIGHT", -4, -4)
closeBtn:SetScript("OnClick", function() f:Hide() end)

local smeltBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
smeltBtn:SetSize(88, 22)
smeltBtn:SetPoint("TOPLEFT", 12, -48)
smeltBtn:SetText("Smelt (~3s)")

local fullBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
fullBtn:SetSize(88, 22)
fullBtn:SetPoint("LEFT", smeltBtn, "RIGHT", 5, 0)
fullBtn:SetText("Full (~16s)")

local myStockBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
myStockBtn:SetSize(88, 22)
myStockBtn:SetPoint("LEFT", fullBtn, "RIGHT", 5, 0)
myStockBtn:SetText("My Stock")

local autoBtn = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
autoBtn:SetSize(108, 22)
autoBtn:SetPoint("LEFT", myStockBtn, "RIGHT", 5, 0)
autoBtn:SetText("Auto (2m): OFF")

local hintText = f:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
hintText:SetPoint("LEFT", autoBtn, "RIGHT", 8, 0)
hintText:SetText("Click row -> Buy Tab")

local scrollFrame = CreateFrame("ScrollFrame", "ForeverFlipAlertScroll", f, "UIPanelScrollFrameTemplate")
scrollFrame:SetPoint("TOPLEFT", 10, -76)
scrollFrame:SetPoint("BOTTOMRIGHT", -30, 10)

local content = CreateFrame("Frame", nil, scrollFrame)
content:SetSize(515, 340)
scrollFrame:SetScrollChild(content)

local rowPool = {}
local function GetRow(idx)
    if rowPool[idx] then return rowPool[idx] end
    local btn = CreateFrame("Button", nil, content, "BackdropTemplate")
    btn:SetSize(512, 46)
    btn:SetPoint("TOPLEFT", 0, -(idx - 1) * 48)
    btn:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Buttons\\WHITE8x8",
        edgeSize = 1,
    })
    btn:SetBackdropColor(0.11, 0.13, 0.18, 0.88)
    btn:SetBackdropBorderColor(0.22, 0.26, 0.34, 0.85)

    btn.line1 = btn:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    btn.line1:SetPoint("TOPLEFT", 6, -5)
    btn.line1:SetJustifyH("LEFT")
    btn.line1:SetWidth(500)
    btn.line1:SetMaxLines(1)

    btn.line2 = btn:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
    btn.line2:SetPoint("TOPLEFT", 6, -22)
    btn.line2:SetJustifyH("LEFT")
    btn.line2:SetWidth(500)
    btn.line2:SetMaxLines(2)

    btn:SetScript("OnEnter", function(self) self:SetBackdropColor(0.18, 0.24, 0.32, 0.96) end)
    btn:SetScript("OnLeave", function(self)
        if self.isOwnedKnife then
            self:SetBackdropColor(0.26, 0.13, 0.06, 0.90)
        elseif self.isKnife then
            self:SetBackdropColor(0.22, 0.08, 0.08, 0.88)
        else
            self:SetBackdropColor(0.11, 0.13, 0.18, 0.88)
        end
    end)
    btn:SetScript("OnClick", function(self)
        if not self.itemID then return end
        local name = GetItemNameSafe(self.itemID, self.itemName)
        local link = (TSM_API and TSM_API.GetItemLink and TSM_API.GetItemLink("i:" .. self.itemID))
            or select(2, C_Item.GetItemInfo(self.itemID)) or name
        print("|cff00ff88[FFA]|r Opening AH for " .. tostring(link) .. " (Shift-click link if using TSM Browse)")

        if state.ahOpen then
            StopLiveScan()
            local ah = _G.AuctionHouseFrame
            if ah then
                if ah.SetDisplayMode and _G.AuctionHouseFrameDisplayMode then
                    pcall(ah.SetDisplayMode, ah, _G.AuctionHouseFrameDisplayMode.Buy)
                end
                local selected = false
                if ah.SelectBrowseResult then
                    selected = pcall(ah.SelectBrowseResult, ah, { itemKey = MakeKey(self.itemID) })
                end
                if not selected and ah.SearchBar then
                    ah.SearchBar:SetSearchText(name)
                    ah.SearchBar:StartSearch()
                elseif C_AuctionHouse and C_AuctionHouse.SendSearchQuery then
                    C_AuctionHouse.SendSearchQuery(MakeKey(self.itemID), {}, false)
                end
            elseif C_AuctionHouse and C_AuctionHouse.SendSearchQuery then
                C_AuctionHouse.SendSearchQuery(MakeKey(self.itemID), {}, false)
            end
        end
    end)

    rowPool[idx] = btn
    return btn
end

-- ============================================================================
-- EVALUATION: MY STOCK P&L, TAKE PROFIT, SELL SPIKE, DIPS & KNIVES
-- ============================================================================
local ScanClock = GetTimePreciseSec or GetTime

-- Only completed Full scans publish an account-wide snapshot for the desktop analyst.
local function SaveAnalystSnapshot(alerts, stats)
    local rows = {}
    for i, alert in ipairs(alerts) do
        rows[i] = {
            signal = alert.key,
            name = alert.itemName,
            summary = alert.line1:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""),
            detail = alert.line2:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""),
            quantity = alert.quantity,
            capitalCopper = alert.capitalCopper,
            projectedProfitCopper = alert.profit and math.floor(alert.profit + 0.5),
        }
    end
    ForeverFlipAlertDB = ForeverFlipAlertDB or {}
    ForeverFlipAlertDB.analystSnapshot = {
        version = 1,
        completedAt = date("!%Y-%m-%dT%H:%M:%SZ"),
        realm = GetRealmName(),
        faction = UnitFactionGroup("player"),
        bagGoldCopper = GetMoney(),
        priced = stats.priced,
        requested = stats.queries,
        timeouts = stats.timeouts,
        alerts = rows,
    }
    ForeverFlipAlertFeed.Publish(ForeverFlipAlertDB.analystSnapshot)
end

local function EvaluateAndRender()
    local evaluationStartedAt = ScanClock()
    local alerts = {}
    local now = GetTime()
    local newHighPriority = false
    local pricedCount = 0

    for _, id in ipairs(state.activeList) do
        local info = state.lastPrices[id]
        if info and info.minPrice and info.minPrice > 0 then
            pricedCount = pricedCount + 1
        end
    end

    if state.myStockMode then
        -- MY STOCK MODE: show all owned items sorted by live unrealized P&L
        for _, id in ipairs(state.activeList) do
            local owned = GetOwnedTotal(id)
            local info = state.lastPrices[id]
            if owned > 0 and info and info.minPrice and info.minPrice > 0 then
                local dispName = GetItemNameSafe(id)
                local avgBuy   = GetTSMPrice("smartavgbuy", id)
                local histVal  = GetTSMPrice("first(dbhistorical, dbmarket)", id)
                local spd      = GetTSMDecimal("dbregionsoldperday", id)
                local netUnit  = info.minPrice * 0.95
                local pnlUnit  = avgBuy and (netUnit - avgBuy) or 0
                local pnlTotal = avgBuy and (pnlUnit * owned) or 0
                local roiPct   = (avgBuy and avgBuy > 0) and math.floor(100 * pnlUnit / avgBuy + 0.5) or nil
                local tag, color
                if roiPct and roiPct >= 25 then
                    tag = "|cff00ff88[TAKE PROFIT +" .. roiPct .. "%]|r"
                    newHighPriority = true
                elseif roiPct and roiPct < -15 then
                    tag = "|cffff6644[UNDERWATER " .. roiPct .. "%]|r"
                elseif roiPct then
                    tag = "|cffffff88[HOLD " .. (roiPct >= 0 and ("+" .. roiPct) or roiPct) .. "%]|r"
                else
                    local histPct = (histVal and histVal > 0) and math.floor(100 * info.minPrice / histVal + 0.5) or 100
                    tag = "|cff33ccff[STOCK " .. histPct .. "% hist]|r"
                end
                local avgStr = avgBuy and ("Avg: " .. FormatGold(avgBuy)) or ("Hist: " .. FormatGold(histVal))
                local pnlStr = avgBuy and ("Net P&L: " .. (pnlTotal >= 0 and "|cff00ff88+" or "|cffff5555") .. FormatGold(pnlTotal) .. "|r") or ("Val: " .. FormatGold(netUnit * owned))
                table.insert(alerts, {
                    priority = 1,
                    sortVal = avgBuy and -pnlTotal or -(netUnit * owned),
                    itemID = id,
                    itemName = dispName,
                    key = "STOCK_" .. id,
                    line1 = tag .. " |cffffffff" .. dispName .. "|r (" .. owned .. "x) @ " .. FormatGold(info.minPrice) .. string.format(" |cffaaaaaa(%.1f/d)|r", spd),
                    line2 = "|cffcccccc" .. avgStr .. "|r  ->  " .. pnlStr .. "  |cffaaaaaa(Click to open AH)|r",
                })
            end
        end
    else
        -- 1. Stack-Aware Smelting & BS Arbitrage with Output Liquidity
        for _, rec in ipairs(ARBITRAGE_RECIPES) do
            local outInfo = state.lastPrices[rec.outId]
            if outInfo and outInfo.minPrice and outInfo.minPrice > 0 then
                local batch = rec.batch or 20
                local batchMatCost = 0
                local ok = true
                for _, m in ipairs(rec.mats) do
                    local c = ComputeBatchBuyCost(m.id, m.qty * batch)
                    if not c then ok = false; break end
                    batchMatCost = batchMatCost + c
                end
                if ok and batchMatCost > 0 then
                    local unitMatCost = batchMatCost / batch
                    local unitRev = outInfo.minPrice * (rec.yield or 1) * 0.95
                    local unitProfit = unitRev - unitMatCost
                    local batchProfit = unitProfit * batch
                    local roi = (unitProfit / unitMatCost) * 100
                    if unitProfit >= rec.minProfit and roi >= rec.minRoi then
                        local outSpd = GetTSMDecimal("dbregionsoldperday", rec.outId)
                        local liqTag = outSpd > 0 and string.format(" | %.0f/d", outSpd) or ""
                        local slowWarn = (outSpd > 0 and outSpd < 5) and " |cffff6666(SLOW)|r" or ""
                        table.insert(alerts, {
                            priority = 2,
                            sortVal = -batchProfit,
                            itemID = rec.clickId,
                            itemName = rec.name,
                            key = "ARB_" .. rec.outId,
                            quantity = batch * (rec.yield or 1), capitalCopper = batchMatCost, profit = batchProfit,
                            line1 = "|cff33ccff[" .. rec.tag .. " +" .. math.floor(roi + 0.5) .. "%]|r |cffffffff" .. rec.name .. "|r  " .. batch .. "x Net: |cff00ff88+" .. FormatGold(batchProfit) .. "|r  |cffaaaaaa(+" .. FormatGold(unitProfit) .. "/ea" .. liqTag .. ")|r" .. slowWarn,
                            line2 = "|cffccccccACTION:|r " .. rec.action .. " (Cost: " .. FormatGold(batchMatCost) .. ")",
                        })
                    end
                end
            end
        end

        -- 2. Personal Take Profit, Owned Sell Spikes, Thin Gaps, Clean Dips & Knife Warnings
        if state.activeList == FULL_IDS then
            for _, item in ipairs(WATCH_ITEMS) do
                local info = state.lastPrices[item.id]
                if info and info.minPrice and info.minPrice > 0 then
                    local dispName  = GetItemNameSafe(item.id, item.fallback)
                    local recentVal = GetTSMPrice("first(dbrecent, dbmarket)", item.id)
                    local mktVal    = GetTSMPrice("dbmarket", item.id)
                    local safeVal   = GetTSMPrice("min(first(dbrecent, dbmarket), dbmarket, dbhistorical)", item.id)
                    local histVal   = GetTSMPrice("first(dbhistorical, dbmarket)", item.id)
                    local avgBuy    = GetTSMPrice("smartavgbuy", item.id)
                    local spd       = GetTSMDecimal("dbregionsoldperday", item.id)
                    local srate     = GetTSMDecimal("dbregionsalerate", item.id)
                    local owned     = GetOwnedTotal(item.id)
                    local spdTag    = spd > 0 and string.format(" | %.1f/d", spd) or ""

                    local liquidOk = (safeVal and safeVal >= 500000 and spd >= 0.05)
                        or (safeVal and safeVal >= 100000 and spd >= 1.0 and srate >= 0.10)
                        or (spd >= 5.0 and srate >= 0.15)

                    local wallQty   = info.wallQty15 or info.minQty or 0
                    local wallCost  = info.wallCost15 or 0
                    local nextP     = info.nextPrice15 or 0
                    local buyBudget = GetBuyBudget()
                    local buyQty = SuggestBuyQty(info.minPrice, info.minQty, spd, buyBudget)
                    local gapProfit = nextP * 0.95 * wallQty - wallCost
                    local isThinGap = info.canClearShelf and gapProfit > 0 and nextP >= info.minPrice * 1.15
                        and wallCost > 0 and wallCost <= buyBudget and wallQty <= math.floor(spd * 0.5)
                    local isFlooded = (wallCost > 400000) or (spd > 0 and wallQty > spd * 2.0)

                    local dropVsMkt = (mktVal and mktVal > 0 and recentVal) and (recentVal / mktVal) or 1.0
                    local dropVsHist = (histVal and histVal > 0) and (info.minPrice / histVal) or 1.0
                    local isFallingKnife = (dropVsMkt <= 0.78) or (isFlooded and dropVsHist <= 0.72)

                    local netSellUnit = info.minPrice * 0.95
                    local takeProfit = (owned > 0) and avgBuy and avgBuy > 0 and (netSellUnit >= avgBuy * 1.25)

                    if takeProfit then
                        local roi = math.floor(100 * (netSellUnit - avgBuy) / avgBuy + 0.5)
                        local totalGain = (netSellUnit - avgBuy) * owned
                        table.insert(alerts, {
                            priority = 1,
                            sortVal = -totalGain,
                            itemID = item.id,
                            itemName = dispName,
                            key = "TP_" .. item.id,
                            quantity = owned, profit = totalGain,
                            line1 = "|cff00ff88[TAKE PROFIT +" .. roi .. "%]|r |cffffffff" .. dispName .. "|r @ " .. FormatGold(info.minPrice) .. " |cff00ff88(You own: " .. owned .. "x | +" .. FormatGold(totalGain) .. " net)|r",
                            line2 = "|cff00ff88ACTION:|r Bought Avg " .. FormatGold(avgBuy) .. " -> Post 0c undercut now!",
                        })
                    elseif owned > 0 and histVal and info.minPrice >= (histVal * item.sellPct) then
                        local pct = math.floor(100 * info.minPrice / histVal + 0.5)
                        table.insert(alerts, {
                            priority = 1,
                            sortVal = -pct,
                            itemID = item.id,
                            itemName = dispName,
                            key = "SELL_" .. item.id,
                            line1 = "|cffffaa00[SELL SPIKE " .. pct .. "%]|r |cffffffff" .. dispName .. "|r @ " .. FormatGold(info.minPrice) .. " |cff00ff88(You own: " .. owned .. "x)|r",
                            line2 = "|cff00ff88ACTION:|r Pull " .. owned .. "x from Bank/Bags & POST NOW! (Hist: " .. FormatGold(histVal) .. ")",
                        })
                    elseif isFallingKnife then
                        local dropPct = math.floor(100 * (1 - math.min(dropVsMkt, dropVsHist)) + 0.5)
                        if owned > 0 then
                            local avgStr = avgBuy and ("Avg: " .. FormatGold(avgBuy)) or ("14d Mkt: " .. FormatGold(mktVal or histVal))
                            table.insert(alerts, {
                                priority = 8,
                                sortVal = -dropPct,
                                isKnife = true,
                                isOwnedKnife = true,
                                itemID = item.id,
                                itemName = dispName,
                                key = "OKNIFE_" .. item.id,
                                line1 = "|cffff8800[OWNED KNIFE -" .. dropPct .. "%]|r |cffffffff" .. dispName .. "|r @ " .. FormatGold(info.minPrice) .. " |cffffaa00(You own: " .. owned .. "x | " .. avgStr .. ")|r",
                                line2 = "|cffffaa66HOLD or STOP-LOSS:|r Wall:" .. wallQty .. "x=" .. FormatGold(wallCost) .. " — Don't panic sell below Dec 9 demand!",
                            })
                        else
                            table.insert(alerts, {
                                priority = 9,
                                sortVal = -dropPct,
                                isKnife = true,
                                itemID = item.id,
                                itemName = dispName,
                                key = "KNIFE_" .. item.id,
                                line1 = "|cffff4444[FALLING KNIFE -" .. dropPct .. "%]|r |cffffffff" .. dispName .. "|r @ " .. FormatGold(info.minPrice) .. " |cffaaaaaa(Wall:" .. wallQty .. "x=" .. FormatGold(wallCost) .. ")|r",
                                line2 = "|cffff8888AVOID:|r Repricing down vs 14d Mkt (" .. FormatGold(mktVal or histVal) .. ") — DO NOT catch this knife!",
                            })
                        end
                    elseif liquidOk then
                        if isThinGap then
                            local gapPct = math.floor(100 * gapProfit / wallCost + 0.5)
                            table.insert(alerts, {
                                priority = 2,
                                sortVal = -gapPct,
                                itemID = item.id,
                                itemName = dispName,
                                key = "GAP_" .. item.id,
                                quantity = wallQty, capitalCopper = wallCost, profit = gapProfit,
                                line1 = "|cff00ff88[THIN GAP +" .. gapPct .. "%]|r |cffffffff" .. dispName .. "|r @ " .. FormatGold(info.minPrice) .. " -> " .. FormatGold(nextP) .. " |cffaaaaaa(" .. wallQty .. "x shelf" .. spdTag .. ")|r",
                                line2 = "|cffffff88ACTION:|r Clear |cff00ff88" .. wallQty .. "x|r (" .. FormatGold(wallCost) .. ") & relist @ " .. FormatGold(nextP) .. " (net +" .. FormatGold(gapProfit) .. ")",
                            })
                        elseif buyQty > 0 and safeVal and recentVal
                            and info.minPrice <= (safeVal * item.buyPct) and not isFlooded then
                            local pct = math.floor(100 * info.minPrice / safeVal + 0.5)
                            local estProfit = (recentVal * 0.95) - info.minPrice
                            local estCost = buyQty * info.minPrice
                            table.insert(alerts, {
                                priority = 3,
                                sortVal = pct,
                                itemID = item.id,
                                itemName = dispName,
                                key = "BUY_" .. item.id,
                                quantity = buyQty, capitalCopper = estCost, profit = estProfit * buyQty,
                                line1 = "|cff55ff88[CLEAN DIP " .. pct .. "%]|r |cffffffff" .. dispName .. "|r @ " .. FormatGold(info.minPrice) .. " |cffaaaaaa(wall:" .. wallQty .. "x" .. spdTag .. ")|r",
                                line2 = "|cffffff88ACTION:|r Buy |cff00ff88" .. buyQty .. "x|r (~" .. FormatGold(estCost) .. ") -> Sell ~" .. FormatGold(recentVal) .. " (+" .. FormatGold(estProfit) .. "/ea)",
                            })
                        end
                    end
                end
            end
        end
    end

    table.sort(alerts, function(a, b)
        if a.priority ~= b.priority then return a.priority < b.priority end
        return (a.sortVal or 0) < (b.sortVal or 0)
    end)

    local renderStartedAt = ScanClock()
    for i = 1, #rowPool do rowPool[i]:Hide() end
    local dealCount, knifeCount = 0, 0
    for idx, al in ipairs(alerts) do
        local row = GetRow(idx)
        row.itemID = al.itemID
        row.itemName = al.itemName
        row.isKnife = al.isKnife and true or false
        row.isOwnedKnife = al.isOwnedKnife and true or false
        if row.isOwnedKnife then
            knifeCount = knifeCount + 1
            row:SetBackdropColor(0.26, 0.13, 0.06, 0.90)
            row:SetBackdropBorderColor(0.85, 0.45, 0.15, 0.92)
        elseif row.isKnife then
            knifeCount = knifeCount + 1
            row:SetBackdropColor(0.22, 0.08, 0.08, 0.88)
            row:SetBackdropBorderColor(0.70, 0.22, 0.22, 0.90)
        else
            dealCount = dealCount + 1
            row:SetBackdropColor(0.11, 0.13, 0.18, 0.88)
            row:SetBackdropBorderColor(0.22, 0.26, 0.34, 0.85)
        end
        row.line1:SetText(al.line1)
        row.line2:SetText(al.line2)
        row:Show()

        if not row.isKnife and (not state.alertCooldown[al.key] or (now - state.alertCooldown[al.key]) > 600) then
            state.alertCooldown[al.key] = now
            if al.priority <= 2 then newHighPriority = true end
        end
    end
    content:SetHeight(math.max(340, #alerts * 48))

    local ts = date("%H:%M:%S")
    local modeTag = state.myStockMode and "My Stock" or (dealCount .. " deals")
    local knifeTag = knifeCount > 0 and (" | |cffff5555" .. knifeCount .. " knives|r") or ""
    statusText:SetText("|cff00ff88Live @ " .. ts .. "|r | " .. pricedCount .. "/" .. #state.activeList .. " priced | " .. modeTag .. knifeTag)

    if newHighPriority then
        PlaySound(SOUNDKIT.READY_CHECK or 8960, "Master")
    end
    local stats = state.scanStats
    stats.priced = pricedCount
    stats.alerts = #alerts
    stats.evaluate = renderStartedAt - evaluationStartedAt
    stats.render = ScanClock() - renderStartedAt
    stats.total = ScanClock() - stats.startedAt
    state.lastScanStats = stats
    if state.activeList == FULL_IDS then SaveAnalystSnapshot(alerts, stats) end
end

-- ============================================================================
-- PACED REAL-TIME SENDSEARCHQUERY QUEUE + FULL ORDER-BOOK READER
-- ============================================================================
local SendNextQuery

local function AdvanceQueue(resultAt)
    CancelTimeout()
    state.waitingItemId = nil
    if not state.scanning or not state.ahOpen then return end
    local stats = state.scanStats
    stats.response = stats.response + resultAt - stats.sentAt
    state.queueIdx = state.queueIdx + 1
    if state.queueIdx > #state.activeList then
        state.scanning = false
        EvaluateAndRender()
        return
    end
    local paceStartedAt = ScanClock()
    state.paceTimer = C_Timer.NewTimer(0.07, function()
        state.paceTimer = nil
        stats.pacing = stats.pacing + ScanClock() - paceStartedAt
        SendNextQuery()
    end)
end

SendNextQuery = function()
    if not state.scanning or not state.ahOpen or state.waitingItemId or state.paceTimer then return end
    local stats = state.scanStats
    local now = ScanClock()
    if C_AuctionHouse.IsThrottledMessageSystemReady and not C_AuctionHouse.IsThrottledMessageSystemReady() then
        stats.throttledAt = stats.throttledAt or now
        return
    end
    local id = state.activeList[state.queueIdx]
    if stats.throttledAt then
        stats.throttle = stats.throttle + now - stats.throttledAt
        stats.throttledAt = nil
    end
    state.waitingItemId = id
    statusText:SetText("|cffffff00Live scanning " .. state.queueIdx .. "/" .. #state.activeList .. "...|r")
    stats.sentAt = ScanClock()
    state.timeoutTimer = C_Timer.NewTimer(2.0, function()
        if state.scanning and state.waitingItemId == id then
            stats.timeouts = stats.timeouts + 1
            AdvanceQueue(ScanClock())
        end
    end)
    C_AuctionHouse.SendSearchQuery(MakeKey(id), {}, false)
end

local function StartLiveScan(idList, isManual, isMyStock)
    if not state.ahOpen then
        if isManual then statusText:SetText("|cffff6666Talk to an Auctioneer first!|r") end
        return
    end
    if not C_AuctionHouse or not C_AuctionHouse.SendSearchQuery then
        statusText:SetText("|cffff6666C_AuctionHouse.SendSearchQuery unavailable.|r")
        return
    end
    if state.scanning then return end
    local targetList = idList or FULL_IDS
    if #targetList == 0 then
        statusText:SetText("|cffffff00You don't own any watchlist items yet.|r")
        return
    end
    state.myStockMode = isMyStock and true or false
    state.activeList = targetList
    state.lastPrices = {}
    state.scanStats = {
        mode = state.myStockMode and "Stock" or (targetList == SMELT_IDS and "Smelt" or "Full"),
        startedAt = ScanClock(),
        queries = #targetList,
        timeouts = 0,
        response = 0,
        throttle = 0,
        pacing = 0,
    }
    state.scanning = true
    state.queueIdx = 1
    state.waitingItemId = nil
    SendNextQuery()
end

-- ============================================================================
-- EVENTS & BUTTONS
-- ============================================================================
smeltBtn:SetScript("OnClick", function() StartLiveScan(SMELT_IDS, true, false) end)
fullBtn:SetScript("OnClick", function() StartLiveScan(FULL_IDS, true, false) end)
myStockBtn:SetScript("OnClick", function() StartLiveScan(BuildOwnedIdList(), true, true) end)

autoBtn:SetScript("OnClick", function()
    state.autoEnabled = not state.autoEnabled
    if state.autoEnabled then
        autoBtn:SetText("Auto (2m): |cff00ff00ON|r")
        if state.ticker then state.ticker:Cancel() end
        state.ticker = C_Timer.NewTicker(state.interval, function()
            if state.ahOpen and state.autoEnabled and not state.scanning then
                StartLiveScan(FULL_IDS, false, false)
            end
        end)
        StartLiveScan(FULL_IDS, true, false)
    else
        autoBtn:SetText("Auto (2m): OFF")
        if state.ticker then state.ticker:Cancel(); state.ticker = nil end
    end
end)

f:RegisterEvent("AUCTION_HOUSE_SHOW")
f:RegisterEvent("AUCTION_HOUSE_CLOSED")
f:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
f:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")
f:RegisterEvent("AUCTION_HOUSE_THROTTLED_SYSTEM_READY")

f:SetScript("OnEvent", function(self, event, arg1)
    if event == "AUCTION_HOUSE_SHOW" then
        state.ahOpen = true
        f:Show()
        statusText:SetText("AH Open — click |cff00ff88Smelt|r, |cff00ff88Full|r, or |cff00ff88My Stock|r (v2.2).")
    elseif event == "AUCTION_HOUSE_CLOSED" then
        state.ahOpen = false
        StopLiveScan()
        if state.ticker then state.ticker:Cancel(); state.ticker = nil end
        state.autoEnabled = false
        autoBtn:SetText("Auto (2m): OFF")
    elseif event == "AUCTION_HOUSE_THROTTLED_SYSTEM_READY" then
        if state.scanning and not state.waitingItemId then
            SendNextQuery()
        end
    elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" and state.scanning then
        local itemID = arg1
        if itemID and itemID == state.waitingItemId then
            local resultAt = ScanClock()
            local num = C_AuctionHouse.GetNumCommoditySearchResults(itemID) or 0
            local totQty = C_AuctionHouse.GetCommoditySearchResultsQuantity(itemID) or 0
            local minP, minQ, wallQty, wallCost, nextP = 0, 0, 0, 0, 0
            local tiers = {}
            local canClearShelf = num <= 50
                and C_AuctionHouse.HasFullCommoditySearchResults
                and C_AuctionHouse.HasFullCommoditySearchResults(itemID)
            if num > 0 then
                local firstInfo = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, 1)
                if firstInfo and firstInfo.unitPrice then
                    minP = firstInfo.unitPrice
                    minQ = firstInfo.quantity or 0
                    local threshold = minP * 1.15
                    local previousPrice = minP
                    for i = 1, math.min(num, 50) do
                        local r = C_AuctionHouse.GetCommoditySearchResultInfo(itemID, i)
                        if r and r.unitPrice then
                            local q = r.quantity or 0
                            if r.unitPrice < previousPrice or q <= 0 then canClearShelf = false end
                            previousPrice = r.unitPrice
                            table.insert(tiers, { p = r.unitPrice, q = q })
                            if r.unitPrice < threshold then
                                if r.containsOwnerItem or r.containsAccountItem or (r.numOwnerItems or 0) > 0 then
                                    canClearShelf = false
                                end
                                wallQty = wallQty + q
                                wallCost = wallCost + (r.unitPrice * q)
                            elseif nextP == 0 then
                                nextP = r.unitPrice
                            end
                        else
                            canClearShelf = false
                        end
                    end
                end
            end
            state.lastPrices[itemID] = {
                minPrice = minP, minQty = minQ, totalQty = totQty,
                wallQty15 = wallQty, wallCost15 = wallCost, nextPrice15 = nextP, tiers = tiers,
                canClearShelf = canClearShelf,
            }
            AdvanceQueue(resultAt)
        end
    elseif event == "ITEM_SEARCH_RESULTS_UPDATED" and state.scanning then
        local itemKey = arg1
        local itemID = itemKey and itemKey.itemID
        if itemID and itemID == state.waitingItemId then
            local resultAt = ScanClock()
            local num = C_AuctionHouse.GetNumItemSearchResults(itemKey) or 0
            local totQty = C_AuctionHouse.GetItemSearchResultsQuantity(itemKey) or 0
            local minP, minQ, wallQty, wallCost, nextP = 0, 0, 0, 0, 0
            local tiers = {}
            if num > 0 then
                local firstInfo = C_AuctionHouse.GetItemSearchResultInfo(itemKey, 1)
                if firstInfo then
                    minP = firstInfo.buyoutAmount or firstInfo.minBid or 0
                    minQ = firstInfo.quantity or 1
                    local threshold = minP * 1.15
                    for i = 1, math.min(num, 30) do
                        local r = C_AuctionHouse.GetItemSearchResultInfo(itemKey, i)
                        local p = r and (r.buyoutAmount or r.minBid or 0) or 0
                        if p > 0 then
                            local q = r.quantity or 1
                            table.insert(tiers, { p = p, q = q })
                            if p < threshold then
                                wallQty = wallQty + q
                                wallCost = wallCost + (p * q)
                            elseif nextP == 0 then
                                nextP = p
                            end
                        end
                    end
                end
            end
            state.lastPrices[itemID] = {
                minPrice = minP, minQty = minQ, totalQty = totQty,
                wallQty15 = wallQty, wallCost15 = wallCost, nextPrice15 = nextP, tiers = tiers,
            }
            AdvanceQueue(resultAt)
        end
    end
end)

SLASH_FOREVERFLIPALERT1 = "/ffa"
SlashCmdList["FOREVERFLIPALERT"] = function(msg)
    msg = (msg or ""):lower():match("^%s*(.-)%s*$")
    if msg == "smelt" then
        f:Show(); StartLiveScan(SMELT_IDS, true, false)
    elseif msg == "scan" then
        f:Show(); StartLiveScan(FULL_IDS, true, false)
    elseif msg == "stock" then
        f:Show(); StartLiveScan(BuildOwnedIdList(), true, true)
    elseif msg == "feed" then
        ForeverFlipAlertFeed.Toggle()
    elseif msg == "stats" then
        local stats = state.lastScanStats
        if stats then
            print(string.format(
                "[FFA] %s | %d/%d priced | %d timeouts | %d alerts | total %.2fs | responses %.2fs | throttle %.2fs | pacing %.2fs | evaluation %.1fms | render %.1fms",
                stats.mode, stats.priced, stats.queries, stats.timeouts, stats.alerts, stats.total,
                stats.response, stats.throttle, stats.pacing, stats.evaluate * 1000, stats.render * 1000))
        else
            print("[FFA] Complete a scan to see timings.")
        end
    else
        if f:IsShown() then f:Hide() else f:Show() end
    end
end

print("|cff00ff88ForeverFlipAlert v2.2|r loaded! Open AH or type |cffffff00/ffa|r.")
