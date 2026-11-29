-- Optional visible scan feed. The companion samples the 32-by-16 black/white cells.
local cols, rows, chunkSize = 32, 16, 48
local panel, cells, ticker, payload, serial, page = nil, {}, nil, "", "", 0

local function quote(value)
    return '"' .. tostring(value or ""):gsub('[%z\1-\31\\"]', function(c)
        if c == '"' or c == '\\' then return '\\' .. c end
        return string.format("\\u%04x", string.byte(c))
    end) .. '"'
end

local function encode(snapshot)
    local alerts = {}
    for i, a in ipairs(snapshot.alerts) do
        alerts[i] = string.format('{"signal":%s,"name":%s,"summary":%s,"detail":%s',
            quote(a.signal), quote(a.name), quote(a.summary), quote(a.detail))
        for _, key in ipairs({"quantity", "capitalCopper", "projectedProfitCopper"}) do
            if a[key] then alerts[i] = alerts[i] .. string.format(',"%s":%.0f', key, a[key]) end
        end
        alerts[i] = alerts[i] .. "}"
    end
    return string.format('{"version":1,"completedAt":%s,"realm":%s,"faction":%s,"bagGoldCopper":%.0f,"priced":%d,"requested":%d,"timeouts":%d,"alerts":[%s]}',
        quote(snapshot.completedAt), quote(snapshot.realm), quote(snapshot.faction), snapshot.bagGoldCopper,
        snapshot.priced, snapshot.requested, snapshot.timeouts, table.concat(alerts, ","))
end

local function u16(n) return string.char(math.floor(n / 256), n % 256) end
local function adler(data)
    local a, b = 1, 0
    for i = 1, #data do
        a = (a + data:byte(i)) % 65521
        b = (a + b) % 65521
    end
    return u16(b) .. u16(a)
end

local function draw()
    if #payload == 0 then return end
    local count = math.ceil(#payload / chunkSize)
    local part = payload:sub(page * chunkSize + 1, (page + 1) * chunkSize)
    local data = "FFA" .. serial .. u16(page) .. u16(count) .. string.char(#part) .. part
    local packet = data .. adler(data)
    for i = 1, cols * rows / 8 do
        local byte = packet:byte(i) or 0
        for j = 1, 8 do
            local bit = math.floor(byte / 2 ^ (8 - j)) % 2
            cells[(i - 1) * 8 + j]:SetColorTexture(bit, bit, bit, 1)
        end
    end
    page = (page + 1) % count
end

local function publish(snapshot)
    payload = encode(snapshot)
    serial, page = adler(payload), 0
    if ticker then draw() end
end

local function toggle()
    if ticker then
        ticker:Cancel()
        ticker = nil
        panel:Hide()
        print("[FFA] Analyst feed off.")
        return
    end
    if not panel then
        panel = CreateFrame("Frame", nil, UIParent)
        panel:SetSize(cols * 5, rows * 5)
        panel:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 12, -12)
        panel:SetFrameStrata("DIALOG")
        for i = 0, cols * rows - 1 do
            local t = panel:CreateTexture(nil, "ARTWORK")
            t:SetSize(5, 5)
            t:SetPoint("TOPLEFT", panel, "TOPLEFT", i % cols * 5, -math.floor(i / cols) * 5)
            t:SetColorTexture(0, 0, 0, 1)
            cells[i + 1] = t
        end
    end
    panel:Show()
    draw()
    ticker = C_Timer.NewTicker(0.25, draw)
    print("[FFA] Analyst feed on. Complete a Full scan. Align the desktop reader with the entire black/white panel.")
end

ForeverFlipAlertFeed = { Publish = publish, Toggle = toggle }
