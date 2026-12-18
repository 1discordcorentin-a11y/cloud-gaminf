-- oink.industries
-- lua source: addons/mutiny/lua/winemaking_system/client/vgui/leaderboard.lua
local tCachedAvatars = {}
local iLastScreenH = 0

local matCrown = Material( "materials/winemaking_system/crown.png", "smooth" )
local matGrape = Material( "materials/winemaking_system/grapes.png", "smooth" )
local matGrapeI = Material( "materials/winemaking_system/grapes_i.png", "smooth" )

function Winemaking:CreateLeaderboard( eEntity )
    if not IsValid( eEntity ) or IsValid( eEntity.dLeaderboard ) then
        return
    end

    if ( ScrH() ~= iLastScreenH ) then
        tCachedAvatars = {}
    end

    iLastScreenH = ScrH()

    TLib:ScaleVGUI()

    local tCol0 = TLib:C( 0 )
    local tCol1 = TLib:C( 1 )
    local tCol2 = TLib:C( 2 )
    local tCol5 = TLib:C( 5 )

    local iMargin = 8
    local bEmpty = true

    eEntity.dLeaderboard = vgui.Create( "DPanel" )
    eEntity.dLeaderboard:SetSize( 430, 632 )
    eEntity.dLeaderboard:SetPaintedManually( true )
    eEntity.dLeaderboard:SetAlpha( 0 )
    eEntity.dLeaderboard:AlphaTo( 255, .5, 0 )

    function eEntity.dLeaderboard:Paint( iW, iH )
        surface.SetDrawColor( tCol0 )
        surface.DrawRect( 0, 0, iW, iH )

        if bEmpty then
            surface.SetDrawColor( tCol1 )
            TLib:DrawLoader( ( iW * .25 ), ( iH * .24 ), ( iW * .5 ), ( iH * .6 ), 6 )
        end
    end

    local dTitle = vgui.Create( "DLabel", eEntity.dLeaderboard )
    dTitle:SetSize( eEntity.dLeaderboard:GetWide(), eEntity.dLeaderboard:GetTall() * .14 )
    dTitle:SetFont( "TLib.R.32" )
    dTitle:SetText( Winemaking:L( "LeaderboardTitle" ) )
    dTitle:SetContentAlignment( 5 )

    local iGrapeScale = math.ceil( dTitle:GetTall() * .32 )
    local tXPos = {
        [ 1 ] = .1,
        [ 2 ] = .9
    }

    function dTitle:Paint( iW, iH )
        local fSinW = TimedSin( .5, 0, ( iGrapeScale * 2 ), 0 )

        surface.SetDrawColor( tCol0 )
        surface.DrawRect( 0, 0, iW, iH )

        surface.SetDrawColor( tCol2 )

        for k, v in ipairs( tXPos ) do
            if ( fSinW > 0 ) then
                surface.SetMaterial( matGrape )
                surface.DrawTexturedRectRotated( ( iW * v ), ( iH * .5 ), fSinW, iGrapeScale, 0 )
            else
                surface.SetMaterial( matGrapeI )
                surface.DrawTexturedRectRotated( ( iW * v ), ( iH * .5 ), -fSinW, iGrapeScale, 0 )
            end
        end

        surface.SetMaterial( TLib.Mat[ 3 ] )
        surface.SetDrawColor( tCol1 )
        surface.DrawTexturedRect( 0, ( iH * .9 ), iW, ( iH * .1 ) )
    end

    if not self.Leaderboard or table.IsEmpty( self.Leaderboard ) then
        return
    end

    bEmpty = false

    local iTopScore = false
    local tSorted = table.Copy( self.Leaderboard )

    local tShadow = Color( 0, 0, 0, 60 )
    local tCrown = {
        [ 1 ] = Color( 175, 149, 0 ),
        [ 2 ] = Color( 200, 200, 200 ),
        [ 3 ] = Color( 173, 138, 86 )
    }

    local sLocalSID = LocalPlayer():SteamID()

    for i, tData in ipairs( self.Leaderboard ) do
        local sID = tData.steamid
        local sName = tData.name
        local iScore = tData.score

        local sMoney = TLib:FormatMoney( iScore )
        if not iTopScore or ( iScore > iTopScore ) then
            iTopScore = iScore
        end

        local tColor1 = ( tCrown[ i ] and tCrown[ i ] or ColorAlpha( TLib:C( 2 ), 200 ) )
        local tColor2 = TLib:SetBrightness( tColor1, 50 )

        local dPlayer = vgui.Create( "DLabel", eEntity.dLeaderboard )
        dPlayer:SetTall( math.ceil( eEntity.dLeaderboard:GetTall() - dTitle:GetTall() ) / 10 )
        dPlayer:SetWide( dPlayer:GetTall() )
        dPlayer:SizeTo( eEntity.dLeaderboard:GetWide(), math.ceil( eEntity.dLeaderboard:GetTall() - dTitle:GetTall() ) / 10, .5, 0, .5 )
        dPlayer:SetPos( 0, dTitle:GetTall() + ( dPlayer:GetTall() * ( i - 1 ) ) )
        dPlayer:SetFont( "TLib.B.24" )
        dPlayer:SetText( string.sub( sName, 1, 24 ) )
        dPlayer:SetTextColor( TLib:C( ( sID == sLocalSID ) and 6 or 5 ) )
        dPlayer:SetContentAlignment( 7 )

        local iAvatarH = ( dPlayer:GetTall() - 2 )
        local iBarH = ( dPlayer:GetTall() - iAvatarH )

        dPlayer:SetTextInset( iAvatarH + iMargin, 6 )

        if tCachedAvatars[ sID ] then
            dPlayer.matAvatar = tCachedAvatars[ sID ]
        else
            local dAvatar = vgui.Create( "DHTML", dPlayer )
            dAvatar:SetSize( 512, 512 )
            dAvatar:SetMouseInputEnabled( false )

            local sURL = "https://steamcdn-a.akamaihd.net/steamcommunity/public/images/avatars/96/" .. tData.avatarhash .. "_full.jpg"
            dAvatar:SetHTML( "<style> body, html { height: " .. 512 .. "; margin: 0; } .icon { background-image: url(" .. sURL .. "); height: 100%; background-position: center; background-repeat: no-repeat; background-size: cover; overflow: hidden;}</style><body><div class=\"icon\"></div></body>" )

            function dAvatar:Think()
                if not self:IsLoading() and not self.bMatLoaded then
                    local matHTML = self:GetHTMLMaterial()
                    tCachedAvatars[ sID ] = matHTML

                    if IsValid( dPlayer ) then
                        dPlayer.matAvatar = matHTML
                    end

                    self.bMatLoaded = true

                    timer.Simple( .5, function()
                        if IsValid( self ) then
                            self:Remove()
                        end
                    end )
                end
            end

            dAvatar:SetAlpha( 0 )
        end

        local fBarLerpW = 0
        local iBarW = ( iScore * ( eEntity.dLeaderboard:GetWide() - iAvatarH ) / iTopScore )

        function dPlayer:Paint( iW, iH )
            fBarLerpW = Lerp( RealFrameTime() * 2, fBarLerpW, iBarW )

            surface.SetDrawColor( tColor2 )
            surface.SetMaterial( TLib.Mat[ 1 ] )
            surface.DrawTexturedRect( iAvatarH, iBarH, fBarLerpW, iAvatarH )

            if self.matAvatar then
                surface.SetDrawColor( color_white )
                surface.SetMaterial( self.matAvatar )
                surface.DrawTexturedRectRotated( ( iAvatarH * .5 ), ( iAvatarH * .5 ) + iBarH, iAvatarH, iAvatarH, 0 )
            end

            surface.SetDrawColor( tColor1 )
            surface.DrawRect( 0, 0, fBarLerpW + iAvatarH, iBarH )

            if tCrown[ i ] then
                surface.SetDrawColor( tShadow )
                surface.SetMaterial( matCrown )
                surface.DrawTexturedRectRotated( ( fBarLerpW + ( iH * .5 ) - iMargin ), ( iH * .5 ), iH, iH, 12 )
            end

            draw.SimpleText( "#" .. i, "TLib.R.16", ( iH + iMargin ) - 1, ( iH - iMargin ), tCol5, 0, 4 )
            TLib:TextShadow( sMoney, "TLib.B.24", ( iW - iMargin ), ( iH * .5 ) + ( iBarH * .5 ), tCol5, 2, 1 )
        end
    end
end

