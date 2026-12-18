-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/bullet_types/sh_piercing.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs
local LocalPlayer = LocalPlayer
local FrameTime = FrameTime

local TYPE = ABT.RegisterBulletType("piercing")

local PIERCEABLE = {
	prop_physics = true, prop_physics_multiplayer = true, prop_dynamic = true, prop_door_rotating = true,
	func_door = true, func_door_rotating = true, func_movelinear = true, func_breakable = true
}

local function Pierceable(ent)
	return IsValid(ent) && PIERCEABLE[ent:GetClass()] && !ent:IsNPC() && !ent:IsNextBot()
end

function TYPE:Bullet(tbl)
	local tr = tbl.Attacker:GetEyeTrace()
	if(Pierceable(tr.Entity)) then
		tbl.IgnoreEntity = tr.Entity
		tbl.ABTPierceEntry = tr.HitPos
		tbl.Damage = tbl.Damage * self:Config().penetrateDamageMultiplier
	end
end

local shots = {}
function TYPE:ShotConnected(attacker, tr)
	if ABT.Feedback then return end
	if(SERVER) then return end

	local eyeTr = attacker:GetEyeTrace()
	if(Pierceable(eyeTr.Entity)) then
		local effectTr = util.TraceLine({
			start = eyeTr.StartPos,
			endpos = tr.HitPos,
			filter = attacker
		})

		local data = EffectData()
		data:SetOrigin(effectTr.HitPos)
		util.Effect("cball_bounce", data, true, true)

		shots[tr] = true
		timer.Simple(FrameTime(), function()
			shots[tr] = nil
		end)
	end
end

local matMissed = Material("cable/cable2")
local matHit = Material("cable/green")
TYPE:Hook("PostDrawOpaqueRenderables", function()
	local pos = ABT.GetMuzzlePos(LocalPlayer())
	if(!pos) then return end

	for tr, _ in pairs(shots) do
		render.SetMaterial(tr.Entity:IsPlayer() && matHit || matMissed)
		render.DrawBeam(pos, tr.HitPos, 1, 0, 12.5, Color(255, 255, 255, 255))
	end
end)

