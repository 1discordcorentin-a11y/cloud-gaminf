-- oink.industries
-- lua source: addons/mutiny/lua/zrush/drillhole/cl_drillhole.lua

if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zrush = zrush or {}
zrush.DrillHole = zrush.DrillHole or {}
zrush.DrillHole.List = zrush.DrillHole.List or {}

function zrush.DrillHole.Initialize(DrillHole)
    DrillHole.HasEffect = false
    DrillHole.LastState = "nil"
end

function zrush.DrillHole.Think(DrillHole)
	zrush.DrillHole.List[DrillHole] = true
    if zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(DrillHole), 1000) then

        local cur_state = DrillHole:GetState()
        if (cur_state == ZRUSH_STATE_NEEDBURNER) and (DrillHole.LastSplash == nil or CurTime() > DrillHole.LastSplash) then
            zclib.Effect.ParticleEffectAttach("zrush_butangas", PATTACH_POINT_FOLLOW, DrillHole, 0)
            DrillHole.LastSplash = CurTime() + 0.25
        end

        local ReachedOil = DrillHole:GetPipes() >= DrillHole:GetNeededPipes() and not IsValid(DrillHole:GetParent()) and DrillHole:GetOilAmount() > 0 and cur_state ~= ZRUSH_STATE_NEEDBURNER
        if ReachedOil and (DrillHole.LastSplash == nil or CurTime() > DrillHole.LastSplash) then
            zclib.Effect.ParticleEffectAttach("zrush_drillhole_splash", PATTACH_POINT_FOLLOW, DrillHole, 1)
            DrillHole.LastSplash = CurTime() + 0.25
        end

        zrush.util.LoopedSound(DrillHole, "zrush_sfx_butangas", cur_state == ZRUSH_STATE_NEEDBURNER, 100)
        zrush.util.LoopedSound(DrillHole, "zrush_sfx_oil", ReachedOil, 100)
    end
end

function zrush.DrillHole.OnRemove(DrillHole)
    DrillHole:StopSound("zrush_sfx_butangas")
    DrillHole:StopSound("zrush_sfx_oil")
    DrillHole:StopParticles()
    zrush.DrillHole.List[DrillHole] = nil
end

local vec01 = Vector(0,0,5)
function zrush.DrillHole.Draw(DrillHole)

	if not zclib.util.InDistance(EntGetPos(LocalPlayer()), EntGetPos(DrillHole), 300) then return end

	if DrillHole:GetPipes() >= DrillHole:GetNeededPipes() and not IsValid(DrillHole:GetParent()) and DrillHole:GetOilAmount() > 0 and DrillHole:GetState() ~= ZRUSH_STATE_NEEDBURNER then
		local pos = DrillHole:LocalToWorld(vec01)
		pos = pos:ToScreen()
		draw.SimpleText(DrillHole:GetOilAmount() .. zrush.config.UoM, zclib.GetFont("zclib_font_big"), pos.x,pos.y, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
	end
end

zclib.Hook.Add("HUDPaint", "zrush.DrillHole.Draw", function(ply, text)
	for k,v in pairs(zrush.DrillHole.List) do
		if IsValid(k) then
			zrush.DrillHole.Draw(k)
		else
			zrush.DrillHole.List[k] = nil
		end
	end
end)

