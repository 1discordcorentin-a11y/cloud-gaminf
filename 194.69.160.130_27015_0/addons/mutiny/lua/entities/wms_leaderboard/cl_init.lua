-- oink.industries
-- lua source: addons/mutiny/lua/entities/wms_leaderboard/cl_init.lua
include( "shared.lua" )

ENT.PrintName = "Leaderboard"
ENT.Category = "Winemaking System"
ENT.Author = "Timmy"
ENT.Contact	= "http://steamcommunity.com/id/alshulgin"

local LocalPlayer = LocalPlayer

local bInspecting = false
local bRemoveCalcView = false

local function prepareInspection( self )
    if not IsValid( self ) then
        hook.Remove( "PlayerButtonDown", "Winemaking_PlayerButtonDown_LBInspect" )
        hook.Remove( "CalcView", "Winemaking_CalcView_LBInspect" )
        Winemaking.bDisablkeWMSAlcoholCView = nil
        return
    end

    local fNextKeypress = 0

    hook.Remove( "PlayerButtonDown", "Winemaking_PlayerButtonDown_LBInspect" )
    hook.Add( "PlayerButtonDown", "Winemaking_PlayerButtonDown_LBInspect", function( pPlayer, iButton )
        if ( iButton == Winemaking.Cfg.Keys[ "Pickup" ] ) then
            if ( CurTime() < fNextKeypress ) then
                return
            end

            fNextKeypress = ( CurTime() + .2 )

            if not IsValid( self ) then
                hook.Remove( "PlayerButtonDown", "Winemaking_PlayerButtonDown_LBInspect" )
                hook.Remove( "CalcView", "Winemaking_CalcView_LBInspect" )
                return
            end

            if ( self:GetPos():DistToSqr( LocalPlayer():GetPos() ) > 12000 ) then
                return
            end

            if bInspecting then
                TLib:Play2DSound( "tlib/click_02.mp3" )

                bRemoveCalcView = true

                self.bCanInspect = nil
                return
            end

            TLib:Play2DSound( "tlib/click_01.mp3" )

            bInspecting = true

            local fLerpFOV = LocalPlayer():GetFOV()
            local tLerpPos, tLerpAng = LocalPlayer():EyePos(), LocalPlayer():EyeAngles()

            Winemaking.bDisablkeWMSAlcoholCView = true

            hook.Remove( "CalcView", "Winemaking_CalcView_LBInspect" )
            hook.Add( "CalcView", "Winemaking_CalcView_LBInspect", function( pPlayer, tPos, tAng, iFOV, iZNear, iZFar )
                if not IsValid( self ) then
                    hook.Remove( "PlayerButtonDown", "Winemaking_PlayerButtonDown_LBInspect" )
                    hook.Remove( "CalcView", "Winemaking_CalcView_LBInspect" )
                    return
                end

                local tPos = self:GetPos()

                local tNewAng = self:GetAngles()
                tNewAng:RotateAroundAxis( tNewAng:Up(), 180 )

                if bRemoveCalcView then
                    local tEyePos = LocalPlayer():EyePos()

                    tLerpPos = LerpVector( RealFrameTime() * 16, tLerpPos, tEyePos )
                    tLerpAng = LerpAngle( RealFrameTime() * 16, tLerpAng, LocalPlayer():EyeAngles() )
                    fLerpFOV = Lerp( RealFrameTime() * 16, fLerpFOV, LocalPlayer():GetFOV() )

                    if ( tLerpPos:DistToSqr( tEyePos ) < 2 ) then
                        hook.Remove( "CalcView", "Winemaking_CalcView_LBInspect" )
                        hook.Remove( "PlayerButtonDown", "Winemaking_PlayerButtonDown_LBInspect" )

                        Winemaking.bDisablkeWMSAlcoholCView = nil

                        bInspecting = false
                        bRemoveCalcView = false
                    end
                else
                    tLerpPos = LerpVector( RealFrameTime() * 8, tLerpPos, tPos + ( self:GetForward() * 22 ) )
                    tLerpAng = LerpAngle( RealFrameTime() * 8, tLerpAng, tNewAng )
                    fLerpFOV = Lerp( RealFrameTime() * 8, fLerpFOV, 100 )
                end

            	local tView = {
            		origin = tLerpPos,
		            angles = tLerpAng,
            		fov = fLerpFOV,
		            drawviewer = false
            	}

            	return tView
            end )
        end
    end )

    self.bCanInspect = true
end

local sInspectKey = false

local sExit = false
local sInspect = false

function ENT:DrawTranslucent()
    self:DrawModel()

    if not TLib:IsEntityInRange( self, 48000 ) then
        if IsValid( self.dLeaderboard ) then
            if not self.dLeaderboard.bRemoving then
                self.dLeaderboard.bRemoving = true
                self.dLeaderboard:AlphaTo( 0, .5, 0, function()
                    if IsValid( self.dLeaderboard ) then
                        self.dLeaderboard:Remove()
                        self.dLeaderboard = nil
                    end
                end )
            end
        else
            return
        end
    end

    if not IsValid( self.dLeaderboard ) then
        Winemaking:CreateLeaderboard( self )
        return
    end

    local tPos = self:GetPos()
    local tAng = self:GetAngles()
    tAng:RotateAroundAxis( tAng:Up(), 90 )
    tAng:RotateAroundAxis( tAng:Forward(), 90 )

    local tUp = self:GetUp()

    cam.Start3D2D( tPos + ( tUp * 13.1 ) + ( self:GetForward() * .1 ) + ( self:GetRight() * 8.82 ), tAng, .0417 )
        self.dLeaderboard:PaintManual()
    cam.End3D2D()

    if TLib:IsEntityInRange( self, 12000 ) then
        if not sInspect then
            sInspectKey = string.upper( input.GetKeyName( Winemaking.Cfg.Keys[ "Pickup" ] ) )
            sExit = Winemaking:L( "Exit" )
            sInspect = Winemaking:L( "Inspect" )
        end

        if not self.bCanInspect and not bInspecting then
            prepareInspection( self )
        end

        local tToScreen = ( tPos + ( tUp * -15.5 ) ):ToScreen()
        cam.Start2D()
            TLib:KeyTooltip( sInspectKey, ( bInspecting and sExit or sInspect ), tToScreen.x, tToScreen.y )
        cam.End2D()

        return
    end

    if self.bCanInspect then
        hook.Remove( "PlayerButtonDown", "Winemaking_PlayerButtonDown_LBInspect" )

        if bInspecting then
            TLib:Play2DSound( "tlib/click_02.mp3" )
            bRemoveCalcView = true
        end

        self.bCanInspect = nil
    end
end

