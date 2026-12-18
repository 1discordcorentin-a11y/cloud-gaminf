-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/sh_blacklists.lua

jBlacklist.RegistredBlacklists = {}

local PLAYER = FindMetaTable("Player")

function PLAYER:IsBlacklisted( BL )

	if CLIENT then
		ErrorNoHalt("This function may only be ran on the server.")
		return
	end

	if BL.Enabled == false then return false end

	if !self.jBlacklist then return false end

	if !self.jBlacklist.Blacklists[BL.Name] then return false end

	local Time = self.jBlacklist.Blacklists[BL.Name]

	local Expired = Time < os.time() and Time != -1

	if Expired == true then

		self.jBlacklist.Blacklists[BL.Name] = nil

		local AdvertMessage = jBlacklist.LoadedLanguage["BLACKLIST_EXPIRED"]

		AdvertMessage = string.Replace(AdvertMessage,"%B",BL.Name)

		jBlacklist.Notify(JBLACKLIST_NOTIFYENUM_POPUP, AdvertMessage , self)

		jBlacklist.RegistredBlacklists[BL.Name].OnExpire(self)

	end

	return !Expired

end

function jBlacklist.FormatBlacklistTime( Time )

	Time = math.max(Time, -1)

	if Time == -1 then return jBlacklist.LoadedLanguage["TIME_PERMANENT"] end

	local TimeTable = {}

	TimeTable.Years = math.floor(Time / 31556926)
	TimeTable.Months = math.floor((Time / 2629743) % (31556926 / 2629743))
	TimeTable.Days = math.floor((Time / 86400) % (2629743 / 86400))
	TimeTable.Hours = math.floor((Time / 3600) % (86400 / 3600))
	TimeTable.Minutes = math.floor((Time / 60) % (3600 / 60))
	TimeTable.Seconds = math.floor(Time % 60)

	if TimeTable.Years > 0 then

		local FormattedTime = jBlacklist.LoadedLanguage["FORMATTEDTIME_YM"]
		FormattedTime = string.Replace(FormattedTime,"%Y",TimeTable.Years)
		FormattedTime = string.Replace(FormattedTime,"%M",TimeTable.Months)

		return FormattedTime

	elseif TimeTable.Months > 0 then

		local FormattedTime = jBlacklist.LoadedLanguage["FORMATTEDTIME_MD"]
		FormattedTime = string.Replace(FormattedTime,"%M",TimeTable.Months)
		FormattedTime = string.Replace(FormattedTime,"%D",TimeTable.Days)

		return FormattedTime

	elseif TimeTable.Days > 0 then

		local FormattedTime = jBlacklist.LoadedLanguage["FORMATTEDTIME_DH"]
		FormattedTime = string.Replace(FormattedTime,"%D",TimeTable.Days)
		FormattedTime = string.Replace(FormattedTime,"%H",TimeTable.Hours)

		return FormattedTime

	elseif TimeTable.Hours > 0 then

		local FormattedTime = jBlacklist.LoadedLanguage["FORMATTEDTIME_HM"]
		FormattedTime = string.Replace(FormattedTime,"%H",TimeTable.Hours)
		FormattedTime = string.Replace(FormattedTime,"%M",TimeTable.Minutes)

		return FormattedTime

	elseif TimeTable.Minutes > 0 then

		local FormattedTime = jBlacklist.LoadedLanguage["FORMATTEDTIME_MS"]
		FormattedTime = string.Replace(FormattedTime,"%M",TimeTable.Minutes)
		FormattedTime = string.Replace(FormattedTime,"%S",TimeTable.Seconds)

		return FormattedTime

	else

		local FormattedTime = jBlacklist.LoadedLanguage["FORMATTEDTIME_S"]
		FormattedTime = string.Replace(FormattedTime,"%S",TimeTable.Seconds)

		return FormattedTime

	end

end

function jBlacklist.RegisterBL(BL)

	if BL.Disabled == true then return end

	BL.Name = BL.Name or Error("Missing name for blacklist.")
	BL.OnIssued = BL.OnIssued or function( ) end
	BL.OnExpire = BL.OnExpire or function( ) end

	jBlacklist.RegistredBlacklists[BL.Name] = BL

	hook.Run("jBlacklist_BlacklistRegistered", BL)

end

function jBlacklist.ShowBlacklistedPopup( ply, BlacklistTbl )

	ply.jBlacklist.MsgCooldowns[BlacklistTbl.Name] = ply.jBlacklist.MsgCooldowns[BlacklistTbl.Name] or 0

	if ply.jBlacklist.MsgCooldowns[BlacklistTbl.Name] > CurTime() then return end

	ply.jBlacklist.MsgCooldowns[BlacklistTbl.Name] = CurTime() + 1

	local Message = jBlacklist.LoadedLanguage["BLACKLISTED_COMMAND_INFO"]
	Message = string.Replace(Message,"%C", jBlacklist.Configuration.GetConfigValue( "OVERVIEWCMD" ))

	local ExpireMessage = jBlacklist.LoadedLanguage["BLACKLIST_EXPIRESIN"]
	ExpireMessage = string.Replace(ExpireMessage,"%T", jBlacklist.FormatBlacklistTime(ply.jBlacklist.Blacklists[BlacklistTbl.Name] - os.time()))

	local phrase = BlacklistTbl.GetBlacklistedPhrase()

	jBlacklist.Notify(JBLACKLIST_NOTIFYENUM_POPUP, ExpireMessage, ply)
	jBlacklist.Notify(JBLACKLIST_NOTIFYENUM_POPUP, Message, ply)

	if phrase then
		jBlacklist.Notify(JBLACKLIST_NOTIFYENUM_POPUP, phrase, ply)
	end

end

if CLIENT then
	jBlacklist.AddHook = function(  ) end
end

local BlacklistsInstalled = file.Find("jblacklist/blacklists/*","LUA")

for i = 1,#BlacklistsInstalled do

	if string.Left(BlacklistsInstalled[i],3) == "sh_" then

		if SERVER then AddCSLuaFile("jblacklist/blacklists/" .. BlacklistsInstalled[i]) end

		include("jblacklist/blacklists/" .. BlacklistsInstalled[i])

	end

end

hook.Run("jBlacklist_BlacklistsFinishedLoading")
