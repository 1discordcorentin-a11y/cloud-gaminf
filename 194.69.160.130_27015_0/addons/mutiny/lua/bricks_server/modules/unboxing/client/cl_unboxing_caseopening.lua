-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/client/cl_unboxing_caseopening.lua
local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local shadowColor = Color(0, 0, 0, 200)
local bgColor = Color(13, 13, 13, 220)
local textColor = Color(255, 255, 255)
local grayColor = Color(150, 150, 150)
local greenColor = Color(30, 215, 96)
local redColor = Color(252, 29, 59)
local accentColor = Color(88, 209, 187)
local pulseColor = Color(252, 29, 59)
local iconBgColor = Color(255, 255, 255, 16)
local underlineColor = Color(255, 255, 255)
local washColor = Color(255, 255, 255)
local ringColor = Color(255, 255, 255)
local ghostOk = Color(255, 255, 255, 165)
local ghostBad = Color(255, 110, 110, 165)

local upNormal = Vector(0, 0, 1)
local ghostPos = Vector(0, 0, 0)
local ringPos = Vector(0, 0, 0)
local hudName, hudNameKey, hudGlobalKey, hudCount, hudCountN

local matGradient = Material("gui/gradient")
local matGlow = Material("sprites/light_glow02_add")
local matRing = Material("effects/select_ring")

local hud_scrh = ScrH()
local hud_ss = hud_scrh / 1080
local hud_font17 = "JobCreator:" .. math.Round(17 * hud_ss)
local hud_shadow_offset = math.Round(2 * hud_ss)
local textWidthCache = {}

hook.Add("OnScreenSizeChanged", "BricksServerHooks_Rescale_CaseOpening", function()
    hud_scrh = ScrH()
    hud_ss = hud_scrh / 1080
    hud_font17 = "JobCreator:" .. math.Round(17 * hud_ss)
    hud_shadow_offset = math.Round(2 * hud_ss)
    table.Empty(textWidthCache)
end)

local blur = Material("pp/blurscreen")
blur:SetFloat("$blur", 3)
blur:Recompute()
local lastBlurFrame = -1
local function DrawBlur(x, y, w, h)
    surface.SetDrawColor(255, 255, 255)
    surface.SetMaterial(blur)

    if lastBlurFrame ~= FrameNumber() then
        render.UpdateScreenEffectTexture()
        lastBlurFrame = FrameNumber()
    end

    render.SetScissorRect(x, y, x + w, y + h, true)
    surface.DrawTexturedRect(0, 0, ScrW(), ScrH())
    render.SetScissorRect(0, 0, 0, 0, false)
end

local function ShadowText(text, font, x, y, col, alignx, aligny)
    draw.SimpleText(text, font, x + hud_shadow_offset, y + hud_shadow_offset, shadowColor, alignx or TEXT_ALIGN_LEFT, aligny or TEXT_ALIGN_TOP)
    draw.SimpleText(text, font, x, y, col, alignx or TEXT_ALIGN_LEFT, aligny or TEXT_ALIGN_TOP)
end

local function TextWidth(text)
    local tw = textWidthCache[text]
    if not tw then
        surface.SetFont(hud_font17)
        tw = surface.GetTextSize(text)
        textWidthCache[text] = tw
    end
    return tw
end

local function CasePlaceColor(caseTable)
    if caseTable and caseTable.Rarity then
        local info = BRICKS_SERVER.Func.GetRarityInfo(caseTable.Rarity)
        local col = info and BRICKS_SERVER.Func.GetRarityColor(info)
        if col then return col end
    end
    return accentColor
end

local weaponsSwitch = { "keys", "weapon_physcannon", "weapon_physgun" }
function BRICKS_SERVER.UNBOXING.Func.StartPlacingCase( caseKey )
    local caseTable = BRICKS_SERVER.CONFIG.UNBOXING.Cases[caseKey]

    if( not caseTable ) then return end

    local devConfigTable = BRICKS_SERVER.DEVCONFIG.UnboxingCaseModels[caseTable.Model]

    if( not devConfigTable ) then return end

    local ply = LocalPlayer()

    if( not ply:Alive() ) then
        BRICKS_SERVER.Func.CreateTopNotification( BRICKS_SERVER.Func.L( "unboxingPlyDead" ), 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red )
        return
    end

    local canOpen, message = ply:UnboxingCanOpenCase( caseKey )
    if( not canOpen ) then
        BRICKS_SERVER.Func.CreateTopNotification( message, 3, BRICKS_SERVER.DEVCONFIG.BaseThemes.Red )
        return
    end

    for k, v in ipairs( weaponsSwitch ) do
        local wepEnt = ply:GetWeapon( v )
        if( IsValid( wepEnt ) ) then
            input.SelectWeapon( wepEnt )
            break
        end
    end

    if( IsValid( BRICKS_SERVER.TEMP.CaseModel ) ) then
        BRICKS_SERVER.TEMP.CaseModel:Remove()
    end

    BRICKS_SERVER.TEMP.CaseModel = ClientsideModel( devConfigTable.Model, RENDERGROUP_TRANSLUCENT )
    BRICKS_SERVER.TEMP.CaseModel:SetColor( ghostOk )
    BRICKS_SERVER.TEMP.CaseModel:SetRenderMode( RENDERMODE_TRANSALPHA )
    BRICKS_SERVER.TEMP.CaseModel:SetPos( EntGetPos(ply)+ply:GetForward()*20 )

    local mins = BRICKS_SERVER.TEMP.CaseModel:GetModelBounds()
    BRICKS_SERVER.TEMP.CaseZOffset = (mins and mins.z < 0) and -mins.z or 0

    if( IsValid( BRICKS_SERVER.TEMP.CasePanel ) ) then
        BRICKS_SERVER.TEMP.CasePanel:Remove()
    end

    local mp = vgui.Create( "DModelPanel" )
    mp:SetSize( 8, 8 )
    mp:SetMouseInputEnabled( false )
    mp:SetKeyboardInputEnabled( false )
    mp:SetModel( devConfigTable.Model )
    mp:SetFOV( devConfigTable.FOV or 60 )
    if( IsValid( mp.Entity ) ) then
        local mn, mx = mp.Entity:GetRenderBounds()
        local mid = (mn + mx) * 0.5
        local size = mn:Distance( mx )
        mp:SetCamPos( mid + Vector( size * 0.5, size * 0.5, size * 0.28 ) )
        mp:SetLookAt( mid )
        if( caseTable.Color and istable( caseTable.Color ) ) then
            mp.Entity:SetNWVector( "CaseColor", Color( caseTable.Color.r, caseTable.Color.g, caseTable.Color.b ):ToVector() )
        end
    end
    BRICKS_SERVER.TEMP.CasePanel = mp

    if( caseTable.Color and istable( caseTable.Color ) ) then
        BRICKS_SERVER.TEMP.CaseModel:SetNWVector( "CaseColor", Color( caseTable.Color.r, caseTable.Color.g, caseTable.Color.b ):ToVector() )
    end

    BRICKS_SERVER.TEMP.CaseLogoIcon = caseTable.ModelIcon
    BRICKS_SERVER.TEMP.CaseLogoNext = 0

    BRICKS_SERVER.TEMP.CaseKey = caseKey
    BRICKS_SERVER.TEMP.CaseCooldown = 0
    BRICKS_SERVER.TEMP.CanPlace = true

    surface.PlaySound("buttons/lightswitch2.wav")

    if( IsValid( BRICKS_SERVER_UNBOXINGMENU ) ) then
        BRICKS_SERVER_UNBOXINGMENU:Remove()
    end
end

hook.Add( "Think", "BricksServerHooks_Think_CaseOpening", function()
    if( not IsValid( BRICKS_SERVER.TEMP.CaseModel ) ) then
        if( IsValid( BRICKS_SERVER.TEMP.CasePanel ) ) then
            BRICKS_SERVER.TEMP.CasePanel:Remove()
        end
        return
    end

    local ply = LocalPlayer()

    if( not ply:Alive() ) then
        BRICKS_SERVER.TEMP.CaseModel:Remove()
        return
    end

    local hitPos = ply:GetEyeTrace().HitPos
    BRICKS_SERVER.TEMP.CaseGroundPos = hitPos
    ghostPos.x = hitPos.x
    ghostPos.y = hitPos.y
    ghostPos.z = hitPos.z + (BRICKS_SERVER.TEMP.CaseZOffset or 0)
    BRICKS_SERVER.TEMP.CaseModel:SetPos( ghostPos )

    local canPlace = true
    if( VecDistToSqr(EntGetPos(ply), hitPos) > 10000 ) then
        canPlace = false
    end

    BRICKS_SERVER.TEMP.CanPlace = canPlace

    if( canPlace ) then
        BRICKS_SERVER.TEMP.CaseModel:SetColor( ghostOk )
    else
        BRICKS_SERVER.TEMP.CaseModel:SetColor( ghostBad )
    end

    if( not BRICKS_SERVER.TEMP.CaseModel.CaseLogo and BRICKS_SERVER.TEMP.CaseLogoIcon and CurTime() >= (BRICKS_SERVER.TEMP.CaseLogoNext or 0) ) then
        BRICKS_SERVER.TEMP.CaseLogoNext = CurTime() + 0.5
        local ghost = BRICKS_SERVER.TEMP.CaseModel
        BRICKS_SERVER.Func.GetImage( BRICKS_SERVER.TEMP.CaseLogoIcon, function( mat )
            if( IsValid( ghost ) ) then
                ghost:SetBodygroup( 2, 1 )
                ghost.CaseLogo = mat
            end
            local mp = BRICKS_SERVER.TEMP.CasePanel
            if( IsValid( mp ) and IsValid( mp.Entity ) ) then
                mp.Entity:SetBodygroup( 2, 1 )
                mp.Entity.CaseLogo = mat
            end
        end )
    end
end )

hook.Add( "PostDrawTranslucentRenderables", "BricksServerHooks_PlaceRing_CaseOpening", function( bDepth, bSkybox )
    if( bDepth or bSkybox ) then return end
    if( not IsValid( BRICKS_SERVER.TEMP.CaseModel ) ) then return end

    local caseTable = BRICKS_SERVER.CONFIG.UNBOXING.Cases[BRICKS_SERVER.TEMP.CaseKey]
    local col = BRICKS_SERVER.TEMP.CanPlace and CasePlaceColor( caseTable ) or redColor
    local pos = BRICKS_SERVER.TEMP.CaseGroundPos or EntGetPos( BRICKS_SERVER.TEMP.CaseModel )
    ringPos.x = pos.x
    ringPos.y = pos.y
    ringPos.z = pos.z + 2
    local now = CurTime()
    local pulse = math.sin( now * 3 ) * 0.5 + 0.5

    ringColor.r = col.r
    ringColor.g = col.g
    ringColor.b = col.b

    render.SetMaterial( matGlow )
    ringColor.a = 34
    render.DrawQuadEasy( ringPos, upNormal, 70 + pulse * 10, 70 + pulse * 10, ringColor, 0 )

    render.SetMaterial( matRing )
    ringColor.a = 60 + pulse * 30
    render.DrawQuadEasy( ringPos, upNormal, 56, 56, ringColor, now * 18 % 360 )
end )

hook.Add( "KeyPress", "BricksServerHooks_KeyPress_CaseOpening", function( ply, key )
    if( not IsValid( BRICKS_SERVER.TEMP.CaseModel ) ) then return end

    if( key == IN_ATTACK ) then
        if( CurTime() < (BRICKS_SERVER.TEMP.CaseCooldown or 0) ) then return end

        BRICKS_SERVER.TEMP.CaseCooldown = CurTime()+0.3

        net.Start( "BRS.Net.PlaceUnboxingCase" )
            net.WriteUInt( BRICKS_SERVER.TEMP.CaseKey, 32 )
        net.SendToServer()
    elseif( key == IN_ATTACK2 ) then
        BRICKS_SERVER.TEMP.CaseModel:Remove()
        surface.PlaySound("buttons/button10.wav")
    end
end )

hook.Add( "HUDPaint", "BricksServerHooks_HUDPaint_CaseOpening", function()
    if( not IsValid( BRICKS_SERVER.TEMP.CaseModel ) or not BRICKS_SERVER.TEMP.CaseKey ) then return end

    local caseKey = BRICKS_SERVER.TEMP.CaseKey
    local caseTable = BRICKS_SERVER.CONFIG.UNBOXING.Cases[caseKey]

    if( not caseTable ) then return end

    if( hudNameKey ~= caseKey ) then
        hudNameKey = caseKey
        hudGlobalKey = "CASE_" .. caseKey
        hudName = caseTable.Name or "Case"
        if( #hudName > 30 ) then hudName = hudName:Left( 27 ) .. "..." end
    end

    local amount = LocalPlayer():GetUnboxingInventory()[hudGlobalKey] or 0

    if( amount < 1 ) then
        BRICKS_SERVER.TEMP.CaseModel:Remove()
        return
    end

    local ss = hud_ss
    local now = CurTime()
    local rarityCol = CasePlaceColor( caseTable )
    local canPlace = BRICKS_SERVER.TEMP.CanPlace

    if( hudCountN ~= amount ) then
        hudCountN = amount
        hudCount = "x" .. amount
    end
    local name, countText = hudName, hudCount

    local placeText, placeCol
    if( canPlace ) then
        placeText, placeCol = "LMB Place", greenColor
    else
        local pulse = math.sin( now * 4 ) * 0.5 + 0.5
        pulseColor.g = 29 * (0.5 + pulse * 0.5)
        pulseColor.b = 59 * (0.5 + pulse * 0.5)
        placeText, placeCol = "Too Far", pulseColor
    end
    local cancelText = "RMB Cancel"

    local iconBg = 60 * ss
    local textX = 86 * ss
    local nameW = TextWidth( name )
    local countW = TextWidth( countText )
    local placeW = TextWidth( placeText )
    local cancelW = TextWidth( cancelText )

    local panelW = math.max( 360 * ss, textX + nameW + 16 * ss + countW + 14 * ss, textX + placeW + 22 * ss + cancelW + 14 * ss )
    local panelH = 84 * ss
    local panelX = math.floor( (ScrW() - panelW) / 2 )
    local panelY = hud_scrh - 150 * ss

    local stateCol = canPlace and rarityCol or placeCol

    DrawBlur( panelX, panelY, panelW, panelH )

    washColor.r = stateCol.r
    washColor.g = stateCol.g
    washColor.b = stateCol.b
    washColor.a = 255 * 0.3
    surface.SetDrawColor( washColor )
    surface.SetMaterial( matGradient )
    surface.DrawTexturedRectRotated( panelX + panelW * 0.5, panelY + panelH * 0.5, panelH, panelW, 90 )

    draw.RoundedBox( 8 * ss, panelX, panelY, panelW, panelH, bgColor )

    local pulse = math.sin( now * 3 ) * 0.5 + 0.5
    underlineColor.r = stateCol.r
    underlineColor.g = stateCol.g
    underlineColor.b = stateCol.b
    underlineColor.a = 255 * (0.6 + pulse * 0.4)
    draw.RoundedBox( 0, panelX, panelY + panelH - 2 * ss, panelW, 2 * ss, underlineColor )

    local iconY = panelY + (panelH - iconBg) / 2
    draw.RoundedBox( 8 * ss, panelX + 12 * ss, iconY, iconBg, iconBg, iconBgColor )

    local mp = BRICKS_SERVER.TEMP.CasePanel
    if( IsValid( mp ) ) then
        mp:SetPos( panelX + 12 * ss, iconY )
        mp:SetSize( iconBg, iconBg )
    end

    ShadowText( name, hud_font17, panelX + textX, panelY + 18 * ss, textColor )
    ShadowText( countText, hud_font17, panelX + panelW - 14 * ss, panelY + 18 * ss, rarityCol, TEXT_ALIGN_RIGHT )

    ShadowText( placeText, hud_font17, panelX + textX, panelY + 46 * ss, placeCol )
    ShadowText( cancelText, hud_font17, panelX + textX + placeW + 22 * ss, panelY + 46 * ss, redColor )
end )

BRICKS_SERVER.TEMP.UnboxRewardEnts = BRICKS_SERVER.TEMP.UnboxRewardEnts or {}
hook.Add( "PreDrawHalos", "BricksServerHooks_PreDrawHalos_CaseOpening", function()
    if (BRICKS_SERVER.CONFIG.UNBOXING  == nil) then return end
    if( BRICKS_SERVER.CONFIG.UNBOXING["Disable Item Halos"] ) then return end

    for k, v in pairs( BRICKS_SERVER.TEMP.UnboxRewardEnts ) do
        local rarityInfo, rarityKey = BRICKS_SERVER.Func.GetRarityInfo( k )
        local rarityColor = BRICKS_SERVER.Func.GetRarityColor( rarityInfo )

        if( not rarityColor ) then continue end

        for key, val in pairs( v ) do
            if( not IsValid( val ) ) then
                table.remove( BRICKS_SERVER.TEMP.UnboxRewardEnts[k], key )
            end
        end

        if( #BRICKS_SERVER.TEMP.UnboxRewardEnts[k] < 1 ) then
            BRICKS_SERVER.TEMP.UnboxRewardEnts[k] = nil
            continue
        end

        halo.Add( v, rarityColor, 0, 0, 20 )
    end
end )

