-- oink.industries
-- lua source: addons/mutiny/lua/entities/mty_br_nextbot/cl_init.lua
include("shared.lua")

ENT.RenderGroup = RENDERGROUP_TRANSLUCENT

local matCache = {}

local function PersonaMaterial(cfg)
	local path = cfg and cfg.material or "backrooms/frank"
	local m = matCache[path]
	if not m then
		m = Material(path)
		matCache[path] = m
	end
	return m
end

function ENT:Initialize()
	local cfg = self:GetPersonaConfig() or {}
	local size = cfg.size or 104
	self.SpriteSize = size
	self:SetRenderBounds(Vector(-size * 0.5, -size * 0.5, 0), Vector(size * 0.5, size * 0.5, size), Vector(8, 8, 8))
end

function ENT:Draw()
end

function ENT:DrawTranslucent()
	local cfg = self:GetPersonaConfig()
	local size = self.SpriteSize or (cfg and cfg.size) or 104
	local pos = self:GetPos() + Vector(0, 0, size * 0.5)
	local normal = EyePos() - pos
	normal:Normalize()
	local flat = Vector(normal.x, normal.y, 0)
	flat:Normalize()
	local pitch = math.acos(math.Clamp(normal:Dot(flat), -1, 1)) / 3
	local c = math.cos(pitch)
	local facing = Vector(flat.x * c, flat.y * c, math.sin(pitch) * (normal.z < 0 and -1 or 1))
	render.SetMaterial(PersonaMaterial(cfg))
	render.DrawQuadEasy(pos, facing, size, size, color_white, 180)
end

