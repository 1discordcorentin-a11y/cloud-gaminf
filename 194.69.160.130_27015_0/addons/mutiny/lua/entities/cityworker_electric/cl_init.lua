-- oink.industries
-- lua source: addons/mutiny/lua/entities/cityworker_electric/cl_init.lua
include( "shared.lua" )

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

function ENT:Initialize()
    self.emitter = ParticleEmitter( EntGetPos(self) )
    self.nextEmit = 0
end

function ENT:OnRemove()
    if IsValid( self.emitter ) then
        self.emitter:Finish()
    end
end

function ENT:Think()
    if CurTime() >= self.nextEmit then
        local sparks = EffectData()
		sparks:SetOrigin( EntGetPos(self) )
		sparks:SetNormal( EntGetAngles(self):Forward() )
		sparks:SetMagnitude( math.Rand( 1, 4 ) )
        sparks:SetEntity( self )

		util.Effect( "TeslaHitboxes", sparks, true, true )
        util.Effect( "ElectricSpark", sparks, true, true )

        self:EmitSound( "ambient/energy/spark"..math.random( 1, 6 )..".wav", 55 )

        self.nextEmit = CurTime() + math.Rand( 0.5, 2 )
    end
end
