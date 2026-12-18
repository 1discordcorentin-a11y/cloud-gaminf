-- oink.industries
-- lua source: addons/mutiny/lua/sam/modules/sitcount.lua
local sam, command = sam, sam.command

command.new("sitcount")
    :SetPermission("sitcount", "admin")

    :AddArg("player", {single_target = true, hint = "staff member"})

    :Help("Get the number of closed cases for a staff member.")

    :SetCategory("Utility")

    :OnExecute(function(ply, targets)
        if (CLIENT) then return end

        local target = targets[1]

        MutinyReports.SitCount(target:SteamID64(), function(count)
            sam.player.send_message(ply, "{T} has closed {V} cases.", {
                T = target:Name(), V = count
            })
        end)
    end)
:End()

command.new("sitcountid")
    :SetPermission("sitcountid", "admin")

    :AddArg("steamid")

    :Help("Get the number of closed cases for a staff member's SteamID.")

    :SetCategory("Utility")

    :OnExecute(function(ply, sid)
        if (CLIENT) then return end

        if (sid.steamid:sub(1, 5) == "STEAM") then
            sid = util.SteamIDTo64(sid.steamid)
        else
            sid = sid.steamid
        end

        MutinyReports.SitCount(sid, function(count)
            sam.player.send_message(ply, "{T} has closed {V} cases.", {
                T = sid, V = count
            })
        end)
    end)
:End()

