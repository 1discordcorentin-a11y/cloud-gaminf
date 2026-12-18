-- oink.industries
-- lua source: addons/mutiny/lua/entities/cityworker_hydrant/cl_init.lua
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

    self.sound = CreateSound( self, "ambient/water/water_flow_loop1.wav" )
    self.sound:SetSoundLevel( 60 )

end

function ENT:OnRemove()
    if IsValid( self.sound ) then
        self.sound:Stop()
    end
end

function ENT:Think()
    if self:GetLeaking() then
        if not self.sound:IsPlaying() then
            self.sound:Play()
        end

        if EntGetPos(LocalPlayer()):Distance( EntGetPos(self) ) <= 2048 then
            if CurTime() > self.nextEmit then
                local v = Vector( 0, 70, 550 )
                v:Rotate( EntGetAngles(self) )

                local water = self.emitter:Add( "effects/splash"..2 ^ math.random( 0, 2 ), self:LocalToWorld( Vector( 0, 0, 35 ) ) )
                water:SetVelocity( v )
                water:SetDieTime( 2 )
                water:SetStartAlpha( 200 )
                water:SetEndAlpha( 50 )
                water:SetAngles( AngleRand() )
                water:SetStartSize( 10 )
                water:SetEndSize( 50 )
                water:SetGravity( Vector( 0, 0, -600 ) )
                water:SetColor( 255, 255, 255 )
                water:SetAirResistance( 0 )

                self.nextEmit = CurTime() + 0.02
            end
        end
    else
        if self.sound:IsPlaying() then
            self.sound:Stop()
        end
    end

    self:DrawModel()
end
