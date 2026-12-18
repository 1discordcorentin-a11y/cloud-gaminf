-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/eventhud/cl_money.lua
MTMoney = MTMoney or {}
local M = MTMoney
M.notes = M.notes or {}
M.active = false
M.startTime = 0
M.holdTime = 12
M.built = false
M.burst = false
M.chipOn = nil

local TITLE = "4x Printer Boost"
local REVEAL = 3.3
local mat_glow = Material("sprites/light_glow02_add")
local logoMat = Material("icons/mutiny.png", "smooth mips")
local logoOK = logoMat and not logoMat:IsError()
local billRT, billMat

local function makeFonts()
    surface.CreateFont("MTBill.Sign", { font = "Georgia", size = 48, weight = 700, antialias = true })
    surface.CreateFont("MTBill.Corner", { font = "Georgia", size = 16, weight = 700, antialias = true })
end
makeFonts()

local function buildBill()
    billRT = GetRenderTarget("mtmoney_bill_v6", 192, 96)
    billMat = billMat or CreateMaterial("mtmoney_bill_v6_mat", "UnlitGeneric", {
        ["$basetexture"] = billRT:GetName(),
        ["$translucent"] = "1",
        ["$vertexalpha"] = "1",
        ["$vertexcolor"] = "1",
    })
    render.PushRenderTarget(billRT)
    render.OverrideAlphaWriteEnable(true, true)
    render.Clear(0, 0, 0, 0, true, true)
    cam.Start2D()
        draw.RoundedBox(9, 6, 9, 180, 82, Color(0, 0, 0, 70))
        draw.RoundedBox(9, 3, 3, 186, 84, Color(63, 133, 89))
        draw.RoundedBox(9, 3, 3, 186, 40, Color(255, 255, 255, 16))
        draw.RoundedBox(7, 11, 11, 170, 68, Color(118, 196, 148))
        draw.RoundedBox(6, 15, 15, 162, 60, Color(56, 124, 82))
        draw.RoundedBox(28, 96 - 29, 45 - 29, 58, 58, Color(96, 168, 121))
        draw.RoundedBox(25, 96 - 25, 45 - 25, 50, 50, Color(72, 144, 98))
        if logoOK then
            surface.SetMaterial(logoMat)
            surface.SetDrawColor(245, 240, 210, 255)
            surface.DrawTexturedRect(96 - 24, 45 - 24, 48, 48)
        else
            draw.SimpleText("$", "MTBill.Sign", 96, 45, Color(240, 232, 192), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
        draw.SimpleText("4x", "MTBill.Corner", 28, 24, Color(234, 226, 184), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        draw.SimpleText("4x", "MTBill.Corner", 164, 66, Color(234, 226, 184), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    cam.End2D()
    render.OverrideAlphaWriteEnable(false)
    render.PopRenderTarget()
    M.built = true
end

local function ss() return ScrH() / 1080 end

local function addNote(t)
    t.rot = math.Rand(0, 360)
    t.rotSpd = math.Rand(-90, 90)
    t.born = CurTime()
    t.sway = math.Rand(0, math.pi * 2)
    t.swaySpd = math.Rand(1.2, 2.6)
    M.notes[#M.notes + 1] = t
end

local function spawnFaller()
    local s = ss()
    addNote({ 
        x = math.Rand(0, ScrW()),
        y = -math.Rand(20, 140) * s,
        vx = math.Rand(-25, 25),
        vy = math.Rand(35, 100),
        grav = math.Rand(60, 120),
        w = math.Rand(34, 52) * s,
        life = math.Rand(3.5, 6.5),
        swayAmp = math.Rand(12, 34) * s, u = 0, v = 0 })
end

hook.Add("MutinyEvent.Started", "MTMoney.Start", function(opts)
    if not opts or tostring(opts.title or "") ~= TITLE then return end
    M.active = true
    M.startTime = CurTime()
    M.holdTime = math.max(tonumber(opts.holdTime) or 12, 1)
    M.burst = false
end)

hook.Add("MutinyEvent.Ended", "MTMoney.End", function()
    M.active = false
end)

hook.Add("OnScreenSizeChanged", "MTMoney.Fonts", function()
    makeFonts()
    M.built = false
end)

hook.Add("HUDPaint", "MTMoney.Render", function()
    local on4x = GetGlobalBool("Mutiny4xPrinterBoost", false)
    if on4x ~= M.chipOn then
        M.chipOn = on4x
        if on4x and MutinyEvent and MutinyEvent.SetChip then
            MutinyEvent.SetChip("printer4x", {
                text = "4x Printer Boost",
                color = Color(90, 210, 130),
                pulse = true,
                pulseSpeed = 2.5,
                icon = "icon16/money_dollar.png",
            })
        elseif not on4x and MutinyEvent and MutinyEvent.RemoveChip then
            MutinyEvent.RemoveChip("printer4x")
        end
    end

    local on2x = GetGlobalBool("Mutiny2xPrinterBoost", false)
    if on2x ~= M.chip2xOn then
        M.chip2xOn = on2x
        if on2x and MutinyEvent and MutinyEvent.SetChip then
            MutinyEvent.SetChip("printer2x", {
                text = "2x Printer Boost",
                color = Color(90, 210, 130),
                pulse = true,
                pulseSpeed = 2.5,
                icon = "icon16/money_dollar.png",
            })
        elseif not on2x and MutinyEvent and MutinyEvent.RemoveChip then
            MutinyEvent.RemoveChip("printer2x")
        end
    end

    local ct = CurTime()
    local dt = FrameTime()
    local s = ss()

    if M.active then
        if not M.built then buildBill() end
        local elapsed = ct - M.startTime
        local scrw, scrh = ScrW(), ScrH()
        local cx, cy = scrw / 2, scrh / 2

        if elapsed < REVEAL then
            local p = elapsed / REVEAL
            if math.random() < (0.2 + p * 0.85) then spawnFaller() end
            local gs = (0.25 + p * 0.85) * 270 * s
            surface.SetMaterial(mat_glow)
            surface.SetDrawColor(80, 210, 125, 16 + p * 44)
            surface.DrawTexturedRect(cx - gs, cy - gs, gs * 2, gs * 2)
        else
            if not M.burst then
                M.burst = true
                for i = 1, 30 do spawnFaller() end
            end
            if elapsed < M.holdTime and math.random() < 0.55 then spawnFaller() end
        end

        if billMat and elapsed >= REVEAL then
            local ga = elapsed > M.holdTime and math.Clamp(1 - ((elapsed - M.holdTime) / 1.5), 0, 1) or 1
            local tp = math.Clamp((elapsed - REVEAL) / 0.7, 0, 1)
            local ep = 1 - (1 - tp) ^ 5
            local a = ep * 255 * ga
            local titleY = cy - 30 * s + (1 - ep) * 50 * s
            local iw = 134 * s * (0.55 + ep * 0.45)
            local ih = iw * 0.5
            local iy = titleY - 112 * s
            surface.SetMaterial(mat_glow)
            surface.SetDrawColor(120, 230, 150, a * 0.4)
            surface.DrawTexturedRect(cx - iw, iy - ih * 1.2, iw * 2, ih * 2.4)
            surface.SetMaterial(billMat)
            surface.SetDrawColor(255, 255, 255, a)
            surface.DrawTexturedRectRotated(cx, iy, iw, ih, -6)
        end
    end

    if #M.notes == 0 then return end
    if not M.built then buildBill() end
    for i = #M.notes, 1, -1 do
        local n = M.notes[i]
        local age = ct - n.born
        if age > n.life then
            table.remove(M.notes, i)
        else
            n.vy = n.vy + n.grav * dt
            n.x = n.x + n.vx * dt + math.sin(ct * n.swaySpd + n.sway) * n.swayAmp * dt
            n.y = n.y + n.vy * dt
            n.rot = n.rot + n.rotSpd * dt
            local a = 255
            if age < 0.4 then a = 255 * (age / 0.4) end
            if age > n.life - 1.5 then a = 255 * ((n.life - age) / 1.5) end
            local flutter = math.abs(math.cos(math.rad(n.rot)))
            surface.SetMaterial(billMat)
            surface.SetDrawColor(255, 255, 255, a)
            surface.DrawTexturedRectRotated(n.x, n.y, n.w, n.w * 0.5 * flutter, n.rot * 0.25)
        end
    end
end)

