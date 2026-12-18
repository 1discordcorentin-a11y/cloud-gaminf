-- oink.industries
-- lua source: addons/mutiny/lua/sam/modules/jail_cmd.lua
local sam, command, SQL = sam, sam.command, sam.SQL
local find_jail, clear_empty_jails

if (SERVER) then

    util.AddNetworkString("SAM.Jail.Metadata")

    SQL.FQuery([[
        CREATE TABLE IF NOT EXISTS `sam_jails_full`(
            `id` INT PRIMARY KEY {1f},
            `steamid` VARCHAR(32),
            `unjail_time` INT UNSIGNED,
            `jail_pos` VARCHAR(100),
            `admin` VARCHAR(32),
            `reason` VARCHAR(255),
            `online` INTEGER,
            `admin_nick` VARCHAR(255)
        )
    ]], {SQL.IsMySQL() and "AUTO_INCREMENT" or ""})

    local jails = {
        [1]  = { pos = Vector(7252.906250, 2487.287109, 12367.100586), taken = false },
        [2]  = { pos = Vector(7257.600586, 2154.017578, 12362.497070), taken = false },
        [3]  = { pos = Vector(7264.215332, 1684.411987, 12356.008789), taken = false },
        [4]  = { pos = Vector(6809.718262, 1678.006958, 12356.008789), taken = false },
        [5]  = { pos = Vector(6803.957031, 2087.018311, 12361.651367), taken = false },
        [6]  = { pos = Vector(6798.835938, 2450.586670, 12366.666992), taken = false },
        [7]  = { pos = Vector(6793.288086, 2844.452393, 12372.100586), taken = false },
        [8]  = { pos = Vector(6786.886719, 3298.912842, 12378.370117), taken = false },
        [9]  = { pos = Vector(6271.790039, 3291.657959, 12378.370117), taken = false },
        [10] = { pos = Vector(6276.911133, 2928.089600, 12373.354492), taken = false },
        [11] = { pos = Vector(6285.873047, 2291.844971, 12364.577148), taken = false },
        [12] = { pos = Vector(5770.776367, 2284.590088, 12364.577148), taken = false },
        [13] = { pos = Vector(5763.308105, 2814.793945, 12371.891602), taken = false },
        [14] = { pos = Vector(5755.199707, 3390.443848, 12379.833008), taken = false },
        [15] = { pos = Vector(5285.552734, 3383.829102, 12379.833008), taken = false },
        [16] = { pos = Vector(5293.234375, 2838.476562, 12372.309570), taken = false },
        [17] = { pos = Vector(5300.916016, 2293.124023, 12364.786133), taken = false },
    }

    local jail

    find_jail = function()
        jail = nil

        for k, v in ipairs(jails) do
            if (not v.taken) then
                jail = v
                break
            end
        end

        return jail
    end

    clear_empty_jails = function()
        for k, v in ipairs(jails) do
            if (not IsValid(v.taken)) then
                jails[k].taken = false
            end
        end
    end

end

if (CLIENT) then

    local floor, mod, format = math.floor, math.fmod, string.format

    local function formatTime(time)
        local days = floor(time / 86400)
        local hours = floor(mod(time, 86400) / 3600)
        local minutes = floor(mod(time, 3600) / 60)
        local seconds = floor(mod(time, 60))

        if (days > 0) then
            return format("%d:%02d:%02d:%02d",days,hours,minutes,seconds)
        end

        if (hours > 0) then
            return format("%d:%02d:%02d",hours,minutes,seconds)
        end

        if (minutes > 0) then
            return format("%d:%02d",minutes,seconds)
        end

        return format("%d seconds",seconds)
      end

    local ply, admin, admin_sid, reason, height
    local time = 0
    local jailed = false

    net.Receive("SAM.Jail.Metadata", function()
        admin_sid = net.ReadString()
        ply = LocalPlayer()
        if (admin_sid == "") then

            jailed = false

            admin_sid = nil
            admin = nil
            reason = nil
            time = nil

            if (timer.Exists("SAM.JailTimeLeft")) then
                timer.Remove("SAM.JailTimeLeft")
            end

            return
        end

        jailed = true

        reason = net.ReadString()
        admin =  net.ReadString()
        plyOnline = net.ReadBool()
        time = ply:getDarkRPVar("jailTime")
        time = tonumber(time)

        timer.Create("SAM.JailMetadata", 1, 0, function()
            if (not time) then return end
            time = math.Clamp(time - 1, 0, math.huge)
        end)
    end)

    local function drawJailHUD()

        ply = LocalPlayer()

        if (not IsValid(ply) or not jailed) then return end
        local ss = ScrH() / 1080
        local jailFont = "JobCreator:" .. math.Round(25 * ss)
        height = 500
        draw.SimpleText("You are jailed!", jailFont, ScrW() / 2, height, col_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        height = height+35
        if plyOnline then
        draw.SimpleText("Your Jail time must be served online.", jailFont, ScrW() / 2, height, col_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText("Your Jail time can be served offline.", jailFont, ScrW() / 2, height, col_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        height = height + 20

        if (time == 0) then
            draw.SimpleText("Your jail time is indefinite.", jailFont, ScrW() / 2, height, col_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            height = height + 20
         elseif (time > 0) then
             draw.SimpleText("You will be released in " .. formatTime(time) .. ".", jailFont, ScrW() / 2, height + 20, col_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
             height = height + 20
         end
         draw.SimpleText(string.format("Admin: %s (%s)", admin, admin_sid), jailFont, ScrW() / 2, height + 20, col_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
         height = height + 20

        if (not reason) then
            reason = ply:sam_get_nwvar("jail_reason")
        end

        if (not reason) then
        else
        draw.SimpleText("Reason: " .. reason, jailFont, ScrW() / 2, height + 20, col_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        height = height + 25

    end

    hook.Add("HUDPaint", "SAM.JailHUD", drawJailHUD)

end

do
    local jail_props = {
        Vector(0, 0, -5), Angle(90, 0, 0);
        Vector(0, 0, 97), Angle(90, 0, 0);

        Vector(21, 31, 46), Angle(0, 90, 0);
        Vector(21, -31, 46), Angle(0, 90, 0);
        Vector(-21, 31, 46), Angle(0, 90, 0);
        Vector(-21, -31, 46), Angle(0, 90, 0);

        Vector(-52, 0, 46), Angle(0, 0, 0);
        Vector(52, 0, 46), Angle(0, 0, 0)
    }

    local remove_jail = function(ply_jail_props)
        for _, jail_prop in ipairs(ply_jail_props) do
            if IsValid(jail_prop) then
                jail_prop:Remove()
            end
        end
    end

    local unjail = function(ply)
        if not IsValid(ply) then return end
        if not ply:sam_get_nwvar("jailed") then return end

        remove_jail(ply.sam_jail_props)

        ply.sam_jail_props = nil
        ply.sam_jail_pos = nil

        if (ply.sam_jail) then
            ply.sam_jail.taken = false
        end

        ply:sam_set_nwvar("jailed", nil)
        ply:setDarkRPVar("isJailed", false)
        ply.sam_jail_time_left = nil
        ply.sam_jail_admin = nil
        ply.sam_jail_reason = nil
        ply:sam_set_exclusive(nil)

        timer.Remove("SAM.Jail.Watch." .. ply:SteamID())

        SQL.FQuery([[
            DELETE FROM
                `sam_jails_full`
            WHERE
                `steamid` = {1}
        ]], {ply:SteamID()})

        net.Start("SAM.Jail.Metadata")
            net.WriteString("")
        net.Send(ply)
    end

    local return_false = function()
        return false
    end

    function jail(ply, time, admin, adminply, reason, saveSQL)
        if not IsValid(ply) then return end
        if not isnumber(time) or time < 0 then
            time = 0
        end
        ply.sam_jail_unjail_time = time == 0 and 0 or os.time() + time

        if ply:sam_get_nwvar("frozen") then
            RunConsoleCommand("sam", "unfreeze", "#" .. ply:EntIndex())
        end

        if not ply:sam_get_nwvar("jailed") or (not ply.sam_jail_props or not IsValid(ply.sam_jail_props[1])) then
            ply:ExitVehicle()
            ply:SetMoveType(MOVETYPE_WALK)

            local poss_jail = find_jail()

            ply.sam_jail = poss_jail
            ply.sam_jail_pos = poss_jail and poss_jail.pos or ply:GetPos()
            if (ply.sam_jail) then ply.sam_jail.taken = ply end

            ply:sam_set_nwvar("jailed", true)
            ply:setDarkRPVar("isJailed", true)
            ply.sam_jail_time_left = time == 0 and 0 or ply.sam_jail_unjail_time - os.time()
            ply.sam_jail_reason = reason
            ply.sam_jail_admin = admin
            ply.sam_jail_online = 0

            ply:sam_set_exclusive("in jail")

            if ply.sam_jail_props then
                for k, v in ipairs(ply.sam_jail_props) do
                    if IsValid(v) then
                        v:Remove()
                    end
                end
            end

            local ply_jail_props = {}
            for i = 1, #jail_props, 2 do
                local jail_prop = ents.Create("prop_physics")
                jail_prop:SetModel("models/props_building_details/Storefront_Template001a_Bars.mdl")
                jail_prop:SetPos(ply.sam_jail_pos + jail_props[i])
                jail_prop:SetAngles(jail_props[i + 1])
                jail_prop:SetMoveType(MOVETYPE_NONE)
                jail_prop:Spawn()
                jail_prop:GetPhysicsObject():EnableMotion(false)
                jail_prop.CanTool = return_false
                jail_prop.PhysgunPickup = return_false
                jail_prop.jailWall = true
                table.insert(ply_jail_props, jail_prop)
            end
            ply.sam_jail_props = ply_jail_props

            ply:SetPos(ply.sam_jail_pos)

        end
        ply:StripWeapons()
        ply:setDarkRPVar("jailTime", tostring(ply.sam_jail_time_left))

        net.Start("SAM.Jail.Metadata")
            net.WriteString(admin)
            net.WriteString(reason)
            net.WriteString(adminply)
            net.WriteBool(false)
        net.Send(ply)

        local steamid = ply:SteamID()

        timer.Create("SAM.Jail.Watch." .. steamid, 0.5, 0, function()
            if not IsValid(ply) then
                return timer.Remove("SAM.Jail.Watch." .. steamid)
            end

            if ply:GetPos():DistToSqr(ply.sam_jail_pos) > 4900 then
                ply:SetPos(ply.sam_jail_pos)
            end

            if not IsValid(ply.sam_jail_props[1]) then
                jail(ply, ply.sam_jail_unjail_time)
            end

            if (ply.sam_jail_unjail_time ~= 0 and os.time() > ply.sam_jail_unjail_time) then
                unjail(ply)
                RunConsoleCommand("sam", "respawn", "#" .. ply:EntIndex())
            end

            ply.sam_jail_time_left = math.Clamp(ply.sam_jail_unjail_time - os.time(), 0, math.huge)
        end)

        if (saveSQL) then

            local jailpos = {
                x = ply.sam_jail_pos.x,
                y = ply.sam_jail_pos.y,
                z = ply.sam_jail_pos.z
            }

            jailpos = util.TableToJSON(jailpos)

            SQL.FQuery([[
                INSERT INTO
                    `sam_jails_full`(
                        `steamid`,
                        `unjail_time`,
                        `jail_pos`,
                        `admin`,
                        `reason`,
                        `online`,
                        `admin_nick`
                    )
                VALUES
                    ({1}, {2}, {3}, {4}, {5}, {6}, {7})
            ]], {steamid, time == 0 and 0 or os.time() + time, jailpos, admin, reason, 0, adminply})

        end
        if time == 0 then
            unjail(ply)
            RunConsoleCommand("sam", "respawn", "#" .. ply:EntIndex())
        end
    end

    function jailonline(ply, time, admin, adminply, reason, saveSQL)
        if not IsValid(ply) then return end
        if not isnumber(time) or time < 0 then
            time = 0
        end

        ply.sam_jail_unjail_time = time == 0 and 0 or os.time() + time

        if ply:sam_get_nwvar("frozen") then
            RunConsoleCommand("sam", "unfreeze", "#" .. ply:EntIndex())
        end

        if not ply:sam_get_nwvar("jailed") or (not ply.sam_jail_props or not IsValid(ply.sam_jail_props[1])) then
            ply:ExitVehicle()
            ply:SetMoveType(MOVETYPE_WALK)
            local poss_jail = find_jail()

            ply.sam_jail = poss_jail
            ply.sam_jail_pos = poss_jail and poss_jail.pos or ply:GetPos()
            if (ply.sam_jail) then ply.sam_jail.taken = ply end

            ply:sam_set_nwvar("jailed", true)
            ply:setDarkRPVar("isJailed", true)
            ply.sam_jail_time_left = time == 0 and 0 or ply.sam_jail_unjail_time - os.time()
            ply.sam_jail_reason = reason
            ply.sam_jail_admin = admin
            ply.sam_jail_online = 1
            ply:sam_set_exclusive("in jail")

            if ply.sam_jail_props then
                for k, v in ipairs(ply.sam_jail_props) do
                    if IsValid(v) then
                        v:Remove()
                    end
                end
            end

            local ply_jail_props = {}
            for i = 1, #jail_props, 2 do
                local jail_prop = ents.Create("prop_physics")
                jail_prop:SetModel("models/props_building_details/Storefront_Template001a_Bars.mdl")
                jail_prop:SetPos(ply.sam_jail_pos + jail_props[i])
                jail_prop:SetAngles(jail_props[i + 1])
                jail_prop:SetMoveType(MOVETYPE_NONE)
                jail_prop:Spawn()
                jail_prop:GetPhysicsObject():EnableMotion(false)
                jail_prop.CanTool = return_false
                jail_prop.PhysgunPickup = return_false
                jail_prop.jailWall = true
                table.insert(ply_jail_props, jail_prop)
            end
            ply.sam_jail_props = ply_jail_props

            ply:SetPos(ply.sam_jail_pos)

        end
        ply:StripWeapons()
        ply:setDarkRPVar("jailTime", tostring(ply.sam_jail_time_left))
        net.Start("SAM.Jail.Metadata")
        net.WriteString(admin)
        net.WriteString(reason)
        net.WriteString(adminply)
        net.WriteBool(true)
    net.Send(ply)

        local steamid = ply:SteamID()

        timer.Create("SAM.Jail.Watch." .. steamid, 1, 0, function()
            if not IsValid(ply) then
                return timer.Remove("SAM.Jail.Watch." .. steamid)
            end

            if ply:GetPos():DistToSqr(ply.sam_jail_pos) > 4900 then
                ply:SetPos(ply.sam_jail_pos)
            end

            if not IsValid(ply.sam_jail_props[1]) then
                jail(ply, ply.sam_jail_unjail_time)
            end

            if (ply.sam_jail_unjail_time ~= 0 and os.time() > ply.sam_jail_unjail_time) then
                unjail(ply)
                RunConsoleCommand("sam", "respawn", "#" .. ply:EntIndex())
            end
            ply.sam_jail_time_left = math.Clamp(ply.sam_jail_unjail_time - os.time(), 0, math.huge)
        end)

        if (saveSQL) then

            local jailpos = {
                x = ply.sam_jail_pos.x,
                y = ply.sam_jail_pos.y,
                z = ply.sam_jail_pos.z
            }

            jailpos = util.TableToJSON(jailpos)

            SQL.FQuery([[
                INSERT INTO
                    `sam_jails_full`(
                        `steamid`,
                        `unjail_time`,
                        `jail_pos`,
                        `admin`,
                        `reason`,
                        `online`,
                        `admin_nick`
                    )
                VALUES
                    ({1}, {2}, {3}, {4}, {5}, {6}, {7})
            ]], {steamid, time == 0 and 0 or os.time() + time, jailpos, admin, reason, 1, adminply})

        end
        if time == 0 then
            unjail(ply)
            RunConsoleCommand("sam", "respawn", "#" .. ply:EntIndex())
        end
    end

    local function jailcmd(ply, targets, length, reason)
        for i = 1, #targets do
            jail(targets[i], length * 60, ply:SteamID(), ply:Nick(), reason, true)
        end

        sam.player.send_message(nil, "jail", {
            A = ply, T = targets, V = sam.format_length(length), V_2 = reason
        })
    end

    local function jailcmdonline(ply, targets, length, reason)
        for i = 1, #targets do
            jailonline(targets[i], length * 60, ply:SteamID(), ply:Nick(), reason, true)
        end

        sam.player.send_message(nil, "jail", {
            A = ply, T = targets, V = sam.format_length(length), V_2 = reason
        })
    end

    command.new("jail")
        :SetPermission("jail", "admin")

        :AddArg("player")
        :AddArg("length", {optional = true, default = 0, min = 0})
        :AddArg("text", {hint = "reason", optional = true, default = sam.language.get("default_reason")})

        :GetRestArgs()

        :Help("jail_help")

        :OnExecute(jailcmd)
    :End()

    command.new("jailonline")
    :SetPermission("jailonline", "admin")

    :AddArg("player")
    :AddArg("length", {optional = true, default = 0, min = 0})
    :AddArg("text", {hint = "reason", optional = true, default = sam.language.get("default_reason")})

    :GetRestArgs()

    :Help("jail_help")

    :OnExecute(jailcmdonline)
:End()

    command.new("unjail")
        :SetPermission("unjail", "admin")

        :AddArg("player", {optional = true})

        :Help("unjail_help")

        :OnExecute(function(ply, targets)
            for i = 1, #targets do
                unjail(targets[i])
            end

            sam.player.send_message(nil, "unjail", {
                A = ply, T = targets
            })
        end)
    :End()

    sam.hook_first("CanProperty", "SAM.Jail", function(_, property, ent)
        if ent.jailWall and property == "remover" then
            return false
        end
    end)

    local query_callback = function(data, arguments)
        local steamid, callback = arguments[1], arguments[2]
        local ply = player.GetBySteamID(steamid)

        if (data) then
            callback(data, ply)
        else
            callback(false, ply)
        end
    end

    function sam.player.is_jailed(steamid, callback)
        if (not sam.is_steamid(steamid)) then return end

            local query = [[
                SELECT
                    `sam_jails_full`.`steamid`,
                    `sam_jails_full`.`unjail_time`,
                    `sam_jails_full`.`jail_pos`,
                    `sam_jails_full`.`admin`,
                    `sam_jails_full`.`reason`,
                    `sam_jails_full`.`online`,
                    `sam_jails_full`.`admin_nick`
                FROM
                    `sam_jails_full`
                WHERE
                    `sam_jails_full`.`steamid` = ]] .. SQL.Escape(steamid)

            SQL.Query(query, query_callback, true, {steamid, callback})
    end

    if (SERVER) then
        local spawnCallback = function(jail_data, ply)
            if (not IsValid(ply) or not jail_data) then return end

            if ply.sam_jail_pos then
                ply:SetPos(ply.sam_jail_pos)
            else

                local poss_jail = find_jail()

                local jail_pos = poss_jail and poss_jail.pos or util.JSONToTable(jail_data.jail_pos)
                jail_pos = Vector(jail_pos.x, jail_pos.y, jail_pos.z)

                ply:SetPos(jail_pos)
                jail(ply, jail_data.unjail_time - os.time(), jail_data.admin, jail_data.admin_nick, jail_data.reason)
            end
        end

        hook.Add("LPLoaderJail", "SAM.Jail", function(ply)
            clear_empty_jails()
            sam.player.is_jailed(ply:SteamID(), spawnCallback)
        end)

        hook.Add("PlayerEnteredVehicle", "SAM.Jail", function(ply)
            if ply:sam_get_nwvar("jailed") then ply:ExitVehicle() end
        end)

        local disconnectCallback = function(ply)
            local steamid = ply:SteamID()

            if IsValid(ply) and ply.sam_jail_props then

                remove_jail(ply.sam_jail_props)
                timer.Remove("SAM.Jail.Watch." .. steamid)
            end

            clear_empty_jails()
        end

        hook.Add("PlayerDisconnected", "SAM.Jail", disconnectCallback)

        hook.Add("PlayerSpawn", "SAM.Jail", function(ply)
            if not ply:sam_get_nwvar("jailed") then return end
            timer.Simple(0, function()
                if IsValid(ply) and ply:sam_get_nwvar("jailed") then
                    ply:StripWeapons()
                end
            end)
        end)

        hook.Add("EntityTakeDamage", "SAM.Jail", function(_, dmginfo)
            local attacker = dmginfo:GetAttacker()
            if IsValid(attacker) and attacker:IsPlayer() and attacker:sam_get_nwvar("jailed") then
                dmginfo:SetDamage(0)
                return true
            end
        end)
    end

    local disallow = function(ply)
        if ply:sam_get_nwvar("jailed") then
            return false
        end
    end

    for _, v in ipairs({"PlayerNoClip", "SAM.CanPlayerSpawn", "CanPlayerEnterVehicle", "CanPlayerSuicide", "CanTool", "PlayerCanPickupWeapon", "PlayerSpawnProp", "PlayerSpawnObject", "PlayerSpawnSENT", "PlayerSpawnSWEP", "PlayerSpawnNPC", "PlayerSpawnVehicle", "PlayerSpawnRagdoll", "PlayerSpawnEffect", "canBuyCustomEntity", "canBuyAmmo", "canBuyPistol", "canBuyShipment"}) do
        hook.Add(v, "SAM.Jail", disallow)
    end

    command.new("jailid")
        :SetPermission("jailid", "admin")

        :AddArg("steamid")
        :AddArg("length", {optional = true, default = 0, min = 0})
        :AddArg("text", {hint = "reason", optional = true, default = sam.language.get("default_reason")})

        :GetRestArgs()

        :Help("jail_help")

        :OnExecute(function(ply, steamid, length, reason)

            local target = steamid.value[2]

            if (IsValid(target)) then
                jailcmd(ply, {target}, length, reason)
            else
                steamid = steamid.steamid
                local time = length * 60
                local admin = ply:SteamID()

                SQL.FQuery([[
                    INSERT INTO
                        `sam_jails_full`(
                            `steamid`,
                            `unjail_time`,
                            `jail_pos`,
                            `admin`,
                            `reason`,
                            `online`,
                            `admin_nick`
                        )
                    VALUES
                        ({1}, {2}, {3}, {4}, {5}, {6}, {7})
                ]], {steamid, time == 0 and 0 or os.time() + time, "[]", admin, reason, 0, ply:Nick()})

                sam.player.send_message(nil, "jail", {
                    A = ply, T = steamid, V = sam.format_length(length), V_2 = reason
                })
            end
        end)
    :End()

    command.new("unjailid")
        :SetPermission("unjail", "admin")

        :Aliases("offlineunjail")

        :AddArg("steamid", {allow_higher_target = true})

        :Help("unjail a SteamID, online or offline.")

        :OnExecute(function(ply, steamid)
            local target = player.GetBySteamID(steamid)

            if (IsValid(target)) then
                unjail(target)
            end

            SQL.FQuery([[
                DELETE FROM
                    `sam_jails_full`
                WHERE
                    `steamid` = {1}
            ]], {steamid})

            sam.player.send_message(nil, "unjail", {
                A = ply, T = steamid
            })
        end)
    :End()

    local str_jailed = "{A} are jailed for {V}."
    local str_notjailed = "{A} is not jailed."

    sam.permissions.add("jailtime_see_others", "DarkRP", "admin")
    command.new("jailtime")
        :SetPermission("jailtime", "user")

        :AddArg("player", {optional = true})

        :Help("Get your or another player's jail time")

        :OnExecute(function(ply, targets)
            local target_ply = targets[1]

            if (IsValid(target_ply) and ply:HasPermission("jailtime_see_others")) then
                local nwvar = target_ply:sam_get_nwvar("jailed")
                if (nwvar) then
                    sam.player.send_message(ply, str_jailed, {
                        A = target_ply, V = sam.format_length((target_ply.sam_jail_unjail_time - os.time()) / 60)
                    })
                else
                    sam.player.send_message(ply, str_notjailed, {
                        A = target_ply
                    })
                end
            else

                local nwvar = ply:sam_get_nwvar("jailed")
                if (nwvar) then
                    sam.player.send_message(ply, str_jailed, {
                        A = ply, V = sam.format_length((ply.sam_jail_unjail_time - os.time()) / 60)
                    })
                else
                    sam.player.send_message(ply, str_notjailed, {
                        A = ply
                    })
                end
            end
        end)
    :End()
end
