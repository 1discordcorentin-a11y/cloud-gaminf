-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/shared/sh_materials.lua
local materialList = {}

function SH_EASYSKINS.GetMaterialNameFromPath(path)
	local pathSplit = string.Split(path, "/")
	local materialNameFull = pathSplit[#pathSplit]
	local materialName = string.Split(materialNameFull, ".vmt")[1]
	return materialName:gsub("^%l", string.upper)
end

function SH_EASYSKINS.GetMaterialList()
	return materialList
end

function SH_EASYSKINS.GetMaterial(id)
	for i = 1, #materialList do
		if materialList[i].id == id then
			return materialList[i], i
		end
	end
end

function SH_EASYSKINS.GetMaterialByPath(path)
	for i = 1, #materialList do
		if materialList[i].path == path then
			return materialList[i], i
		end
	end
end

function SH_EASYSKINS.ResolveMaterial(ref)
	if isnumber(ref) then
		return SH_EASYSKINS.GetMaterial(ref)
	elseif isstring(ref) then
		local mat, idx = SH_EASYSKINS.GetMaterialByPath(ref)
		if mat then return mat, idx end

		for i = 1, #materialList do
			if materialList[i].name == ref then
				return materialList[i], i
			end
		end

		local asNum = tonumber(ref)
		if asNum then
			return SH_EASYSKINS.GetMaterial(asNum)
		end
	end
end

function SH_EASYSKINS.CanRemoveMaterial(material)
	for _, skin in pairs(SH_EASYSKINS.GetSkins()) do
		if skin.material.path == material.path then
			return false
		end
	end
	return material.isRemovable
end

local vmtCache = {}

function SH_EASYSKINS.GetVMTFromPath(path)
	if vmtCache[path] == nil then
		vmtCache[path] = file.Read("materials/" .. path, "GAME")
	end
	return vmtCache[path] or ""
end

local animatedMatCache = {}

function SH_EASYSKINS.IsMaterialAnimated(material)
	local matIsObj = istable(material)

	if matIsObj and material.isAnimated ~= nil then
		return material.isAnimated
	elseif animatedMatCache[material] ~= nil then
		return animatedMatCache[material]
	end

	local path = matIsObj and material.path or material
	local vmtFile = SH_EASYSKINS.GetVMTFromPath(path)
	local isAnimatedTexture = string.find(vmtFile, "AnimatedTexture") ~= nil
	local isTextureScroll = string.find(vmtFile, "TextureScroll") ~= nil
	local isAnimated = (isAnimatedTexture or isTextureScroll) and SH_EASYSKINS.EXTRAMATERIALS[path] == nil

	if matIsObj then
		material.isAnimated = isAnimated
	else
		animatedMatCache[material] = isAnimated
	end

	return isAnimated
end

function SH_EASYSKINS.IsMaterialSpecial(material)
	return SH_EASYSKINS.SPECIALMATERIALS[material.name]
end

if CLIENT then

	local animatedMaterialCache = {}

	function CL_EASYSKINS.AnimatedVMTToUnlitGeneric(matPath)
		if animatedMaterialCache[matPath] == nil then
			animatedMaterialCache[matPath] = CreateMaterial(matPath .. "_unlitgeneric", "UnlitGeneric", {
				["$basetexture"] = matPath,
				["$vertexcolor"] = 1,
				["$vertexalpha"] = 1,
				["$translucent"] = 1,
				["$nolod"] = 1,
				["Proxies"] = {
					["AnimatedTexture"] = {
						["animatedtexturevar"] = "$basetexture",
						["animatedtextureframenumvar"] = "$frame",
						["animatedtextureframerate"] = "15"
					}
				}
			})
		end
		return animatedMaterialCache[matPath]
	end

	local materialCache = {}

	function CL_EASYSKINS.VMTToUnlitGeneric(matPath)
		if materialCache[matPath] == nil then
			materialCache[matPath] = CreateMaterial(matPath .. "_unlitgeneric", "UnlitGeneric", {
				["$basetexture"] = matPath,
				["$vertexcolor"] = 1,
				["$vertexalpha"] = 1,
				["$translucent"] = 1,
				["$nolod"] = 1
			})
		end
		return materialCache[matPath]
	end

	function CL_EASYSKINS.ShopPreviewIsOpen()
		return false
	end

	local materialBuffer = {}
	local expectedTotal = 0

	local function UpdateClientMaterials()
		local totalMaterials = net.ReadInt(16)
		local startIdx = net.ReadInt(16)
		local endIdx = net.ReadInt(16)
		local isLastBatch = net.ReadBool()

		if startIdx == 1 then
			materialBuffer = {}
			expectedTotal = totalMaterials
		end

		for i = startIdx, endIdx do
			materialBuffer[i] = net.ReadTable()
		end

		if isLastBatch then
			local newMaterialList = {}
			for i = 1, expectedTotal do
				if materialBuffer[i] then
					table.insert(newMaterialList, materialBuffer[i])
				end
			end
			materialList = newMaterialList
			materialBuffer = {}
		end
	end
	net.Receive("cl_easyskins_UpdateClientMaterials", UpdateClientMaterials)

end

if SERVER then

	util.AddNetworkString("cl_easyskins_UpdateClientMaterials")
	function SV_EASYSKINS.UpdateClientMaterials(targets)
		targets = targets or player.GetHumans()

		local mats = SH_EASYSKINS.GetMaterialList()
		local batchSize = 10
		local totalMaterials = #mats

		for i = 1, totalMaterials, batchSize do
			local endIdx = math.min(i + batchSize - 1, totalMaterials)
			local isLastBatch = endIdx >= totalMaterials

			net.Start("cl_easyskins_UpdateClientMaterials")
				net.WriteInt(totalMaterials, 16)
				net.WriteInt(i, 16)
				net.WriteInt(endIdx, 16)
				net.WriteBool(isLastBatch)
				for j = i, endIdx do
					net.WriteTable(mats[j])
				end
			net.Send(targets)
		end
	end

	function SV_EASYSKINS.SetMaterials(materials)
		materialList = {}
		table.Add(materialList, materials)
		SV_EASYSKINS.UpdateClientMaterials()
	end

end

