-- oink.industries
-- lua source: addons/mutiny/lua/weapons/gmod_tool/stools/wms_admintool.lua
TOOL.Category = "Timmy's scripts"

TOOL.Name = "#Tool.wms_admintool.name"
TOOL.Command = nil
TOOL.Information = {
    { name = "left" },
    { name = "right" },
    { name = "use", icon = "gui/e.png" },
    { name = "reload", icon = "gui/r.png" },
    { name = "reload_right", icon2 = "gui/rmb.png" },
}

if CLIENT then
    language.Add( "Tool.wms_admintool.name", "Admin tool | Winemaking System" )
    language.Add( "Tool.wms_admintool.desc", "How does it work?" )
    language.Add( "Tool.wms_admintool.left", "Create entity" )
    language.Add( "Tool.wms_admintool.right", "Select aimed entity" )
    language.Add( "Tool.wms_admintool.reload", "Rotate" )
    language.Add( "Tool.wms_admintool.reload_right", "Rotate (inverted)" )
    language.Add( "Tool.wms_admintool.use", "Change entity class" )

    TOOL.tEnts = {
        { class = "wms_tree", model = "models/sterling/wms_vineyard.mdl", z = -65, lines = 4 },
        { class = "wms_npc", model = "models/mossman.mdl", z = -71, lines = 1 },
        { class = "wms_leaderboard", model = "models/props_c17/Frame002a.mdl", z = -20, lines = 1 }
    }

    TOOL.tAngleStart = Angle( 0, 0, 0 )
    TOOL.tAngleEnd = Angle( 0, 0, 0 )

    function TOOL:DrawScreenInfo( sClass )
        if IsValid( self.dScreen ) then
            self.dScreen:Remove()
        end

        if not TLib then return end

        TLib:ScaleVGUI()

        local tCol0 = TLib:C( 0 )
        local tCol5 = TLib:C( 5 )

        self.dScreen = vgui.Create( "DPanel" )
        self.dScreen:SetSize( 256, 256 )
        self.dScreen:SetPaintedManually( true )

        function self.dScreen:Paint( iW, iH )
            surface.SetDrawColor( tCol0 )
            surface.DrawRect( 0, 0, iW, iH )
        end

        if sClass then
            local dTitle = vgui.Create( "DLabel", self.dScreen )
            dTitle:SetSize( self.dScreen:GetWide() - ( self.dScreen:GetTall() * .1 ), ( self.dScreen:GetTall() * .2 ) )
            dTitle:SetPos( ( self.dScreen:GetTall() * .05 ), ( self.dScreen:GetTall() * .05 ) )
            dTitle:SetText( string.upper( sClass ) )
            dTitle:SetFont( "TLib.B.40" )
            dTitle:SetTextColor( tCol5 )
            dTitle:SetContentAlignment( 5 )
            dTitle:SetAlpha( 0 )
            dTitle:AlphaTo( 255, .5, 0 )
        end

        local dInfo = vgui.Create( "DLabel", self.dScreen )
        dInfo:SetSize( self.dScreen:GetWide() - ( self.dScreen:GetTall() * .1 ), ( self.dScreen:GetTall() * .8 ) )
        dInfo:SetPos( ( self.dScreen:GetTall() * .05 ), ( self.dScreen:GetTall() * .32 ) )
        dInfo:SetText( "Information about the tool can be found in the HUD" )
        dInfo:SetFont( "TLib.R.32" )
        dInfo:SetTextColor( tCol5 )
        dInfo:SetContentAlignment( 5 )
        dInfo:SetMultiline( true )
        dInfo:SetWrap( true )
    end

	function TOOL:DrawToolScreen( iW, iH )
        if IsValid( self.dScreen ) then
            self.dScreen:PaintManual()
            return
        end

        self:DrawScreenInfo()
	end

    function TOOL:GetCorrectPos()
        local tTrace = LocalPlayer():GetEyeTrace()
        local tHitPos = tTrace.HitPos

        local eCSModel = self.eCModel
        local tMin, tMax = eCSModel:GetModelBounds()

        if ( self.sClass == "wms_tree" ) and IsValid( tTrace.Entity ) and ( tTrace.Entity:GetClass() == self.sClass ) then
            tMin.z, tMax.z = 0, 0
            local bLeft = ( tHitPos:DistToSqr( tTrace.Entity:GetPos() + tMax ) < tHitPos:DistToSqr( tTrace.Entity:GetPos() + tMin ) )

            self.bNoOffset = true

            return tTrace.Entity:GetPos() + ( tTrace.Entity:GetRight() * ( bLeft and -76 or 76 ) )
        end

        self.bNoOffset = nil

        tHitPos.x = math.floor( tHitPos.x )
        tHitPos.y = math.floor( tHitPos.y )
        tMax.x, tMax.y = 0, 0

        local tr = util.TraceLine( {
	        start = ( tHitPos + tMax ),
	        endpos = ( tHitPos + tMax ) - Vector( 0, 0, 10000 ),
        } )

        return ( tr.HitPos + tMax )
    end
end

function TOOL:Initialize()
    if CLIENT then
        if self.bInitializing or ( self:GetOwner() ~= LocalPlayer() ) then
            return
        end

        self.bInitializing = true

        self.fLastUse = CurTime()
        self.iCurEnt = 1
        self.tAngleStart = self.tAngleStart or Angle( 0, 0, 0 )
        self.tAngleEnd = self.tAngleEnd or Angle( 0, 0, 0 )

        self:DrawScreenInfo()
        self:SelectEntity( self.iCurEnt )

        hook.Add( "PlayerButtonDown", "WMSSys_PlayerButtonDown", function( pPlayer, iButton )
            if ( iButton == KEY_E ) then
                if LocalPlayer():GetTool() and ( LocalPlayer():GetTool().Mode == "wms_admintool" ) then
                    LocalPlayer():GetTool():Use()
                end
            end
        end )

        self.bInitialized = true
        self.bInitializing = nil
    end
end

function TOOL:SelectEntity( iEntity )
    if CLIENT then
        if not self.bInitialized then
            self:Initialize()
        end

        if IsValid( self.eCModel ) then
            self.eCModel:Remove()
        end

        self.iCurEnt = ( self.tEnts[ iEntity ] and iEntity or 1 )
        self.sClass = ( self.tEnts[ self.iCurEnt ].class or "" )
        self.fZOffset = Vector( 0, 0, self.tEnts[ self.iCurEnt ].z or 0 )

    	self.eCModel = ClientsideModel( self.tEnts[ self.iCurEnt ].model )
        self.eCModel:SetPos( self:GetCorrectPos() + self.fZOffset )
        self.eCModel:SetAngles( self.tAngleStart )
        self.eCModel:SetMaterial( "models/wireframe" )
        self.eCModel:Spawn()

        if ( self.sClass == "wms_npc" ) then
            timer.Simple( 0, function()
                if self and self.eCModel then
                    self.eCModel:SetSequence( 10 )
                end
            end )
        end

        local tMin, tMax = self.eCModel:GetModelBounds()
        local tTool = self
        local tLineCol = TLib and TLib:C( 6 ) or Color( 255, 255, 255 )
        local iLines = self.tEnts[ self.iCurEnt ].lines
        local iSpaceY = math.ceil( ScrH() * .02 )

        hook.Add( "PostDrawTranslucentRenderables", "WMSSys_PostDrawTranslucentRenderables", function( bDrawingDepth, bDrawingSkybox )
            if tTool and IsValid( tTool.eCModel ) and not tTool.eCModel.bHidden then
                local tPos = tTool.eCModel:GetPos()

                local iOriginX = ( tPos - Vector( ( iLines * 10 ), 0, 0 ) )
                local iEndX = ( tPos + Vector( ( iLines * 10 ), 0, 0 ) )

                local iOriginY = ( tPos - Vector( 0, ( iLines * 10 ), 0 ) )
                local iEndY = ( tPos + Vector( 0, ( iLines * 10 ), 0 ) )

                for i = -iLines, iLines do
                    local iMult = ( 10 * i )
                    local iAddX = Vector( 0, iMult, 0 )
                    local iAddY = Vector( iMult, 0, 0 )

                    render.DrawLine( iOriginX + iAddX, iEndX + iAddX, tLineCol, true )
                    render.DrawLine( iOriginY + iAddY, iEndY + iAddY, tLineCol, true )
                end

                cam.Start2D()
                    local tToScreen = ( tTool.eCModel:GetPos() + Vector( 0, 0, tMax.z + 5 ) ):ToScreen()
                    if TLib then TLib:TextShadow( tTool.sClass, "TLib.Big", tToScreen.x, tToScreen.y, color_white, 1, 1 ) end

                    if tTool.bShowAngle and ( tTool.sClass ~= "wms_leaderboard" ) then
                        if TLib then TLib:TextShadow( math.Round( tTool.tAngleStart.y, 1 ) .. " deg", "TLib.Small", tToScreen.x, tToScreen.y - iSpaceY, color_white, 1, 1 ) end
                    end
                cam.End2D()
            end
        end )

        self:DrawScreenInfo( self.tEnts[ self.iCurEnt ].class, self.eCModel:GetModel() )
    end
end

function TOOL:SpawnEntity()
    if not self.iCurEnt or not self.tEnts[ self.iCurEnt ] then
        return
    end

    if not self.eCModel or not IsValid( self.eCModel ) then
        return
    end

    net.Start( "WinemakingSystemNW" )
        net.WriteInt( 0, 4 )
        net.WriteString( self.sClass )
        net.WriteVector( self.eCModel:GetPos() )
        net.WriteAngle( self.eCModel:GetAngles() )
    net.SendToServer()
end

function TOOL:Deploy()
    if CLIENT then
        if not self.bInitialized or not IsValid( self.eCModel ) then
            self:Initialize()
        end
    end
end

function TOOL:Use()
	if CLIENT then
        if not self.bInitialized or not IsValid( self.eCModel ) then
            self:Initialize()
        end

        if ( CurTime() > ( ( self.fLastUse or - 1 ) + .1 ) ) then
            self:SelectEntity( ( self.iCurEnt or 0 ) + 1 )
            self.fLastUse = CurTime()
        end
	end
end

function TOOL:Reload( tTrace )
    if CLIENT then
        if not self.bInitialized or not IsValid( self.eCModel ) then
            self:Initialize()
        end

        if ( CurTime() > ( ( self.fLastUse or - 1 ) + .1 ) ) then
            if input.IsMouseDown( MOUSE_RIGHT ) then
                self.tAngleEnd = ( self.tAngleEnd + Angle( 0, 22.5, 0 ) )
            else
                self.tAngleEnd = ( self.tAngleEnd - Angle( 0, 22.5, 0 ) )
            end

            self.iAngleTimer = ( CurTime() + 3 )
            self.bShowAngle = true

            self.fLastUse = CurTime()
        end
    end
end

function TOOL:LeftClick( tTrace )
	if CLIENT then
        if not self.bInitialized or not IsValid( self.eCModel ) then
            self:Initialize()
        end

        if ( CurTime() > ( ( self.fLastUse or - 1 ) + .1 ) ) then
            self:SpawnEntity()
            self.fLastUse = CurTime()
	    end
    end

    return true
end

function TOOL:RightClick( tTrace )
	if CLIENT then
        if not self.bInitialized or not IsValid( self.eCModel ) then
            self:Initialize()
        end

        if ( CurTime() > ( ( self.fLastUse or - 1 ) + .1 ) ) then
            if tTrace and IsValid( tTrace.Entity ) then
                Winemaking:ShowEntEditor( tTrace.Entity, self.eCModel )
            end

            self.fLastUse = CurTime()
        end
	end

    if IsValid( tTrace.Entity ) and Winemaking:IsMapEntity( tTrace.Entity ) then
        return true
    end
end

function TOOL:OnRemove()
    if CLIENT then
        hook.Remove( "PlayerButtonDown", "WMSSys_PlayerButtonDown" )
        hook.Remove( "PostDrawTranslucentRenderables", "WMSSys_PostDrawTranslucentRenderables" )

        if self.eCModel and IsValid( self.eCModel ) then
            self.eCModel:Remove()
        end

        return true
    end
end

function TOOL:Holster()
    if CLIENT then
        self:OnRemove()
    end
end

function TOOL:Think()
    if CLIENT then
        if self.eCModel and IsValid( self.eCModel ) then
            if ( self.sClass == "wms_leaderboard" ) then
                local tTrace = LocalPlayer():GetEyeTrace()

                if tTrace.HitNormal then
                    local tNormal = ( tTrace.HitNormal )
                    self.eCModel:SetPos( tTrace.HitPos + ( tNormal * 2 ) )

                    local iX = ( math.atan2( tNormal.x, tNormal.y ) * 180 / math.pi )
                    iX = ( ( tNormal.x == 0 ) and ( iX + 90 ) or ( iX - 90 ) )

                    self.eCModel:SetAngles( Angle( 0, iX , 0 ) )
                end
                return
            end

            if self.bNoOffset then
                self.eCModel:SetPos( self:GetCorrectPos() )
            else
                self.eCModel:SetPos( self:GetCorrectPos() + self.fZOffset )
            end

            self.tAngleStart = LerpAngle( ( RealFrameTime() * 10 ), self.tAngleStart, self.tAngleEnd )
            self.eCModel:SetAngles( self.tAngleStart )

            if self.bShowAngle and ( CurTime() >= self.iAngleTimer ) then
                self.bShowAngle = nil
                self.iAngleTimer = nil
            end
        end
    end
end

