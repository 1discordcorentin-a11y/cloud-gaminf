-- oink.industries
-- lua source: addons/mutiny/lua/abt/src/bullet_types/sh_tracer.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local TYPE = ABT.RegisterBulletType("tracer")

function TYPE:Bullet(tbl)
	tbl.Tracer = 0
end

function TYPE:ShotConnected(attacker, tr)
	if(SERVER) then return end

	local muzzlePos = ABT.GetMuzzlePos(attacker)
	if(!muzzlePos) then return end

	local data = EffectData()
	data:SetOrigin(tr.HitPos)
	data:SetStart(muzzlePos)
	data:SetEntity(attacker:GetActiveWeapon())
	data:SetScale(self:Config().speed)

	util.Effect("AR2Tracer", data, true, true)
end
