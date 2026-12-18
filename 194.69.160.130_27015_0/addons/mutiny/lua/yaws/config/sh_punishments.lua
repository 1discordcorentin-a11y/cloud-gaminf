-- oink.industries
-- lua source: addons/mutiny/lua/yaws/config/sh_punishments.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

YAWS.Punishments.Types = YAWS.Punishments.Types or {}

YAWS.Punishments.Types['ban'] = {
    name = "Ban",
    description = "Ban a player from the server.",
    params = {
        ['duration'] = {
            name = "Duration",
            description = "How long the ban should last in days.",
            type = "number",
            default = "1"
        },
        ['reason'] = {
            name = "Reason",
            description = "The reason the target gets banned.",
            type = "string",
            default = "You reached the warning limit."
        },
    },

    action = function(admin, targetSteamID, params)
        if(ulx) then
            ulx.banid(admin, util.SteamIDFrom64(targetSteamID), (params.duration * 24) * 60, params.reason)
            return true
        end
        if(sam) then

            RunConsoleCommand("sam", "banid", targetSteamID, (params.duration * 24) * 60, params.reason)
            return true
        end
        if(xAdmin) then
            local args = {
                targetSteamID,
                (params.duration * 24) * 60
            }
            local reason = string.Explode(params.reason, " ")
            for k, v in pairs(reason) do
                table.insert(args, v)
            end

            xAdmin.Commands['ban'].func(admin, args)
            return true
        end

        return false, "Could not find a supported admin system to ban with."
    end
}

YAWS.Punishments.Types['kick'] = {
    name = "Kick",
    description = "Kicks a player from the server if they are online.",
    params = {
        ['reason'] = {
            name = "Reason",
            description = "The reason the target gets kicked.",
            type = "string",
            default = "You reached the warning limit."
        },
    },

    action = function(admin, targetSteamID, params)

        local ply = player.GetBySteamID64(targetSteamID)
        if(!ply) then return false,"Player is not online." end

        ply:Kick(params.reason)
        return true
    end
}

YAWS.Punishments.Types['jail'] = {
    name = "Jail",
    description = "Jails a player on the server.",
    params = {
        ['duration'] = {
            name = "Duration",
            description = "How long they should be jailed in minutes.",
            type = "number",
            default = "1"
        },
    },

    action = function(admin, targetSteamID, params)
        local ply = player.GetBySteamID64(targetSteamID)
        if(!ply) then return false,"Player is not online." end

        if(ulx) then
            ulx.jail(admin, {ply}, params['duration'] * 60, false)
            YAWS.Language.SendRawMessage(ply, "Due to your actions you have been jailed.")
            return true
        end
        if(sam) then

            RunConsoleCommand("sam", "jail", targetSteamID, params.duration)
            YAWS.Language.SendRawMessage(ply, "Due to your actions you have been jailed.")
            return true
        end

        return false, "Could not find a supported admin system to jail with."
    end
}

YAWS.Punishments.Types['usergroup'] = {
    name = "Usergroup Change",
    description = "Changes the players usergroup.",
    params = {
        ['group'] = {
            name = "Usergroup",
            description = "The name of the usergroup. Case sensitive.",
            type = "string",
            default = "user"
        },
    },

    action = function(admin, targetSteamID, params)
        if(!CAMI) then
            return false, "The Usergroup punishment requires CAMI. Get a competently made admin mod retard."
        end
        CAMI.SignalSteamIDUserGroupChanged(util.SteamIDFrom64(targetSteamID), "", params['group'], "yaws_usergroup_punishment")
        YAWS.Language.SendRawMessage(player, "Due to your actions your usergroup has been changed to " .. params.group .. ".")

        if(ulx) then
            if(ULib.VERSION < 2.80) then

                return false, "ULIb versions below 2.80 do not support the CAMI functions to use the usergroup punishment. Please update your ULIb to 2.80 or greater."
            end
        end

        return true
    end
}

hook.Add("Initialize", "yaws.punishmentsconfig.gamemodecheck", function()

    if(DarkRP) then
        YAWS.Punishments.Types['drp_money'] = {
            name = "DarkRP Money",
            description = "Charges the user money.",
            params = {
                ['amount'] = {
                    name = "Amount",
                    description = "The amount of money to charge.",
                    type = "number",
                    default = 500
                },
            },

            action = function(admin, targetSteamID, params)
                if(!DarkRP) then
                    return false,"DarkRP is not installed!"
                end

                local ply = player.GetBySteamID64(targetSteamID)
                if(!ply) then return false,"Player is not online." end
                ply:addMoney(params.amount * -1, "YAWS Warning Fine")
                YAWS.Language.SendRawMessage(ply, "Due to your actions you have been charged " .. string.Comma(params.amount) .. ".")

                return true
            end
        }
    end
end)
