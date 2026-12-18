-- oink.industries
-- lua source: addons/mutiny/lua/effects/env_csgo_particlesmokegrenade.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

function EFFECT:Init( data )
emitter = ParticleEmitter( data:GetOrigin() )
local particle = emitter:Add( "csgo/particle/particle_smokegrenade", data:GetOrigin() )
particle:SetDieTime( 2 )
particle:SetStartAlpha( 255 )
particle:SetEndAlpha( 0 )
particle:SetStartSize( 128 )
particle:SetEndSize( 192 )
particle:SetVelocity( Vector( math.Rand( -96, 96 ), math.Rand( -96, 96 ), math.Rand( -96, 96 ) ) )
particle:SetColor( 100, 100, 100 )
particle:SetCollide( true )
particle:SetBounce( 1 )
emitter:Finish()
end

function EFFECT:Render()
end
