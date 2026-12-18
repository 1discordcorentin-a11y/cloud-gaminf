-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/shared/sh_skins_workarounds.lua
local workarounds = {}
local workaroundCache = {}

function SH_EASYSKINS.GetWorkarounds()
	return workarounds
end

function SH_EASYSKINS.WeaponNeedsWorkaround(regWep)
	local class = regWep.ClassName

	if workaroundCache[class] ~= nil then
		return workaroundCache[class]
	end

	for _, workaround in pairs(workarounds) do
		if workaround.IsWorkaroundForWeapon(regWep) then
			workaroundCache[class] = workaround
			return workaround
		end
	end

	workaroundCache[class] = false
	return false
end

function SH_EASYSKINS.WeaponWorkaroundModels(class)
	local workaround = workaroundCache[class]
	if !workaround then return end
	return workaround.GetModels(class)
end

function SH_EASYSKINS.WeaponWorkaroundViewModel(vm, wep)
	local class = wep:GetClass()
	local workaround = workaroundCache[class]
	if !workaround then return end
	return workaround.GetViewModel(vm, wep)
end

function SH_EASYSKINS.WeaponWorkaroundMaterials(class)
	local workaround = nil
	if !workaround then return end
	return workaround.GetMaterials(class)
end

local function IsWorkaroundForWeapon(regWep, startsWith, match)
	for i = 1, #startsWith do
		if string.StartWith(regWep.Category, startsWith[i]) then
			return true
		end
	end

	for i = 1, #match do
		if string.match(regWep.Category, match[i]) then
			return true
		end
	end

	return false
end

workarounds.TFA_STARWARS = {}
workarounds.TFA_STARWARS.categories = {
	startsWith = {
		"TFA StarWars",
		"Nick's weapons",
		"[Unity] Armas",
		"StarLegion New",
		"Оружие для дройдов",
		"Оружие для клонов",
		"Оружие для клонов (Личные)",
		"EA Battlefront II SWEPs",
		"Commandos 2k18 4k",
		"Metro 2033 RP",
		"Darken217's SciFi Armory",
		"Black Mesa",
		"S&G Munitions"
	},
	match = {
		"TFA Star Wars"
	}
}
workarounds.TFA_STARWARS.modelCache = {}
workarounds.TFA_STARWARS.elementsBlackList = {
	["scope"] = true,
	["scope1"] = true,
	["scope2"] = true,
	["mag1"] = true,
	["mag2"] = true,
	["trd"] = true,
	["dc15_scope1"] = true,
	["dc15_scope2"] = true,
	["dc15_iron"] = true,
	["dc15_stock"] = true,
	["dc15_mag1"] = true,
	["element_scope"] = true,
	["element_scoped"] = true,
	["lazer"] = true,
	["visor"] = true,
	["scope3"] = true,
	["laser"] = true,
	["dc17m_holosight_holo"] = true,
	["dc17m_holosight"] = true,
	["dc17m_laser"] = true,
	["sniper_module_scope"] = true,
	["sniper_module_hp2"] = true,
	["sniper_module_hp1"] = true,
	["holosight"] = true,
	["txt_ammo"] = true,
	["txt_range"] = true,
	["txt_mod"] = true,
	["dc15sa_holo"] = true,
	["dc17m_holosights"] = true
}
workarounds.TFA_STARWARS.modelsBlackList = {
	["models/rtcircle.mdl"] = true
}

workarounds.TFA_STARWARS.IsWorkaroundForWeapon = function(regWep)
	return IsWorkaroundForWeapon(regWep, workarounds.TFA_STARWARS.categories.startsWith, workarounds.TFA_STARWARS.categories.match)
end

workarounds.TFA_STARWARS.GetModels = function(class)
	local modelCache = workarounds.TFA_STARWARS.modelCache[class]

	if modelCache ~= nil then
		return modelCache.viewModel, modelCache.worldModel
	end

	local elementsBlackList = workarounds.TFA_STARWARS.elementsBlackList
	local modelsBlackList = workarounds.TFA_STARWARS.modelsBlackList
	local weapon = weapons.Get(class)

	local viewModel, worldModel

	if weapon.VElements ~= nil then
		for k, vElement in pairs(weapon.VElements) do
			if !elementsBlackList[k] and !modelsBlackList[vElement.model or ""] then
				viewModel = vElement.model
				worldModel = viewModel
			end
		end
	else
		viewModel = weapon.ViewModel
		worldModel = weapon.WorldModel
	end

	workarounds.TFA_STARWARS.modelCache[class] = {
		viewModel = viewModel,
		worldModel = worldModel
	}

	return viewModel, worldModel
end

workarounds.TFA_STARWARS.GetViewModel = function(vm, wep)
end

workarounds.M9K_EXTERNAL = {}
workarounds.M9K_EXTERNAL.categories = {
	startsWith = {
		"Resurrections Custom Weapons"
	},
	match = {}
}
workarounds.M9K_EXTERNAL.modelCache = {}

workarounds.M9K_EXTERNAL.IsWorkaroundForWeapon = function(regWep)
	return IsWorkaroundForWeapon(regWep, workarounds.M9K_EXTERNAL.categories.startsWith, workarounds.M9K_EXTERNAL.categories.match)
end

workarounds.M9K_EXTERNAL.GetModels = function(class)
	local modelCache = workarounds.M9K_EXTERNAL.modelCache[class]

	if modelCache ~= nil then
		return modelCache.viewModel, modelCache.worldModel
	end

	local weapon = weapons.Get(class)
	local viewModel, worldModel = weapon.ViewModel, weapon.WorldModel

	workarounds.M9K_EXTERNAL.modelCache[class] = {
		viewModel = viewModel,
		worldModel = worldModel
	}

	return viewModel, worldModel
end

workarounds.M9K_EXTERNAL.GetViewModel = function(vm, wep)
end

