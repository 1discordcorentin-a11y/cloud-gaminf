-- oink.industries
-- lua source: addons/mutiny/lua/titlestore_core/config/sh_animations.lua
TitleStore.Animations = {}

if SERVER then return end

local draw = draw
local draw_SimpleText = draw.SimpleText
local draw_DrawText = draw.DrawText
local sin = math.sin
local cos = math.cos
local pi = math.pi
local vector = Vector
local camStart = cam.Start3D2D
local camEnd = cam.End3D2D
local surface_GetTextSize = surface.GetTextSize
local CurTime = CurTime
local HVSToColor = HVSToColor
local Angle = Angle
local surface_SetFont = surface.SetFont
local LocalPlayer = LocalPlayer
local exploded, explodedPadded, explodedCount = {}, {}, 0
local function explode(str, padded)
    local cache = padded and explodedPadded or exploded
    local tab = cache[str]
    if tab then return tab end
    tab = {}
    for k,v in utf8.codes(str) do
       table.insert(tab, utf8.char(v))
    end
    if padded then tab[#tab + 1] = " " end
    if explodedCount >= 512 then
        exploded, explodedPadded, explodedCount = {}, {}, 0
        cache = padded and explodedPadded or exploded
    end
    explodedCount = explodedCount + 1
    cache[str] = tab
    return tab
end
local string_Explode = function(sep, str)
    return explode(str, false)
end
local floor = math.floor
local clamp = math.Clamp
local round = math.Round
local RealTime = RealTime
local rad = math.rad
local TEXT_ALIGN_LEFT = TEXT_ALIGN_LEFT
local TEXT_ALIGN_CENTER = TEXT_ALIGN_CENTER

local pl

hook.Add("HUDPaint", "ts_cache_localplayer3", function()
    if not pl then
        pl = LocalPlayer()
        hook.Remove("HUDPaint","ts_cache_localplayer3")
    end
end)

local drawRainbowText = function(text,w,h,color,font)
    local texte = string_Explode("", text)
    surface_SetFont("titlestore"..font.."120")
    local chars_x = 0
    local x, y = 0, 200
    local textw, texth = surface_GetTextSize(text)
    for i = 1, #texte do
        color = HSVToColor( (i*2)+(RealTime()*60%360), 0.94, 1 )
        local char = texte[i]
        local charw, charh = surface_GetTextSize(char)
        draw_SimpleText(char, "titlestore"..font.."120", w+(x + chars_x)-(textw/2), h+200, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        chars_x = chars_x + charw
    end
end

TitleStore.Animations.Table = {
    ["None"] = function(ply, text, color,spin,rainbow,font)
        if (not IsValid(ply)) then return end

        local offset = vector(0, 0, 19*(ply:GetModelScale())+TitleStore.Config.Height)
        local ang = (pl or LocalPlayer()):EyeAngles()
        local pos
        if ply:LookupBone("ValveBiped.Bip01_Head1") != nil then
            pos = ply:GetBonePosition(ply:LookupBone("ValveBiped.Bip01_Head1")) + offset
        else
            pos = ply:GetPos()+ vector(0,0,70+TitleStore.Config.Height)
        end
        ang:RotateAroundAxis( ang:Forward(), 90 )
        ang:RotateAroundAxis( ang:Right(), 90 )
        if spin then

            ang:RotateAroundAxis( ang:Right(), (CurTime()*40)%360 )
            camStart( pos, Angle( 0, ang.y+180, 90 ), 0.045*(ply:GetModelScale()) )
            if rainbow then
                drawRainbowText(text,0,0,color,font)
            else
                draw_DrawText(text, "titlestore"..font.."120", 0, 200, color, TEXT_ALIGN_CENTER)
            end
            camEnd()
        end
        camStart( pos, Angle( 0, ang.y, 90 ), 0.045*(ply:GetModelScale()) )
        if rainbow then
            drawRainbowText(text,0,0,color,font)
        else
            draw_DrawText(text, "titlestore"..font.."120", 0, 200, color, TEXT_ALIGN_CENTER)
        end
        camEnd()
    end,

    ["Bouncing"] = function(ply, text, color,spin,rainbow,font)
        if (not IsValid(ply)) then return end

        local offset = vector( 0, 0, 18*ply:GetModelScale()+TitleStore.Config.Height)
        local ang = (pl or LocalPlayer()):EyeAngles()
        local pos
        if ply:LookupBone("ValveBiped.Bip01_Head1") != nil then
            pos = ply:GetBonePosition(ply:LookupBone("ValveBiped.Bip01_Head1")) + offset
        else
            pos = ply:GetPos()+ vector(0,0,70+TitleStore.Config.Height)
        end
        pos = pos + vector(0,0,6*ply:GetModelScale()*sin((ply:EntIndex()*10)+(RealTime() - 10)*(pi*cos(clamp(pos.z*30,0,720)))))
        ang:RotateAroundAxis( ang:Forward(), 90 )
        ang:RotateAroundAxis( ang:Right(), 90 )

        if spin then

            ang:RotateAroundAxis( ang:Right(), (CurTime()*40)%360 )
            camStart( pos, Angle( 0, ang.y+180, 90 ), 0.045*(ply:GetModelScale()) )

            if rainbow then
                drawRainbowText(text,0,0,color,font)
            else
                draw_DrawText(text,"titlestore"..font.."120",0,0,color,TEXT_ALIGN_CENTER)
            end
            camEnd()
        end
        camStart( pos, Angle( 0, ang.y, 90 ), 0.045*(ply:GetModelScale()) )
        if rainbow then
            drawRainbowText(text,0,0,color,font)
        else
            draw_DrawText(text,"titlestore"..font.."120",0,0,color,TEXT_ALIGN_CENTER)
        end
        camEnd()
    end,

    ["Wave"] = function(ply, text, color,spin,rainbow,font)
        if (not IsValid(ply)) then return end

        local offset = vector( 0, 0, 19*(ply:GetModelScale())+TitleStore.Config.Height)
        local ang = (pl or LocalPlayer()):EyeAngles()
        local pos
        if ply:LookupBone("ValveBiped.Bip01_Head1") != nil then
            pos = ply:GetBonePosition(ply:LookupBone("ValveBiped.Bip01_Head1")) + offset
        else
            pos = ply:GetPos()+ vector(0,0,70+TitleStore.Config.Height)
        end
        ang:RotateAroundAxis( ang:Forward(), 90 )
        ang:RotateAroundAxis( ang:Right(), 90 )
        if spin then

            ang:RotateAroundAxis( ang:Right(), (CurTime()*40)%360 )
            camStart( pos, Angle( 0, ang.y+180, 90 ), 0.045*(ply:GetModelScale()) )
            local textexp = string_Explode("", text)
            surface_SetFont("titlestore"..font.."120")
            local chars_x = 0
            local x, y = 0, 200
            local text_w, text_h = surface_GetTextSize(text)
            for i = 1, #textexp do
                local char = textexp[i]
                local char_w, char_h = surface_GetTextSize(char)
                local y_pos = 1
                local mod = sin((RealTime() - (i * 0.15)) * 6)
                y_pos = y_pos - mod
                if rainbow then
                    color = HSVToColor( (i*2)+(RealTime()*60%360), 0.94, 1 )
                end
                draw_SimpleText(char, "titlestore"..font.."120", (x + chars_x)-(text_w/2), y - (5 * y_pos), color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                chars_x = chars_x + char_w
            end
            camEnd()
        end

        camStart( pos, Angle( 0, ang.y, 90 ), 0.045*(ply:GetModelScale()) )
        local textexp = string_Explode("", text)
        surface_SetFont("titlestore"..font.."120")
        local chars_x = 0
        local x, y = 0, 200
        local text_w, text_h = surface_GetTextSize(text)
        for i = 1, #textexp do
            local char = textexp[i]
            local char_w, char_h = surface_GetTextSize(char)
            local y_pos = 1
            local mod = sin((RealTime() - (i * 0.1)) * 6)
            y_pos = y_pos - mod
            if rainbow then
                color = HSVToColor( (i*2)+(RealTime()*60%360), 0.94, 1 )        end
                draw_SimpleText(char, "titlestore"..font.."120", (x + chars_x)-(text_w/2), y - (5 * y_pos), color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                chars_x = chars_x + char_w
            end
            camEnd()
        end,

        ["Wiggle"] = function(ply, text, color,spin,rainbow,font)
            if (not IsValid(ply)) then return end

            local offset = vector( 0, 0, 19*(ply:GetModelScale())+TitleStore.Config.Height)
            local ang = (pl or LocalPlayer()):EyeAngles()
            if ply:LookupBone("ValveBiped.Bip01_Head1") != nil then
                pos = ply:GetBonePosition(ply:LookupBone("ValveBiped.Bip01_Head1")) + offset
            else
                pos = ply:GetPos()+ vector(0,0,70+TitleStore.Config.Height)
            end
            ang:RotateAroundAxis( ang:Forward(), 90 )
            ang:RotateAroundAxis( ang:Right(), 90 )

            if spin then

            ang:RotateAroundAxis( ang:Right(), (CurTime()*40)%360 )
            camStart( pos, Angle( sin(RealTime())*2, ang.y+180, 90+sin(RealTime())*2 ), 0.045*(ply:GetModelScale()) )
            local x_pos = 0
            local sin = sin(RealTime()*5)
            x_pos = x_pos - sin
            if rainbow then
                drawRainbowText(text,50*x_pos,0,color,font)
            else
                draw_DrawText(text,"titlestore"..font.."120",(50*x_pos), 200, color, TEXT_ALIGN_CENTER)
            end
            camEnd()
        end

        camStart( pos, Angle( sin(RealTime())*2, ang.y, 90+sin(RealTime())*2 ), 0.045*(ply:GetModelScale()) )
        local x_pos = 0
        local sin = sin(RealTime()*5)
        x_pos = x_pos - sin
        if rainbow then
            drawRainbowText(text,50*x_pos,0,color,font)
        else
            draw_DrawText(text,"titlestore"..font.."120",(50*x_pos), 200, color, TEXT_ALIGN_CENTER)
        end
        camEnd()
    end,

    ["TypeWriter"] = function(ply, text, color,spin,rainbow,font)
        if (not IsValid(ply)) then return end

        local offset = vector( 0, 0, 19*(ply:GetModelScale())+TitleStore.Config.Height)
        local ang = (pl or LocalPlayer()):EyeAngles()
        if ply:LookupBone("ValveBiped.Bip01_Head1") != nil then
            pos = ply:GetBonePosition(ply:LookupBone("ValveBiped.Bip01_Head1")) + offset
        else
            pos = ply:GetPos() + vector(0,0,70+TitleStore.Config.Height)
        end
        ang:RotateAroundAxis( ang:Forward(), 90 )
        ang:RotateAroundAxis( ang:Right(), 90 )

        if spin then

            ang:RotateAroundAxis( ang:Right(), (CurTime()*40)%360 )
            camStart( pos, Angle( 0, ang.y+180, 90 ), 0.045*(ply:GetModelScale()) )
            local textexp = string_Explode("", text)
            surface_SetFont("titlestore"..font.."120")
            local chars_x = 0
            local x, y = 0, 200
            local text_w, text_h = surface_GetTextSize(text)
            for i = 1, #textexp do
                local char = textexp[i]
                local char_w, char_h = surface_GetTextSize(char)
                local mod = (RealTime()%#textexp)*1.5
                if round(mod) > i then
                    if rainbow then color =  HSVToColor( (i*2)+(RealTime()*60%360), 0.94, 1 ) end
                    draw_SimpleText(char, "titlestore"..font.."120", (x + chars_x)-(text_w/2), 200, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                end
                chars_x = chars_x + char_w
            end
            camEnd()
        end

        camStart( pos, Angle( 0, ang.y, 90 ), 0.045*(ply:GetModelScale()) )
        local textexp = string_Explode("", text)
        surface_SetFont("titlestore"..font.."120")
        local chars_x = 0
        local x, y = 0, 200
        local text_w, text_h = surface_GetTextSize(text)
        for i = 1, #textexp do
            local char = textexp[i]
            local char_w, char_h = surface_GetTextSize(char)
            local mod = (RealTime()%#textexp)*1.5
            if round(mod) > i then
                if rainbow then color =  HSVToColor( (i*2)+(RealTime()*60%360), 0.94, 1 )  end
                draw_SimpleText(char, "titlestore"..font.."120", (x + chars_x)-(text_w/2), 200, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            end
            chars_x = chars_x + char_w
        end
        camEnd()
    end,

    ["Rotate Left-Right"] = function(ply, text, color,spin,rainbow,font)
        if (not IsValid(ply)) then return end

        local offset = vector( 0, 0, 19*(ply:GetModelScale())+TitleStore.Config.Height )
        local ang = (pl or LocalPlayer()):EyeAngles()
        if ply:LookupBone("ValveBiped.Bip01_Head1") != nil then
            pos = ply:GetBonePosition(ply:LookupBone("ValveBiped.Bip01_Head1")) + offset
        else
            pos = ply:GetPos()+ vector(0,0,70+TitleStore.Config.Height)
        end
        ang:RotateAroundAxis( ang:Forward(), 90 )
        ang:RotateAroundAxis( ang:Right(), 90 )

        if spin then

        ang:RotateAroundAxis( ang:Right(), (CurTime()*40)%360 )
        camStart( pos, Angle( sin(RealTime()*5)*8, ang.y+180, 90 ), 0.045*(ply:GetModelScale()) )
        if rainbow then
            drawRainbowText(text,0,0,color,font)
        else
            draw_DrawText(text, "titlestore"..font.."120", 0, 200, color, TEXT_ALIGN_CENTER)
        end
        camEnd()
    end

    camStart( pos, Angle( sin(RealTime()*5)*8, ang.y, 90), 0.045*(ply:GetModelScale()) )
    if rainbow then
        drawRainbowText(text,0,0,color,font)
    else
        draw_DrawText(text, "titlestore"..font.."120", 0, 200, color, TEXT_ALIGN_CENTER)
    end
    camEnd()
end,

["Glitch"] = function(ply, text, color,spin,rainbow,font)
    if (not IsValid(ply)) then return end

    local offset = vector(0,0,19*(ply:GetModelScale())+TitleStore.Config.Height)
    local ang = (pl or LocalPlayer()):EyeAngles()
    if ply:LookupBone("ValveBiped.Bip01_Head1") != nil then
        pos = ply:GetBonePosition(ply:LookupBone("ValveBiped.Bip01_Head1")) + offset
    else
        pos = ply:GetPos()+ vector(0,0,70+TitleStore.Config.Height)
    end
    ang:RotateAroundAxis( ang:Forward(), 90 )
    ang:RotateAroundAxis( ang:Right(), 90 )
    local glitchletters = {"!", "#", "%", "&", "*", "?", "$"}

    if spin then

           ang:RotateAroundAxis( ang:Right(), (CurTime()*40)%360 )
           camStart( pos, Angle( 0, ang.y+180, 90 ), 0.045*(ply:GetModelScale()) )
           local textexp = string_Explode("", text)
           surface_SetFont("titlestore"..font.."120")
           local chars_x = 0
           local x, y = 0, 200
           local text_w, text_h = surface_GetTextSize(text)
           for i = 1, #textexp do
            local char = textexp[i]
            local char_w, char_h = surface_GetTextSize(char)
            local ran = math.random(1,100)
            if rainbow then color = HSVToColor( (i*2)+(RealTime()*60%360), 0.94, 1 ) end
            if ran < 5 then
                draw_SimpleText(glitchletters[math.random(1,#glitchletters)], "titlestore"..font.."120", (x + chars_x)-(text_w/2), 200, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            else
                draw_SimpleText(char, "titlestore"..font.."120", (x + chars_x)-(text_w/2), 200, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            end
            chars_x = chars_x + char_w
           end
           camEnd()
       end

       camStart( pos, Angle( 0, ang.y, 90 ), 0.045*(ply:GetModelScale()) )
       local textexp = string_Explode("", text)
       surface_SetFont("titlestore"..font.."120")
       local chars_x = 0
       local x, y = 0, 200
       local text_w, text_h = surface_GetTextSize(text)
       for i = 1, #textexp do
        local char = textexp[i]
        local char_w, char_h = surface_GetTextSize(char)
        local ran = math.random(1,100)
        if rainbow then color = HSVToColor( (i*2)+(RealTime()*60%360), 0.94, 1 ) end
        if ran < 5 then
            draw_SimpleText(glitchletters[math.random(1,#glitchletters)], "titlestore"..font.."120", (x + chars_x)-(text_w/2), 200, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        else
            draw_SimpleText(char, "titlestore"..font.."120", (x + chars_x)-(text_w/2), 200, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
        chars_x = chars_x + char_w
       end
       camEnd()
   end,

   ["Spiral"] = function(ply, text, color,spin,rainbow,font)
    if (not IsValid(ply)) then return end

        local offset = vector(0, 0, 19*(ply:GetModelScale())+TitleStore.Config.Height)
        local ang = (pl or LocalPlayer()):EyeAngles()
        local pos
        if ply:LookupBone("ValveBiped.Bip01_Head1") != nil then
            pos = ply:GetBonePosition(ply:LookupBone("ValveBiped.Bip01_Head1")) + offset
        else
            pos = ply:GetPos()+ vector(0,0,(60+TitleStore.Config.Height)*ply:GetModelScale())
        end
        ang:RotateAroundAxis( ang:Forward(), 90 )
        ang:RotateAroundAxis( ang:Right(), 90 )
        local textexp = string_Explode("",text)
        surface_SetFont("titlestore"..font.."120")
        local x, y, z = pos.x, pos.y, pos.z-(10*ply:GetModelScale())

        for i=1,720,360/#textexp*2 do
            if rainbow then color = HSVToColor( (floor(i/(360/#textexp))/2*2)+(RealTime()*60%360), 0.94, 1 ) end
            local spinrate = 80
            if spin then spinrate = 105 end
            x =  ply:GetPos().x+cos(rad(i-(CurTime()%360*spinrate)))*(16*ply:GetModelScale()+(ply:GetModelScale()*sin(RealTime())*3))
            y =  ply:GetPos().y+sin(rad(i-(CurTime()%360*spinrate)))*(16*ply:GetModelScale()+(ply:GetModelScale()* sin(RealTime())*3))
            z = z - (floor((i+1))/(#textexp*6))*ply:GetModelScale()
            local cirpos = vector(x,y,z-12)
            camStart( cirpos, Angle( 0, ang.y, 90 ), 0.045*(ply:GetModelScale()) )
            draw_SimpleText(textexp[floor(i/(360/#textexp))/2+1], "titlestore"..font.."120", 0, 0, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            camEnd()

        end
    end,

    ["Halo"] = function(ply, text, color,spin,rainbow,font)
        if (not IsValid(ply)) then return end

        local offset = vector(0, 0, 19*(ply:GetModelScale())+TitleStore.Config.Height)
        local ang = (pl or LocalPlayer()):EyeAngles()
        local pos
        if ply:LookupBone("ValveBiped.Bip01_Head1") != nil then
            pos = ply:GetBonePosition(ply:LookupBone("ValveBiped.Bip01_Head1")) + offset
        else
            pos = ply:GetPos()+ vector(0,0,70+TitleStore.Config.Height)
        end
        ang:RotateAroundAxis( ang:Forward(), 90 )
        ang:RotateAroundAxis( ang:Right(), 90 )
        local textexp = explode(text, true)
        surface_SetFont("titlestore"..font.."120")
        local x, y, z = pos.x, pos.y, pos.z-10

        for i=1,360,360/#textexp do
            if rainbow then color = HSVToColor( (floor(i/(360/#textexp))/2*2)+(RealTime()*60%360), 0.94, 1 ) end
            local spinrate = 80
            if spin then spinrate = 105 end
            x =  ply:GetPos().x+cos(rad(i-(CurTime()%360*spinrate)))*(16*ply:GetModelScale()+sin(RealTime())*3*ply:GetModelScale())
            y =  ply:GetPos().y+sin(rad(i-(CurTime()%360*spinrate)))*(16*ply:GetModelScale()+ sin(RealTime())*3*ply:GetModelScale())
            z = z + sin((RealTime() - (floor(i/(360/#textexp))*0.42)) * 2)*ply:GetModelScale()
            local cirpos = vector(x,y,z+sin(RealTime()*2)*1.5)
            camStart( cirpos, Angle( 0, ang.y, 90 ), 0.045*(ply:GetModelScale()) )
            draw_SimpleText(textexp[floor(i/(360/#textexp))+1], "titlestore"..font.."120", 0, 0, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            camEnd()

        end
    end,
    ["Orbit"] = function(ply,text,color,spin,rainbow,font)
        local offset = vector(0, 0, 19*(ply:GetModelScale())+TitleStore.Config.Height)
        local ang = (pl or LocalPlayer()):EyeAngles()
        local pos
        if ply:LookupBone("ValveBiped.Bip01_Head1") != nil then
            pos = ply:GetBonePosition(ply:LookupBone("ValveBiped.Bip01_Head1")) + offset
        else
            pos = ply:GetPos()+ vector(0,0,70+TitleStore.Config.Height)
        end
        ang:RotateAroundAxis( ang:Forward(), 90 )
        ang:RotateAroundAxis( ang:Right(), 90 )
        local textexp = explode(text, true)
        surface_SetFont("titlestore"..font.."120")
        local x, y, z = pos.x, pos.y, pos.z-10

        for i=1,360,360/(#textexp) do
            if rainbow then color = HSVToColor( (floor(i/(360/#textexp))/2*2)+(RealTime()*60%360), 0.94, 1 ) end
            local spinrate = 105
            if spin then spinrate = 145 end
            x =  ply:GetPos().x+cos(rad(floor(i/(360/#textexp))*12-(CurTime()%360*spinrate)))*(16*ply:GetModelScale()+sin(RealTime())*3*ply:GetModelScale())
            y =  ply:GetPos().y+sin(rad(floor(i/(360/#textexp))*12-(CurTime()%360*spinrate)))*(16*ply:GetModelScale()+ sin(RealTime())*3*ply:GetModelScale())
            z = z
            local cirpos = vector(x,y,z+sin(RealTime()*2)*1.5)
            camStart( cirpos, Angle( 0, ang.y, 90 ), 0.045*(ply:GetModelScale()))
            draw_SimpleText(textexp[floor(i/(360/#textexp))+1], "titlestore"..font.."120", 0, 0, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            camEnd()

        end
    end,

    ["Pulsing"] = function(ply,text,color,spin,rainbow,font)
        local offset = vector( 0, 0, 19*(ply:GetModelScale())+TitleStore.Config.Height)
        local ang = (pl or LocalPlayer()):EyeAngles()
        local pos
        if ply:LookupBone("ValveBiped.Bip01_Head1") != nil then
            pos = ply:GetBonePosition(ply:LookupBone("ValveBiped.Bip01_Head1")) + offset
        else
            pos = ply:GetPos()+ vector(0,0,70+TitleStore.Config.Height)
        end
        ang:RotateAroundAxis( ang:Forward(), 90 )
        ang:RotateAroundAxis( ang:Right(), 90 )
        if spin then

                ang:RotateAroundAxis( ang:Right(), (CurTime()*40)%360 )

                local textexp = string_Explode("", text)
                local x, y = 0, 200
                local chars_x = 0
                surface_SetFont("titlestore"..font.."120")
                local text_w, text_h = surface_GetTextSize(text)
                for i = 1, #textexp do
                    local mod = sin((RealTime() - (i * 0.1)) * 6)
                    camStart( pos, Angle( 0, ang.y+180, 90 ), 0.045*(ply:GetModelScale())+mod/150 )
                    surface_SetFont("titlestore"..font.."120")
                    local char = textexp[i]
                    local char_w, char_h = surface_GetTextSize(char)
                    local y_pos = 1
                    if rainbow then color = HSVToColor( (i*2)+(RealTime()*60%360), 0.94, 1 ) end
                    draw_SimpleText(char, "titlestore"..font.."120", (x + chars_x)-(text_w/2), y, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                    chars_x = chars_x + char_w
                    camEnd()
                end
            end

            local textexp = string_Explode("", text)
            local x, y = 0, 200
            local chars_x = 0
            surface_SetFont("titlestore"..font.."120")
            local text_w, text_h = surface_GetTextSize(text)
            for i = 1, #textexp do
                local mod = sin((RealTime() - (i * 0.1)) * 6)
                camStart( pos, Angle( 0, ang.y, 90 ), 0.045*(ply:GetModelScale())+(mod/150)*ply:GetModelScale() )
                surface_SetFont("titlestore"..font.."120")
                local char = textexp[i]
                local char_w, char_h = surface_GetTextSize(char)
                local y_pos = 1
                if rainbow then color = HSVToColor( (i*2)+(RealTime()*60%360), 0.94, 1 ) end
                draw_SimpleText(char, "titlestore"..font.."120", (x + chars_x)-(text_w/2), y, color, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                chars_x = chars_x + char_w
                camEnd()
            end
        end,

}


