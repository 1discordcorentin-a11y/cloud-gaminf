-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/submodules/marketplace/shared/sh_unboxing_sync.lua
if (SERVER) then
    util.AddNetworkString("BRICKS_UNBOXING_UNIX_SYNC")

    hook.Add("BRS.Hooks.PlayerFullLoad", "BRICKS_UNBOXING_UNIX_SYNC", function(ply)
        net.Start("BRICKS_UNBOXING_UNIX_SYNC")
        net.WriteUInt(os.time(os.date("!*t")), 32)
        net.Send(ply)
    end)
else
    local base, receivedAt = 0, 0
    BRICKS_SERVER.UNBOXING.ServerUnix = 0

    net.Receive("BRICKS_UNBOXING_UNIX_SYNC", function()
        base, receivedAt = net.ReadUInt(32), RealTime()
        BRICKS_SERVER.UNBOXING.ServerUnix = base
    end)

    timer.Create("BRICKS_UNBOXING_UNIX_SYNC_TICK", 1, 0, function()
        if (base > 0) then
            BRICKS_SERVER.UNBOXING.ServerUnix = base + math.floor(RealTime() - receivedAt)
        end
    end)
end

