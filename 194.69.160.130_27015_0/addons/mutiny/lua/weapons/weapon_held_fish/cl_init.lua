-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_held_fish/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local EntGetClass = EntMeta.GetClass
local EntGetPos = EntMeta.GetPos
local PlyGetActiveWeapon = PlyMeta.GetActiveWeapon
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local CurTime = CurTime
local ipairs = ipairs

local RIGHT_HAND = "ValveBiped.Bip01_R_Hand"

surface.CreateFont("HeldFish:Name", {
	font = "Montserrat Bold",
	size = 64,
	weight = 700,
	antialias = true,
})

surface.CreateFont("HeldFish:Size", {
	font = "Montserrat",
	size = 40,
	weight = 500,
	antialias = true,
})

function SWEP:GetEffectiveScale()
	local s = self:GetHeldFishScale()
	if not s or s <= 0 then return 1 end
	return s > 1 and s or 1
end

function SWEP:EnsureFishModel()
	local model = self:GetHeldFishModel()
	if not model or model == "" then
		if IsValid(self.FishWM) then self.FishWM:Remove() end
		self.FishWM = nil
		self.FishWMPath = nil
		return nil
	end

	if not IsValid(self.FishWM) or self.FishWMPath ~= model then
		if IsValid(self.FishWM) then self.FishWM:Remove() end
		self.FishWM = ClientsideModel(model, RENDERGROUP_OPAQUE)
		if IsValid(self.FishWM) then
			self.FishWM:SetNoDraw(true)
		end
		self.FishWMPath = model
	end

	return self.FishWM
end

local function PlaceFish(mdl, pos, yaw, scale)
	local flat = Angle(0, yaw, 0)
	local dropPos = pos + flat:Forward() * 6 + flat:Up() * 2

	local ang = Angle(0, yaw + 90, 0)
	ang:RotateAroundAxis(ang:Forward(), 12)

	mdl:SetModelScale(scale)
	mdl:SetPos(dropPos)
	mdl:SetAngles(ang)
	mdl:SetupBones()
	mdl:DrawModel()
end

function SWEP:DrawWorldModel()
	local owner = self:GetOwner()
	if not IsValid(owner) then return end
	if owner == LocalPlayer() and not owner:ShouldDrawLocalPlayer() then return end

	local mdl = self:EnsureFishModel()
	if not IsValid(mdl) then return end

	local handPos
	local bone = owner:LookupBone(RIGHT_HAND)
	if bone then
		local bp = owner:GetBonePosition(bone)
		if bp and bp ~= EntGetPos(owner) then handPos = bp end
	end
	if not handPos then
		handPos = owner:EyePos() - Vector(0, 0, 12)
	end

	PlaceFish(mdl, handPos, owner:EyeAngles().y, self:GetEffectiveScale())
end

local heldFishWeps = {}
for _, w in ipairs(ents.FindByClass("weapon_held_fish")) do
	heldFishWeps[w] = true
end

function SWEP:Initialize()
	self:SetHoldType(self.HoldType)
	heldFishWeps[self] = true
end

function SWEP:OnRemove(fullUpdate)
	if not fullUpdate then
		heldFishWeps[self] = nil
	end
	if IsValid(self.FishWM) then
		self.FishWM:Remove()
		self.FishWM = nil
	end
end

local heldFishPlys = {}
local nextHeldScan = 0
local labelUp = Vector(0, 0, 14)
local nameCol = Color(255, 255, 255)
local sizeCol = Color(235, 235, 235)

hook.Add("PostDrawTranslucentRenderables", "HeldFish:Labels", function(bDepth, bSkybox)
	if bDepth or bSkybox then return end

	local lp = LocalPlayer()
	if not IsValid(lp) then return end

	local ct = CurTime()
	if ct >= nextHeldScan then
		nextHeldScan = ct + 0.2
		local n = 0
		for w in pairs(heldFishWeps) do
			if IsValid(w) then
				local p = w:GetOwner()
				if IsValid(p) and p ~= lp and p:IsPlayer() and p:Alive() and PlyGetActiveWeapon(p) == w and w.GetHeldFishName then
					n = n + 1
					heldFishPlys[n] = p
				end
			else
				heldFishWeps[w] = nil
			end
		end
		for i = #heldFishPlys, n + 1, -1 do
			heldFishPlys[i] = nil
		end
	end

	if #heldFishPlys == 0 then return end

	local ang = lp:EyeAngles()
	ang.p = 0
	ang.r = 0
	ang:RotateAroundAxis(ang:Right(), 90)
	ang:RotateAroundAxis(ang:Up(), -90)

	local lpPos = lp:EyePos()

	for i = 1, #heldFishPlys do
		local p = heldFishPlys[i]
		local w = IsValid(p) and PlyGetActiveWeapon(p)

		if IsValid(w) and EntGetClass(w) == "weapon_held_fish" then
			local name = w:GetHeldFishName()
			local pos = p:EyePos() + labelUp
			local dist = lpPos:Distance(pos)
			local alpha = math.Clamp(1 - (dist / 1200), 0, 1) * 255

			if name and name ~= "" and alpha > 0 then
				local rarity = w:GetHeldFishRarity()
				local rarityData = FISHING.Rarities and FISHING.Rarities[rarity]
				local rc = rarityData and rarityData.color or color_white
				local rarityName = rarityData and rarityData.name or rarity
				local sizeStr = string.format("%.1f lb", w:GetHeldFishWeight() or 0) .. "  " .. rarityName

				nameCol.r, nameCol.g, nameCol.b, nameCol.a = rc.r, rc.g, rc.b, alpha
				sizeCol.a = alpha * 0.85

				local scale = math.Clamp(0.1 + (1 - dist / 1200) * 0.08, 0.1, 0.18)

				cam.Start3D2D(pos, ang, scale)
					draw.SimpleText(name, "HeldFish:Name", 0, -25, nameCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
					draw.SimpleText(sizeStr, "HeldFish:Size", 0, 45, sizeCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
				cam.End3D2D()
			end
		end
	end
end)

