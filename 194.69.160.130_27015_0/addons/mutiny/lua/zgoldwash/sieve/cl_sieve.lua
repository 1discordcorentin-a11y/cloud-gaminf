-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/sieve/cl_sieve.lua

if SERVER then return end
local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetOwner = EntMeta.GetOwner
local VecDistToSqr = VecMeta.DistToSqr
local PlyTeam = PlyMeta.Team
local PlyGetActiveWeapon = PlyMeta.GetActiveWeapon
local IsValid = IsValid
local LocalPlayer = LocalPlayer

zgw = zgw or {}
zgw.Sieve = zgw.Sieve or {}

function zgw.Sieve.Initialize(swep)
    swep:SetHoldType(swep.HoldType)
    swep.Wait = 1

    swep.LastUse = 1
end

function zgw.Sieve.Secondary(swep)
    swep:StopSound("zgw_sieve_looped")
end

function zgw.Sieve.Deploy(swep)
    swep:StopSound("zgw_sieve_looped")
end

function zgw.Sieve.Holster(swep)
    swep:StopSound("zgw_sieve_looped")
end

function zgw.Sieve.DrawBar(pos_x, pos_y, w, h, max, cur, color)

    local x, y = pos_x, pos_y
    local bar_width = (w / max) * cur
    draw.RoundedBox(0, x, y, math.Clamp(bar_width, 0, w), h, color)
    draw.SimpleText(cur .. zgw.config.UoM, zclib.GetFont("zclib_font_medium"), x + w / 2, y + h / 2, zgw.default_colors["black03"], TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function zgw.Sieve.DrawHUD(swep)

end

function zgw.Sieve.Think(swep)
    local vm = EntGetOwner(swep):GetViewModel()
    if IsValid(vm) then
        local scale = math.Clamp((1.1 / zgw.config.Sieve.MaxDirt) * swep:GetDirt(),0,1.1)
        vm:ManipulateBoneScale( vm:LookupBone( "dirt_scale" ) or 0, Vector(scale,scale,scale) )
    end

    zclib.util.LoopedSound(swep, "zgw_sieve_looped", swep:GetDirt() > 0 and ((swep.Wait + 0.2) > CurTime()) and zgw.Sieve.HasWater(swep))
end

function zgw.Sieve.Reload(swep)
end

function zgw.Sieve.Primary(swep)
    if not IsValid(swep) then return end
    if swep:GetNextPrimaryFire() > CurTime() then return end
    if not IsFirstTimePredicted() then return end

    if CurTime() < (swep.Wait or 1) then
        return
    end
    swep.Wait = CurTime() + 0.9
    swep.LastUse = CurTime()

    local HasDirt = swep:GetDirt() > 0
    local HasWater = zgw.Sieve.HasWater(swep)

    if HasDirt and HasWater then

        swep:EmitSound("zgw_water_splash")

        if swep.effect and IsValid(swep.effect) then
            swep.effect:StopEmissionAndDestroyImmediately()
            swep.effect = nil
        end

        local vm = EntGetOwner(swep):GetViewModel()
        local attach = vm:GetAttachment(1)
        if not attach then return end

        local emitter = CreateParticleSystem(vm, "zgw_water_wash", PATTACH_POINT_FOLLOW, 1, Vector(0,0,0))
        if emitter and IsValid(emitter) then
            emitter:StartEmission(true)
            emitter:SetShouldDraw(false)
            swep.effect = emitter
        end

    end

    if IsValid(EntGetOwner(swep)) then
        EntGetOwner(swep):SetAnimation(PLAYER_ATTACK1)
    end
end

function zgw.Sieve.PostDrawViewModel(vm,swep,ply)
    if not IsValid(swep) then return end

    if swep.effect && IsValid(swep.effect) then
        swep.effect:Render()
    end
end

