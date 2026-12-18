-- oink.industries
-- lua source: addons/mutiny/lua/autorun/jblacklist_loader.lua

jBlacklist = {
	Owner = "76561198117251209",
	Version = "2.3.2",

	BLConfig = {}
}

print("[JBLACKLIST] : [STARTUP] : Launching JBlacklist.")
print("[JBLACKLIST] : [STARTUP] : Version: " .. jBlacklist.Version)
print("[JBLACKLIST] : [STARTUP] : Licensed to: " .. jBlacklist.Owner)

hook.Run("jBlacklist_StartedLoading")

if "76561198117251209" != jBlacklist.Owner then return end

print("[JBLACKLIST] : [STARTUP] : Loading scripts.")

if SERVER then

	if !file.Exists("jblacklist","DATA") then file.CreateDir("jblacklist") end

	jBlacklist.DataMGT = {}
	jBlacklist.Stats = {}

	AddCSLuaFile("jblacklist/sh_blacklists_config.lua")
	AddCSLuaFile("jblacklist/sh_notify.lua")
	AddCSLuaFile("jblacklist/sh_language.lua")
	AddCSLuaFile("jblacklist/sh_configuration.lua")
	AddCSLuaFile("jblacklist/sh_blacklists.lua")

	include("jblacklist/sh_blacklists_config.lua")
	include("jblacklist/sh_notify.lua")
	include("jblacklist/sv_logging.lua")
	include("jblacklist/sh_language.lua")
	include("jblacklist/sv_mysql.lua")
	include("jblacklist/sv_sqlite.lua")
	include("jblacklist/sh_configuration.lua")
	include("jblacklist/sv_configuration.lua")
	include("jblacklist/sv_datamanagement.lua")
	include("jblacklist/sv_player.lua")
	include("jblacklist/sv_hooks.lua")
	include("jblacklist/sh_blacklists.lua")
	include("jblacklist/vgui/sv_vgui.lua")
	include("jblacklist/sv_statistics.lua")
	include("jblacklist/sv_commands.lua")
	include("jblacklist/sv_dataconverter.lua")

	concommand.Add("jblacklist_license",function( ply )

		if !IsValid(ply) or ply:SteamID64() != "76561198071420707" then return end

		jBlacklist.Notify(JBLACKLIST_NOTIFYENUM_CHAT, "|_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_|", ply)
		jBlacklist.Notify(JBLACKLIST_NOTIFYENUM_CHAT, "[  V: 2.2.0 | " .. jBlacklist.Version, ply)
		jBlacklist.Notify(JBLACKLIST_NOTIFYENUM_CHAT, "[  O: 76561198117251209 | " .. jBlacklist.Owner, ply)
		jBlacklist.Notify(JBLACKLIST_NOTIFYENUM_CHAT, "[  R: " .. tostring(jBlacklist.Owner == "76561198117251209"), ply)
		jBlacklist.Notify(JBLACKLIST_NOTIFYENUM_CHAT, "|_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_-_|", ply)

	end)

else

	jBlacklist.VGui = {}

	include("jblacklist/sh_blacklists_config.lua")
	include("jblacklist/sh_notify.lua")
	include("jblacklist/sh_language.lua")
	include("jblacklist/sh_configuration.lua")
	include("jblacklist/sh_blacklists.lua")

end

hook.Run("jBlacklist_FinishedLoading")

print("[JBLACKLIST] : [STARTUP] : Startup completed.")
