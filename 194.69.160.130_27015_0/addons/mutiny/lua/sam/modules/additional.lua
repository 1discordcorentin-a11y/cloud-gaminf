-- oink.industries
-- lua source: addons/mutiny/lua/sam/modules/additional.lua
local sam, command = sam, sam.command
local nullFn = function() end
local IsValid = IsValid
local CurTime = CurTime

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local GetNWInt = EntMeta.GetNWInt
local SetNWInt = EntMeta.SetNWInt
local PlySteamID64 = PlyMeta.SteamID64
local PlyStripWeapons = PlyMeta.StripWeapons
local PlyStripWeapon = PlyMeta.StripWeapon
local PlyGetWeapons = PlyMeta.GetWeapons
local PlyGive = PlyMeta.Give
local EntIsPlayer = EntMeta.IsPlayer
local EntGetClass = EntMeta.GetClass

local DMGBAN_ALLOWED = {
    weapon_physgun = true,
    weapon_physcannon = true,
    gmod_tool = true,
    keys = true,
    pocket = true,
    weapon_keypadchecker = true,
    inventory = true,
    weapon_fishing_rod = true,
    weapon_held_fish = true,
    ztm_trashcollector = true,
    cityworker_pliers = true,
    cityworker_shovel = true,
    cityworker_wrench = true,
    rocketboots = true,
    weapon_ccslector = true,
    sh_accessory_changer = true,
}

local function IsDmgBanAllowed(class)
    return class ~= nil and DMGBAN_ALLOWED[class] == true
end

local function StripDamagingWeapons(ply)
    local weps = PlyGetWeapons(ply)
    local toStrip = {}
    for i = 1, #weps do
        local class = EntGetClass(weps[i])
        if not IsDmgBanAllowed(class) then
            toStrip[#toStrip + 1] = class
        end
    end
    for i = 1, #toStrip do
        PlyStripWeapon(ply, toStrip[i])
    end
end

command.set_category('Additional')

do
    command.new('dmgban')
        :SetPermission('dmgban', 'admin')
        :AddArg('player')
        :AddArg('length', {
            hint = 'time',
            min = 1
        })
        :OnExecute(function(ply, targets, minutes)
            local seconds = minutes * 60

            for _, target in ipairs(targets) do
                timer.Create('DamageBan_' .. PlySteamID64(target), seconds, 1, function()
                    if IsValid(target) then
                        SetNWInt(target, 'dmgbanEndTime', 0)
                    end
                end)

                SetNWInt(target, 'dmgbanEndTime', CurTime() + seconds)

                if SERVER then
                    StripDamagingWeapons(target)
                    if DarkRP then
                        PlyGive(target, "keys")
                        PlyGive(target, "pocket")
                    end

                    if MutinyLogPunishment then
                        MutinyLogPunishment(target, "damage_ban", "Damage banned via SAM", ply, seconds)
                    end
                end
            end

            sam.player.send_message(nil, '{A} banned {T} from doing damage for {V}', {
                A = ply,
                T = targets,
                V = sam.format_length(minutes)
            })
        end)
    :End()

    command.new('undmgban')
        :SetPermission('undmgban', 'admin')
        :AddArg('player')
        :OnExecute(function(ply, targets)
            for _, target in ipairs(targets) do
                timer.Remove('DamageBan_' .. PlySteamID64(target))
                SetNWInt(target, 'dmgbanEndTime', 0)

                if SERVER then
                    hook.Call("PlayerLoadout", GAMEMODE, target)

                    if MutinyRemovePunishment then
                        MutinyRemovePunishment(PlySteamID64(target), "damage_ban", ply)
                    end
                end
            end

            sam.player.send_message(nil, '{A} unbanned {T} from doing damage', {
                A = ply,
                T = targets
            })
        end)
    :End()

    if SERVER then
        hook.Add('PlayerShouldTakeDamage', 'sam.command.dmgban', function(ply, attacker)
            if EntIsPlayer(attacker) and timer.Exists('DamageBan_' .. PlySteamID64(attacker)) then
                return false
            end
        end)

        hook.Add('PlayerCanPickupWeapon', 'sam.command.dmgban', function(ply, weapon)
            if IsValid(weapon) and IsDmgBanAllowed(EntGetClass(weapon)) then return end
            if timer.Exists('DamageBan_' .. PlySteamID64(ply)) then
                return false
            end
        end)

        hook.Add('PlayerLoadout', 'sam.command.dmgban', function(ply)
            if timer.Exists('DamageBan_' .. PlySteamID64(ply)) then
                timer.Simple(0, function()
                    if IsValid(ply) then
                        StripDamagingWeapons(ply)
                    end
                end)
            end
        end)

        hook.Add('PlayerGiveSWEP', 'sam.command.dmgban', function(ply, class, swep)
            if IsDmgBanAllowed(class) then return end
            if timer.Exists('DamageBan_' .. PlySteamID64(ply)) then
                return false
            end
        end)

        hook.Add('PlayerSpawnSWEP', 'sam.command.dmgban', function(ply, class, swep)
            if IsDmgBanAllowed(class) then return end
            if timer.Exists('DamageBan_' .. PlySteamID64(ply)) then
                return false
            end
        end)

        hook.Add('PlayerSpawn', 'sam.command.dmgban', function(ply)
            if timer.Exists('DamageBan_' .. PlySteamID64(ply)) then
                timer.Simple(0.1, function()
                    if IsValid(ply) then
                        StripDamagingWeapons(ply)
                        if DarkRP then
                            PlyGive(ply, "keys")
                            PlyGive(ply, "pocket")
                        end
                    end
                end)
            end
        end)

        hook.Add('PlayerInitialSpawn', 'sam.command.dmgban', function(ply)
            local name = 'DamageBan_' .. ply:SteamID64()
            if timer.Exists(name) then
                ply:SetNWInt('dmgbanEndTime', CurTime() + timer.TimeLeft(name))
            end
        end)
    else
        local CHIP_ID = 'sam_dmgban'
        local chip = { text = 'Damage banned', color = Color(252, 29, 59), icon = 'icon16/gun.png' }

        local function Clock(seconds)
            seconds = math.max(0, math.ceil(seconds))
            local hours = math.floor(seconds / 3600)
            if hours > 0 then
                return string.format('%d:%02d:%02d', hours, math.floor(seconds % 3600 / 60), seconds % 60)
            end
            return string.format('%d:%02d', math.floor(seconds / 60), seconds % 60)
        end

        hook.Remove('HUDPaint', 'sam.command.dmgban')

        timer.Create('sam.command.dmgban', 0.5, 0, function()
            if not MutinyEvent or not MutinyEvent.SetChip then return end

            local me = LocalPlayer()
            local left = IsValid(me) and GetNWInt(me, 'dmgbanEndTime', 0) - CurTime() or 0

            if left <= 0 then
                if MutinyEvent.CustomChips[CHIP_ID] then
                    MutinyEvent.RemoveChip(CHIP_ID)
                end
                return
            end

            chip.text = 'Damage banned ' .. Clock(left)

            if MutinyEvent.CustomChips[CHIP_ID] ~= chip then
                MutinyEvent.SetChip(CHIP_ID, chip)
            end
        end)
    end
end

do
    local function getCpTeams()
        return (GM or GAMEMODE).CivilProtection
    end

    command.new('cpban')
        :SetPermission('demote', 'admin')
        :AddArg('player')
        :AddArg('length', {
            hint = 'time',
            min = 1
        })
        :OnExecute(function(ply, targets, minutes)
            local cpTeams = getCpTeams()
            local seconds = minutes * 60

            for i = 1, #targets do
                local target = targets[i]

                for teamIndex in pairs(cpTeams) do
                    target:teamBan(teamIndex, seconds)

                    if target:Team() == teamIndex then
                        target:changeTeam((GM or GAMEMODE).DefaultTeam, true)
                    end
                end

                if SERVER and MutinyLogPunishment then
                    MutinyLogPunishment(target, "police_ban", "Police banned via SAM", ply, seconds)
                end
            end

            sam.player.send_message(nil, '{A} banned police jobs for {T} for {V}', {
                A = ply,
                T = targets,
                V = sam.format_length(minutes)
            })
        end)
    :End()

    command.new('uncpban')
        :SetPermission('demote', 'admin')
        :AddArg('player')
        :OnExecute(function(ply, targets)
            local cpTeams = getCpTeams()

            for i = 1, #targets do
                local target = targets[i]
                for teamIndex in pairs(cpTeams) do
                    target:teamUnBan(teamIndex)
                end

                if SERVER and MutinyRemovePunishment then
                    MutinyRemovePunishment(target:SteamID64(), "police_ban", ply)
                end
            end

            sam.player.send_message(nil, '{A} unbanned police jobs for {T}', {
                A = ply,
                T = targets
            })
        end)
    :End()

    command.new("refundunbox")
        :SetPermission("refund", "admin")
        :AddArg("player", {allow_higher_target = true, single_target = true, cant_target_self = false})
        :Help("Refund the last charge amount to the targeted player.")
        :OnExecute(function(ply, targets)
            local target = targets[1]
            local steamID = target:SteamID()
            local lastCharge = lastCharges[steamID] or 0

            if lastCharge > 0 then
                target:addMoney(lastCharge, "Unboxing Refund")
                lastCharges[steamID] = 0
                ply:sam_send_message("Refunded " .. BRICKS_SERVER.UNBOXING.Func.FormatCurrency(lastCharge) .. " to " .. target:Nick() .. ".")
                target:sam_send_message("You have been refunded " .. BRICKS_SERVER.UNBOXING.Func.FormatCurrency(lastCharge) .. " by " .. ply:Nick() .. ".")
            else
                ply:sam_send_message(target:Nick() .. " has no charges to refund.")
            end
        end)
    :End()
end
