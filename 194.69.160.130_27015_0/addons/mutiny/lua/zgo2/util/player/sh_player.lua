-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/util/player/sh_player.lua
zgo2 = zgo2 or {}
zgo2.Player = zgo2.Player or {}

function zgo2.Player.IsWeedGrower(ply)
	local job = zclib.Player.GetJob(ply)
	local CorrectJob = true

	return CorrectJob
end

function zgo2.Player.CanUse(ply,data)

	if data.jobs and table.Count(data.jobs) > 0 and not data.jobs[zclib.Player.GetJob(ply)] then return false , true , false end

	if data.ranks and table.Count(data.ranks) > 0 and not zclib.Player.RankCheck(ply, data.ranks) then return false , false ,true end
	return true
end

