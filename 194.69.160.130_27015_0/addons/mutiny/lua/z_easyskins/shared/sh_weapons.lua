-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/shared/sh_weapons.lua
local weaponList = nil

local function FillWeaponList()
	local regWeps = list.Get("Weapon")

	weaponList = {}

	for _, regWep in pairs(regWeps) do
		if string.find(regWep.ClassName, "base") ~= nil or #regWep.Category == 0 then
			continue
		end

		weaponList[regWep.Category] = weaponList[regWep.Category] or {}

		local translatedName = CLIENT and language.GetPhrase(regWep.PrintName) or regWep.PrintName

		if SH_EASYSKINS.WeaponNeedsWorkaround(regWep) then
			SH_EASYSKINS.WeaponWorkaroundModels(regWep.ClassName)
		end

		table.insert(weaponList[regWep.Category], {class = regWep.ClassName, name = translatedName})
	end
end
hook.Add("Initialize", "sh_easyskins_FillWeaponList", FillWeaponList)

function SH_EASYSKINS.GetWeaponList()
	if weaponList == nil then
		FillWeaponList()
	end
	return weaponList
end

function SH_EASYSKINS.GetWeaponInfo(class)
	if weaponList == nil then
		FillWeaponList()
	end

	for cat, weaponTbl in pairs(weaponList) do
		for i = 1, #weaponTbl do
			if weaponTbl[i].class == class then
				return weaponTbl[i]
			end
		end
	end
end

local weaponModelCache = {}

function SH_EASYSKINS.GetWeaponModels(class)
	local modelCache = weaponModelCache[class]

	if modelCache ~= nil then
		return modelCache.vm, modelCache.wm
	end

	local weapon = weapons.Get(class)
	local viewModel, worldModel = "", ""

	if weapon ~= nil then
		local workaroundVM, workaroundWM = SH_EASYSKINS.WeaponWorkaroundModels(class)
		if workaroundVM ~= nil then
			weaponModelCache[class] = {vm = workaroundVM, wm = workaroundWM}
			return workaroundVM, workaroundWM
		end

		if weapon.WM ~= nil then
			worldModel = weapon.WM
		elseif weapon.WorldModel ~= nil then
			worldModel = weapon.WorldModel
		end

		if weapon.VM ~= nil then
			viewModel = weapon.VM
		elseif weapon.ViewModel ~= nil then
			viewModel = weapon.ViewModel
		end
	elseif SH_EASYSKINS.NONLINKEDMODELS[class] ~= nil then
		local nonLinkedModel = SH_EASYSKINS.NONLINKEDMODELS[class]
		worldModel = nonLinkedModel.WorldModel
		viewModel = nonLinkedModel.ViewModel
	end

	weaponModelCache[class] = {vm = viewModel, wm = worldModel}
	return viewModel, worldModel
end

local duplicateNameCache = {}

function SH_EASYSKINS.IsDuplicateWeaponName(name)
	local nameCache = duplicateNameCache[name]
	if nameCache ~= nil then
		return nameCache
	end

	local wl = SH_EASYSKINS.GetWeaponList()
	local count = 0

	for cat, weaponTbl in pairs(wl) do
		for i = 1, #weaponTbl do
			if weaponTbl[i].name:lower() == name:lower() then
				count = count + 1
			end
			if count > 1 then
				duplicateNameCache[name] = true
				return true
			end
		end
	end

	duplicateNameCache[name] = false
	return false
end

if SERVER then

	util.AddNetworkString("cl_easyskins_WeaponEquipFix")
	local function WeaponEquipFix(wep, ply)
		if !ply:IsClientValid() then
			timer.Simple(0.1, function()
				if IsValid(wep, ply) then
					WeaponEquipFix(wep, ply)
				end
			end)
			return
		end

		net.Start("cl_easyskins_WeaponEquipFix")
			net.WriteInt(wep:EntIndex(), 16)
		net.Send(ply)
	end
	hook.Add("WeaponEquip", "sv_easyskins_WeaponEquipFix", WeaponEquipFix)

end

if CLIENT then

	local function CallWeaponEquipHook(wepIndex, try)
		try = try or 1
		if try == 10 then return end

		local wep = Entity(wepIndex)

		if !wep:IsValid() then
			timer.Simple(0.1 * try, function()
				CallWeaponEquipHook(wepIndex, try + 1)
			end)
			return false
		end

		hook.Run("cl_easyskins_WeaponEquip", wep)
	end

	local function WeaponEquipFix(len, ply)
		CallWeaponEquipHook(net.ReadInt(16))
	end
	net.Receive("cl_easyskins_WeaponEquipFix", WeaponEquipFix)

end

