-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/unifiedgambling/ui/audio.lua
local Shared = UnifiedGambling.UI.Shared
local Audio = UnifiedGambling.Audio or {}
UnifiedGambling.Audio = Audio
Audio.Version = 1

local volume = CreateClientConVar("mutiny_casino_volume", "100", true, false, "Casino sound volume", 0, 100)
local muted = CreateClientConVar("mutiny_casino_muted", "0", true, false, "Mute all casino game sounds", 0, 1)
local panels = Audio.Panels or setmetatable({}, {__mode = "k"})
Audio.Panels = panels

local finite = Shared.Finite

function Audio.GetVolume()
    if muted:GetBool() then return 0 end
    return math.Clamp(finite(volume:GetFloat(), 100), 0, 100) / 100
end

function Audio.SetVolume(percent)
    percent = math.Round(math.Clamp(finite(percent, Audio.GetVolume() * 100), 0, 100))
    if volume:GetInt() ~= percent then volume:SetInt(percent) end
    if muted:GetBool() ~= (percent == 0) then muted:SetBool(percent == 0) end
end

function Audio.PlaySound(path)
    local gain = Audio.GetVolume()
    if gain <= 0 then return end
    EmitSound(path, vector_origin, -2, CHAN_AUTO, gain, 0, 0, 100)
end

function Audio.EmitSound(entity, path, level, pitch, authoredVolume, channel)
    if not IsValid(entity) then return end
    local gain = Audio.GetVolume() * math.Clamp(finite(authoredVolume, 1), 0, 1)
    if gain <= 0 then return end
    return entity:EmitSound(path, level, pitch, gain, channel)
end

function Audio.URL(url)
    if type(url) ~= "string" or not string.find(url, "^https://planes%.mty%.gg/") then return url end
    local hashAt = string.find(url, "#", 1, true)
    local fragment = hashAt and string.sub(url, hashAt) or ""
    local plain = hashAt and string.sub(url, 1, hashAt - 1) or url
    local queryAt = string.find(plain, "?", 1, true)
    local path = queryAt and string.sub(plain, 1, queryAt - 1) or plain
    local parts = {}
    if queryAt then
        for item in string.gmatch(string.sub(plain, queryAt + 1), "[^&]+") do
            if not string.find(item, "^casinoVolume=") then parts[#parts + 1] = item end
        end
    end
    parts[#parts + 1] = "casinoVolume=" .. string.format("%.2f", Audio.GetVolume())
    return path .. "?" .. table.concat(parts, "&") .. fragment
end

Audio.PrepareURL = Audio.URL


function Audio.Push(html)
    if not IsValid(html) then panels[html] = nil return end
    html:Call("window.MutinyCasinoSetVolume && window.MutinyCasinoSetVolume(" .. string.format("%.2f", Audio.GetVolume()) .. ")")
end

function Audio.Flush()
    timer.Remove("UnifiedGambling.AudioVolume")
    Audio.FlushPending = false
    for html in pairs(panels) do Audio.Push(html) end
end

local function changed()
    if Audio.FlushPending then return end
    Audio.FlushPending = true
    timer.Create("UnifiedGambling.AudioVolume", 0.03, 1, Audio.Flush)
end
cvars.AddChangeCallback("mutiny_casino_volume", changed, "UnifiedGambling.AudioVolume")
cvars.AddChangeCallback("mutiny_casino_muted", changed, "UnifiedGambling.AudioVolume")

function Audio.Attach(owner, html)
    if not IsValid(owner) or not IsValid(html) then return end
    panels[html] = true
    if html.MutinyCasinoAudioVersion == 1 then return end
    html.MutinyCasinoAudioVersion = 1
    html:AddFunction("MutinyCasinoGM", "ready", function()
        if IsValid(html) then Audio.Push(html) end
    end)
    local openURL = html.OpenURL
    html.OpenURL = function(self, url)
        return openURL(self, Audio.URL(url))
    end
    Audio.Push(html)
end

local percentText = {}
for i = 0, 100 do percentText[i] = i .. "%" end
local trackColor = Color(62, 62, 62)
local headerFallback = Color(44, 44, 44)
local wellFallback = Color(30, 30, 30)
local paintColor = Color(255, 255, 255)
local fadeMaterial = Material("vgui/gradient-r")

local function shade(value, alpha)
    paintColor.r, paintColor.g, paintColor.b, paintColor.a = value, value, value, alpha or 255
    return paintColor
end

local function volumeScale()
    return math.Clamp(MutinyUI.MenuScale(), 0.85, 2)
end

local function buildVolumeFont()
    XeninUI:CreateFont("UnifiedGambling.Volume", math.Round(16 * volumeScale()))
end
buildVolumeFont()
hook.Add("OnScreenSizeChanged", "UnifiedGambling.VolumeFont", buildVolumeFont)

local function volumePoly(points)
    local count, area = #points, 0
    for i = 1, count do
        local p, q = points[i], points[i % count + 1]
        area = area + p[1] * q[2] - q[1] * p[2]
    end
    local vertices = {}
    for i = 1, count do
        local p = area < 0 and points[count - i + 1] or points[i]
        vertices[i] = {x = p[1], y = p[2], u = 0, v = 0}
    end
    surface.DrawPoly(vertices)
end

local function volumeStroke(s, x1, y1, x2, y2, thickness)
    local dx, dy = x2 - x1, y2 - y1
    local length = math.sqrt(dx * dx + dy * dy)
    local px, py = -dy / length * thickness * 0.5, dx / length * thickness * 0.5
    volumePoly({{(x1 + px) * s, (y1 + py) * s}, {(x2 + px) * s, (y2 + py) * s}, {(x2 - px) * s, (y2 - py) * s}, {(x1 - px) * s, (y1 - py) * s}})
end

local function volumeArc(s, inner, outer)
    for i = 0, 11 do
        local a, b = math.rad(-50 + i * 100 / 12), math.rad(-50 + (i + 1) * 100 / 12)
        volumePoly({
            {(0.5 + math.cos(a) * inner) * s, (0.5 + math.sin(a) * inner) * s},
            {(0.5 + math.cos(a) * outer) * s, (0.5 + math.sin(a) * outer) * s},
            {(0.5 + math.cos(b) * outer) * s, (0.5 + math.sin(b) * outer) * s},
            {(0.5 + math.cos(b) * inner) * s, (0.5 + math.sin(b) * inner) * s},
        })
    end
end

local function volumeSpeaker(s)
    draw.NoTexture()
    surface.SetDrawColor(255, 255, 255, 255)
    volumePoly({{0.0625 * s, 0.375 * s}, {0.25 * s, 0.375 * s}, {0.25 * s, 0.625 * s}, {0.0625 * s, 0.625 * s}})
    volumePoly({{0.24 * s, 0.375 * s}, {0.5 * s, 0.1875 * s}, {0.5 * s, 0.8125 * s}, {0.24 * s, 0.625 * s}})
end

local volumeIcons = {
    casinovol2_mute = function(s)
        volumeSpeaker(s)
        volumeStroke(s, 0.61, 0.36, 0.89, 0.64, 0.09375)
        volumeStroke(s, 0.61, 0.64, 0.89, 0.36, 0.09375)
    end,
    casinovol2_low = function(s)
        volumeSpeaker(s)
        volumeArc(s, 0.125, 0.21875)
    end,
    casinovol2_high = function(s)
        volumeSpeaker(s)
        volumeArc(s, 0.125, 0.21875)
        volumeArc(s, 0.3125, 0.40625)
    end,
}

local function registerVolumeIcons()
    local painters = UnifiedGambling.UI and UnifiedGambling.UI.VectorIcons
    if not painters then return end
    for id, painter in pairs(volumeIcons) do
        if painters[id] ~= painter then painters[id] = painter end
    end
end
registerVolumeIcons()

local function applyLevel(percent, restore)
    percent = math.Round(math.Clamp(finite(percent, Audio.GetVolume() * 100), 0, 100))
    if percent > 0 then
        if volume:GetInt() ~= percent then volume:SetInt(percent) end
        if muted:GetBool() then muted:SetBool(false) end
        return
    end
    restore = math.Round(math.Clamp(finite(restore, 0), 0, 100))
    if restore > 0 and volume:GetInt() ~= restore then volume:SetInt(restore) end
    if not muted:GetBool() then muted:SetBool(true) end
end

local function toggleMute()
    if Audio.GetVolume() > 0 then
        muted:SetBool(true)
        return
    end
    if volume:GetInt() <= 0 then volume:SetInt(100) end
    if muted:GetBool() then muted:SetBool(false) end
end

local function volumeZone(pnl)
    if not pnl.IconZoneEnd then return end
    local x, y = pnl:CursorPos()
    if y < 0 or y >= pnl:GetTall() then return end
    if x >= pnl.WellX and x < pnl.IconZoneEnd then return "icon" end
    if x >= pnl.IconZoneEnd and x < pnl.TrackZoneEnd then return "track" end
end

function Audio.CreateVolumeControl(frame)
    if not IsValid(frame) then return end
    if IsValid(frame.MutinyMuteButton) then frame.MutinyMuteButton:Remove() end
    frame.MutinyMuteButton = nil
    if IsValid(frame.MutinyVolumeControl) then frame.MutinyVolumeControl:Remove() end
    registerVolumeIcons()
    local control = vgui.Create("DPanel", frame)
    frame.MutinyVolumeControl = control
    control.CasinoVolumeVersion = 2
    control.VolumeBuilder = Audio.CreateVolumeControl
    control.IconHover, control.TrackHover, control.WellHover = 0, 0, 0
    control.ShownLevel = Audio.GetVolume()
    control:SetPaintBackground(false)
    control:SetMouseInputEnabled(true)
    control:SetKeyboardInputEnabled(true)
    control:SetZPos(31999)

    local function updateFromCursor(pnl)
        local x = pnl:CursorPos()
        applyLevel((x - pnl.TrackX) / math.max(1, pnl.TrackW) * 100, pnl.RestoreLevel)
    end
    local function step(pnl, delta)
        local now = RealTime()
        if now - (pnl.LastStep or 0) > 1 then pnl.RestoreLevel = volume:GetInt() end
        pnl.LastStep = now
        applyLevel(Audio.GetVolume() * 100 + delta, pnl.RestoreLevel)
        Audio.Flush()
    end
    local function release(pnl)
        local wasDragging = pnl.DraggingVolume
        pnl.DraggingVolume = false
        pnl.IconPressed = false
        pnl:MouseCapture(false)
        if wasDragging then Audio.Flush() end
    end
    control.OnMousePressed = function(pnl, button)
        if button ~= MOUSE_LEFT then return end
        local zone = volumeZone(pnl)
        if not zone then return end
        pnl:MouseCapture(true)
        pnl:RequestFocus()
        if zone == "icon" then
            pnl.IconPressed = true
            return
        end
        pnl.DraggingVolume = true
        pnl.RestoreLevel = volume:GetInt()
        updateFromCursor(pnl)
    end
    control.OnCursorMoved = function(pnl)
        if pnl.DraggingVolume then updateFromCursor(pnl) end
    end
    control.OnMouseReleased = function(pnl, button)
        if button ~= MOUSE_LEFT then return end
        if pnl.IconPressed then
            local inside = volumeZone(pnl) == "icon"
            release(pnl)
            if inside then
                toggleMute()
                Audio.Flush()
            end
            return
        end
        if not pnl.DraggingVolume then return end
        updateFromCursor(pnl)
        release(pnl)
    end
    control.OnMouseWheeled = function(pnl, delta)
        step(pnl, delta * 5)
        return true
    end
    control.OnKeyCodePressed = function(pnl, key)
        if key == KEY_LEFT or key == KEY_DOWN then step(pnl, -5)
        elseif key == KEY_RIGHT or key == KEY_UP then step(pnl, 5)
        elseif key == KEY_HOME then applyLevel(0, volume:GetInt()) Audio.Flush()
        elseif key == KEY_END then applyLevel(100) Audio.Flush()
        else return end
        return true
    end
    control.OnRemove = function(pnl)
        if pnl.DraggingVolume or pnl.IconPressed then release(pnl) end
    end
    control.Think = function(pnl)
        if not IsValid(frame) then pnl:Remove() return end
        registerVolumeIcons()
        local S = volumeScale()
        local anchor = frame.MutinyPiPButton
        if not IsValid(anchor) then anchor = frame.closeBtn end
        local parent, anchorX, y, height = frame, frame:GetWide() - 84, 0, 40
        if IsValid(anchor) then
            parent = anchor:GetParent()
            anchorX, y = anchor:GetPos()
            height = anchor:GetTall()
        end
        if pnl:GetParent() ~= parent then pnl:SetParent(parent) pnl:SetZPos(31999) end
        if pnl:GetZPos() ~= 31999 then pnl:SetZPos(31999) end
        surface.SetFont("UnifiedGambling.Volume")
        local labelW = surface.GetTextSize("100%")
        local wellH = math.max(16, math.floor(math.min(math.Round(28 * S), height - 8) / 2) * 2)
        local icon = math.Round(16 * S)
        if icon > 16 then icon = icon < 20 and 16 or 24 end
        icon = math.min(icon, wellH - 8)
        local padL, padR, gap = math.Round(8 * S), math.Round(10 * S), math.Round(10 * S)
        local fade, gapPiP = math.Round(24 * S), math.Round(8 * S)
        local trackW = math.Round(120 * S)
        local wellW = padL + icon + gap + trackW + gap + labelW + padR
        local edge = frame.CurrencyToggle
        if not IsValid(edge) or not edge:IsVisible() or edge:GetParent() ~= parent then edge = frame.title end
        if IsValid(edge) and edge:GetParent() == parent then
            local edgeX = edge:GetPos()
            local shrink = math.min(wellW - (anchorX - gapPiP - fade - edgeX - edge:GetWide() - math.Round(24 * S)), trackW - math.Round(64 * S))
            if shrink > 0 then trackW, wellW = trackW - shrink, wellW - shrink end
        end
        local width = fade + wellW + gapPiP
        local total = width + (IsValid(anchor) and anchor == frame.MutinyPiPButton and anchor:GetWide() or 0)
        if pnl:GetWide() ~= total or pnl:GetTall() ~= height then pnl:SetSize(total, height) end
        local px, py = pnl:GetPos()
        if px ~= anchorX - width or py ~= y then pnl:SetPos(anchorX - width, y) end
        local cy = math.floor(height / 2)
        local trackH = math.max(2, math.Round(3 * S)) * 2
        pnl.WellX, pnl.WellY, pnl.WellW, pnl.WellH = fade, cy - wellH / 2, wellW, wellH
        pnl.Radius, pnl.CenterY = math.Round(6 * S), cy
        pnl.IconSize, pnl.IconX, pnl.IconY = icon, fade + padL, cy - icon / 2
        pnl.IconPad = math.min(icon + math.Round(6 * S), wellH - 6)
        pnl.TrackX, pnl.TrackY, pnl.TrackW, pnl.TrackH = fade + padL + icon + gap, cy - trackH / 2, trackW, trackH
        pnl.KnobR, pnl.KnobHoverR, pnl.Ring = math.Round(6 * S), math.Round(7 * S), math.max(1, math.Round(S))
        pnl.LabelRight = fade + wellW - padR
        pnl.IconZoneEnd = fade + padL + icon + math.floor(gap / 2)
        pnl.TrackZoneEnd = pnl.TrackX + trackW + math.floor(gap / 2)
        if (pnl.DraggingVolume or pnl.IconPressed) and (not frame:IsVisible() or not input.IsMouseDown(MOUSE_LEFT)) then release(pnl) end
        local hovered = pnl:IsHovered()
        local zone = hovered and volumeZone(pnl)
        local cursor = (zone or pnl.DraggingVolume) and "hand" or "arrow"
        if pnl.VolumeCursor ~= cursor then
            pnl.VolumeCursor = cursor
            pnl:SetCursor(cursor)
        end
        local mx = pnl:CursorPos()
        local speed = math.min(1, FrameTime() * 12)
        pnl.IconHover = Lerp(speed, pnl.IconHover, (zone == "icon" or pnl.IconPressed) and 1 or 0)
        pnl.TrackHover = Lerp(speed, pnl.TrackHover, (zone == "track" or pnl.DraggingVolume) and 1 or 0)
        pnl.WellHover = Lerp(speed, pnl.WellHover, ((hovered and mx >= fade) or pnl.DraggingVolume) and 1 or 0)
        local level = Audio.GetVolume()
        pnl.ShownLevel = pnl.DraggingVolume and level or Lerp(math.min(1, FrameTime() * 14), pnl.ShownLevel, level)
    end
    control.Paint = function(pnl, w, h)
        if frame.MutinyPiP or not pnl.TrackX then return end
        local theme = XeninUI and XeninUI.Theme
        local header = theme and theme.Primary or headerFallback
        local well = theme and theme.Background or wellFallback
        local fade, cy = pnl.WellX, pnl.CenterY
        surface.SetDrawColor(header.r, header.g, header.b, 255)
        surface.DrawRect(fade, 0, w - fade, h)
        surface.SetMaterial(fadeMaterial)
        surface.DrawTexturedRect(0, 0, fade, h)
        draw.RoundedBox(pnl.Radius, fade, pnl.WellY, pnl.WellW, pnl.WellH, well)
        if pnl.WellHover > 0.01 then draw.RoundedBox(pnl.Radius, fade, pnl.WellY, pnl.WellW, pnl.WellH, shade(255, 7 * pnl.WellHover)) end
        local gain = Audio.GetVolume()
        if pnl.IconHover > 0.01 then
            local pad = pnl.IconPad
            draw.RoundedBox(math.Round(pnl.Radius * 0.8), pnl.IconX + (pnl.IconSize - pad) / 2, cy - pad / 2, pad, pad, shade(255, 12 * pnl.IconHover))
        end
        local ui = UnifiedGambling.UI
        if ui and ui.DrawGameIcon then
            local id = gain <= 0 and "casinovol2_mute" or gain < 0.5 and "casinovol2_low" or "casinovol2_high"
            ui.DrawGameIcon(id, pnl.IconX, pnl.IconY, pnl.IconSize, nil, shade(gain <= 0 and 150 or Lerp(pnl.IconHover, 220, 255)))
        end
        local trackX, trackW, trackH = pnl.TrackX, pnl.TrackW, pnl.TrackH
        draw.RoundedBox(trackH / 2, trackX, pnl.TrackY, trackW, trackH, trackColor)
        local fill = math.Round(trackW * math.Clamp(pnl.ShownLevel, 0, 1))
        if fill > 0 then draw.RoundedBox(trackH / 2, trackX, pnl.TrackY, fill, trackH, shade(Lerp(pnl.TrackHover, 220, 255))) end
        local r = pnl.TrackHover > 0.5 and pnl.KnobHoverR or pnl.KnobR
        local outer = r + pnl.Ring
        draw.RoundedBox(outer, trackX + fill - outer, cy - outer, outer * 2, outer * 2, well)
        draw.RoundedBox(r, trackX + fill - r, cy - r, r * 2, r * 2, shade(gain <= 0 and 150 or 255))
        draw.SimpleText(percentText[math.Round(gain * 100)], "UnifiedGambling.Volume", pnl.LabelRight, cy, shade(gain <= 0 and 150 or Lerp(math.max(pnl.TrackHover, pnl.WellHover), 150, 220)), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end
    control:Think()
    return control
end

