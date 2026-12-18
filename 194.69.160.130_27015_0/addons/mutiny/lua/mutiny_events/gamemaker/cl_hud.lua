-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/gamemaker/cl_hud.lua
MGM = MGM or {}
MGM.ClientState = MGM.ClientState or nil
MGM.MarkersOn = MGM.MarkersOn or false

local C = MGM.Config

local lastTeamKey = ""

local function chipIcon()
    if MutinyEvent and MutinyEvent.HQPath then
        local ok, path = pcall(MutinyEvent.HQPath, "icon16/group.png")
        if ok and isstring(path) then return path end
    end
    return "icon16/group.png"
end

local function updateChip()
    if not MutinyEvent or not MutinyEvent.SetChip then return end
    local st = MGM.ClientState
    if not st then
        MutinyEvent.RemoveChip(C.ChipId)
        return
    end
    local lply = LocalPlayer()
    local myKey = IsValid(lply) and lply:GetNWString("MGM_Team", "") or ""
    lastTeamKey = myKey
    local text, color, pulse
    if myKey ~= "" and C.TeamColors[myKey] then
        color = C.TeamColors[myKey]
        if st.teams then
            text = "EVENT: " .. st.title .. " [" .. string.upper(C.TeamLabels[myKey] or myKey) .. "]"
        else
            text = "EVENT: " .. st.title
        end
        pulse = false
    elseif st.joinsOpen then
        color = C.TeamColors.solo
        text = "EVENT: " .. st.title .. " - !event to join"
        pulse = true
    else
        color = C.TeamColors.solo
        text = "EVENT: " .. st.title
        pulse = false
    end
    MutinyEvent.SetChip(C.ChipId, {
        text = text,
        color = color,
        icon = chipIcon(),
        pulse = pulse,
        pulseSpeed = 2,
    })
end

net.Receive("MGM.State", function()
    if not net.ReadBool() then
        MGM.ClientState = nil
        updateChip()
        return
    end
    local wasActive = MGM.ClientState ~= nil
    MGM.ClientState = {
        title = net.ReadString(),
        teams = net.ReadBool(),
        joinsOpen = net.ReadBool(),
        red = net.ReadUInt(8),
        blue = net.ReadUInt(8),
        solo = net.ReadUInt(8),
        startedAt = net.ReadUInt(32),
    }
    if not wasActive then
        surface.PlaySound("garrysmod/content_downloaded.wav")
    end
    updateChip()
    hook.Run("MGM.StateUpdated")
end)

local stripGrad = Material("purgegrad/purgegradient.png", "smooth")
local stripFallbackIcon = Material("icon16/group.png", "smooth")
local stripBody = Color(39, 42, 49, 220)
local stripFlash = Color(158, 53, 210)
local stripTitleCol = Color(205, 130, 255)

local function stripIcon()
    if MutinyEvent and MutinyEvent.HQIcon then
        local ok, mat = pcall(MutinyEvent.HQIcon, "icon16/group.png")
        if ok and mat then return mat end
    end
    return stripFallbackIcon
end

local stripPanel

local function stripSync()
    local st = MGM.ClientState
    local show = (st ~= nil and st.joinsOpen) and true or false

    if not IsValid(stripPanel) then
        if not show then return end

        stripPanel = vgui.Create("DPanel")
        stripPanel:SetMouseInputEnabled(false)
        stripPanel:SetKeyboardInputEnabled(false)
        stripPanel:SetSize(math.Round(ScrW() * 0.28), math.Round(60 * (ScrH() / 1080)))

        function stripPanel:Think()
            stripSync()
        end

        function stripPanel:Paint(w, h)
            local state = MGM.ClientState
            if not state then return end
            if MutinyComp and MutinyComp.MatchActive then return end

            local ss = ScrH() / 1080
            local titleFont = "JobCreator:" .. math.Round(22 * ss)
            local subFont = "JobCreator:" .. math.Round(16 * ss)

            local p = math.abs(math.sin(CurTime() * 2))
            stripFlash.r = 110 + 90 * p
            stripFlash.g = 40 + 50 * p
            stripFlash.b = 150 + 105 * p

            surface.SetDrawColor(stripFlash)
            surface.SetMaterial(stripGrad)
            surface.DrawTexturedRectRotated(w * 0.5, h * 0.5, h, w - 1, 90)

            draw.RoundedBox(0, 0, 0, w, h, stripBody)
            draw.RoundedBox(0, 0, h - math.Round(3 * ss), w, math.Round(3 * ss), stripFlash)

            local isz = math.Round(40 * ss)
            local iy = math.Round((h - isz) / 2)
            surface.SetDrawColor(stripFlash)
            surface.SetMaterial(stripIcon())
            surface.DrawTexturedRect(math.Round(10 * ss), iy, isz, isz)
            surface.DrawTexturedRect(w - isz - math.Round(10 * ss), iy, isz, isz)

            draw.SimpleText(state.title, titleFont, w * 0.5, h * 0.28, stripTitleCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("Type !event to join", subFont, w * 0.5, h * 0.7, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        MutinyHUD.BannerSlot(stripPanel, 70)
    end

    stripPanel:SetVisible(show)
    if not show then return end

    local scrw, scrh = ScrW(), ScrH()
    local ss = scrh / 1080

    surface.SetFont("JobCreator:" .. math.Round(22 * ss))
    local tw = surface.GetTextSize(st.title)

    stripPanel:SetSize(math.Round(math.max(scrw * 0.28, tw + 160 * ss)), math.Round(60 * ss))
end

hook.Add("MGM.StateUpdated", "MGM.EventStrip", stripSync)

local frozenBody = Color(39, 42, 49, 220)
local frozenFlash = Color(255, 200, 60)
local frozenTitleCol = Color(255, 220, 120)
local frozenFallbackIcon = Material("icon16/lock.png", "smooth")

local function frozenIcon()
    if MutinyEvent and MutinyEvent.HQIcon then
        local ok, mat = pcall(MutinyEvent.HQIcon, "icon16/lock.png")
        if ok and mat then return mat end
    end
    return frozenFallbackIcon
end

hook.Add("HUDPaint", "MGM.FrozenHUD", function()
    local lply = LocalPlayer()
    if not IsValid(lply) or not lply:Alive() then return end
    if not lply:GetNWBool("MGM_Frozen", false) then return end

    if not MutinyHUD.Begin("gamemaker.frozen") then return end

    local scrw, scrh = ScrW(), ScrH()
    local ss = scrh / 1080
    local titleFont = "JobCreator:" .. math.Round(20 * ss)
    local subFont = "JobCreator:" .. math.Round(14 * ss)

    local subText = "A gamemaker has frozen you in place"
    surface.SetFont(subFont)
    local tw = surface.GetTextSize(subText)
    local h = math.Round(52 * ss)
    local w = math.Round(math.max(tw + 110 * ss, 300 * ss))
    local x = math.Round((scrw - w) / 2)
    local y = math.Round(scrh * 0.64)

    local p = math.abs(math.sin(CurTime() * 2))
    frozenFlash.r = 215 + 40 * p
    frozenFlash.g = 165 + 50 * p
    frozenFlash.b = 40 + 45 * p

    surface.SetDrawColor(frozenFlash)
    surface.SetMaterial(stripGrad)
    surface.DrawTexturedRectRotated(x + w * 0.5, y + h * 0.5, h, w - 1, 90)

    draw.RoundedBox(0, x, y, w, h, frozenBody)
    draw.RoundedBox(0, x, y + h - math.Round(3 * ss), w, math.Round(3 * ss), frozenFlash)

    local isz = math.Round(26 * ss)
    local iy = y + math.Round((h - isz) / 2)
    surface.SetDrawColor(frozenFlash)
    surface.SetMaterial(frozenIcon())
    surface.DrawTexturedRect(x + math.Round(12 * ss), iy, isz, isz)
    surface.DrawTexturedRect(x + w - isz - math.Round(12 * ss), iy, isz, isz)

    draw.SimpleText("FROZEN", titleFont, x + w * 0.5, y + h * 0.30, frozenTitleCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(subText, subFont, x + w * 0.5, y + h * 0.70, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    MutinyHUD.End()
end)

timer.Create("MGM.ChipWatch", 1, 0, function()
    if not MGM.ClientState then return end
    local lply = LocalPlayer()
    if not IsValid(lply) then return end
    if lply:GetNWString("MGM_Team", "") ~= lastTeamKey then
        updateChip()
    end
end)

local setColors = {
    red = Color(239, 68, 68),
    blue = Color(59, 130, 246),
    ffa = Color(158, 53, 210),
    redrespawn = Color(239, 68, 68),
    bluerespawn = Color(59, 130, 246),
    ffarespawn = Color(158, 53, 210),
}

local setLabels = {
    red = "RED",
    blue = "BLUE",
    ffa = "FFA",
    redrespawn = "RED RESPAWN",
    bluerespawn = "BLUE RESPAWN",
    ffarespawn = "EVENT RESPAWN",
}

hook.Add("PostDrawTranslucentRenderables", "MGM.SpawnMarkers", function(bDrawingDepth, bDrawingSkybox)
    if bDrawingSkybox then return end
    if not MGM.MarkersOn then return end
    local data = MGM.PanelData
    if not data or not istable(data.spawns) then return end
    local lply = LocalPlayer()
    if not IsValid(lply) or not MGM.IsGamemaker(lply) then return end
    local eyePos = EyePos()
    for set, points in pairs(data.spawns) do
        local col = setColors[set]
        if col and istable(points) then
            for i, pos in ipairs(points) do
                if isvector(pos) and eyePos:DistToSqr(pos) < 9000000 then
                    render.SetColorMaterial()
                    render.DrawSphere(pos + Vector(0, 0, 6), 10, 16, 16, ColorAlpha(col, 120))
                    local ang = (eyePos - pos):Angle()
                    ang = Angle(0, ang.y + 90, 90)
                    cam.Start3D2D(pos + Vector(0, 0, 42), ang, 0.14)
                        draw.SimpleTextOutlined(setLabels[set] .. " " .. i, "JobCreator:40", 0, 0, ColorAlpha(col, 255), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, Color(0, 0, 0, 220))
                    cam.End3D2D()
                end
            end
        end
    end
end)

