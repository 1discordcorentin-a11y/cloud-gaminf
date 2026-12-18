-- oink.industries
-- lua source: addons/mutiny/lua/zclib/util/sh_entitytracker.lua
zclib = zclib or {}
zclib.EntityTracker = zclib.EntityTracker or {}
zclib.EntityTracker.List = zclib.EntityTracker.List or {}

function zclib.EntityTracker.Add(ent)
	zclib.EntityTracker.List[ent] = true
end

function zclib.EntityTracker.Remove(ent)
	zclib.EntityTracker.List[ent] = nil
end

function zclib.EntityTracker.GetList()
	local out = {}
	for ent in pairs(zclib.EntityTracker.List) do
		if IsValid(ent) then
			table.insert(out, ent)
		else
			zclib.EntityTracker.List[ent] = nil
		end
	end
	return out
end

hook.Add("EntityRemoved", "zclib_EntityTracker_ListPrune", function(ent)
	zclib.EntityTracker.List[ent] = nil
end)

