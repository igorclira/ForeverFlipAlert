-- Run from the repository root with lua tests/gap_replay.lua or texlua tests/gap_replay.lua.
-- Drive the real slash command and auction events with one controlled commodity book.
local noop = function() end
local rows, auctionFrame = {}, nil
local function widget()
    local w = { visible = true, scripts = {} }
    w.SetText = function(self, value) self.text = value end
    w.SetScript = function(self, name, fn) self.scripts[name] = fn end
    w.Show = function(self) self.visible = true end
    w.Hide = function(self) self.visible = false end
    w.CreateFontString = widget
    return setmetatable(w, { __index = function() return noop end })
end

UIParent = widget()
CreateFrame = function(kind, name, parent, template)
    local w = widget()
    if name == "ForeverFlipAlertFrame" then auctionFrame = w end
    if kind == "Button" and template == "BackdropTemplate" then rows[#rows + 1] = w end
    return w
end

local clock, pending, query = 0, {}, nil
GetTime = function() return clock end
date = os.date
GetRealmName = function() return "Test Realm" end
UnitFactionGroup = function() return "Horde" end
SlashCmdList, SOUNDKIT, PlaySound = {}, {}, noop
C_Timer = { NewTimer = function(delay, callback)
    local timer = { delay = delay, callback = callback, Cancel = function(self) self.cancelled = true end }
    pending[#pending + 1] = timer
    return timer
end }

local flask, book, cash, recent, timeout = 13510, {}, 1000000, 12000, false
GetMoney = function() return cash end
TSM_API = {
    GetPlayerTotals = function() return 0 end,
    GetCustomPriceValue = function(source)
        if source == "smartavgbuy" then return nil end
        if source == "dbregionsoldperday * 1000" then return 20000 end
        if source == "dbregionsalerate * 1000" then return 500 end
        if source == "first(dbrecent, dbmarket)" then return recent end
        return 12000
    end,
}
C_AuctionHouse = {
    SendSearchQuery = function(key) query = key.itemID end,
    GetNumCommoditySearchResults = function(id) return id == flask and #book or 0 end,
    GetCommoditySearchResultsQuantity = function(id)
        local total = 0
        if id == flask then for _, tier in ipairs(book) do total = total + tier[2] end end
        return total
    end,
    HasFullCommoditySearchResults = function() return true end,
    GetCommoditySearchResultInfo = function(id, i)
        assert(id == flask)
        return { unitPrice = book[i][1], quantity = book[i][2] }
    end,
}

dofile("ForeverFlipAlert/AnalystFeed.lua")
dofile("ForeverFlipAlert/ForeverFlipAlert.lua")
local function event(name, id) auctionFrame.scripts.OnEvent(auctionFrame, name, id) end
event("AUCTION_HOUSE_SHOW")
local function scan()
    SlashCmdList.FOREVERFLIPALERT("scan")
    local steps = 0
    while query or #pending > 0 do
        steps = steps + 1
        assert(steps < 500, "scan did not finish")
        if query then
            local id = query
            query = nil
            if id ~= flask or not timeout then event("COMMODITY_SEARCH_RESULTS_UPDATED", id) end
        else
            local timer = table.remove(pending, 1)
            if not timer.cancelled then
                clock = clock + timer.delay
                timer.callback()
            end
        end
    end
    local lines = {}
    for _, row in ipairs(rows) do
        if row.visible then lines[#lines + 1] = row.line1.text .. " " .. row.line2.text end
    end
    return (table.concat(lines, "\n"):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""))
end

book = { {10000, 1}, {11000, 9}, {15000, 4} }
local result = scan()
assert(result:find("[THIN GAP +31%]", 1, true) and result:find("10g 90s 0c", 1, true), result)
local snapshot = ForeverFlipAlertDB.analystSnapshot
local gap = snapshot.alerts[1]
assert(snapshot.priced == 1 and snapshot.timeouts == 0 and snapshot.realm == "Test Realm")
assert(gap.signal == "GAP_13510" and gap.quantity == 10)
assert(gap.capitalCopper == 109000 and gap.projectedProfitCopper == 33500)
assert(not gap.summary:find("|c", 1, true))
SlashCmdList.FOREVERFLIPALERT("smelt")
event("AUCTION_HOUSE_CLOSED")
assert(ForeverFlipAlertDB.analystSnapshot == snapshot, "interrupted scan overwrote analyst data")
query, pending = nil, {}
event("AUCTION_HOUSE_SHOW")
timeout = true
assert(scan() == "", "a timed-out flask retained the previous alert")
assert(#ForeverFlipAlertDB.analystSnapshot.alerts == 0 and ForeverFlipAlertDB.analystSnapshot.timeouts == 1)
timeout = false
cash = 320000
assert(not scan():find("THIN GAP", 1, true), "8g budget cannot clear a 10g 90s shelf")
cash = 1000000
recent = 8000
result = scan()
assert(result:find("FALLING KNIFE", 1, true) and not result:find("THIN GAP", 1, true), result)
recent = 12000
-- With a 5% fee, clearing this affordable shelf costs more than the projected proceeds.
book = { {10000, 1}, {11400, 9}, {11501, 4} }
assert(not scan():find("THIN GAP", 1, true), "loss-making reset was recommended")
print("Passed 5 auction scan replays")
