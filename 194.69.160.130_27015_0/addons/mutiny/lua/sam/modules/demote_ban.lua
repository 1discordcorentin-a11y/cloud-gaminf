-- oink.industries
-- lua source: addons/mutiny/lua/sam/modules/demote_ban.lua
local sam = sam

if (SERVER) then

    local SQL = sam.SQL

    SQL.FQuery([[
        CREATE TABLE IF NOT EXISTS `sam_demote_bans`(
            `id` INT PRIMARY KEY {1f},
            `steamid` VARCHAR(32),
            `reason` VARCHAR(255),
            `admin` VARCHAR(32),
            `unban_date` INT UNSIGNED
        )
    ]], {SQL.IsMySQL() and "AUTO_INCREMENT" or ""})

    local set_cached, get_cached do
        local cached_bans = {}
        function set_cached(k, v)
            cached_bans[k] = v
        end
        function get_cached(k)
            return cached_bans[k]
        end
        timer.Create("SAM.ClearCachedDemoteBans", 60 * 2.5, 0, function()
            table.Empty(cached_bans)
        end)
    end

    function sam.player.demote_ban(ply, length, reason, admin_steamid)

        if sam.type(ply) ~= "Player" or not ply:IsValid() then
            error("invalid player")
        end

        if ply.sam_is_demote_banned then return end

        local unban_date
        if not sam.isnumber(length) or length <= 0 then
            unban_date = 0
        else
            unban_date = (math.min(length, 31536000) * 60) + os.time()
        end

        if not sam.isstring(reason) then
            reason = DEFAULT_REASON
        end

        if not sam.is_steamid(admin_steamid) then
            admin_steamid = "Console"
        end

        local steamid = ply:SteamID()

        SQL.FQuery([[
            INSERT INTO
                `sam_demote_bans`(
                    `steamid`,
                    `reason`,
                    `admin`,
                    `unban_date`
                )
            VALUES
                ({1}, {2}, {3}, {4})
        ]], {steamid, reason, admin_steamid, unban_date})

        ply.sam_is_demote_banned = true
        set_cached(steamid, nil)
    end

    local check_for_demote_unban = function(steamid, ban_data, callback)
        local to_return = ban_data

        local unban_date = tonumber(ban_data.unban_date)
        if unban_date ~= 0 and os.time() >= unban_date then
            to_return = false
            sam.player.demote_unban(steamid)
        end

        if callback then
            callback(to_return, steamid)
        else
            return to_return
        end
    end

    do
        local query_callback = function(data, arguments)
            local steamid, callback = arguments[1], arguments[2]
            if data then
                set_cached(steamid, data)
                check_for_demote_unban(steamid, data, callback)
            else
                set_cached(steamid, false)
                callback(false, steamid)
            end
        end

        function sam.player.is_demote_banned(steamid, callback)
            sam.is_steamid(steamid, true)

            local ban_data = get_cached(steamid)
            if ban_data then
                check_for_demote_unban(steamid, ban_data, callback)
            elseif ban_data == false then
                callback(false, steamid)
            else
                local query = [[
                    SELECT
                        `sam_demote_bans`.`steamid`,
                        `sam_demote_bans`.`reason`,
                        `sam_demote_bans`.`admin`,
                        `sam_demote_bans`.`unban_date`,
                        IFNULL(`sam_players`.`name`, '') AS `admin_name`
                    FROM
                        `sam_demote_bans`
                    LEFT OUTER JOIN
                        `sam_players`
                    ON
                        `sam_demote_bans`.`admin` = `sam_players`.`steamid`
                    WHERE
                        `sam_demote_bans`.`steamid` = ]] .. SQL.Escape(steamid)

                SQL.Query(query, query_callback, true, {steamid, callback})
            end
        end
    end

    function sam.player.demote_unban(steamid, admin)
        sam.is_steamid(steamid, true)

        if not sam.is_steamid(admin) then
            admin = "Console"
        end

        SQL.FQuery([[
            DELETE FROM
                `sam_demote_bans`
            WHERE
                `steamid` = {1}
        ]], {steamid})

        set_cached(steamid, false)

        local ply = player.GetBySteamID(steamid)
        if (ply) then
            ply.sam_is_demote_banned = false
        end
    end

    local unsecure_steamids = {}

    local unban_date, reason

    local bannedCallback = function(ban_data, steamid)
        local ply = player.GetBySteamID(steamid)

        if (not ban_data) then
            ply:sam_send_message("Your demote-ban has expired, {S Green}.", {S = "you can now use /demote again"})
            return
        end

        unban_date = tonumber(ban_data.unban_date)
        unban_date = unban_date == 0 and "never" or sam.format_length((unban_date - os.time()) / 60)

        reason = ban_data.reason

        ply:sam_send_message("You are demote-banned. Reason: {S Red}.\nYour ban will expire in {S1 Green}.", {
            S = reason,
            S1 = unban_date
        })

        return
    end

    hook.Add("canDemote", "SAM.CanPlayerDemote", function(ply)

        if (ply.sam_is_demote_banned == true) then
            sam.player.is_demote_banned(ply:SteamID(), bannedCallback)
            return false, "You are demote-banned!"
        end

        if (unsecure_steamids[ply:SteamID()]) then
            return false, "Please try again in a minute or contact an admin!"
        end

    end)

    gameevent.Listen("player_connect")
    hook.Add("player_connect", "SAM.DemoteBanSecure", function(data)
        local steamid = data.networkid
        if data.bot == 0 and not unsecure_steamids[steamid] then
            unsecure_steamids[steamid] = true
        end
    end)

    local demoteQueryCallback = function(ban_data, steamid)
        local ply = player.GetBySteamID(steamid)

        if (ban_data) then
            ply.sam_is_demote_banned = true
        end

        unsecure_steamids[steamid] = nil
    end

    hook.Add("PlayerAuthed", "SAM.DemoteBanSecure", function(ply, sid, uid)
        sam.player.is_demote_banned(sid, demoteQueryCallback)
    end)

end

sam.command.new("demoteban")
    :SetPermission("demoteBan", "admin")
    :SetCategory("DarkRP")
    :Help("Ban a player from using the /demote command.")
    :GetRestArgs(true)

    :AddArg("player", { single_target = true })
    :AddArg("length", { optional = true, default = 0 })
    :AddArg("text", { hint = "reason", optional = true, default = sam.language.get("default_reason") })

    :OnExecute(function(ply, targets, length, reason)

        local target = targets[1]

        target:sam_demote_ban(length, reason, ply:SteamID())

        sam.player.send_message(nil, "{A} demote-banned {T} for {V} ({V_2}).", {
            A = ply, T = target:Name(), V = sam.format_length(length), V_2 = reason
        })

    end)
:End()

sam.command.new("demoteunban")
    :SetPermission("unban", "admin")

    :AddArg("player", {single_target = true})

    :Help("Demote-unban a player.")

    :OnExecute(function(ply, targets)
        local target = targets[1]

        sam.player.demote_unban(target:SteamID(), ply:SteamID())

        sam.player.send_message(nil, "{A} demote-unbanned {T}.", {
            A = ply, T = target:Name()
        })
    end)
:End()

sam.command.new("demoteunbanid")
    :SetPermission("unban", "admin")

    :AddArg("steamid", {allow_higher_target = true})

    :Help("Demote-unban a SteamID.")

    :OnExecute(function(ply, steamid)
        sam.player.demote_unban(steamid, ply:SteamID())

        sam.player.send_message(nil, "{A} demote-unbanned {T}.", {
            A = ply, T = steamid
        })
    end)
:End()
