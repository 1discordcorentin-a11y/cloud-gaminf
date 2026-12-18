-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_nlr.lua

local BLACKLIST = {}

BLACKLIST.Name = "NLR"
BLACKLIST.Enabled = true

jBlacklist.RegisterBL(BLACKLIST)

BLACKLIST.GetDescription = function(  )
	return jBlacklist.LoadedLanguage["BLACKLISTDESC_NLR"]
end

BLACKLIST.GetBlacklistedPhrase = function()
	return false
end

jBlacklist.AddHook("PlayerDeath","jBlacklist_NLRBlacklist",function( ply )

	if ply:IsBlacklisted(BLACKLIST) then

		ply.jBlacklist.NLRTimer = CurTime() + jBlacklist.BLConfig.RespawnTimer * 60

		local NLRWarningMessage = string.Replace(jBlacklist.LoadedLanguage["BLACKLIST_NLR"],"%T",jBlacklist.BLConfig.RespawnTimer)

		jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )
		jBlacklist.Notify(JBLACKLIST_NOTIFYENUM_WINDOW, NLRWarningMessage, ply)

		if jBlacklist.BLConfig.DrawNLRTime then
			net.Start("jBlacklist_NLRBlacklist_UpdatePlayer")
				net.WriteBool(true)
			net.Send(ply)
		end

	elseif jBlacklist.BLConfig.DrawNLRTime then

		net.Start("jBlacklist_NLRBlacklist_UpdatePlayer")
			net.WriteBool(false)
		net.Send(ply)

	end

end)

jBlacklist.AddHook("PlayerDeathThink","jBlacklist_NLRBlacklist_StopRespawn",function( ply )

	if ply:IsBlacklisted(BLACKLIST) && ply.jBlacklist.NLRTimer > CurTime() then
		return false
	end

end)

if CLIENT and jBlacklist.BLConfig.DrawNLRTime then

	timer.Simple(1,function(  )

		local ply

		local timeLeft = 0
		local blacklisted = false

		gameevent.Listen("entity_killed")

		hook.Add("entity_killed","jBlacklist_NLRBlacklist_DetectDeath",function( data )

			local ent = Entity(data.entindex_killed)

			if IsValid(ent) and ent == ply then
				timeLeft = CurTime() + jBlacklist.BLConfig.RespawnTimer * 60
			end

		end)

		hook.Add("HUDPaint","jBlacklist_NLRBlacklist_DrawTime",function(  )

			ply = ply or LocalPlayer()

			if !ply:Alive() and blacklisted and timeLeft > CurTime() then

				local ExpireMessage = jBlacklist.LoadedLanguage["BLACKLIST_NLR_RESPAWN"]
				ExpireMessage = string.Replace(ExpireMessage,"%T", jBlacklist.FormatBlacklistTime(timeLeft - CurTime()))

				draw.SimpleText(ExpireMessage,"jBlacklist_Stats_Small",ScrW() / 2,ScrH() * 0.75,Color(255, 91, 91),TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER)

			end

		end)

		net.Receive("jBlacklist_NLRBlacklist_UpdatePlayer",function(  )
			blacklisted = net.ReadBool()
		end)

	end)

elseif SERVER and jBlacklist.BLConfig.DrawNLRTime then

	util.AddNetworkString("jBlacklist_NLRBlacklist_UpdatePlayer")

end
