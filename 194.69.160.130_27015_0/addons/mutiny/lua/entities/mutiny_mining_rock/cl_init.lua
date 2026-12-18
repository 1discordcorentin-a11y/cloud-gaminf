-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_mining_rock/cl_init.lua
include( "shared.lua" )

function ENT:DrawTranslucent()
	self:DrawModel()

	if not MUTINY_Mining.Rocks[ self:GetMineralType() ] then
		return
	end

	local ply = LocalPlayer()

	if ply:GetPos():DistToSqr( self:GetPos() ) >= MUTINY_Mining.Config.DistanceTo3D2D then
		return
	end

	local scale = self:GetModelScale()
	local to_add = 73

	if scale < 0.6 then
		to_add = 84
	elseif scale < 0.8 then
		to_add = 78
	elseif scale > 1 then
		to_add = 72
	end

	local pos = self:GetPos() + self:GetUp() * ( scale * to_add )

	local ang = self:GetAngles()
	local angeyes = ply:EyeAngles()

	ang:RotateAroundAxis( ang:Forward(), 90 )
	ang:RotateAroundAxis( ang:Right(), -90 )

	local col = self:GetColor()

	local rock_color_black = self._colBlack
	if not rock_color_black then
		rock_color_black = Color( 0, 0, 0, col.a )
		self._colBlack = rock_color_black
	end
	rock_color_black.a = col.a

	local rock_color_white = self._colWhite
	if not rock_color_white then
		rock_color_white = Color( 255, 255, 255, col.a )
		self._colWhite = rock_color_white
	end
	rock_color_white.a = col.a

	local rock_color = self._colRock
	if not rock_color then
		rock_color = Color( col.r, col.g, col.b, col.a )
		self._colRock = rock_color
	end
	rock_color.r = col.r
	rock_color.g = col.g
	rock_color.b = col.b
	rock_color.a = col.a

	local minerals_left = self:GetMineralsLeft()
	if self._minKey ~= minerals_left then
		self._minKey = minerals_left
		self._minStr = MUTINY_Mining.LangString( "Minerals" ) ..": ".. minerals_left .. " / ".. self:GetStartMinerals()
	end

	local durability_left = self:GetDurabilityLeft()
	if self._durKey ~= durability_left then
		self._durKey = durability_left
		local durability_percent = math.Round( math.Clamp( durability_left / self:GetStartDurability() * 100, 0, 100 ), 2 )
		self._durStr = MUTINY_Mining.LangString( "Durability" ) ..": ".. durability_percent .."%"
	end

	cam.Start3D2D( pos, Angle( 0, angeyes.y - 90, 90 ), 0.025 )
		draw.SimpleTextOutlined( MUTINY_Mining.LangString( self:GetMineralType() ), "Mutiny_Mining_Font_3D2D_300", 0, 0, rock_color, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, rock_color_black )

		draw.SimpleTextOutlined( self._minStr, "Mutiny_Mining_Font_3D2D_120", 0, 140, rock_color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 3, rock_color_black )

		draw.SimpleTextOutlined( self._durStr, "Mutiny_Mining_Font_3D2D_100", 0, 240, rock_color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 3, rock_color_black )
	cam.End3D2D()
end
