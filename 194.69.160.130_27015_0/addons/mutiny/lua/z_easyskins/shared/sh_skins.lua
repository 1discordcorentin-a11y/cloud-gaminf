-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/shared/sh_skins.lua
local skinList = {}

function SH_EASYSKINS.GetSkins()
	return skinList
end

function SH_EASYSKINS.GetSkin(id)
	for i = 1, #skinList do
		if skinList[i].id == id then
			return skinList[i], i
		end
	end
end

function SH_EASYSKINS.GetSkinByName(name)
	name = name:lower()
	for i = 1, #skinList do
		if string.match(skinList[i].dispName:lower(), name) then
			return skinList[i], i
		end
	end
end

function SH_EASYSKINS.GetSkinByMaterial(material)
	for i = 1, #skinList do
		if skinList[i].material.path == material then
			return skinList[i], i
		end
	end
end

function SH_EASYSKINS.GetSkinsByCategory(catName)
	local skins = {}
	catName = catName:lower()
	for i = 1, #skinList do
		if skinList[i].category.name:lower() == catName then
			table.insert(skins, skinList[i])
		end
	end
	return skins
end

function SH_EASYSKINS.SkinFromParams(id, dispName, material, category, currency, price, donatorPrice, donatorOnly, steamgroupOnly, nameTagOnly, purchasable, weaponTblSize)
	local skin = {
		id = id,
		dispName = dispName,
		material = material,
		category = category,
		currency = currency,
		price = price,
		donatorPrice = donatorPrice,
		donatorOnly = donatorOnly,
		steamgroupOnly = steamgroupOnly,
		nameTagOnly = nameTagOnly,
		purchasable = purchasable,
		weaponTbl = {}
	}

	for i = 1, weaponTblSize do
		table.insert(skin.weaponTbl, net.ReadString())
	end

	return skin
end

local modelMatCache = {}
local skipMatFlags = bit.bor(4, 128, 2097152)

function SH_EASYSKINS.GetModelMaterials(model, class, isViewModel)
	if class ~= nil then
		local vmMats, wmMats = SH_EASYSKINS.WeaponWorkaroundMaterials(class)
		if vmMats ~= nil and wmMats ~= nil then
			return isViewModel and vmMats or wmMats
		end
	end

	local modelPath = model:GetModel()

	if !modelMatCache[modelPath] then
		modelMatCache[modelPath] = model:GetMaterials()
	end

	return modelMatCache[modelPath]
end

function SH_EASYSKINS.GetAllowedIndexesForMaterialChange(model, wep, isViewModel)
	local cacheID = isViewModel and 1 or 2

	if wep and wep.__indexCache and wep.__indexCache[cacheID] and not wep.__invalidateIndexes[cacheID] then
		return wep.__indexCache[cacheID]
	end

	local modelMats = SH_EASYSKINS.GetModelMaterials(model)
	local indexes = {}

	for i = 1, #modelMats do
		if bit.band(Material(modelMats[i]):GetInt("$flags") or 0, skipMatFlags) == 0 then
			table.insert(indexes, i - 1)
		end
	end

	if wep then
		wep.__indexCache = wep.__indexCache or {}
		wep.__indexCache[cacheID] = indexes
		wep.__invalidateIndexes = wep.__invalidateIndexes or {}
		wep.__invalidateIndexes[cacheID] = false
	end

	return indexes
end

function SH_EASYSKINS.ApplySkinToModel(model, material, wep, isViewModel)
	if !IsValid(model, wep) then return end

	local indexes = SH_EASYSKINS.GetAllowedIndexesForMaterialChange(model, wep, isViewModel)

	model:SetSubMaterial()

	for i = 1, #indexes do
		model:SetSubMaterial(indexes[i], material)
	end

	if material == "models/wireframe.vmt" then
		local parent = model:GetParent()
		local colorPly

		if IsValid(parent) and parent:IsPlayer() then
			colorPly = parent
		elseif isViewModel then
			colorPly = LocalPlayer()
		end

		if IsValid(colorPly) then
			local colorVec = colorPly:GetPlayerColor()
			local r = math.floor(colorVec.x * 255)
			local g = math.floor(colorVec.y * 255)
			local b = math.floor(colorVec.z * 255)
			model:SetColor(Color(r, g, b))

			if isViewModel and IsValid(wep) then
				wep.__esVMWireframe = true
			end
		end
	end
end

if CLIENT then

	local function UpdateClientSkin()
		local id = net.ReadInt(16)
		local dispName = net.ReadString()
		local material = net.ReadTable()
		local category = net.ReadTable()
		local currency = net.ReadString()
		local price = net.ReadUInt(32)
		local donatorPrice = net.ReadUInt(32)
		local donatorOnly = net.ReadBool()
		local steamgroupOnly = net.ReadBool()
		local nameTagOnly = net.ReadBool()
		local purchasable = net.ReadBool()
		local weaponTblSize = net.ReadInt(16)

		local skin = SH_EASYSKINS.SkinFromParams(id, dispName, material, category, currency, price, donatorPrice, donatorOnly, steamgroupOnly, nameTagOnly, purchasable, weaponTblSize)

		local _, index = SH_EASYSKINS.GetSkin(id)

		if table.IsEmpty(skin.material) then
			if index then
				table.remove(skinList, index)
			end
		elseif index == nil then
			table.insert(skinList, skin)
		else
			skinList[index] = skin
		end
	end
	net.Receive("cl_easyskins_UpdateClientSkin", UpdateClientSkin)

	local function ResetSkins()
		skinList = {}
	end
	net.Receive("cl_easyskins_ResetSkinList", ResetSkins)

end

if SERVER then

	util.AddNetworkString("cl_easyskins_UpdateClientSkin")
	function SV_EASYSKINS.UpdateClientSkin(skin, targets)
		targets = targets or player.GetHumans()

		net.Start("cl_easyskins_UpdateClientSkin")
			net.WriteInt(skin.id, 16)
			net.WriteString(skin.dispName)
			net.WriteTable(skin.material)
			net.WriteTable(skin.category)
			net.WriteString(skin.currency)
			net.WriteUInt(skin.price, 32)
			net.WriteUInt(skin.donatorPrice, 32)
			net.WriteBool(skin.donatorOnly)
			net.WriteBool(skin.steamgroupOnly)
			net.WriteBool(skin.nameTagOnly)
			net.WriteBool(skin.purchasable)
			net.WriteInt(#skin.weaponTbl, 16)
			for i = 1, #skin.weaponTbl do
				net.WriteString(skin.weaponTbl[i])
			end
		net.Send(targets)
	end

	function SV_EASYSKINS.SetSkins(skins)
		skinList = skins
		for i = 1, #skins do
			SV_EASYSKINS.UpdateClientSkin(skins[i])
		end
	end

	util.AddNetworkString("cl_easyskins_ResetSkinList")
	function SV_EASYSKINS.ResetSkins()
		skinList = {}
		net.Start("cl_easyskins_ResetSkinList")
		net.Broadcast()
	end

end

