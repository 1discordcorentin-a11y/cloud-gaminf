-- oink.industries
-- lua source: addons/mutiny/lua/sam/modules/csay.lua

if (SERVER) then
    util.AddNetworkString("SAM.Csay")
else

    local function csay( msg, color, duration, fade )
        color = color or Color( 255, 255, 255, 255 )
        duration = duration or 5
        fade = fade or 0.5
        local start = CurTime()

        local function drawToScreen()
            local ss = ScrH() / 1080
            local font = "JobCreator:" .. math.Round(59 * ss)
            local alpha = 255
            local dtime = CurTime() - start

            if dtime > duration then
                hook.Remove( "HUDPaint", "CSayDraw" )
                return
            end

            if fade - dtime > 0 then
                alpha = (fade - dtime) / fade
                alpha = 1 - alpha
                alpha = alpha * 255
            end

            if duration - dtime < fade then
                alpha = (duration - dtime) / fade
                alpha = alpha * 255
            end
            color.a  = alpha

            surface.SetFont( font )
            local w, h = surface.GetTextSize( msg )

            draw.RoundedBox( 8 * ss, ScrW() * 0.5 - (w / 2) - 10 * ss, ScrH() * 0.25, w + 20 * ss, h, Color( 0, 0, 0, math.Clamp(alpha, 0, 150) ) )
            draw.DrawText( msg, font, ScrW() * 0.5, ScrH() * 0.25, color, TEXT_ALIGN_CENTER )
        end

        hook.Add( "HUDPaint", "CSayDraw", drawToScreen )
    end

    net.Receive("SAM.Csay", function()
        local msg = net.ReadString()
        local duration = net.ReadUInt(8)
        local color = net.ReadColor()

        csay(msg, color, duration)
        MsgC(color, msg .. "\n")
    end)

end

sam.command.new("csay")
    :SetPermission("csay", "admin")
    :SetCategory("Chat")
    :Help("Print text on all players' screens.")
    :GetRestArgs(true)

    :AddArg("text", { hint = "text" })
    :AddArg("number", { hint = "duration", optional = true, default = 5, min = 1, max = 255, round = true })
    :AddArg("number", { hint = "red", optional = true, default = 255, min = 0, max = 255, round = true })
    :AddArg("number", { hint = "green", optional = true, default = 255, min = 0, max = 255, round = true })
    :AddArg("number", { hint = "blue", optional = true, default = 255, min = 0, max = 255, round = true })

    :OnExecute(function(ply, text, duration, r, g, b)

        net.Start("SAM.CSay")
            net.WriteString(text)
            net.WriteUInt(duration, 8)
            net.WriteColor(Color(r, g, b), false)
        net.Broadcast()

    end)
:End()

if SERVER then
    sam.hook_last("PlayerSay", "SAM.Chat.Csay", function(ply, text)
        if text:sub(1, 1) == "!@" then
            ply:Say("!csay" .. text:sub(2))
            return ""
        end
    end)
end
