-- oink.industries
-- lua source: addons/mutiny/lua/entities/cocaine_stove/cl_init.lua
include( "shared.lua" )

function ENT:Initialize()
	if MCocaine.Config.StoveSmokeEffect then
		self.emitTime = CurTime()
		
		self.potpos1 = ParticleEmitter( self:GetPos() )
		self.potpos2 = ParticleEmitter( self:GetPos() )
		self.potpos3 = ParticleEmitter( self:GetPos() )
		self.potpos4 = ParticleEmitter( self:GetPos() )
	end
end

local col_white_trans = Color( 255, 255, 255, 75 )

local bg_stripes = Material( "craphead_scripts/the_cocaine_factory/bg_stripes.png" )
local bg_red = Material( "craphead_scripts/the_cocaine_factory/bg_red.png" )

local healthMaxDistSqr = 1500 * 1500

function ENT:DrawTranslucent()
    self:DrawModel()
	
	if MCocaine.Config.ShowStoveHealth then
		local distance = LocalPlayer():GetPos():DistToSqr( self:GetPos() )
		if distance > healthMaxDistSqr then return end

		local pos = self:GetPos()
		local ang = self:GetAngles()

		ang:RotateAroundAxis( ang:Up(), 90 )
		ang:RotateAroundAxis( ang:Forward(), 90 )

		local hp = self:Health()
		if hp ~= self.lastHealth then
			self.lastHealth = hp
			self.healthText = math.Round( hp ) .." HP"
		end

		surface.SetAlphaMultiplier( 1 - distance / healthMaxDistSqr )

		cam.Start3D2D( pos + ang:Up() * 16, ang, 0.09 )
			surface.SetDrawColor( color_white )
			surface.SetMaterial( bg_stripes )
			surface.DrawTexturedRect( -100, -143, 200, 24 )

			surface.SetDrawColor( col_white_trans )
			surface.SetMaterial( bg_red )
			surface.DrawTexturedRect( -100, -143, math.Clamp( hp, 0, 200 ), 24 )

			draw.SimpleTextOutlined( self.healthText, zclib.GetFont("zclib_world_font_mediumsmall"), 0, -132, color_white, 1, 1, 1.4, color_black )
		cam.End3D2D()

		surface.SetAlphaMultiplier( 1 )
	end
end

function ENT:Think()

	local dirty = false

	local cel1 = self:GetCelious1()
	if cel1 >= 0 and cel1 ~= self.lastCel1 then
		self:SetPoseParameter( "thermometer_1", cel1 )
		self.lastCel1 = cel1
		dirty = true
	end

	local cel2 = self:GetCelious2()
	if cel2 >= 0 and cel2 ~= self.lastCel2 then
		self:SetPoseParameter( "thermometer_2", cel2 )
		self.lastCel2 = cel2
		dirty = true
	end

	local cel3 = self:GetCelious3()
	if cel3 >= 0 and cel3 ~= self.lastCel3 then
		self:SetPoseParameter( "thermometer_3", cel3 )
		self.lastCel3 = cel3
		dirty = true
	end

	local cel4 = self:GetCelious4()
	if cel4 >= 0 and cel4 ~= self.lastCel4 then
		self:SetPoseParameter( "thermometer_4", cel4 )
		self.lastCel4 = cel4
		dirty = true
	end

	local gas = self:GetGasAmount()
	if gas >= 0 and gas ~= self.lastGas then
		self:SetPoseParameter( "arrow", gas )
		self.lastGas = gas
		dirty = true
	end

	local plate1 = self:GetPlate1()
	if plate1 ~= self.lastPlate1 then
		self:SetPoseParameter( "button_1", plate1 and 100 or 0 )
		self.lastPlate1 = plate1
		dirty = true
	end

	local plate2 = self:GetPlate2()
	if plate2 ~= self.lastPlate2 then
		self:SetPoseParameter( "button_2", plate2 and 100 or 0 )
		self.lastPlate2 = plate2
		dirty = true
	end

	local plate3 = self:GetPlate3()
	if plate3 ~= self.lastPlate3 then
		self:SetPoseParameter( "button_3", plate3 and 100 or 0 )
		self.lastPlate3 = plate3
		dirty = true
	end

	local plate4 = self:GetPlate4()
	if plate4 ~= self.lastPlate4 then
		self:SetPoseParameter( "button_4", plate4 and 100 or 0 )
		self.lastPlate4 = plate4
		dirty = true
	end


	if not MCocaine.Config.StoveSmokeEffect then
		return
	end
	
	if gas <= 0 then
		return
	end
	
	local cur_time = CurTime()

	if self.emitTime < cur_time then
		if self:GetPlate1() then
			if self:GetBodygroup( 11 ) == 1 then
				if self:GetCelious1() >= MCocaine.Config.MinTemperatureForSmoke then
					local smoke = self.potpos1:Add( "particle/smokesprites_000"..math.random( 1, 9 ), self:GetAttachment( 1 ).Pos )
					smoke:SetVelocity( Vector( 0, 0, math.random( 115, 180 ) ) )
					smoke:SetDieTime( math.Rand( 1, 1 ) )
					smoke:SetStartAlpha( MCocaine.Config.SmokeEffectAlpha )
					smoke:SetEndAlpha( 0 )
					smoke:SetStartSize( math.random( 5, 10 ) )
					smoke:SetEndSize( math.random( 20, 30 ) )
					smoke:SetRoll( math.Rand( 180, 480 ) )
					smoke:SetRollDelta( math.Rand( -3, 3 ) ) 
					smoke:SetColor( 255, 255, 255, MCocaine.Config.SmokeEffectAlpha )
					smoke:SetGravity( Vector( 0, 0, 10 ) )
					smoke:SetAirResistance( 256 )
					
					self.emitTime = cur_time + 0.1
				end
			end
		end
		if self:GetPlate2() then
			if self:GetBodygroup( 12 ) == 1 then
				if self:GetCelious2() >= MCocaine.Config.MinTemperatureForSmoke then
					local smoke = self.potpos2:Add( "particle/smokesprites_000"..math.random( 1, 9 ), self:GetAttachment( 2 ).Pos )
					smoke:SetVelocity( Vector( 0, 0, math.random( 115, 180 ) ) )
					smoke:SetDieTime( math.Rand( 1, 1 ) )
					smoke:SetStartAlpha( MCocaine.Config.SmokeEffectAlpha )
					smoke:SetEndAlpha( 0 )
					smoke:SetStartSize( math.random( 5, 10 ) )
					smoke:SetEndSize( math.random( 20, 30 ) )
					smoke:SetRoll( math.Rand( 180, 480 ) )
					smoke:SetRollDelta( math.Rand( -3, 3 ) ) 
					smoke:SetColor( 255, 255, 255, MCocaine.Config.SmokeEffectAlpha )
					smoke:SetGravity( Vector( 0, 0, 10 ) )
					smoke:SetAirResistance( 256 )
					
					self.emitTime = cur_time + 0.1
				end
			end
		end
		if self:GetPlate3() then
			if self:GetBodygroup( 13 ) == 1 then
				if self:GetCelious3() >= MCocaine.Config.MinTemperatureForSmoke then
					local smoke = self.potpos3:Add( "particle/smokesprites_000"..math.random( 1, 9 ), self:GetAttachment( 3 ).Pos )
					smoke:SetVelocity( Vector( 0, 0, math.random( 115, 180 ) ) )
					smoke:SetDieTime( math.Rand( 1, 2 ) )
					smoke:SetStartAlpha( MCocaine.Config.SmokeEffectAlpha )
					smoke:SetEndAlpha( 0 )
					smoke:SetStartSize( math.random( 5, 10 ) )
					smoke:SetEndSize( math.random( 20, 30 ) )
					smoke:SetRoll( math.Rand( 180, 480 ) )
					smoke:SetRollDelta( math.Rand( -3, 3 ) ) 
					smoke:SetColor( 255, 255, 255, MCocaine.Config.SmokeEffectAlpha )
					smoke:SetGravity( Vector( 0, 0, 10 ) )
					smoke:SetAirResistance( 256 )
					
					self.emitTime = cur_time + 0.1
				end
			end
		end
		if self:GetPlate4() then
			if self:GetBodygroup( 14 ) == 1 then
				if self:GetCelious4() >= MCocaine.Config.MinTemperatureForSmoke then
					local smoke = self.potpos4:Add( "particle/smokesprites_000"..math.random( 1, 9 ), self:GetAttachment( 4 ).Pos )
					smoke:SetVelocity( Vector( 0, 0, math.random( 115, 180 ) ) )
					smoke:SetDieTime( math.Rand( 1, 2 ) )
					smoke:SetStartAlpha( MCocaine.Config.SmokeEffectAlpha )
					smoke:SetEndAlpha( 0 )
					smoke:SetStartSize( math.random( 5, 10 ) )
					smoke:SetEndSize( math.random( 20, 30 ) )
					smoke:SetRoll( math.Rand( 180, 480 ) )
					smoke:SetRollDelta( math.Rand( -3, 3 ) ) 
					smoke:SetColor( 255, 255, 255, MCocaine.Config.SmokeEffectAlpha )
					smoke:SetGravity( Vector( 0, 0, 10 ) )
					smoke:SetAirResistance( 256 )
					
					self.emitTime = cur_time + 0.1
				end
			end
		end
	end
	
	if dirty then
		self:InvalidateBoneCache()
	end
end
