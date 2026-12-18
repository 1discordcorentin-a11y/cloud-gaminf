-- oink.industries
-- lua source: addons/mutiny/lua/zcrackermachine/sh/zcm_enttable.lua
zcm = zcm or {}
zcm.f = zcm.f or {}

zcm.EntList = zcm.EntList or {}

function zcm.f.EntList_Add(ent)
	table.insert(zcm.EntList, ent)
end

function zcm.f.EntList_Remove(ent)
	table.RemoveByValue(zcm.EntList,ent)
end

