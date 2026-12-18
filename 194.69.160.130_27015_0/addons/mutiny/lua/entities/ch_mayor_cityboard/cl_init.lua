-- oink.industries
-- lua source: addons/mutiny/lua/entities/ch_mayor_cityboard/cl_init.lua
include( "shared.lua" )

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local RealTime = RealTime

local boardNext, wantedCount = 0, 0
local lawLines, lawHeights = {}, {}

function ENT:DrawTranslucent()
	self:DrawModel()

	if VecDistToSqr(EntGetPos(LocalPlayer()), EntGetPos(self)) >= CH_Mayor.Config.DistanceTo3D2D then
		return
	end

	local pos = EntGetPos(self)
	local ang = EntGetAngles(self)

	ang:RotateAroundAxis( ang:Forward(), 90 )
	ang:RotateAroundAxis( ang:Right(), 180 )

	cam.Start3D2D( pos + ang:Up() * 0.2, ang, 0.15 )

		surface.SetDrawColor( CH_Mayor.Colors.GrayFront )
		surface.DrawRect( -745, -475, 1490, 820 )

		surface.SetDrawColor( CH_Mayor.Colors.GrayBG )
		surface.DrawRect( -745, -475, 1490, 75 )

		local mayor = CH_Mayor.GetMayor()
		if IsValid( mayor ) then
			draw.SimpleText( CH_Mayor.LangString( "City Board" ) .." - ".. mayor:Nick(), "CH_Mayor_Font_3D2D_60", 0, -440, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
		else
			draw.SimpleText( CH_Mayor.LangString( "City Board" ), "CH_Mayor_Font_3D2D_60", 0, -440, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
		end

		surface.SetDrawColor( color_white )
		surface.SetMaterial( CH_Mayor.Materials.Icon_Ent_Cityboard )
		surface.DrawTexturedRect( -720, -460, 45, 45 )

		surface.SetDrawColor( color_white )
		surface.SetMaterial( CH_Mayor.Materials.Icon_Ent_Cityboard )
		surface.DrawTexturedRect( 680, -460, 45, 45 )

		surface.SetDrawColor( CH_Mayor.Colors.GrayBG )
		surface.DrawRect( -700, -360, 440, 150 )

		draw.SimpleText( CH_Mayor.LangString( "City Funds" ), "CH_Mayor_Font_3D2D_60", -485, -325, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
		draw.SimpleText( DarkRP.formatMoney( CH_Mayor.VaultMoney ), "CH_Mayor_Font_3D2D_50", -485, -265, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )

		surface.SetDrawColor( CH_Mayor.Colors.GrayBG )
		surface.DrawRect( -220, -360, 440, 150 )

		draw.SimpleText( CH_Mayor.LangString( "City Residents" ), "CH_Mayor_Font_3D2D_60", 0, -325, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
		draw.SimpleText( player.GetCount() .." ".. CH_Mayor.LangString( "Online" ), "CH_Mayor_Font_3D2D_50", 0, -265, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )

		surface.SetDrawColor( CH_Mayor.Colors.GrayBG )
		surface.DrawRect( 265, -360, 440, 150 )

		local now = RealTime()
		if now >= boardNext then
			boardNext = now + 1
			wantedCount = 0
			for k, v in ipairs( player.GetAll() ) do
				if v:isWanted() then
					wantedCount = wantedCount + 1
				end
			end

			local n = 0
			for k, v in ipairs( CH_Mayor.Laws ) do
				if k > 12 then break end
				n = n + 1
				lawLines[n] = string.format("%u. %s", k, v)
				lawHeights[n] = (select(2, string.gsub(v, "\n", "")) + 1) * 43
			end
			for i = n + 1, #lawLines do
				lawLines[i] = nil
				lawHeights[i] = nil
			end
		end

		draw.SimpleText( CH_Mayor.LangString( "Wanted Criminals" ), "CH_Mayor_Font_3D2D_60", 485, -325, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )
		draw.SimpleText( wantedCount .." ".. CH_Mayor.LangString( "Criminals" ), "CH_Mayor_Font_3D2D_50", 485, -265, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER )

		local lastHeight = 0
		for i = 1, #lawLines do
			draw.DrawNonParsedText( lawLines[i], "CH_Mayor_Font_3D2D_50", -700, -190 + lastHeight, color_white )
			lastHeight = lastHeight + lawHeights[i]
		end
	cam.End3D2D()
end
