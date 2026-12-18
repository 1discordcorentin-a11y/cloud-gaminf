-- oink.industries
-- lua source: addons/mutiny/lua/autorun/zhitman_init.lua
zhits 			= zhits or {
	cfg			= {},
	hitmen		= {},
	activeHits 		= {},
	language 		= {},
	user			= '76561198117251209'
}

if SERVER then

	AddCSLuaFile 'zhitman/sh_core.lua'
	AddCSLuaFile 'zhitman/sh_config.lua'
	AddCSLuaFile 'zhitman/cl_derma.lua'
	AddCSLuaFile 'zhitman/cl_core.lua'
	AddCSLuaFile 'zhitman/sh_languages.lua'

	include 'zhitman/sh_core.lua'
	include 'zhitman/sh_config.lua'
	include 'zhitman/sh_languages.lua'
	include 'zhitman/sv_core.lua'
else

	include 'zhitman/sh_core.lua'
	include 'zhitman/sh_config.lua'
	include 'zhitman/sh_languages.lua'
	include 'zhitman/cl_derma.lua'
	include 'zhitman/cl_core.lua'
end

MsgC(Color(255, 25, 25), 'Finished loading zHitman system! Enjoy :D \n')

timer.Simple(0, function()
	DarkRP.disabledDefaults['modules']['hitmenu'] = true

	if CLIENT then
		hook.Remove('KeyPress', 'openHitMenu')
		hook.Remove('HUDPaint', 'DrawHitOption')
	end

	if SERVER then
		DarkRP.defineChatCommand('requesthit', function(pl)
			zhits.notifyPlayer(pl, 'Use !placehit instead.')
			return false
		end)

		local PLAYER = FindMetaTable 'Player'

		function PLAYER:requestHit()
			return true
		end

		hook.Remove('OnPlayerChangedTeam', 'Hitman system')
		hook.Remove('playerArrested', 'Hitman system')
		hook.Remove('PlayerDisconnected', 'Hitman system')
		hook.Remove('PlayerDeath', 'DarkRP Hitman System')
	end
end)
