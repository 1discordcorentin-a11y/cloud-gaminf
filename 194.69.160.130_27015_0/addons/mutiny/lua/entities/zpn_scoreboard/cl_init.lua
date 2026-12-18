-- oink.industries
-- lua source: addons/mutiny/lua/entities/zpn_scoreboard/cl_init.lua

include("shared.lua")

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
	if zpn and zpn.Scoreboard then
		zpn.Scoreboard.Initialize(self)
	end
end

function ENT:DrawTranslucent()
	self:Draw()
end

function ENT:Draw()
	self:DrawModel()
	if zpn and zpn.Scoreboard then
		zpn.Scoreboard.OnDraw(self)
	end
end

function ENT:Think()
	if zpn and zpn.Theme and zpn.Theme.Scoreboard then
		zpn.Theme.Scoreboard.onthink(self)
	end
end

function ENT:OnRemove()
	self:StopParticles()
end

