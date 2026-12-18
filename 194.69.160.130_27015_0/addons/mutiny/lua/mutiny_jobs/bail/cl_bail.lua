-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/bail/cl_bail.lua
local function ensureFonts()
    if (XeninUI and XeninUI.CreateFont) then
        XeninUI:CreateFont("bailNPC.Name", 21)
        XeninUI:CreateFont("bailNPC.Sub", 15)
        XeninUI:CreateFont("bailNPC.Price", 19)
        XeninUI:CreateFont("bailNPC.Empty", 20)
        XeninUI:CreateFont("bailNPC.GambleTitle", 24)
        XeninUI:CreateFont("bailNPC.GambleCard", 18)
        XeninUI:CreateFont("bailNPC.GambleResult", 40)
    else
        surface.CreateFont("bailNPC.Name", {font = "Nunito", size = 21, weight = 600, antialias = true})
        surface.CreateFont("bailNPC.Sub", {font = "Nunito", size = 15, weight = 500, antialias = true})
        surface.CreateFont("bailNPC.Price", {font = "Nunito", size = 19, weight = 600, antialias = true})
        surface.CreateFont("bailNPC.Empty", {font = "Nunito", size = 20, weight = 500, antialias = true})
        surface.CreateFont("bailNPC.GambleTitle", {font = "Nunito", size = 24, weight = 700, antialias = true})
        surface.CreateFont("bailNPC.GambleCard", {font = "Nunito", size = 18, weight = 800, antialias = true})
        surface.CreateFont("bailNPC.GambleResult", {font = "Nunito", size = 40, weight = 800, antialias = true})
    end
end

bailNPC._entries = bailNPC._entries or {}

local function liveTimeLeft(entry)
    local t = entry.endTime - CurTime()
    if (t ~= t) or (t == math.huge) or (t == -math.huge) then t = 0 end
    return math.max(0, math.Round(t))
end

local function rowPrice(entry)
    local price = bailNPC.priceCalculator(LocalPlayer(), entry.ply, liveTimeLeft(entry))
    price = tonumber(price) or 0
    if (price ~= price) or (price == math.huge) then price = 0 end
    return math.max(0, math.floor(price))
end

local function entriesSignature()
    local parts = {}
    for _, e in ipairs(bailNPC._entries) do
        if (IsValid(e.ply)) then parts[#parts + 1] = e.ply:EntIndex() end
    end
    return table.concat(parts, ",")
end

local muted = Color(150, 150, 150)
local white = Color(235, 235, 235)
local red = Color(230, 80, 80)

local function buildRow(scroll, entry)
    local lp = LocalPlayer()
    local target = entry.ply
    local isSelf = (target == lp)

    local row = scroll:Add("XeninUI.Panel")
    row:Dock(TOP)
    row:DockMargin(0, 0, 6, 8)
    row:SetTall(74)

    row.Paint = function(s, w, h)
        local bg = XeninUI.Theme.Background
        if (isSelf) then bg = ColorAlpha(XeninUI.Theme.Accent, 28) end
        XeninUI:DrawRoundedBox(8, 0, 0, w, h, bg)
        if (s:IsHovered()) then
            XeninUI:DrawRoundedBox(8, 1, 1, w - 2, h - 2, ColorAlpha(XeninUI.Theme.Accent, 20))
        end

        local price = rowPrice(entry)
        local timeText = string.NiceTime(liveTimeLeft(entry))
        local priceText = DarkRP.formatMoney(price)
        local rightEdge = w - 150

        local affordable = lp:canAfford(price)
        draw.SimpleText(priceText, "bailNPC.Price", rightEdge - 16, h / 2 - 11, affordable and white or red, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText(timeText, "bailNPC.Sub", rightEdge - 16, h / 2 + 12, muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    local avatar = row:Add("AvatarImage")
    avatar:SetSize(54, 54)
    avatar:SetPos(12, 10)
    avatar:SetPlayer(target, 64)

    local name = row:Add("DLabel")
    name:SetFont("bailNPC.Name")
    name:SetTextColor(white)
    name:SetText(target:Nick() .. (isSelf and "  (You)" or ""))
    name:SetPos(80, 14)
    name:SizeToContents()

    local arrester = row:Add("DLabel")
    arrester:SetFont("bailNPC.Sub")
    arrester:SetTextColor(muted)
    arrester:SetText(entry.arrester ~= "" and string.format(bailNPC.arrestedByText, entry.arrester) or "")
    arrester:SetPos(80, 42)
    arrester:SizeToContents()

    local btn = row:Add("XeninUI.ButtonV2")
    btn:SetWide(126)
    btn:Dock(RIGHT)
    btn:DockMargin(0, 17, 14, 17)
    btn:SetText("Bail Out")
    btn:SetFont("bailNPC.Sub")
    btn:SetRoundness(6)
    btn:SetSolidColor(XeninUI.Theme.Green or XeninUI.Theme.Accent)
    btn.DoClick = function()
        if (not IsValid(target)) then return end
        if (not lp:canAfford(rowPrice(entry))) then
            bailNPC.tell(lp, bailNPC.cannotAffordMessage, true)
            return
        end
        surface.PlaySound("garrysmod/ui_click.wav")
        net.Start("bailnpc.request")
        net.WriteEntity(target)
        net.SendToServer()
    end

    return row
end

local function requestList()
    net.Start("bailnpc.list")
    net.SendToServer()
end

function bailNPC.openMenu()
    if (IsValid(bailNPC.menu)) then bailNPC.menu:Remove() end
    if (not bailNPC.canOpenMenu(LocalPlayer(), false)) then return end

    if (not XeninUI or not XeninUI.Frame) then
        bailNPC.tell(LocalPlayer(), "The bail menu failed to load.", true)
        return
    end

    ensureFonts()

    local frame = vgui.Create("XeninUI.Frame")
    bailNPC.menu = frame
    frame:SetSize(math.min(ScrW() - 80, 620), math.min(ScrH() - 80, 460))
    frame:Center()
    frame:MakePopup()
    frame:SetTitle(bailNPC.menuTitle)

    local scroll = frame:Add("XeninUI.ScrollPanel")
    scroll:Dock(FILL)
    scroll:DockMargin(12, 8, 8, 12)

    local function rebuild()
        if (not IsValid(scroll)) then return end
        scroll:Clear()

        if (bailNPC.canGamble == true) then
            local cfg = bailNPC.gamble or {}
            local banner = scroll:Add("XeninUI.Panel")
            banner:Dock(TOP)
            banner:DockMargin(0, 0, 6, 12)
            banner:SetTall(66)
            banner.Paint = function(s, w, h)
                local accent = XeninUI.Theme.Accent
                XeninUI:DrawRoundedBox(8, 0, 0, w, h, ColorAlpha(accent, 30))
                XeninUI:DrawRoundedBox(8, 0, 0, 4, h, accent)
                draw.SimpleText(cfg.bannerTitle or "Feeling lucky?", "bailNPC.Name", 18, h / 2 - 11, white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                draw.SimpleText(cfg.bannerText or "", "bailNPC.Sub", 18, h / 2 + 12, muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end

            local gambleBtn = banner:Add("XeninUI.ButtonV2")
            gambleBtn:SetWide(150)
            gambleBtn:Dock(RIGHT)
            gambleBtn:DockMargin(0, 15, 14, 15)
            gambleBtn:SetText(cfg.buttonText or "Take a Chance")
            gambleBtn:SetFont("bailNPC.Sub")
            gambleBtn:SetRoundness(6)
            gambleBtn:SetSolidColor(XeninUI.Theme.Accent)
            gambleBtn.DoClick = function() bailNPC.startGamble() end
        end

        local shown = 0
        for _, e in ipairs(bailNPC._entries) do
            if (IsValid(e.ply)) then
                buildRow(scroll, e)
                shown = shown + 1
            end
        end

        if (shown < 1) then
            local none = scroll:Add("XeninUI.Panel")
            none:Dock(TOP)
            none:DockMargin(0, 0, 6, 0)
            none:SetTall(120)
            none.Paint = function(s, w, h)
                draw.SimpleText(bailNPC.prisonEmptyText, "bailNPC.Empty", w / 2, h / 2, muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
        end

        frame._sig = entriesSignature()
        frame._cg = bailNPC.canGamble
    end

    frame.bailRebuild = rebuild
    rebuild()
    requestList()

    local ticker = vgui.Create("DPanel", frame)
    ticker:SetSize(0, 0)
    ticker:SetPaintBackground(false)
    ticker._nextReq = 0
    ticker.Think = function(s)
        if (CurTime() < s._nextReq) then return end
        s._nextReq = CurTime() + 1.5
        requestList()
    end
end

net.Receive("bailnpc.list", function()
    local count = net.ReadUInt(8)

    local entries = {}
    for i = 1, count do
        local ply = net.ReadEntity()
        local timeLeft = net.ReadUInt(17)
        local arresterName = net.ReadString()
        if (IsValid(ply)) then
            entries[#entries + 1] = {
                ply = ply,
                endTime = CurTime() + timeLeft,
                arrester = arresterName,
            }
        end
    end

    bailNPC.canGamble = net.ReadBool()

    bailNPC._entries = entries

    if (IsValid(bailNPC.menu) and bailNPC.menu.bailRebuild) then
        if (entriesSignature() ~= bailNPC.menu._sig or bailNPC.canGamble ~= bailNPC.menu._cg) then
            bailNPC.menu.bailRebuild()
        end
    end
end)

net.Receive("bailnpc.open", function()
    bailNPC.openMenu()
end)

local CARD_W, CARD_GAP = 104, 12
local STEP = CARD_W + CARD_GAP
local NUM_CARDS = 200
local SPIN_SPEED = 1900
local matGrad = Material("gui/gradient")
local matGradV = Material("vgui/gradient-d")

local function shadeCol(col, amt)
    if (amt >= 0) then
        return Color(col.r + (255 - col.r) * amt, col.g + (255 - col.g) * amt, col.b + (255 - col.b) * amt)
    end
    amt = -amt
    return Color(col.r * (1 - amt), col.g * (1 - amt), col.b * (1 - amt))
end

local function easeOutQuint(t)
    t = 1 - t
    return 1 - t * t * t * t * t
end

function bailNPC.openSpinner()
    if (IsValid(bailNPC.gambleMenu)) then bailNPC.gambleMenu:Remove() end
    ensureFonts()

    local cfg = bailNPC.gamble or {}

    local frame = vgui.Create("XeninUI.Frame")
    bailNPC.gambleMenu = frame
    frame:SetSize(680, 380)
    frame:Center()
    frame:MakePopup()
    frame:SetTitle(cfg.buttonText or "Take a Chance")

    frame.phase       = "spin"
    frame.result      = nil
    frame.scroll      = 0
    frame.speed       = SPIN_SPEED
    frame.startScroll = 0
    frame.targetScroll = 0
    frame.settleStart = 0
    frame.settleDur   = cfg.spinTime or 3.6
    frame.lastTick    = -1
    frame.openTime    = CurTime()

    local strip = {}
    for i = 1, NUM_CARDS do strip[i] = (math.random() < 0.5) end

    local reel = frame:Add("DPanel")
    reel:Dock(FILL)
    reel:DockMargin(16, 10, 16, 14)
    reel:SetPaintBackground(false)

    local closeBtn = reel:Add("XeninUI.ButtonV2")
    closeBtn:SetSize(150, 36)
    closeBtn:SetText("Close")
    closeBtn:SetFont("bailNPC.Sub")
    closeBtn:SetRoundness(6)
    closeBtn:SetSolidColor(XeninUI.Theme.Accent)
    closeBtn:SetVisible(false)
    closeBtn.DoClick = function() if (IsValid(frame)) then frame:Remove() end end
    reel.PerformLayout = function(s, w, h)
        if (IsValid(closeBtn)) then closeBtn:SetPos(w / 2 - 75, h - 40) end
    end

    reel.Paint = function(s, w, h)
        local navbar = XeninUI.Theme.Navbar or XeninUI.Theme.Background
        local accent = XeninUI.Theme.Accent
        local green  = XeninUI.Theme.Green
        local red    = XeninUI.Theme.Red
        local cx     = w / 2
        local bandTop, bandH = 24, 144
        local cardTop = bandTop + 18
        local cardH   = bandH - 36

        XeninUI:DrawRoundedBox(10, 0, bandTop, w, bandH, navbar)

        local sx, sy = s:LocalToScreen(0, 0)
        render.SetScissorRect(sx, sy + bandTop, sx + w, sy + bandTop + bandH, true)

            if (frame.phase == "done") then
                local pulse = 60 + math.abs(math.sin(CurTime() * 4)) * 130
                local gcol  = frame.result and green or red
                XeninUI:DrawRoundedBox(12, cx - CARD_W / 2 - 6, cardTop - 6, CARD_W + 12, cardH + 12, ColorAlpha(gcol, pulse))
            end

            for i = 1, NUM_CARDS do
                local left = (cx - CARD_W / 2) + (i - 1) * STEP - frame.scroll
                if (left > -CARD_W and left < w) then
                    local isFree = strip[i]
                    local base   = isFree and green or red
                    local hi     = shadeCol(base, 0.30)
                    local lo     = shadeCol(base, -0.34)
                    local bar    = shadeCol(base, 0.48)

                    XeninUI:DrawRoundedBox(10, left, cardTop, CARD_W, cardH, lo)

                    surface.SetDrawColor(hi.r, hi.g, hi.b, 255)
                    surface.SetMaterial(matGradV)
                    surface.DrawTexturedRect(left + 2, cardTop + 2, CARD_W - 4, cardH - 4)

                    surface.SetDrawColor(255, 255, 255, 30)
                    surface.DrawRect(left + 12, cardTop + 9, CARD_W - 24, 2)

                    surface.SetDrawColor(bar.r, bar.g, bar.b, 255)
                    surface.DrawRect(left + 16, cardTop + cardH - 13, CARD_W - 32, 4)

                    local label = isFree and (cfg.freeText or "FREEDOM") or (cfg.doubleText or "DOUBLE")
                    draw.SimpleText(label, "bailNPC.GambleCard", left + CARD_W / 2 + 1, cardTop + cardH / 2 - 2, ColorAlpha(color_black, 140), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    draw.SimpleText(label, "bailNPC.GambleCard", left + CARD_W / 2, cardTop + cardH / 2 - 3, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
            end

        render.SetScissorRect(0, 0, 0, 0, false)

        surface.SetDrawColor(navbar.r, navbar.g, navbar.b, 255)
        surface.SetMaterial(matGrad)
        surface.DrawTexturedRect(0, bandTop, 96, bandH)
        surface.DrawTexturedRectUV(w - 96, bandTop, 96, bandH, 1, 0, 0, 1)

        surface.SetDrawColor(accent.r, accent.g, accent.b, 255)
        surface.DrawRect(cx - 1, bandTop - 6, 2, bandH + 12)
        draw.NoTexture()
        surface.DrawPoly({
            { x = cx - 10, y = bandTop - 7, u = 0, v = 0 },
            { x = cx + 10, y = bandTop - 7, u = 0, v = 0 },
            { x = cx,      y = bandTop + 9, u = 0, v = 0 },
        })
        surface.DrawPoly({
            { x = cx - 10, y = bandTop + bandH + 7, u = 0, v = 0 },
            { x = cx + 10, y = bandTop + bandH + 7, u = 0, v = 0 },
            { x = cx,      y = bandTop + bandH - 9, u = 0, v = 0 },
        })

        if (frame.phase == "done") then
            local titleCol = frame.result and green or red
            local title    = frame.result and (cfg.wonTitle or "RELEASED") or (cfg.lostTitle or "DOUBLED")
            local sub       = frame.result and (cfg.wonMessage or "") or (cfg.lostMessage or "")
            local ty        = bandTop + bandH + 42
            draw.SimpleText(title, "bailNPC.GambleResult", cx, ty, titleCol, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText(sub, "bailNPC.Sub", cx, ty + 34, muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText("Good luck...", "bailNPC.GambleTitle", cx, bandTop + bandH + 48, muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    frame.Think = function(s)
        local dt = FrameTime()

        if (frame.phase == "spin") then
            frame.scroll = frame.scroll + frame.speed * dt
            if (CurTime() - frame.openTime > 6 and frame.result == nil) then
                frame:Remove()
                return
            end
        elseif (frame.phase == "settle") then
            local t = (CurTime() - frame.settleStart) / frame.settleDur
            if (t >= 1) then
                frame.scroll = frame.targetScroll
                frame.phase  = "done"
                surface.PlaySound(frame.result and "buttons/bell1.wav" or "buttons/combine_button_locked.wav")
                if (IsValid(closeBtn)) then closeBtn:SetVisible(true) end
                requestList()
                timer.Simple(3, function() if (IsValid(frame)) then frame:Remove() end end)
                return
            end
            frame.scroll = frame.startScroll + (frame.targetScroll - frame.startScroll) * easeOutQuint(t)
        else
            return
        end

        local idx = math.floor(frame.scroll / STEP)
        if (idx ~= frame.lastTick) then
            frame.lastTick = idx
            surface.PlaySound("ui/buttonrollover.wav")
        end
    end

    frame.onResult = function(released, newTime)
        if (frame.phase ~= "spin") then return end
        frame.result = released
        frame.newTime = newTime

        local curIdx    = math.floor(frame.scroll / STEP) + 1
        local targetIdx = math.min(curIdx + 22, NUM_CARDS - 2)
        strip[targetIdx] = released and true or false

        frame.startScroll  = frame.scroll
        frame.targetScroll = (targetIdx - 1) * STEP
        frame.settleStart  = CurTime()
        frame.phase        = "settle"
    end
end

function bailNPC.startGamble()
    if (bailNPC.canGamble ~= true) then return end
    if (IsValid(bailNPC.gambleMenu)) then return end
    if (not bailNPC.gamble or not bailNPC.gamble.enabled) then return end

    surface.PlaySound("garrysmod/ui_click.wav")
    bailNPC.openSpinner()

    net.Start("bailnpc.gamble")
    net.SendToServer()
end

net.Receive("bailnpc.gambleresult", function()
    local released = net.ReadBool()
    local newTime  = net.ReadUInt(17)

    bailNPC.canGamble = false

    if (IsValid(bailNPC.gambleMenu) and bailNPC.gambleMenu.onResult) then
        bailNPC.gambleMenu.onResult(released, newTime)
    end
end)

