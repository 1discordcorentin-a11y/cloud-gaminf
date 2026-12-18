-- oink.industries
-- lua source: addons/mutiny/lua/z_easyskins/client/cl_skins.lua
local EntMeta = FindMetaTable("Entity")
local EntGetClass = EntMeta.GetClass

local noSubmaterialSWEPS = {
	["weapon_ttt_ksg"] = true
}

local function GetCustomBaseVM(vm, wep)
	local workaroundVM = SH_EASYSKINS.WeaponWorkaroundViewModel(vm, wep)
	if workaroundVM ~= nil then
		return workaroundVM
	end
	return vm
end

local vmTintApplied = false

local function ApplyViewModelTint(wep)
	if !wep.__esVMWireframe then return end

	local ply = LocalPlayer()
	if !IsValid(ply) then return end

	local colorVec = ply:GetPlayerColor()
	render.SetColorModulation(colorVec.x, colorVec.y, colorVec.z)
	vmTintApplied = true
end

local function ClearViewModelTint()
	if !vmTintApplied then return end
	vmTintApplied = false
	render.SetColorModulation(1, 1, 1)
end

local function HookViewModelTint(wep)
	if wep.__esVMTintHooked then return end
	wep.__esVMTintHooked = true

	local oldPreDrawViewModel = wep.PreDrawViewModel

	wep.PreDrawViewModel = function(self, ...)
		local suppress = false

		if isfunction(oldPreDrawViewModel) then
			suppress = oldPreDrawViewModel(self, ...)
		end

		if suppress ~= true then
			ApplyViewModelTint(self)
		end

		return suppress
	end
end

function CL_EASYSKINS.ApplyMaterialToVM(vm, wep, material)
	local class = EntGetClass(wep) or ""

	if noSubmaterialSWEPS[class] then
		vm:SetMaterial(material)
	else
		SH_EASYSKINS.ApplySkinToModel(vm, material, wep, true)
	end

	if wep.__esVMWireframe then
		HookViewModelTint(wep)
	end
end

local prevWepSet = nil
local baseCol = Color(255, 255, 255)
local function PreDrawViewModel(vm, ply, wep)
	ClearViewModelTint()

	if IsValid(vm, ply, wep) and !wep.__skinSet then
		wep.__skinSet = true
		wep.__esVMWireframe = nil

		if IsValid(prevWepSet) and prevWepSet ~= wep then
			prevWepSet.__skinSet = false
		end
		prevWepSet = wep

		local class = EntGetClass(wep)
		if SH_EASYSKINS.WEPBLACKLIST[class] then return end

		local vm = GetCustomBaseVM(vm, wep)
		vm:SetSubMaterial()
		vm:SetMaterial()
		vm:SetColor(baseCol)

		local wepOwner = wep:GetOwner() or ply

		if BRICKS_SERVER_GetActiveBoosterSkin then
			local instanceSkin = BRICKS_SERVER_GetActiveBoosterSkin(class)
			if instanceSkin then
				CL_EASYSKINS.ApplyMaterialToVM(vm, wep, instanceSkin.material)
				return
			end
		end

		local purchasedSkin = SH_EASYSKINS.GetEnabledPurchasedSkinByClass(wepOwner, class)

		if purchasedSkin == nil then
			if #SH_EASYSKINS.SETTINGS.BASESKINMATERIAL > 0 then
				CL_EASYSKINS.ApplyMaterialToVM(vm, wep, SH_EASYSKINS.SETTINGS.BASESKINMATERIAL)
			end
			return
		end

		local skin = SH_EASYSKINS.GetSkin(purchasedSkin.skinID)
		if skin == nil then return end

		CL_EASYSKINS.ApplyMaterialToVM(vm, wep, skin.material.path)
	end
end
hook.Add("PreDrawViewModel", "cl_easyskins_PreDrawViewModel", PreDrawViewModel)

hook.Add("PostDrawViewModel", "cl_easyskins_PostDrawViewModel", function()
	ClearViewModelTint()
end)

local function GetCustomBaseWM(wep, material)
	return wep
end

local entTries = {}
local ApplyWorldModelSkin

local function RetryApplyWorldModelSkin(wepIndex, material)
	if entTries[wepIndex] == nil then
		entTries[wepIndex] = 1
	else
		entTries[wepIndex] = entTries[wepIndex] + 1
	end

	if entTries[wepIndex] > 10 then
		entTries[wepIndex] = 0
		return
	end

	timer.Simple(0.1 * entTries[wepIndex], function()
		local success = ApplyWorldModelSkin(wepIndex, material)
		if success then
			entTries[wepIndex] = 0
		end
	end)
end

function ApplyWorldModelSkin(wepIndex, material)
	local wep = Entity(wepIndex)

	if !wep:IsValid() then
		RetryApplyWorldModelSkin(wepIndex, material)
		return false
	end

	local class = EntGetClass(wep) or ""
	local wepOwner = wep:GetOwner() or LocalPlayer()

	if IsValid(wepOwner) then
		hook.Run("cl_easyskins_ApplyWorldModelSkin", wepOwner, class, material)
	end

	if SH_EASYSKINS.NONLINKEDMODELS[class] ~= nil then
		wep:SetMaterial(material)
		return true
	end

	if wep.DrawWorldModel == nil then
		RetryApplyWorldModelSkin(wepIndex, material)
		return false
	end

	wep.__DrawWorldModel = wep.__DrawWorldModel or wep.DrawWorldModel
	local oldDrawWorldModelValid = isfunction(wep.__DrawWorldModel)

	wep.DrawWorldModel = function(self)
		if self.ShowWorldModel == false and self.WElements then
			for _, welement in pairs(self.WElements) do
				local welementModel = welement.modelEnt
				if welement.type == "Model" and IsValid(welementModel) and welementModel:GetSubMaterial(0) ~= material then
					if welement.__esMatCount == nil then
						welement.__esMatCount = #welementModel:GetMaterials()
					end
					welementModel:SetSubMaterial()
					if material ~= "" then
						for i = 1, welement.__esMatCount do
							welementModel:SetSubMaterial(i - 1, material)
						end
					end
				end
			end
		end

		if oldDrawWorldModelValid then
			self:__DrawWorldModel()
		end

		local model = GetCustomBaseWM(self, material)

		if noSubmaterialSWEPS[class] then
			model:SetMaterial(material)
		elseif material == "models/wireframe.vmt" or model:GetSubMaterial(0) ~= material then
			SH_EASYSKINS.ApplySkinToModel(model, material, wep, false)
		end
	end

	return true
end

local function ApplyWorldModelSkinRequest(len, ply)
	local wepIndex = net.ReadInt(16)
	local material = net.ReadString()

	if #SH_EASYSKINS.SETTINGS.BASESKINMATERIAL > 0 and #material == 0 then
		material = SH_EASYSKINS.SETTINGS.BASESKINMATERIAL
	end

	ApplyWorldModelSkin(wepIndex, material)
end
net.Receive("cl_easyskins_ApplyWorldModelSkinRequest", ApplyWorldModelSkinRequest)

