-- oink.industries
-- lua source: addons/mutiny/lua/abt/feedback/cl_hud.lua
local F = ABT.Feedback
local bg = Color(13, 13, 13, 220)
local text = Color(240, 240, 240)
local muted = Color(180, 180, 180)
local shadow = Color(0, 0, 0, 180)
local accent = Color(255, 255, 255)
local track = Color(255, 255, 255, 18)
local gradient = Material("gui/gradient")

function F.StatusLayout(x, y, ss, width, count, obstacle, screenW, screenH)
    local gap, h = 4 * ss, 32 * ss
    local columns = math.min(3, count)
    local cell = (width - gap * 2) / 3
    local rows = math.ceil(count / 3)
    local top = y
    if obstacle and not obstacle.hidden and obstacle.x < x + width and obstacle.x + obstacle.w > x
        and obstacle.y < y + 84 * ss and obstacle.y + obstacle.h > y - (rows * (h + gap) + 48 * ss) then
        local stackTop = MutinyHUD.ChipStackTop
        if stackTop and (MutinyHUD.ChipStackFrame or 0) >= FrameNumber() - 1 then
            top = math.min(top, stackTop)
        else
            top = math.min(top, obstacle.y)
        end
    end
    local height = rows * (h + gap) - gap
    top = top - height - 6 * ss
    if top < 4 * ss then top = y + 84 * ss + 6 * ss end
    top = math.Clamp(top, 4 * ss, math.max(4 * ss, screenH - height - 4 * ss))
    x = math.Clamp(x, 4 * ss, math.max(4 * ss, screenW - (cell + gap) * columns + gap - 4 * ss))
    return x, top, cell, h, gap
end

hook.Add("HUDPaint", "ABT.Feedback.StatusHUD", function()
    local ply = LocalPlayer()
    if not (F.Active and F.Active[ply]) then return end
    if not MutinyHUD or MutinyHUD.Hidden("chifumas.mainpanel") then return end
    if _lplualoader and _lplualoader.status ~= "finished" then return end
    if MutinyComp and MutinyComp.IsSpectating and MutinyComp.IsSpectating() then return end
    if not IsValid(ply) or not ply:Alive() or ply:GetObserverMode() ~= OBS_MODE_NONE then return end
    if hook.Run("HUDShouldDraw", "CHudGMod") == false then return end
    local x, y, scale = MutinyHUD.Origin("chifumas.mainpanel")
    local ss = MutinyHUD.DesignScale() * scale
    F.DrawStatusHUD(x, y, ss, 489 * ss, 1)
end)

local function Label(value, font, x, y, col, align, ss, alpha)
    shadow.a = 180 * alpha
    draw.SimpleText(value, font, x + ss, y + ss, shadow, align, TEXT_ALIGN_CENTER)
    draw.SimpleText(value, font, x, y, col, align, TEXT_ALIGN_CENTER)
end

function F.DrawStatusHUD(x, y, ss, width, opacity)
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() or not MutinyHUD then return end
    local states = F.Active and F.Active[ply]
    if not states then return end
    local list, now = {}, CurTime()
    for _, key in ipairs(F.StatusOrder) do
        local state = states[key]
        if state and state.expires > now then list[#list + 1] = {key = key, state = state} end
    end
    if #list == 0 then return end
    local ox, oy, cell, h, gap = F.StatusLayout(x, y, ss, width, #list,
        MutinyHUD.Get("chifumas.chiprow"), ScrW(), ScrH())
    local font = MutinyHUD.Font(15, ss)
    local timerFont = MutinyHUD.Font(14, ss)

    for index, item in ipairs(list) do
        local key, state = item.key, item.state
        local px = math.Round(ox + ((index - 1) % 3) * (cell + gap))
        local py = math.Round(oy + math.floor((index - 1) / 3) * (h + gap))
        local remaining = state.expires - now
        local alpha = opacity * math.min(1, (now - state.appeared) / 0.12) * math.min(1, remaining / 0.18)
        local col = F.Colour(key)
        accent.r, accent.g, accent.b, accent.a = col.r, col.g, col.b, 255 * alpha
        bg.a, text.a, muted.a, track.a = 220 * alpha, 240 * alpha, 190 * alpha, 18 * alpha

        MutinyHUD.Blur(px, py, cell, h, 1)
        surface.SetMaterial(gradient)
        surface.SetDrawColor(col.r, col.g, col.b, 55 * alpha)
        surface.DrawTexturedRectRotated(px + cell * 0.5, py + h * 0.5, h, cell, 90)
        draw.RoundedBoxEx(6 * ss, px, py, cell, h, bg, true, true, false, false)
        if MutinyHUD.SeasonPattern then MutinyHUD.SeasonPattern(px, py, cell, h, ss, 4 * alpha) end

        local drawn = BRS_CRYSTALS and BRS_CRYSTALS.DrawArtCropped
            and BRS_CRYSTALS.DrawArtCropped(key, px + 10 * ss, py + 4 * ss, 12 * ss, 23 * ss, 255 * alpha)
        if not drawn then
            draw.NoTexture()
            surface.SetDrawColor(accent)
            local cx, cy = px + 16 * ss, py + 15 * ss
            surface.DrawPoly({{x = cx, y = cy - 7 * ss}, {x = cx + 5 * ss, y = cy},
                {x = cx, y = cy + 7 * ss}, {x = cx - 5 * ss, y = cy}})
        end
        local label = F.Status[key].label
        if key == "burrowing" and state.count > 1 then label = label .. " x" .. state.count end
        label = MutinyHUD.TrimTo(label, font, cell - 75 * ss)
        Label(label, font, px + 30 * ss, py + 15 * ss, text, TEXT_ALIGN_LEFT, ss, alpha)
        Label(string.format("%.1fs", math.ceil(remaining * 10) / 10), timerFont,
            px + cell - 9 * ss, py + 15 * ss, muted, TEXT_ALIGN_RIGHT, ss, alpha)
        draw.RoundedBox(0, px, py + h - 2 * ss, cell, 2 * ss, track)
        draw.RoundedBox(0, px, py + h - 2 * ss,
            cell * math.Clamp(remaining / math.max(0.01, state.duration), 0, 1), 2 * ss, accent)
    end
end

