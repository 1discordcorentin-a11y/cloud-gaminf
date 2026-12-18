-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_world/gangturf/cl_zoneeditor.lua
GANGTURF.ZoneEditor = GANGTURF.ZoneEditor or {}
GANGTURF.ZoneEditor.Points = {}
GANGTURF.ZoneEditor.Active = false
GANGTURF.ZoneEditor.ZoneName = "NewZone"
GANGTURF.ZoneEditor.ZoneColor = Color(244, 67, 54)
GANGTURF.ZoneEditor.LabelPos = nil

local matBeam = Material("sprites/light_glow02_add")
local matPoint = Material("sprites/sent_ball")

net.Receive("GANGTURF.ZoneEditor.Sync", function()
    GANGTURF.ZoneEditor.Active = net.ReadBool()
    GANGTURF.ZoneEditor.ZoneName = net.ReadString()
    GANGTURF.ZoneEditor.ZoneColor = Color(net.ReadUInt(8), net.ReadUInt(8), net.ReadUInt(8))

    local hasLabelPos = net.ReadBool()
    if hasLabelPos then
        GANGTURF.ZoneEditor.LabelPos = net.ReadVector()
    else
        GANGTURF.ZoneEditor.LabelPos = nil
    end

    local count = net.ReadUInt(8)
    GANGTURF.ZoneEditor.Points = {}
    for i = 1, count do
        table.insert(GANGTURF.ZoneEditor.Points, net.ReadVector())
    end
end)

hook.Add("PostDrawTranslucentRenderables", "GANGTURF.ZoneEditorDraw", function(depth, skybox)
    if skybox then return end
    if not GANGTURF.ZoneEditor.Active then return end
    local ss = ScrH() / 1080

    local points = GANGTURF.ZoneEditor.Points
    local color = GANGTURF.ZoneEditor.ZoneColor
    local pulse = math.sin(CurTime() * 4) * 0.3 + 0.7

    render.SetMaterial(matPoint)

    if GANGTURF.ZoneEditor.LabelPos then
        local labelPos = GANGTURF.ZoneEditor.LabelPos
        render.DrawSprite(labelPos, 48, 48, Color(255, 255, 0, 255 * pulse))

        cam.Start2D()
        local screenPos = labelPos:ToScreen()
        if screenPos.visible then
            draw.SimpleText("LABEL", "GangTurf.HUD", screenPos.x, screenPos.y - 40 * ss, Color(255, 255, 0), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        cam.End2D()
    end

    if #points == 0 then return end

    for i, point in ipairs(points) do
        render.DrawSprite(point + Vector(0, 0, 5), 32, 32, Color(color.r, color.g, color.b, 255 * pulse))

        cam.Start2D()
        local screenPos = point:ToScreen()
        if screenPos.visible then
            draw.SimpleText(tostring(i), "GangTurf.HUD", screenPos.x, screenPos.y - 30 * ss, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        cam.End2D()
    end

    if #points < 2 then return end

    render.SetMaterial(matBeam)

    for i = 1, #points do
        local nextI = i % #points + 1
        local p1 = points[i] + Vector(0, 0, 5)
        local p2 = points[nextI] + Vector(0, 0, 5)

        render.DrawBeam(p1, p2, 20, 0, 1, Color(color.r, color.g, color.b, 200 * pulse))

        local p1Top = points[i] + Vector(0, 0, 300)
        local p2Top = points[nextI] + Vector(0, 0, 300)
        render.DrawBeam(p1Top, p2Top, 20, 0, 1, Color(color.r, color.g, color.b, 150 * pulse))

        render.DrawBeam(p1, p1Top, 10, 0, 1, Color(color.r, color.g, color.b, 100 * pulse))
    end
end)

hook.Add("HUDPaint", "GANGTURF.ZoneEditorHUD", function()
    if not GANGTURF.ZoneEditor.Active then return end
    local ss = ScrH() / 1080

    local scrW, scrH = ScrW(), ScrH()

    surface.SetDrawColor(ColorAlpha(GANGTURF.Colors.background, 230))
    surface.DrawRect(10 * ss, 10 * ss, 300 * ss, 150 * ss)

    surface.SetDrawColor(GANGTURF.ZoneEditor.ZoneColor)
    surface.DrawRect(10 * ss, 10 * ss, 3 * ss, 150 * ss)

    GANGTURF.ShadowText("ZONE EDITOR", "GangTurf.Header", 20 * ss, 25 * ss, GANGTURF.ZoneEditor.ZoneColor, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("Zone: " .. GANGTURF.ZoneEditor.ZoneName, "GangTurf.Text", 20 * ss, 50 * ss, GANGTURF.Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("Points: " .. #GANGTURF.ZoneEditor.Points, "GangTurf.Text", 20 * ss, 70 * ss, GANGTURF.Colors.text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("Label: " .. (GANGTURF.ZoneEditor.LabelPos and "Set" or "Not set"), "GangTurf.Text", 20 * ss, 90 * ss, GANGTURF.ZoneEditor.LabelPos and GANGTURF.Colors.success or GANGTURF.Colors.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("E = add point | R = set label pos", "GangTurf.TextSmall", 20 * ss, 115 * ss, GANGTURF.Colors.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    draw.SimpleText("gangturf_zone_finish to output", "GangTurf.TextSmall", 20 * ss, 135 * ss, GANGTURF.Colors.textMuted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    local tr = LocalPlayer():GetEyeTrace()
    if tr.Hit then
        local screenPos = tr.HitPos:ToScreen()
        if screenPos.visible then
            local nextNum = #GANGTURF.ZoneEditor.Points + 1
            draw.SimpleText("Point " .. nextNum, "GangTurf.Text", screenPos.x, screenPos.y - 20 * ss, GANGTURF.ZoneEditor.ZoneColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            surface.SetDrawColor(GANGTURF.ZoneEditor.ZoneColor)
            surface.DrawRect(screenPos.x - 10 * ss, screenPos.y - 1 * ss, 20 * ss, 2 * ss)
            surface.DrawRect(screenPos.x - 1 * ss, screenPos.y - 10 * ss, 2 * ss, 20 * ss)
        end
    end
end)

concommand.Add("gangturf_zone_addpoint", function(ply)
    local tr = ply:GetEyeTrace()
    if tr.Hit then
        net.Start("GANGTURF.ZoneEditor.AddPoint")
        net.WriteVector(tr.HitPos)
        net.SendToServer()
    end
end)

