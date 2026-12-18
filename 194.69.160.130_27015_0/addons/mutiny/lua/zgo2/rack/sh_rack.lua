-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/rack/sh_rack.lua
zgo2 = zgo2 or {}
zgo2.Rack = zgo2.Rack or {}

function zgo2.Rack.GetID(ListID)
    return zgo2.Rack.GetData(ListID).uniqueid
end

function zgo2.Rack.GetListID(UniqueID)
    return zgo2.config.Racks_ListID[UniqueID] or 0
end

function zgo2.Rack.GetData(UniqueID)
    if UniqueID == nil then return end

    if zgo2.config.Racks[UniqueID] then return zgo2.config.Racks[UniqueID] end

    local id = zgo2.Rack.GetListID(UniqueID)
    if UniqueID and id and zgo2.config.Racks[id] then
        return zgo2.config.Racks[id]
    end
end

function zgo2.Rack.GetName(UniqueID)
	local dat = zgo2.Rack.GetData(UniqueID)
	if not dat then return "Unkown" end
	return dat.name
end

