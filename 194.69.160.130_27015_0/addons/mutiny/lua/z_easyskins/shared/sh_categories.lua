-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/shared/sh_categories.lua
local categoryList = {}

function SH_EASYSKINS.GetCategories()
	return categoryList
end

function SH_EASYSKINS.GetCategory(id)
	for i = 1, #categoryList do
		if categoryList[i].id == id then
			return categoryList[i], i
		end
	end
	return {id = 1, name = SH_EASYSKINS.VAR.UNCATEGORIZED}
end

function SH_EASYSKINS.GetCategoryByName(name)
	name = name:lower()
	for i = 1, #categoryList do
		if categoryList[i].name:lower() == name then
			return categoryList[i], i
		end
	end
	return {id = 1, name = SH_EASYSKINS.VAR.UNCATEGORIZED}, 1
end

if CLIENT then

	local function UpdateClientCategories()
		categoryList = net.ReadTable()
	end
	net.Receive("cl_easyskins_UpdateClientCategories", UpdateClientCategories)

end

if SERVER then

	util.AddNetworkString("cl_easyskins_UpdateClientCategories")
	function SV_EASYSKINS.UpdateClientCategories(targets)
		targets = targets or player.GetHumans()
		net.Start("cl_easyskins_UpdateClientCategories")
			net.WriteTable(SH_EASYSKINS.GetCategories())
		net.Send(targets)
	end

	function SV_EASYSKINS.SetCategories(categories)
		categoryList = categories
		SV_EASYSKINS.UpdateClientCategories()
	end

end

