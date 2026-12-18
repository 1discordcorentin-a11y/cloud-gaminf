-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/dryline/sh_dryline.lua
zgo2 = zgo2 or {}
zgo2.Dryline = zgo2.Dryline or {}

function zgo2.Dryline.GetBranchLimit(Dryline)
	if Dryline.BranchLimit == nil then
		Dryline.BranchLimit = math.Clamp(math.Round(Dryline:GetPos():Distance(Dryline:GetEndPoint()) / 15),2,zgo2.config.Dryline.BranchLimit)
	end
	return Dryline.BranchLimit
end

function zgo2.Dryline.GetCost(startPos,endPos)
	return math.Round((startPos:Distance(endPos) / 10) * zgo2.config.Dryline.CostPerUnit)
end

function zgo2.Dryline.GetTime(Dryline,spot)
	if not Dryline.WeedBranches[spot] then return 0 end

	local drytime = zgo2.config.Dryline.DryTime

	return drytime
end

function zgo2.Dryline.IsDried(Dryline,spot)
	if not Dryline.WeedBranches[spot] then return false end
	return CurTime() > (Dryline.WeedBranches[spot].time + zgo2.Dryline.GetTime(Dryline,spot))
end

