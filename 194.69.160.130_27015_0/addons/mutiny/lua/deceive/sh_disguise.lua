-- oink.industries
-- lua source: addons/mutiny/lua/deceive/sh_disguise.lua

local PLAYER = FindMetaTable("Player")

deceive.PLAYER = deceive.PLAYER or {}
if deceive.Config then
	if deceive.Config.FakeName then
		deceive.PLAYER.Name = deceive.PLAYER.Name or PLAYER.Name
	end
	if deceive.Config.FakeJob then
		deceive.PLAYER.Team = deceive.PLAYER.Team or PLAYER.Team
		if DarkRP then
			deceive.PLAYER.getJobTable = deceive.PLAYER.getJobTable or PLAYER.getJobTable
			deceive.PLAYER.getDarkRPVar = deceive.PLAYER.getDarkRPVar or PLAYER.getDarkRPVar
		end
	end
	if deceive.Config.FakeModelColor then
		deceive.PLAYER.GetPlayerColor = deceive.PLAYER.GetPlayerColor or PLAYER.GetPlayerColor
	end
end

local manualOverride = {
	getDarkRPVar = true,
	getJobTable = true,
	Team = true
}
local ignoreLPlayer = {
	GetPlayerColor = true
}
local CLIENT_SIDE = CLIENT

local function NotDisguised(ply)
	if not CLIENT_SIDE then return false end
	local hud = disguisedPlayersHUD
	return hud ~= nil and hud[ply] == nil
end

for k, v in next, deceive.PLAYER do
	if not manualOverride[k] then
		local original = v
		PLAYER[k] = function(self, ignore)
			if CLIENT_SIDE then
				local hud = disguisedPlayersHUD
				if hud and hud[self] == nil then return original(self) end
			end
            if IsValid(self.Disguised) and not ignore then
				return original(self.Disguised, true)
			end
			return original(self)
		end
	end
end

if deceive.Config and deceive.Config.FakeName then
	PLAYER.GetName = PLAYER.Name
	PLAYER.Nick = PLAYER.Name
end

if DarkRP and deceive.Config and deceive.Config.FakeJob then
	local whitelist = {
		job = true
	}
	function PLAYER:getDarkRPVar(varName, ignore)
		if whitelist[varName] and not NotDisguised(self) and IsValid(self.Disguised) and not ignore then
			local val = varName == "job" and RPExtraTeams[self.Disguised_Team].name or deceive.PLAYER.getDarkRPVar(self.Disguised, varName)
			return val
		end
		return deceive.PLAYER.getDarkRPVar(self, varName)
	end
	function PLAYER:getJobTable(ignore)
		local actualJobTable = deceive.PLAYER.getJobTable(self)

		if NotDisguised(self) then
			return actualJobTable
		end

		if IsValid(self.Disguised) and not ignore then
			local val = table.Copy(RPExtraTeams[self.Disguised_Team])
			val.weapons = actualJobTable.weapons or {}
			return val
		end

		return actualJobTable
	end
	local TeamOriginal = deceive.PLAYER.Team
	function PLAYER:Team(ignore)
		if CLIENT_SIDE then
			local hud = disguisedPlayersHUD
			if hud and hud[self] == nil then return TeamOriginal(self) end
		end
		if self.Disguised_Team then
			if CLIENT then
				return self.Disguised_Team
			elseif SERVER then
				return deceive.PLAYER.Team(self), self.Disguised_Team

			end
		else
			return deceive.PLAYER.Team(self)
		end
	end
end

