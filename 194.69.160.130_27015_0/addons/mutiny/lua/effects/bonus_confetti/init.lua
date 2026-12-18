-- oink.industries
-- lua source: addons/mutiny/lua/effects/bonus_confetti/init.lua
function EFFECT:Init( data )
	local vOffset = data:GetOrigin()
	local Color = data:GetStart()

	local NumParticles = 50
	local emitter = ParticleEmitter( vOffset, true )

	for i=0, NumParticles do
		local Pos = Vector( math.Rand( -0.5, 0.5 ), math.Rand( -0.5, 0.5 ), math.Rand( -0.5, 0.5 ) )

		local particle = emitter:Add( Material( "materials/craphead_scripts/mining/sparkling.png" ), vOffset + Pos * 8 )
		if ( particle ) then
			particle:SetVelocity( Pos * 800 )

			particle:SetLifeTime( 0 )
			particle:SetDieTime( 10 )

			particle:SetStartAlpha( 255 )
			particle:SetEndAlpha( 255 )

			local Size = math.Rand( 3, 10 )
			particle:SetStartSize( Size )
			particle:SetEndSize( 0 )

			particle:SetRoll( math.Rand( 0, 360 ) )
			particle:SetRollDelta( math.Rand( -2, 2 ) )

			particle:SetAirResistance( 400 )
			particle:SetGravity( Vector( 0, 0, -100 ) )

			particle:SetColor( math.random( 0, 255 ), math.random( 0, 255 ), math.random( 0, 255 ) )

			particle:SetCollide( true )

			particle:SetAngleVelocity( Angle( math.Rand( -160, 160 ), math.Rand( -160, 160 ), math.Rand( -160, 160 ) ) )

			particle:SetBounce( 1 )
			particle:SetLighting( true )
		end
	end

	emitter:Finish()
end

function EFFECT:Think()
	return false
end

function EFFECT:Render()
end
