-- oink.industries
-- lua source: addons/mutiny/lua/yaws/core/sh_quickpunish.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local function getCpTeams()
    return (GM or GAMEMODE).CivilProtection
end

YAWS.Core.QuickPunishments = {
    ["DamageBan"] = {
        Label = "Damage Ban",
        Description = "Ban this player from dealing damage",
        Action = function(target, duration, admin)
            if SERVER then
            BanPlayerFromDamage(admin, target, duration)
            end
        end,
    },
    ["Jail"] = {
        Label = "Jail Offline",
        Description = "Jail this player for time to be served offline",
        Action = function(target, duration, admin)
            jail(target, duration * 60, admin:SteamID(), admin:Nick(), "Quick Punishment(!warn for reason)", true)
            admin:ChatPrint("{blue MUTINY Admin |} You quick jailed {yellow "..target:Nick().."}.")
            target:ChatPrint("{blue MUTINY Admin |} You were jailed by {yellow "..admin:Nick().."}.")
        end,
    },
    ["PropBan"] = {
        Label = "Prop/Entity Ban",
        Description = "Bans this player from spawning props and entities",
        Action = function(target, duration, admin)
            local targets = {target:SteamID()}
            local types = {"Entities/Props"}
            local reason = "Banned from spawning props by admin"
            local length = duration*60
            local adminID = admin:SteamID()

            jBlacklist.DataMGT.AddBlacklist(targets, types, reason, length, adminID, function(success, message)
                if success then

                    admin:ChatPrint("{blue MUTINY Admin |} You quick prop/ent banned {yellow "..target:Nick().."}.")
                    target:ChatPrint("{blue MUTINY Admin |} You were prop/ent banned by {yellow "..admin:Nick().."}.")
                    jBlacklist.LoadPlayer(target)

                    if SERVER and MutinyLogPunishment then
                        MutinyLogPunishment(target, "prop_entity_ban", "Quick punishment prop/entity ban", admin, length, {types = types})
                    end
                else

                    admin:ChatPrint("{blue MUTINY Admin |} Error prop/ent banning {yellow "..target:Nick().."}.")
                end
            end)
        end,
    },

    ["PoliceBan"] = {
        Label = "Police Ban",
        Description = "Bans this player from Police Jobs.",
        Action = function(target, duration, admin)
            local cpTeams = getCpTeams()
            local seconds = duration * 60
            for teamIndex in pairs(cpTeams) do
                target:teamBan(teamIndex, seconds)

                if target:Team() == teamIndex then
                    target:changeTeam((GM or GAMEMODE).DefaultTeam, true)
                end
            end
            admin:ChatPrint("{blue MUTINY Admin |} You quick police banned {yellow "..target:Nick().."}.")
            target:ChatPrint("{blue MUTINY Admin |} You were police banned by {yellow "..admin:Nick().."}.")

            if SERVER and MutinyLogPunishment then
                MutinyLogPunishment(target, "police_ban", "Quick punishment police ban", admin, seconds)
            end
        end,
    },

}

YAWS.Core.QuickPunishmentMaxDuration = 60 * 24 * 7
