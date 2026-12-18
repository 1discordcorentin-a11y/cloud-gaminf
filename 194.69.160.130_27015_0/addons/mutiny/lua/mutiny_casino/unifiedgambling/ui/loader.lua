-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/unifiedgambling/ui/loader.lua
local Games = UnifiedGambling.Games or {}
UnifiedGambling.Games = Games
Games.Requests = Games.Requests or {}
Games.Sequence = Games.Sequence or 0
Games.Revision = Games.Revision or 0

local IsValid, istable, isstring, SysTime = IsValid, istable, isstring, SysTime
local PLANES = "^https://planes%.mty%.gg/([%w_%-]+)/"
local FAILED = "This game failed to load."
local REQUEST_CAP, MODULE_IDLE = 30, 30

local function currency()
    local wallet = UnifiedGambling.Wallet
    return wallet and wallet.Mode and wallet.Mode() == "credits" and "credits" or "cash"
end

function Games.Entry(id)
    for _, game in ipairs(UnifiedGambling.Config.Games or {}) do
        if game.id == id then return game end
    end
end

function Games.RequestCatalog()
    net.Start("UnifiedGambling.Games.Catalog")
    net.SendToServer()
end

net.Receive("UnifiedGambling.Games.Catalog", function()
    local revision = net.ReadUInt(32)
    local size = net.ReadUInt(16)
    local rows = util.JSONToTable(util.Decompress(net.ReadData(size)) or "")
    if not istable(rows) then return end
    local maxWin = UnifiedGambling.UI.MaxWinX
    for _, row in ipairs(rows) do
        local c = istable(row.color) and row.color or {}
        row.color = Color(tonumber(c.r) or 255, tonumber(c.g) or 255, tonumber(c.b) or 255)
        row.enabled = row.enabled == true
        if tonumber(row.maxWinX) then maxWin[row.id] = row.maxWinX end
    end
    UnifiedGambling.Config.Games = rows
    Games.Revision = revision
    hook.Run("UnifiedGambling.CatalogUpdated", rows, revision)
end)

local function expire()
    local now = SysTime()
    for request, pending in pairs(Games.Requests) do
        if now - pending.at > REQUEST_CAP then
            Games.Requests[request] = nil
            pending.callback(nil, "timeout", FAILED)
        end
    end
end

function Games.Open(id, callback, wallet)
    expire()
    Games.Sequence = Games.Sequence % 4294967295 + 1
    local request = Games.Sequence
    Games.Requests[request] = {id = id, callback = callback, at = SysTime()}
    net.Start("UnifiedGambling.Games.Open")
        net.WriteUInt(request, 32)
        net.WriteString(id)
        net.WriteUInt((wallet or currency()) == "credits" and 2 or 1, 2)
    net.SendToServer()
    timer.Create("UnifiedGambling.Games.Expire", REQUEST_CAP + 1, 1, expire)
    return request
end

net.Receive("UnifiedGambling.Games.Open", function()
    local request = net.ReadUInt(32)
    local pending = Games.Requests[request]
    if not pending then return end
    Games.Requests[request] = nil
    if not net.ReadBool() then
        local reason, message = net.ReadString(), net.ReadString()
        pending.callback(nil, reason, message)
        return
    end
    local size = net.ReadUInt(16)
    local desc = util.JSONToTable(util.Decompress(net.ReadData(size)) or "")
    if not istable(desc) or desc.id ~= pending.id or not isstring(desc.panel) or not istable(desc.currencies) then
        pending.callback(nil, "load", FAILED)
        return
    end
    local view = desc.currencies[desc.currency]
    local page = istable(view) and istable(view.page) and view.page.url
    if isstring(desc.launch) and isstring(page) and page:match(PLANES) then UnifiedGambling.Gate.Prime(page:match(PLANES), desc.launch) end
    local settled = false
    local function finish(ok)
        if settled then return end
        settled = true
        if ok then pending.callback(desc) else pending.callback(nil, "load", FAILED) end
    end
    local watch, name, lastN, lastAt = {"casino.bridge", desc.module}, "UnifiedGambling.Games.Module." .. request, -1, SysTime()
    timer.Create(name, 1, 0, function()
        if settled then return timer.Remove(name) end
        local C = MutinyDelivery.client
        local n = 0
        for _, id in ipairs(watch) do
            local r = C and C.rx[id]
            if r then n = n + r.n end
        end
        if n ~= lastN then lastN, lastAt = n, SysTime() end
        if SysTime() - lastAt > MODULE_IDLE then finish(false) end
    end)
    MutinyDelivery.Require("casino.bridge", function()
        if not desc.module then return finish(true) end
        MutinyDelivery.Require(desc.module, function() finish(true) end)
    end)
end)

function Games.Create(id, parent, callback)
    return Games.Open(id, function(desc, reason, message)
        if not IsValid(parent) then return end
        if not desc then return callback(nil, nil, reason, message) end
        if not vgui.GetControlTable(desc.panel) then return callback(nil, nil, "load", FAILED) end
        local panel = vgui.Create(desc.panel, parent)
        panel.Game = desc
        if panel.SetGame then panel:SetGame(desc) end
        callback(panel, desc)
    end)
end

hook.Add("InitPostEntity", "UnifiedGambling.Catalog", Games.RequestCatalog)
if IsValid(LocalPlayer()) then Games.RequestCatalog() end

