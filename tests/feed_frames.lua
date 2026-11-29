-- Emit one cycle of screen-cell values from the production encoder for the Python replay.
local bits, tick = {}, nil
local noop = function() end
local frame = { SetSize = noop, SetPoint = noop, SetFrameStrata = noop, Show = noop }
frame.CreateTexture = function()
    local i = #bits + 1
    bits[i] = 0
    return {SetSize = noop, SetPoint = noop, SetColorTexture = function(_, value) bits[i] = value end}
end
CreateFrame = function() return frame end
C_Timer = { NewTicker = function(_, callback) tick = callback; return {} end }
dofile("ForeverFlipAlert/AnalystFeed.lua")
ForeverFlipAlertFeed.Publish({
    completedAt = "2026-11-29T12:00:00Z", realm = "Realm", faction = "Horde", bagGoldCopper = 450000,
    priced = 1, requested = 60, timeouts = 1,
    alerts = {{signal = "GAP_13510", name = 'Flask "A"', summary = "gap", detail = "test",
               quantity = 10, capitalCopper = 109000, projectedProfitCopper = 33500}},
})
ForeverFlipAlertFeed.Toggle()
local first = table.concat(bits)
repeat
    print(table.concat(bits))
    tick()
until table.concat(bits) == first
