-- oink.industries
-- lua source: addons/mutiny/lua/sam/modules/tradeban.lua
local sam = sam

if (SERVER) then

    local SQL = sam.SQL

    SQL.FQuery([[
        CREATE TABLE IF NOT EXISTS `sam_trade_bans`(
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
        timer.Create("SAM.ClearCachedTradeBans", 60 * 2.5, 0, function()
            table.Empty(cached_bans)
        end)
    end

    function sam.player.trade_ban(ply, length, reason, admin_steamid)

        if sam.type(ply) ~= "Player" or not ply:IsValid() then
            error("invalid player")
        end

        if ply.sam_is_trade_banned then return end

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

        ply:setDarkRPVar("tradebanned", true)

        SQL.FQuery([[
            INSERT INTO
                `sam_trade_bans`(
                    `steamid`,
                    `reason`,
                    `admin`,
                    `unban_date`
                )
            VALUES
                ({1}, {2}, {3}, {4})
        ]], {steamid, reason, admin_steamid, unban_date})

        ply.sam_is_trade_banned = true
        set_cached(steamid, nil)
    end

    local check_for_trade_unban = function(steamid, ban_data, callback)
        local to_return = ban_data

        local unban_date = tonumber(ban_data.unban_date)
        if unban_date ~= 0 and os.time() >= unban_date then
            to_return = false
            sam.player.trade_unban(steamid)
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
                check_for_trade_unban(steamid, data, callback)
            else
                set_cached(steamid, false)
                callback(false, steamid)
            end
        end

        function sam.player.is_trade_banned(steamid, callback)
            sam.is_steamid(steamid, true)

            local ban_data = get_cached(steamid)
            if ban_data then
                check_for_trade_unban(steamid, ban_data, callback)
            elseif ban_data == false then
                callback(false, steamid)
            else
                local query = [[
                    SELECT
                        `sam_trade_bans`.`steamid`,
                        `sam_trade_bans`.`reason`,
                        `sam_trade_bans`.`admin`,
                        `sam_trade_bans`.`unban_date`,
                        IFNULL(`sam_players`.`name`, '') AS `admin_name`
                    FROM
                        `sam_trade_bans`
                    LEFT OUTER JOIN
                        `sam_players`
                    ON
                        `sam_trade_bans`.`admin` = `sam_players`.`steamid`
                    WHERE
                        `sam_trade_bans`.`steamid` = ]] .. SQL.Escape(steamid)

                SQL.Query(query, query_callback, true, {steamid, callback})
            end
        end
    end

    function sam.player.trade_unban(steamid, admin)
        sam.is_steamid(steamid, true)

        if not sam.is_steamid(admin) then
            admin = "Console"
        end

        SQL.FQuery([[
            DELETE FROM
                `sam_trade_bans`
            WHERE
                `steamid` = {1}
        ]], {steamid})

        set_cached(steamid, false)

        local ply = player.GetBySteamID(steamid)
        if (ply) then
            ply.sam_is_trade_banned = false
            ply:setDarkRPVar("tradebanned", false)
        end
    end
    local unsecure_steamids = {}

    local unban_date, reason

    local bannedCallback = function(ban_data, steamid)
        local ply = player.GetBySteamID(steamid)

        if (not ban_data) then
            ply:sam_send_message("Your trade-ban has expired, {S Green}.", {S = "you can now trade again"})
            return
        end

        unban_date = tonumber(ban_data.unban_date)
        unban_date = unban_date == 0 and "never" or sam.format_length((unban_date - os.time()) / 60)

        reason = ban_data.reason

        ply:sam_send_message("You are trade-banned. Reason: {S Red}.\nYour ban will expire in {S1 Green}.", {
            S = reason,
            S1 = unban_date
        })

        return
    end

    gameevent.Listen("player_connect")
    hook.Add("player_connect", "SAM.TradeBanSecure", function(data)
        local steamid = data.networkid
        if data.bot == 0 and not unsecure_steamids[steamid] then
            unsecure_steamids[steamid] = true
        end
    end)

    local tradeQueryCallback = function(ban_data, steamid)
        unsecure_steamids[steamid] = nil

        local ply = player.GetBySteamID(steamid)
        if (not ply) then return end

        if (ban_data) then
            ply.sam_is_trade_banned = true
            ply:setDarkRPVar("tradebanned", true)
        else
            ply:setDarkRPVar("tradebanned", false)
        end
    end

    hook.Add("PlayerAuthed", "SAM.TradeBanSecure", function(ply, sid, uid)
        sam.player.is_trade_banned(sid, tradeQueryCallback)
    end)

end

sam.command.new("tradeban")
    :SetPermission("tradeBan", "admin")
    :SetCategory("DarkRP")
    :Help("Ban a player from Trading.")
    :GetRestArgs(true)

    :AddArg("player", { single_target = true })
    :AddArg("length", { optional = true, default = 0 })
    :AddArg("text", { hint = "reason", optional = true, default = sam.language.get("default_reason") })

    :OnExecute(function(ply, targets, length, reason)

        local target = targets[1]

        target:sam_trade_ban(length, reason, ply:SteamID())

        sam.player.send_message(nil, "{A} trade-banned {T} for {V} ({V_2}).", {
            A = ply, T = target:Name(), V = sam.format_length(length), V_2 = reason
        })

    end)
:End()

sam.command.new("tradeunban")
    :SetPermission("unban", "admin")

    :AddArg("player", {single_target = true})

    :Help("Trade-unban a player.")

    :OnExecute(function(ply, targets)
        local target = targets[1]

        sam.player.trade_unban(target:SteamID(), ply:SteamID())

        sam.player.send_message(nil, "{A} trade-unbanned {T}.", {
            A = ply, T = target:Name()
        })
    end)
:End()

sam.command.new("tradeunbanid")
    :SetPermission("unban", "admin")

    :AddArg("steamid", {allow_higher_target = true})

    :Help("trade-unban a SteamID.")

    :OnExecute(function(ply, steamid)
        sam.player.trade_unban(steamid, ply:SteamID())

        sam.player.send_message(nil, "{A} trade-unbanned {T}.", {
            A = ply, T = steamid
        })
    end)
:End()
