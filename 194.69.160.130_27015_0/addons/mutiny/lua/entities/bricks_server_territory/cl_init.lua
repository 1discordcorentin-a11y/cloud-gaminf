-- oink.industries
-- lua source: addons/mutiny/lua/entities/bricks_server_territory/cl_init.lua
include('shared.lua')

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local EntGetAngles = EntMeta.GetAngles
local EntEyeAngles = EntMeta.EyeAngles
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local ipairs = ipairs
local CurTime = CurTime

function ENT:Initialize()
	self.flagMaterial = CreateMaterial( "brs_flag_material_entid" .. self:EntIndex(), "UnlitGeneric", {} )
	self.flagRenderTarget = GetRenderTarget( "brs_flag_rendertarget_entid" .. self:EntIndex(), 1004, 704, false )

	self.flagMaterial:SetTexture( "$basetexture", self.flagRenderTarget )
end

function ENT:Think()
	self:SetNextClientThink( CurTime() + 10 )
	return true
end

local circles = include("ss-circles/circles.lua")
local kosOutline2 = circles.New(CIRCLE_OUTLINED, 2, 0, 0, 100)
local kosCircle2 = circles.New(CIRCLE_FILLED, 2, 0, 0)

local iconMat
local iconRequested = false
local cacheColor = Color( 255, 255, 255 )

function ENT:GetCapturePercent()
	if( not BRICKS_SERVER or not BRICKS_SERVER.CONFIG ) then return 0 end

	local territoryKey = self:GetTerritoryKey() or 1
	local territoryTable = BRICKS_SERVER.Func.GangTerritoryExists( territoryKey )

	local capturePercent = (territoryTable and territoryTable.Claimed and 1) or 0

	if( IsValid( self:GetCaptor() ) ) then
		local captureTime = BRICKS_SERVER.CONFIG.GANGS["Territory Capture Time"]
		if( (self:GetCaptureEndTime() or 0) > 0 ) then
			capturePercent = math.Clamp( (captureTime-(self:GetCaptureEndTime()-CurTime()))/captureTime, 0, 1 )
		else
			capturePercent = math.Clamp( 1-((captureTime-(self:GetUnCaptureEndTime()-CurTime()))/captureTime), 0, 1 )
		end
	end

	return capturePercent
end

local function drawBottomInfo( territoryConfig, territoryTable, territoryGangTable, territoryKey, bottomX, bottomY, bottomW, bottomH, iconSize )
	surface.SetDrawColor( BRICKS_SERVER.Func.GetTheme( 0 ) )
	surface.DrawRect( bottomX, bottomY, bottomW, bottomH )
	draw.SimpleText( territoryConfig.Name, "BRICKS_SERVER_Font40", bottomX+bottomW/2, 65, cacheColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM )
	draw.SimpleText( BRICKS_SERVER.Func.L( "gangTerritoryUpper" ), "BRICKS_SERVER_Font25", bottomX+bottomW/2, 65, cacheColor, TEXT_ALIGN_CENTER, 0 )

	if( territoryTable.Claimed ) then
		draw.SimpleText( BRICKS_SERVER.Func.L( "gangCaptured" ), "BRICKS_SERVER_Font20", bottomX+bottomW/2, bottomY+(bottomH/2)-(iconSize/2)+25-5, cacheColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM )

		if( territoryTable.IconMat ) then
			surface.SetDrawColor( 255, 255, 255, 255 )
			surface.SetMaterial( territoryTable.IconMat )
			surface.DrawTexturedRect( bottomX+(bottomW/2)-(iconSize/2), bottomY+(bottomH/2)-(iconSize/2)+25, iconSize, iconSize )
		else
			BRICKS_SERVER.Func.RequestTerritoryIconMat( territoryKey )
		end

		draw.SimpleText( (territoryGangTable.Name or BRICKS_SERVER.Func.L( "nil" )), "BRICKS_SERVER_Font25", bottomX+bottomW/2, bottomY+(bottomH/2)+(iconSize/2)+25+5, cacheColor, TEXT_ALIGN_CENTER, 0 )
	end
end

function ENT:Draw()
	local capturePercent = self:GetCapturePercent()

	self:SetSequence( 0 )
	self:SetCycle( 1 - capturePercent )
	self:InvalidateBoneCache()
	self:DrawModel()

	if(BRICKS_SERVER == nil) then return end

	local position = EntGetPos(self)
	local angles = EntGetAngles(self)

	angles:RotateAroundAxis( angles:Forward(), 90)

	angles.y = EntEyeAngles(LocalPlayer()).y - 90

	local Distance = VecDistToSqr(EntGetPos(LocalPlayer()), EntGetPos(self))

	local w, h = 200, 50
	local x, y = 25, 0

	local territoryKey = self:GetTerritoryKey()
	if (not territoryKey) then territoryKey = 1 end
	local territoryTable = BRICKS_SERVER.Func.GangTerritoryExists( territoryKey )

	if( not territoryTable ) then return end

	local territoryConfig = BRICKS_SERVER.CONFIG.GANGS.Territories[territoryKey] or {}
	local territoryGangTable = (BRICKS_SERVER_GANGS or {})[(territoryTable or {}).GangID or 0] or {}

	if( Distance < BRICKS_SERVER.CONFIG.GENERAL["3D2D Display Distance"] ) then
		surface.SetAlphaMultiplier( math.Clamp( 1-(Distance/BRICKS_SERVER.CONFIG.GENERAL["3D2D Display Distance"]), 0, 1 ) )
		cam.Start3D2D( EntGetPos(self)+self:GetUp()*55, angles, 0.1 )
			draw.RoundedBox( 5, x, y, w, h, BRICKS_SERVER.Func.GetTheme( 1 ) )

			local border = 5
			draw.RoundedBox( 5, x+border, y+border, (w-2*border)*capturePercent, h-(2*border), territoryConfig.Color or BRICKS_SERVER.Func.GetTheme( 5 ) )
		cam.End3D2D()

		local bottomW, bottomH, iconSize = 240, 310, 64
		local bottomX, bottomY = -(bottomW/2), 0

		local angles = EntGetAngles(self)
		angles:RotateAroundAxis( angles:Forward(), 90)

		cam.Start3D2D( EntGetPos(self)+self:GetUp()*17.4+self:GetRight()*12.8, angles, 0.05 )
			drawBottomInfo( territoryConfig, territoryTable, territoryGangTable, territoryKey, bottomX, bottomY, bottomW, bottomH, iconSize )
		cam.End3D2D()

		angles:RotateAroundAxis( angles:Right(), 90)

		cam.Start3D2D( EntGetPos(self)+self:GetUp()*17.4-self:GetForward()*12.8, angles, 0.05 )
			drawBottomInfo( territoryConfig, territoryTable, territoryGangTable, territoryKey, bottomX, bottomY, bottomW, bottomH, iconSize )
		cam.End3D2D()

		angles:RotateAroundAxis( angles:Right(), 90)

		cam.Start3D2D( EntGetPos(self)+self:GetUp()*17.4-self:GetRight()*12.8, angles, 0.05 )
			drawBottomInfo( territoryConfig, territoryTable, territoryGangTable, territoryKey, bottomX, bottomY, bottomW, bottomH, iconSize )
		cam.End3D2D()

		angles:RotateAroundAxis( angles:Right(), 90)

		cam.Start3D2D( EntGetPos(self)+self:GetUp()*17.4+self:GetForward()*12.8, angles, 0.05 )
			drawBottomInfo( territoryConfig, territoryTable, territoryGangTable, territoryKey, bottomX, bottomY, bottomW, bottomH, iconSize )
		cam.End3D2D()
		surface.SetAlphaMultiplier( 1 )

		local w, h, iconSize = 1004, 704, 400
		local flagKey = tostring( territoryTable.Claimed ) .. tostring( territoryTable.GangID ) .. tostring( territoryTable.IconMat ~= nil )
		if( self._flagKey ~= flagKey ) then
			render.PushRenderTarget( self.flagRenderTarget )
				render.Clear( 0, 0, 0, 0, true, true )
				cam.Start2D()
					surface.SetDrawColor( territoryConfig.Color or BRICKS_SERVER.Func.GetTheme( 5 ) )
					surface.DrawRect( 0, 0, w, h )

					if( territoryTable.Claimed ) then
						if( territoryTable.IconMat ) then
							surface.SetDrawColor( 255, 255, 255, 255 )
							surface.SetMaterial( territoryTable.IconMat )
							surface.DrawTexturedRect( (w/2)-(iconSize/2), (h/2)-(iconSize/2), iconSize, iconSize )
						else
							BRICKS_SERVER.Func.RequestTerritoryIconMat( territoryKey )
						end
					end
				cam.End2D()
			render.PopRenderTarget()

			self._flagKey = flagKey
		end

		if( not self._subMatSet ) then
			self:SetSubMaterial( 2, "!brs_flag_material_entid" .. self:EntIndex() )
			self._subMatSet = true
		end
	end
end

local DISPLAY_DISTANCE = 1000000
local CIRCLE_RADIUS = 300
local CIRCLE_SEGMENTS = 64

local function GenerateCircle(radius, segments)
    local points = {}
    for i = 0, segments do
        local angle = math.rad((i / segments) * 360)
        table.insert(points, { 
            x = math.cos(angle) * radius,
            y = math.sin(angle) * radius, u = 0, v = 0 })
    end
    return points
end

local circlePoints = GenerateCircle(CIRCLE_RADIUS, CIRCLE_SEGMENTS)

hook.Add("PostDrawTranslucentRenderables", "BRS.GangKosZone", function(bDrawingDepth, bDrawingSkybox)
    if bDrawingDepth or bDrawingSkybox then return end
    if (not BRICKS_SERVER or not BRICKS_SERVER.CONFIG) then return end
    if (not CachedTerritories) then return end

    local playerPos = EntGetPos(LocalPlayer())
    local maxDistance = BRICKS_SERVER.CONFIG.GENERAL["3D2D Display Distance"]

    for _, territory in ipairs(CachedTerritories) do
        if (IsValid(territory) and IsValid(territory:GetCaptor())) then
            local territoryPos = EntGetPos(territory)
            local distance = VecDistToSqr(playerPos, territoryPos)

            if (distance < maxDistance) then
                local radius = territory.Radius or CIRCLE_RADIUS

                cam.Start3D2D(territoryPos, Angle(0, 0, 0), 1)
                draw.NoTexture()

                surface.SetDrawColor(255, 0, 0, 230)
                surface.DrawPoly(circlePoints)

                surface.SetDrawColor(255, 0, 0, 255)
                for i = 1, #circlePoints do
                    local current = circlePoints[i]
                    local next = circlePoints[i % #circlePoints + 1]
                    surface.DrawLine(current.x, current.y, next.x, next.y)
                end

                cam.End3D2D()
            end
        end
    end
end)

