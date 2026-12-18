-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/mining/client/mutiny_mining_minigame.lua
local ZONE_SIZES = {
	[0] = 0.55,
	[1] = 0.18,
	[2] = 0.20,
	[3] = 0.07,
}

local ZONE_COLORS = {
	[0] = Color( 239, 68, 68 ),
	[1] = Color( 245, 158, 11 ),
	[2] = Color( 34, 197, 94 ),
	[3] = Color( 59, 130, 246 ),
}

local RESULT_TEXT = {
	[0] = "MISS",
	[1] = "0.5x",
	[2] = "1x",
	[3] = "1.5x",
}

local RESULT_SOUNDS = {
	[0] = "physics/wood/wood_crate_impact_hard2.wav",
	[1] = "physics/metal/metal_solid_impact_hard4.wav",
	[2] = "physics/metal/metal_computer_impact_bullet2.wav",
	[3] = "physics/metal/metal_computer_impact_bullet2.wav",
}

local mgBgColor = Color( 13, 13, 13, 230 )
local mgBorderColor = Color( 40, 40, 40, 200 )
local mgNeedleShadow = Color( 0, 0, 0, 150 )
local mgResultShadow = Color( 0, 0, 0, 220 )
local mgDimColor = Color( 0, 0, 0, 0 )
local mgDarkBg = Color( 10, 10, 10, 200 )

local function DrawBlur( x, y, w, h )
	draw.RoundedBox( 0, x, y, w, h, mgDarkBg )
end

net.Receive( "MUTINY_Mining_Net_StartMinigame", function()
	local zones = {}
	for i = 1, 4 do
		zones[i] = net.ReadUInt( 3 )
	end
	local speed = net.ReadFloat()
	local phase = net.ReadFloat()

	if IsValid( MUTINY_Mining_MinigamePanel ) then
		MUTINY_Mining_MinigamePanel:Remove()
	end

	surface.PlaySound( "weapons/iceaxe/iceaxe_swing1.wav" )

	local boxW = 380
	local boxH = 50
	local barPad = 14
	local barH = 30
	local barW = boxW - barPad * 2

	local frame = vgui.Create( "DPanel" )
	frame:SetSize( ScrW(), ScrH() )
	frame:SetPos( 0, 0 )
	frame:MakePopup()
	frame:SetMouseInputEnabled( true )
	frame:SetKeyboardInputEnabled( false )

	MUTINY_Mining_MinigamePanel = frame

	local startTime = CurTime()
	local stopped = false
	local stopPosition = 0
	local resultZone = -1
	local sent = false

	local function GetSpinnerPos()
		local t = ( CurTime() - startTime ) * speed + phase
		return ( math.sin( t ) + 1 ) / 2
	end

	local function DetermineZone( pos )
		local cumulative = 0
		for i = 1, 4 do
			local zoneType = zones[i]
			cumulative = cumulative + ZONE_SIZES[zoneType]
			if pos <= cumulative then
				return zoneType
			end
		end
		return zones[4]
	end

	local function SendResult( pos )
		if sent then return end
		sent = true
		local elapsed = CurTime() - startTime
		net.Start( "MUTINY_Mining_Net_MinigameResult" )
			net.WriteFloat( pos )
			net.WriteFloat( elapsed )
		net.SendToServer()
	end

	frame.Paint = function( pnl, w, h )
		local boxX = ( w - boxW ) / 2
		local boxY = ( h - boxH ) / 2
		local barStartY = boxY + 10

		DrawBlur( boxX, boxY, boxW, boxH )
		draw.RoundedBox( 6, boxX, boxY, boxW, boxH, mgBgColor )
		surface.SetDrawColor( 40, 40, 40, 200 )
		surface.DrawOutlinedRect( boxX, boxY, boxW, boxH, 1 )

		local barEndX = boxX + barPad + barW
		local cumX = boxX + barPad
		for i = 1, 4 do
			local zoneType = zones[i]
			local col = ZONE_COLORS[zoneType]

			if stopped and resultZone == zoneType then

			elseif stopped then
				mgDimColor.r = col.r * 0.15
				mgDimColor.g = col.g * 0.15
				mgDimColor.b = col.b * 0.15
				mgDimColor.a = 160
				col = mgDimColor
			end

			local nextX = ( i == 4 ) and barEndX or math.Round( cumX + barW * ZONE_SIZES[zoneType] )
			local zoneW = nextX - cumX

			if i == 1 then
				draw.RoundedBoxEx( 4, cumX, barStartY, zoneW, barH, col, true, false, true, false )
			elseif i == 4 then
				draw.RoundedBoxEx( 4, cumX, barStartY, zoneW, barH, col, false, true, false, true )
			else
				draw.RoundedBox( 0, cumX, barStartY, zoneW, barH, col )
			end

			cumX = nextX
		end

		local pos
		if stopped then
			pos = stopPosition
		else
			pos = GetSpinnerPos()
		end

		local needleX = boxX + barPad + pos * barW

		surface.SetDrawColor( 0, 0, 0, 150 )
		surface.DrawRect( needleX, barStartY - 3, 3, barH + 6 )
		surface.SetDrawColor( 255, 255, 255, 255 )
		surface.DrawRect( needleX, barStartY - 2, 2, barH + 4 )

		if stopped then
			local resultCol = ZONE_COLORS[resultZone] or color_white
			local txt = RESULT_TEXT[resultZone] or "MISS"
			draw.SimpleText( txt, "Mutiny.Mining.Subtitle", w / 2 + 1, boxY - 16, mgResultShadow, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM )
			draw.SimpleText( txt, "Mutiny.Mining.Subtitle", w / 2, boxY - 17, resultCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM )
		end

		if not stopped and CurTime() - startTime > 5 then
			stopped = true
			stopPosition = pos
			resultZone = DetermineZone( stopPosition )
			SendResult( stopPosition )
			surface.PlaySound( RESULT_SOUNDS[resultZone] or "physics/wood/wood_crate_impact_hard2.wav" )
			timer.Simple( 0.7, function()
				if IsValid( frame ) then frame:Remove() end
			end )
		end
	end

	frame.OnMousePressed = function( pnl, keyCode )
		if stopped then return end
		if keyCode ~= MOUSE_LEFT then return end

		stopped = true
		stopPosition = GetSpinnerPos()
		resultZone = DetermineZone( stopPosition )
		SendResult( stopPosition )
		surface.PlaySound( RESULT_SOUNDS[resultZone] or "physics/wood/wood_crate_impact_hard2.wav" )

		timer.Simple( 0.7, function()
			if IsValid( frame ) then frame:Remove() end
		end )
	end

	timer.Simple( 7, function()
		if IsValid( frame ) then
			if not sent then
				SendResult( GetSpinnerPos() )
			end
			frame:Remove()
		end
	end )
end )

