-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/goal/cl_menu.lua
MutinyGoal = MutinyGoal or {}
MutinyGoal.Client = MutinyGoal.Client or { mine = 0, shown = 0, scale = 0 }

local ST = MutinyGoal.Client

local C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Red = Color(230, 58, 64),
    Green = Color(46, 204, 113),
    Row = Color(49, 49, 49),
    RowSel = Color(56, 56, 56),
    Warm = Color(46, 54, 57),
    Stage = Color(24, 24, 24),
    Floor = Color(36, 36, 36),
    Contact = Color(0, 0, 0, 70),
}

local KINDS = {
    confirm = { Color(46, 204, 113), Color(60, 220, 128), Color(21, 21, 21) },
    secondary = { Color(49, 49, 49), Color(56, 56, 56), Color(220, 220, 220) },
    disabled = { Color(30, 30, 30), Color(30, 30, 30), Color(105, 105, 105) },
}

local UI = MutinyUI
local S, jf, Fit, Wrap, Num, Ellipse, Button, Pill, PillWidth, Section = UI.S, UI.Font, UI.Fit, UI.Wrap, UI.Num, UI.Ellipse, UI.Button, UI.Pill, UI.PillWidth, UI.Section
local BUTTON = { kinds = KINDS }

local function HasModel(path)
    return isstring(path) and file.Exists(path, "GAME")
end

local function FrameModel(mdl, margin)
    local ent = mdl.Entity
    if not IsValid(ent) then return end

    local mins, maxs = ent:GetRenderBounds()
    local pivot = Vector(0, 0, (mins.z + maxs.z) / 2)
    local radius = 0

    for _, x in ipairs({ mins.x, maxs.x }) do
        for _, y in ipairs({ mins.y, maxs.y }) do
            for _, z in ipairs({ mins.z, maxs.z }) do
                radius = math.max(radius, (Vector(x, y, z) - pivot):Length())
            end
        end
    end

    local fov = 30
    local dist = radius / (math.tan(math.rad(fov / 2)) * 0.75) * margin

    mdl:SetFOV(fov)
    mdl:SetCamPos(pivot + Vector(dist, 0, dist * 0.28))
    mdl:SetLookAt(pivot)
end

local function ModelPanel(parent, path)
    if not HasModel(path) then return end

    local mdl = vgui.Create("DModelPanel", parent)
    mdl:SetModel(path)
    mdl:SetMouseInputEnabled(false)
    mdl:SetAmbientLight(Color(70, 70, 70))
    mdl:SetDirectionalLight(BOX_TOP, Color(215, 215, 215))
    mdl:SetDirectionalLight(BOX_FRONT, Color(170, 170, 170))
    mdl:SetDirectionalLight(BOX_RIGHT, Color(90, 90, 90))
    mdl:SetDirectionalLight(BOX_LEFT, Color(40, 40, 40))

    FrameModel(mdl, 1.25)

    mdl.LayoutEntity = function(s, e)
        e:SetAngles(Angle(0, (RealTime() * 18) % 360, 0))
    end

    mdl.PreDrawModel = function(s, e)
        render.ClearDepth()
        return true
    end

    return mdl
end

local function Icon(preset)
    if not preset or not preset.Icon or not MutinyHUD or not MutinyHUD.Icon then return nil end

    return MutinyHUD.Icon(preset.Icon)
end

local function Live(data)
    return MutinyGoal.PresetId() == data.preset and MutinyGoal.State() ~= MutinyGoal.STATE_NONE
end

local function Snapshot(data)
    if Live(data) then
        return MutinyGoal.State(), MutinyGoal.Target(), MutinyGoal.Total(), MutinyGoal.Deadline(), MutinyGoal.RewardUntil()
    end

    return data.state, data.target, data.total, data.deadline, data.reward
end

local function Cooldown()
    local last = MutinyGoal.LastRequest
    if last == nil then return 0 end

    return math.max(0, MutinyGoal.Config.RequestInterval - (RealTime() - last))
end

function MutinyGoal.Request()
    if Cooldown() > 0 then return false end

    MutinyGoal.LastRequest = RealTime()

    net.Start("MutinyGoal.Request")
    net.SendToServer()

    return true
end

local function DrawCount(x, y, text, font, col, icon)
    surface.SetFont(font)
    local tw, th = surface.GetTextSize(text)

    Num(text, font, x, y, col, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

    if icon then
        local size = math.Round(th * 0.85)
        surface.SetMaterial(icon)
        surface.SetDrawColor(255, 255, 255, 255)
        surface.DrawTexturedRect(x - tw - S(6) - size, y - size / 2, size, size)

        return tw + S(6) + size
    end

    return tw
end

local function Message(list, text)
    local pnl = list:Add("Panel")
    pnl:Dock(TOP)
    pnl:SetTall(S(90))
    pnl:DockMargin(0, 0, S(6), 0)
    pnl.Paint = function(s, w, h)
        local lines = Wrap(text, jf(15), w - S(30))
        local y = h / 2 - (#lines * S(19)) / 2
        for _, line in ipairs(lines) do
            draw.SimpleText(line, jf(15), w / 2, y, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
            y = y + S(19)
        end
    end
end

local function Row(list, frame, index, row, isMe)
    local top = index <= 3
    local name = isMe and (row.name .. " (you)") or row.name
    local rank = "#" .. index
    local amount = string.Comma(row.amount)

    local avatarSize = S(30)
    local avatarX = S(46)
    local textX = avatarX + avatarSize + S(10)

    local pnl = list:Add("Panel")
    pnl:Dock(TOP)
    pnl:SetTall(S(44))
    pnl:DockMargin(0, 0, S(6), S(6))

    local avatar = pnl:Add("XeninUI.Avatar")
    avatar:SetVertices(90)
    avatar:SetMouseInputEnabled(false)

    if IsValid(avatar.avatar) then
        avatar.avatar:SetMouseInputEnabled(false)

        local ply = row.sid and player.GetBySteamID64(row.sid)
        if IsValid(ply) then
            avatar:SetPlayer(ply, 64)
        elseif row.sid then
            avatar.avatar:SetSteamID(row.sid, 64)
        end
    end

    pnl.PerformLayout = function(s, w, h)
        avatar:SetSize(avatarSize, avatarSize)
        avatar:SetPos(avatarX, (h - avatarSize) / 2)
    end

    pnl.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, isMe and C.RowSel or (top and C.Warm or C.Row))

        draw.SimpleText(rank, jf(16), S(12), h / 2, top and C.Text or C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local used = DrawCount(w - S(14), h / 2, amount, jf(16), frame.Accent, Icon(frame.PresetData))
        local room = w - textX - used - S(28)

        if s.FitRoom ~= room then
            s.FitRoom = room
            s.FitName = Fit(name, jf(16), room)
        end

        draw.SimpleText(s.FitName, jf(16), textX, h / 2, (top or isMe) and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
end

local function Rebuild(frame)
    local list = frame.List
    if not IsValid(list) then return end

    list:Clear()

    local data = frame.Data
    local preset = frame.PresetData
    local rows = data.rows or {}

    Section(list, "TOP CONTRIBUTORS", data.contributors .. (data.contributors == 1 and " player" or " players"), true, C.Muted)

    if #rows == 0 then
        Message(list, "No " .. preset.Noun .. " caught yet.")
        return
    end

    for i, row in ipairs(rows) do
        Row(list, frame, i, row, i == data.rank)
    end
end

local function BuildDetail(frame, detail)
    local preset = frame.PresetData
    local accent = frame.Accent

    local stage = vgui.Create("Panel", detail)
    stage:Dock(TOP)
    stage:SetTall(S(150))
    stage:DockMargin(0, 0, 0, S(12))
    stage.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, C.Stage)

        local floorY = math.floor(h * 0.84)
        local rx = w * 0.30
        local ry = rx * 0.20
        Ellipse(w / 2, floorY, rx, ry, 48, C.Floor)
        Ellipse(w / 2, floorY, rx * 0.38, ry * 0.38, 32, C.Contact)

        local state, target, total, deadline, rewardUntil = Snapshot(frame.Data)
        local now = os.time()
        local pad = S(14)

        draw.SimpleText("REWARD", jf(13), pad, S(10), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(preset.Reward.Title, jf(24), pad, S(24), accent, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local tag, tagCol, filled
        if state == MutinyGoal.STATE_ACTIVE then
            if total >= target then
                tag, tagCol, filled = "UNLOCKED", accent, true
            else
                tag, tagCol, filled = "LOCKED", C.Muted, false
            end
        elseif state == MutinyGoal.STATE_WON then
            if now < rewardUntil then
                tag, tagCol, filled = "LIVE NOW", C.Green, true
            else
                tag, tagCol, filled = "ENDED", C.Muted, false
            end
        else
            tag, tagCol, filled = "MISSED", C.Red, false
        end

        Pill(w - pad - PillWidth(tag), S(14), tag, tagCol, filled, S(22))

        if not IsValid(s.Model) then
            local pct = target > 0 and math.floor(math.Clamp(total / target, 0, 1) * 100) or 0
            draw.SimpleText(pct .. "%", jf(40), w / 2, h * 0.58, C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
    frame.Stage = stage

    local mdl = ModelPanel(stage, preset.Model)
    if IsValid(mdl) then
        mdl:Dock(FILL)
        mdl:DockMargin(S(24), S(50), S(24), S(12))
        stage.Model = mdl
    end

    local status = vgui.Create("Panel", detail)
    status:Dock(BOTTOM)
    status:SetTall(S(40))
    status.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Background)

        local state, target, total, deadline, rewardUntil = Snapshot(frame.Data)
        local now = os.time()
        local text, col

        if state == MutinyGoal.STATE_ACTIVE then
            if total >= target then
                text = "Goal reached. " .. preset.Reward.Title .. " starts " .. MutinyGoal.Clock(deadline)
                col = accent
            else
                text = string.Comma(target - total) .. " " .. preset.Noun .. " to go"
                col = C.Text
            end
        elseif state == MutinyGoal.STATE_WON then
            if now < rewardUntil then
                text = preset.Reward.Title .. " is live until " .. MutinyGoal.Clock(rewardUntil)
            else
                text = preset.Reward.Title .. " has ended"
            end
            col = C.Green
        elseif state == MutinyGoal.STATE_LOST then
            text = "Missed by " .. string.Comma(math.max(target - total, 0)) .. " " .. preset.Noun
            col = C.Red
        else
            text = "No goal running"
            col = C.Muted
        end

        draw.SimpleText(Fit(text, jf(16), w - S(24)), jf(16), w / 2, h / 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local info = vgui.Create("Panel", detail)
    info:Dock(FILL)
    info:DockMargin(0, 0, 0, S(12))
    info.Paint = function(s, w, h)
        local pad = S(4)
        local data = frame.Data
        local state, target, total, deadline, rewardUntil = Snapshot(data)
        local now = os.time()
        local reached = target > 0 and total >= target
        local y = 0

        draw.SimpleText(Fit(preset.Title, jf(22), w - pad * 2), jf(22), pad, y, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        y = y + S(28)

        local kindText, kindCol
        if state == MutinyGoal.STATE_ACTIVE and reached then
            kindText, kindCol = "Goal reached, " .. preset.Reward.Title .. " starts " .. MutinyGoal.Clock(deadline), accent
        elseif state == MutinyGoal.STATE_ACTIVE then
            kindText, kindCol = "Server goal, ends " .. MutinyGoal.Clock(deadline), accent
        elseif state == MutinyGoal.STATE_WON then
            kindText, kindCol = "Goal reached", C.Green
        else
            kindText, kindCol = "Goal missed, ended " .. MutinyGoal.Clock(deadline), C.Red
        end

        draw.SimpleText(Fit(kindText, jf(14), w - pad * 2), jf(14), pad, y, kindCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        y = y + S(24)

        local lines = Wrap(preset.Blurb, jf(14), w - pad * 2)
        for i = 1, math.min(#lines, 3) do
            draw.SimpleText(lines[i], jf(14), pad, y, C.Second, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            y = y + S(19)
        end

        local ry = h - S(62)
        draw.SimpleText(preset.Reward.Title .. ", " .. MutinyGoal.ShortClock(deadline + 1) .. " to " .. MutinyGoal.ShortClock(rewardUntil), jf(16), pad, ry, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local rewardLines = Wrap(preset.Reward.Blurb, jf(14), w - pad * 2)
        for i = 1, math.min(#rewardLines, 2) do
            draw.SimpleText(rewardLines[i], jf(14), pad, ry + S(22) + (i - 1) * S(19), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end

        local py = ry - S(100)
        draw.SimpleText("PROGRESS", jf(14), pad, py, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local pct = target > 0 and math.Clamp(total / target, 0, 1) or 0
        local countText = string.Comma(total) .. " / " .. string.Comma(target)
        local countW = Num(countText, jf(24), pad, py + S(20), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(preset.Noun, jf(14), pad + countW + S(8), py + S(20) + S(14), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        Num(math.floor(pct * 100) .. "%", jf(24), w - pad, py + S(20), accent, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

        local barY = py + S(56)
        local barH = S(8)
        draw.RoundedBox(barH / 2, pad, barY, w - pad * 2, barH, XeninUI.Theme.Background)
        if pct > 0 then
            draw.RoundedBox(barH / 2, pad, barY, math.max((w - pad * 2) * pct, barH), barH, accent)
        end

        local pace
        if state ~= MutinyGoal.STATE_ACTIVE then
            pace = string.Comma(total) .. " " .. preset.Noun .. " from " .. data.contributors .. (data.contributors == 1 and " player" or " players")
        elseif reached then
            pace = "Reached with " .. MutinyGoal.SpanLong(deadline - now) .. " to spare"
        else
            local elapsed = now - data.started
            local left = math.max(deadline - now, 1)
            local needPerHour = (target - total) / (left / 3600)

            if elapsed >= 600 then
                local perHour = total / (elapsed / 3600)
                if perHour >= needPerHour then
                    pace = "On pace, " .. string.Comma(math.Round(perHour)) .. " an hour against " .. string.Comma(math.ceil(needPerHour)) .. " needed"
                else
                    pace = "Behind pace, " .. string.Comma(math.Round(perHour)) .. " an hour against " .. string.Comma(math.ceil(needPerHour)) .. " needed"
                end
            end
        end

        if pace then
            draw.SimpleText(Fit(pace, jf(14), w - pad * 2), jf(14), pad, barY + S(14), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end
end

function MutinyGoal.Open()
    if IsValid(MutinyGoal.Menu) then
        MutinyGoal.Menu:Remove()
    end

    local data = MutinyGoal.Data
    if data == nil then
        MutinyGoal.Request()
        return
    end

    local preset = MutinyGoal.Presets[data.preset]

    local frame = vgui.Create("XeninUI.Frame")
    MutinyGoal.Menu = frame
    frame.Data = data
    frame.PresetData = preset
    frame.Accent = preset and preset.Accent or Color(88, 209, 187)
    frame:SetTitle("Community Goal")
    frame:MakePopup()
    frame:SetAlpha(0)
    frame:AlphaTo(255, 0.18, 0)

    if preset == nil or data.state == MutinyGoal.STATE_NONE then
        frame:SetSize(S(520), S(220))
        frame:Center()

        local body = frame:Add("Panel")
        body:Dock(FILL)
        body:DockMargin(S(16), S(14), S(16), S(16))
        body.Paint = function(s, w, h)
            draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
            draw.SimpleText("No goal running", jf(22), w / 2, h * 0.36, C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            draw.SimpleText("The next one shows above your ammo when it starts.", jf(14), w / 2, h * 0.36 + S(30), C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end

        return
    end

    frame:SetSize(S(960), math.min(S(660), ScrH() - S(40)))
    frame:Center()

    local header = frame:Add("Panel")
    header:Dock(TOP)
    header:DockMargin(S(16), S(14), S(16), S(10))
    header:SetTall(S(70))
    header.RightW = 0
    header.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
        local pad = S(16)

        local state, target, total, deadline, rewardUntil = Snapshot(data)
        local now = os.time()
        local label, value

        if state == MutinyGoal.STATE_ACTIVE then
            label = total >= target and "REWARD IN" or "TIME LEFT"
            value = MutinyGoal.Span(deadline - now)
        elseif state == MutinyGoal.STATE_WON then
            if now < rewardUntil then
                label, value = "REWARD ON FOR", MutinyGoal.Span(rewardUntil - now)
            else
                label, value = "ENDED", "Reached"
            end
        else
            label, value = "ENDED", "Missed"
        end

        draw.SimpleText(label, jf(14), w - pad, S(15), C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        s.RightW = Num(value, jf(24), w - pad, S(50), C.Text, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)

        local reserve = s.RightW + S(40) + (IsValid(s.Refresh) and s.Refresh:GetWide() + S(16) or 0)
        draw.SimpleText(preset.Title, jf(26), pad, S(13), C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(Fit("One target for the whole server, " .. preset.Reward.Title .. " if it lands", jf(14), w - pad * 2 - reserve), jf(14), pad, S(45), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    local refresh = Button(header, "Refresh", "secondary", function()
        MutinyGoal.Request()
    end, BUTTON)
    refresh:SetSize(S(120), S(36))
    header.Refresh = refresh

    header.Think = function(s)
        local x = s:GetWide() - S(16) - s.RightW - S(24) - refresh:GetWide()
        if refresh:GetX() ~= x then
            refresh:SetPos(x, (s:GetTall() - refresh:GetTall()) / 2)
        end

        local cd = Cooldown()
        if cd > 0 then
            if refresh.Kind ~= "disabled" then refresh:SetKind("disabled") end
            refresh.Label = "Refresh in " .. math.ceil(cd) .. "s"
        else
            if refresh.Kind ~= "secondary" then refresh:SetKind("secondary") end
            refresh.Label = "Refresh"
        end
    end

    local body = frame:Add("Panel")
    body:Dock(FILL)
    body:DockMargin(S(16), 0, S(16), S(16))

    local catalogue = vgui.Create("Panel", body)
    catalogue:Dock(LEFT)
    catalogue:SetWide(S(470))
    catalogue:DockMargin(0, 0, S(10), 0)
    catalogue:DockPadding(S(12), S(12), S(6), S(12))
    catalogue.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    local me = vgui.Create("Panel", catalogue)
    me:Dock(BOTTOM)
    me:SetTall(S(40))
    me:DockMargin(0, S(10), S(6), 0)
    me.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Background)

        local d = frame.Data
        local text
        if ST.mine > 0 then
            text = "You: " .. (d.rank > 0 and ("#" .. d.rank .. " with ") or "") .. string.Comma(ST.mine) .. " " .. preset.Noun
        else
            text = "You: no " .. preset.Noun .. " yet"
        end

        surface.SetFont(jf(16))
        local tw = surface.GetTextSize(text)
        draw.SimpleText(text, jf(16), S(12), h / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        local left = w - S(12) - (S(12) + tw + S(16))
        if left > S(120) then
            draw.SimpleText(Fit("Top " .. MutinyGoal.Config.TopRows .. " shown", jf(13), left), jf(13), w - S(12), h / 2, C.Faint, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    local list = vgui.Create("XeninUI.ScrollPanel", catalogue)
    list:Dock(FILL)
    frame.List = list

    local detail = vgui.Create("Panel", body)
    detail:Dock(FILL)
    detail:DockPadding(S(12), S(12), S(12), S(12))
    detail.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar)
    end

    BuildDetail(frame, detail)

    frame.RefreshGoal = function(s)
        s.Data = MutinyGoal.Data
        Rebuild(s)
    end

    Rebuild(frame)
end

net.Receive("MutinyGoal.Data", function()
    local open = net.ReadBool()
    local data = {
        preset = net.ReadString(),
        state = net.ReadUInt(2),
        target = net.ReadUInt(32),
        total = net.ReadUInt(32),
        started = net.ReadUInt(32),
        deadline = net.ReadUInt(32),
        result = net.ReadUInt(32),
        reward = net.ReadUInt(32),
        contributors = net.ReadUInt(16),
        rows = {},
    }

    local count = net.ReadUInt(8)
    for i = 1, count do
        data.rows[i] = { name = net.ReadString(), amount = net.ReadUInt(32) }
    end

    data.rank = net.ReadUInt(16)
    data.mine = net.ReadUInt(32)

    for i = 1, count do
        local sid = net.ReadString()
        if sid ~= "" then
            data.rows[i].sid = sid
        end
    end

    ST.mine = data.mine
    MutinyGoal.Data = data

    if open or MutinyGoal.OpenPending then
        MutinyGoal.OpenPending = nil
        MutinyGoal.Open()
    elseif IsValid(MutinyGoal.Menu) and MutinyGoal.Menu.RefreshGoal then
        MutinyGoal.Menu:RefreshGoal()
    end
end)

concommand.Add("mutiny_goal_menu", function()
    MutinyGoal.OpenPending = true

    if not MutinyGoal.Request() and MutinyGoal.Data ~= nil then
        MutinyGoal.OpenPending = nil
        MutinyGoal.Open()
    end
end)

