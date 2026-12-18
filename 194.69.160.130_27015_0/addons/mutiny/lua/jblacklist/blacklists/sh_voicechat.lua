-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_voicechat.lua

local BLACKLIST = {}

BLACKLIST.Name = "Voice Chat"
BLACKLIST.Enabled = true

jBlacklist.RegisterBL(BLACKLIST)

BLACKLIST.GetDescription = function(  )
	return jBlacklist.LoadedLanguage["BLACKLISTDESC_VOICECHAT"]
end

BLACKLIST.GetBlacklistedPhrase = function()
	return jBlacklist.LoadedLanguage["BLACKLIST_VOICECHAT"]
end

BLACKLIST.OnIssued = function( ply )

	net.Start("jBlacklist_VoiceChatBlacklist_UpdateStatus")
		net.WriteBool(true)
	net.Send(ply)

	ply.isjvoicemuted = true
end

BLACKLIST.OnExpire = function( ply )

	net.Start("jBlacklist_VoiceChatBlacklist_UpdateStatus")
		net.WriteBool(false)
	net.Send(ply)

	ply.isjvoicemuted = false

end

if CLIENT then

	local blacklisted = false

	net.Receive("jBlacklist_VoiceChatBlacklist_UpdateStatus",function(  )
		blacklisted = net.ReadBool() or false
	end)

	hook.Add("PlayerStartVoice","jBlacklist_VoiceBlacklist_PlayerStartVoice",function( ply )

		if ply == LocalPlayer() and blacklisted then
			net.Start("jBlacklist_VoiceBlacklist_ShowPopup")
			net.SendToServer()
		end

	end)

else

	util.AddNetworkString("jBlacklist_VoiceChatBlacklist_UpdateStatus")
	util.AddNetworkString("jBlacklist_VoiceBlacklist_ShowPopup")

	MutinyNet.Receive("jBlacklist_VoiceBlacklist_ShowPopup", {}, function( ply )

		if ply.jBlacklist.NetCooldown > CurTime() then return end

		ply.jBlacklist.NetCooldown = CurTime() + 0.5

		if !ply:IsBlacklisted(BLACKLIST) then return end

		jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

	end, { rate = 2, burst = 4 })

	hook.Add("jBlacklist_PlayerLoaded","jBlacklist_VoiceBlacklist_PlayerLoaded",function( ply )

		net.Start("jBlacklist_VoiceChatBlacklist_UpdateStatus")
			net.WriteBool(ply:IsBlacklisted(BLACKLIST))
		net.Send(ply)

		ply.isjvoicemuted = ply:IsBlacklisted(BLACKLIST)

	end)

end
