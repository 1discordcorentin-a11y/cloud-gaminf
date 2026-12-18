-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/unifiedgambling/networking/client.lua
UnifiedGambling.PlayerCounts = UnifiedGambling.PlayerCounts or {}

UnifiedGambling.Notify = UnifiedGambling.Notify or function(message, kind, duration, color)
    print("[UnifiedGambling] " .. tostring(message))
end

local HUB_MODULES = {"casino.hub.data", "casino.hub.parts", "casino.hub.toggle", "casino.hub.historyrow", "casino.hub.plinkorow", "casino.hub.deposit", "casino.hub.withdraw", "casino.hub.credithistory", "casino.hub.rakeback", "casino.hub.lobby", "casino.hub.board", "casino.hub.history", "casino.hub"}
local OPEN_TIMEOUT = 20
local pendingId, waitingSince

local function requireHub(index, done)
    local id = HUB_MODULES[index]
    if not id then return done() end
    MutinyDelivery.Require(id, function() requireHub(index + 1, done) end)
end

local function stalled()
    if not waitingSince then return end
    waitingSince, pendingId = nil, nil
    UnifiedGambling.Notify("The casino is still loading. Try again in a moment.", "error", 5)
end

function UnifiedGambling.OpenMenu(gameId)
    pendingId = gameId or ""
    if waitingSince and SysTime() - waitingSince < OPEN_TIMEOUT then return end
    waitingSince = SysTime()
    timer.Create("UnifiedGambling.HubOpen", OPEN_TIMEOUT, 1, stalled)
    requireHub(1, function()
        timer.Remove("UnifiedGambling.HubOpen")
        waitingSince = nil
        local id = pendingId
        pendingId = nil
        local hub = UnifiedGambling.Hub
        if id and hub and hub.Open then hub.Open(id) end
    end)
end

net.Receive("UnifiedGambling.OpenMenu", function()
    UnifiedGambling.OpenMenu(net.ReadString())
end)

net.Receive("UnifiedGambling.PlayerCounts", function()
    local nextCounts = {}
    for _ = 1, net.ReadUInt(8) do
        local gameId = net.ReadString()
        nextCounts[gameId] = net.ReadUInt(8)
    end
    UnifiedGambling.PlayerCounts = nextCounts
    hook.Run("UnifiedGambling.PlayerCountsUpdated", nextCounts)
end)

net.Receive("UnifiedGambling.Notify", function()
    local message = net.ReadString()
    local kind = net.ReadString()
    local duration = net.ReadFloat()
    local color
    if net.ReadBool() then
        color = Color(net.ReadUInt(8), net.ReadUInt(8), net.ReadUInt(8), net.ReadUInt(8))
    end
    if UnifiedGambling.Notify then
        UnifiedGambling.Notify(message, kind, duration, color)
    end
end)

function UnifiedGambling.NotifyGameChange(gameId)
    net.Start("UnifiedGambling.MenuOpened")
        net.WriteString(gameId)
    net.SendToServer()
end

function UnifiedGambling.NotifyMenuClosed()
    net.Start("UnifiedGambling.MenuClosed")
    net.SendToServer()
end

function UnifiedGambling.NotifyStandaloneMenuOpened(gameId)
    net.Start("UnifiedGambling.StandaloneMenuOpened")
        net.WriteString(gameId or "")
    net.SendToServer()
end

function UnifiedGambling.NotifyStandaloneMenuClosed(gameId)
    net.Start("UnifiedGambling.StandaloneMenuClosed")
        net.WriteString(gameId or "")
    net.SendToServer()
end

concommand.Add("xenin_gambling", function(ply, cmd, args)
    UnifiedGambling.OpenMenu(args and args[1] or "")
end)

