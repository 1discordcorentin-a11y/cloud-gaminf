-- oink.industries
-- lua source: addons/mutiny/lua/entities/blues_decals/cl_init.lua
include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local EntGetClass = EntMeta.GetClass
local EntIsDormant = EntMeta.IsDormant
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

include("entities/blues_decals/blues_decal_config.lua")

local registeredEnts = {}
local decals = {}
function ENT:Initialize()
	self.clientOverride = false
	self.clientOverrideScale = Vector(1000,1000,0)
	self.clientOverrideColor = Vector(255,255,255)
	self.clientOverrideAlpha = 255

	registeredEnts[self:EntIndex()] = self
	decals[self] = true

	if self:GetImgurID() ~= nil and self:GetImgurID() ~= "" then
		timer.Simple(1, function()
			self:RefreshMaterial()
		end)
	end
end

function ENT:OnRemove()
	registeredEnts[self:EntIndex()] = nil
	decals[self] = nil
end

function ENT:RefreshMaterial(customID)
	self.mat = nil
	if customID then
		BluesDecals.ImageLoader.GetMaterial(customID, function(mat)
			self.mat = mat
		end)
	else
		BluesDecals.ImageLoader.GetMaterial(self:GetImgurID(), function(mat)
			self.mat = mat
		end)
	end
end

function ENT:Draw()

end

function ENT:Think()
	self:SetNextClientThink(CurTime() + 10)
	return true
end

local localPlyPos
hook.Add("Think", "BLUESDECALS:CacheLocalPos", function()
	local lp = LocalPlayer()
	if IsValid(lp) then localPlyPos = EntGetPos(lp) end
end)

function ENT:DrawImage()
	if not localPlyPos then return end
	if EntIsDormant(self) then return end
	local pos = EntGetPos(self)
	if VecDistToSqr(localPlyPos, pos) > 6250000 then return end

	local scale = self:GetImageScale()
	local color = self:GetImageColor()
	local alpha = self:GetImageAlpha()

	if not self._cachedColor then self._cachedColor = Color(0, 0, 0, 0) end
	if self.clientOverride then
		scale = self.clientOverrideScale
		self._cachedColor.r = self.clientOverrideColor.r
		self._cachedColor.g = self.clientOverrideColor.g
		self._cachedColor.b = self.clientOverrideColor.b
		self._cachedColor.a = self.clientOverrideAlpha
	else
		self._cachedColor.r = color.r
		self._cachedColor.g = color.g
		self._cachedColor.b = color.b
		self._cachedColor.a = alpha
	end
	color = self._cachedColor

	local ang = EntGetAngles(self)
	local up = ang:Up()
	ang:RotateAroundAxis(up,90)

	cam.Start3D2D( pos + (up * -1.7), ang, 0.05 )
		if self.mat ~= nil and self.mat ~= false then
			surface.SetDrawColor(color)
			surface.SetMaterial(self.mat)
			surface.DrawTexturedRectRotated(0, 0, scale.x, scale.y, 0)
		else
			if self.mat ~= false then
				surface.SetDrawColor(255, 255, 255, 255)
				surface.SetMaterial(BluesDecals.UI.Materials.loading)
				surface.DrawTexturedRectRotated(0,0, 1000, 1000, (CurTime() * -250) % 360)
			end
		end
	cam.End3D2D()
end

net.Receive("BLUESDECALS:RefreshMaterial", function()
	local e = net.ReadEntity()

	if IsValid(e) then
		e:RefreshMaterial()
	end
end)

hook.Add("PostDrawTranslucentRenderables", "BLUESDECALS:DrawCam3D2D", function(bDrawingDepth, bDrawingSkybox)
    if bDrawingDepth or bDrawingSkybox then return end
    for decal in pairs(decals) do
        if IsValid(decal) then
            decal:DrawImage()
        end
    end
end)

for _, ent in ipairs(ents.FindByClass("blues_decals")) do
	decals[ent] = true
end

