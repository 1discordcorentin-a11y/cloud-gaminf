-- oink.industries
-- lua source: addons/mutiny/lua/jblacklist/blacklists/sh_propspawning.lua

local BLACKLIST = {}

BLACKLIST.Name = "Entities/Props"
BLACKLIST.Enabled = true

jBlacklist.RegisterBL(BLACKLIST)

local hookFunction = function( ply, ent )

	if !ply.jBlacklist then ent:Remove() return end

	if ply:IsBlacklisted(BLACKLIST) then

		ent:Remove()

		jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )

	end

end

BLACKLIST.GetDescription = function(  )
	return jBlacklist.LoadedLanguage["BLACKLISTDESC_Props"]
end

BLACKLIST.GetBlacklistedPhrase = function()
	return jBlacklist.LoadedLanguage["BLACKLIST_PROPS"]
end

jBlacklist.AddHook("PlayerSpawnedProp","jBlacklist_Propblacklist_Props",function( ply, _, ent )
	if jBlacklist.BLConfig.PropsEnts.Props == true then hookFunction( ply, ent ) end
end)

jBlacklist.AddHook("PlayerSpawnedSENT","jBlacklist_Propblacklist_Sents",function( ply, ent )
	if jBlacklist.BLConfig.PropsEnts.Entities == true then hookFunction( ply, ent ) end
end)

jBlacklist.AddHook("PlayerSpawnedVehicle","jBlacklist_Propblacklist_Vehicles",function( ply, ent )
	if jBlacklist.BLConfig.PropsEnts.Vehicles == true then hookFunction( ply, ent ) end
end)

jBlacklist.AddHook("PlayerSpawnedNPC","jBlacklist_Propblacklist_NPCs",function( ply, ent )
	if jBlacklist.BLConfig.PropsEnts.NPCs == true then hookFunction( ply, ent ) end
end)

jBlacklist.AddHook("PlayerSpawnedRagdoll","jBlacklist_Propblacklist_Ragdolls",function(ply, _, ent)
	if jBlacklist.BLConfig.PropsEnts.Ragdolls == true then hookFunction( ply, ent ) end
end)

jBlacklist.AddHook("PlayerSpawnedSWEP","jBlacklist_Propblacklist_SWEPs",function( ply, ent )
	if jBlacklist.BLConfig.PropsEnts.SWEPs == true then hookFunction( ply, ent ) end
end)

jBlacklist.AddHook("canBuyCustomEntity","jBlacklist_Propblacklist_Prop_DEnts",function( ply, ent )
	if ply:IsBlacklisted(BLACKLIST) then
		jBlacklist.ShowBlacklistedPopup( ply, BLACKLIST )
		return false
	end
end)
