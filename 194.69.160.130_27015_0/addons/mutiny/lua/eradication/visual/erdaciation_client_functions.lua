-- oink.industries
-- lua source: addons/mutiny/lua/eradication/visual/erdaciation_client_functions.lua

    if not CLIENT then return end

    local PlyMeta = FindMetaTable("Player")
    local EntMeta = FindMetaTable("Entity")

    local IsValid = IsValid
    local CurTime = CurTime
    local pairs = pairs
    local ipairs = ipairs

    function Eradication.DrawRect( x, y, w, h, col )
        surface.SetDrawColor( col )
        surface.DrawRect( x, y, w, h )
    end

    function Eradication.BuildFont( font, start, finish )
        for x = start, finish do
            surface.CreateFont( "Eradication.Font." .. x, { font = font, size = x, weight = 700 } )
        end
    end

    Eradication.BuildFont( "BFHUD", 12, 120 )

    function Eradication.DrawText( msg, fnt, x, y, c, align )
        draw.SimpleText( msg, fnt, x, y, c, align and align or TEXT_ALIGN_CENTER )
    end

    function Eradication.DrawOutline( x, y, w, h, t, c )
    surface.SetDrawColor( c )
    for i = 0, t - 1 do
        surface.DrawOutlinedRect( x + i, y + i, w - i * 2, h - i * 2 )
    end
    end

    function Eradication.PlaySequence( parent, id )
        local model_entity = parent:GetEntity()
        local sequence = model_entity:LookupSequence( id )
        model_entity:SetSequence( sequence )
    end

    function Eradication.DrawRoundedBox( rad, x, y, w, h, col )
        draw.RoundedBox( rad, x, y, w, h, col )
    end

    function Eradication.DrawTexture( icon, x, y, w, h, col )
        surface.SetDrawColor( col )
        surface.SetMaterial( icon )
        surface.DrawTexturedRect( x, y, w, h )
    end

    function Eradication.ConvertColour( tbl, reduction )
        reduction = reduction or 10
        return Color( tbl.r - reduction, tbl.g - reduction, tbl.b - reduction, tbl.a or 220 )
    end

    function Eradication.GenerateScreenBlur( parent, startTime ) Derma_DrawBackgroundBlur( parent, startTime ) end

    function Eradication.CreateIconObject( self, icon, x, y, w, h, button, func, color )
        color = color or Eradication.Colors.ui_red
        local image = vgui.Create( button and 'DImageButton' or 'DImage', self )
        image:SetSize( w, h )
        image:SetPos( x, y )
        image:SetMaterial( icon )

        if not button then return image end
        image.Paint = function( me, w, h )
            local hover = Eradication.ConvertColour( color, 10 )
            me:SetColor( me:IsHovered() and hover or color )
        end
        image.DoClick = func
        return image
    end

    function Eradication.CreateButton( parent, x, y, w, h, font, txt )
        local btn = vgui.Create( 'DButton', parent )
        btn:SetSize( w, h )
        btn:SetFont( font )
        btn:SetText( txt )
        btn:SetPos( x, y )
        btn:SetTextColor( Color( 255, 255, 255 ) )
        btn.Paint = function( me, w, h )
            if me:IsHovered() then

                Eradication.DrawOutline( 0, 0, w, h, 2, Color( 255, 255, 255 ) )
            else
                me:SetTextColor( Color( 255, 255, 255 ) )
            end
            Eradication.DrawRect( 0, 0, w, h, Color( 4, 4, 4, 200 ) )
        end
        return btn
    end

    function Eradication.DrawIcon( mat, x, y, col, w, h )
        surface.SetDrawColor( col and col or Color( 255, 255, 255 ) )
        surface.SetMaterial( mat )
        surface.DrawTexturedRect( x, y, w and w or 32, h and h or 32 )
    end

    function Eradication.PaintBar( parent, base_color, switch_color, bar_color )
        if not parent.VBar then print( 'No VBar found.' ) return end
        parent.VBar.Paint = function( me, w, h ) if not base_color then return else Eradication.DrawRect( 0, 0, w, h, base_color ) end end
        parent.VBar.btnUp.Paint = function( me, w, h ) if not switch_color then return else Eradication.DrawRect( 0, 0, w, h, switch_color ) end end
        parent.VBar.btnDown.Paint = function( me, w, h ) if not switch_color then return else Eradication.DrawRect( 0, 0, w, h, switch_color ) end end
        parent.VBar.btnGrip.Paint = function( me, w, h ) if not bar_color then return else Eradication.DrawRect( 3, 0, w / 2, h, bar_color ) end end
    end

    local blur = Material( "pp/blurscreen" )
    function Eradication.BlurMenu( panel, layers, density, alpha )

        local x, y = panel:LocalToScreen( 0, 0 )

        surface.SetDrawColor( 255, 255, 255, alpha )
        surface.SetMaterial( blur )

        for i = 1, 5 do
            blur:SetFloat( "$blur", ( i / 4 ) * 4 )
            blur:Recompute()

            render.UpdateScreenEffectTexture()
            surface.DrawTexturedRect( -x, -y, ScrW(), ScrH() )
        end
    end

    function Eradication.BlurRect(x, y, w, h, alpha)
        local X, Y = 0,0

        surface.SetDrawColor(255,255,255)
        surface.SetMaterial(blur)

        for i = 1, 5 do
            blur:SetFloat("$blur", (i / 4) * (4))
            blur:Recompute()

            render.UpdateScreenEffectTexture()

            render.SetScissorRect( x, y, x+w, y+h, true )
                surface.DrawTexturedRect( X * -1, Y * -1, ScrW(), ScrH() )
            render.SetScissorRect( 0, 0, 0, 0, false )
        end

    draw.RoundedBox(0,x,y,w,h,Color(0,0,0,alpha))
    end

    function Eradication.WrapText( text, font, pxWidth )
        local total = 0

        surface.SetFont(font)

        local spaceSize = surface.GetTextSize(' ')
        text = text:gsub("(%s?[%S]+)", function(word)
                local char = string.sub(word, 1, 1)
                if char == "\n" or char == "\t" then
                    total = 0
                end

                local wordlen = surface.GetTextSize(word)
                total = total + wordlen

                if wordlen >= pxWidth then
                    local splitWord, splitPoint = charWrap(word, pxWidth - (total - wordlen))
                    total = splitPoint
                    return splitWord
                elseif total < pxWidth then
                    return word
                end

                if char == ' ' then
                    total = wordlen - spaceSize
                    return '\n' .. string.sub(word, 2)
                end

                total = wordlen
                return '\n' .. word
            end)

        return text
    end

    function Eradication.SecondsToClock( seconds )
        local seconds = tonumber( seconds )
        if seconds <= 0 then
            return "00:00"
        else
            mins = string.format( "%02.f", math.floor( seconds / 60 ) )
            secs = string.format( "%02.f", math.floor( seconds - mins * 60 ) )
            return mins.. ":" .. secs
        end
    end
