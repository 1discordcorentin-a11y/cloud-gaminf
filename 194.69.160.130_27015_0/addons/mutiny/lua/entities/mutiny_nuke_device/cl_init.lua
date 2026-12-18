-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_nuke_device/cl_init.lua
include("shared.lua")

local glow = Material("sprites/light_glow02_add")

surface.CreateFont("MNuke_title", { font = "Open Sans Bold", size = 30, weight = 800, extended = true, antialias = true })
surface.CreateFont("MNuke_sub", { font = "Open Sans SemiBold", size = 20, weight = 600, extended = true, antialias = true })

local PANEL_BG = Color(8, 10, 12)

local function cardText(text, font, y, col, a)
    draw.SimpleText(text, font, 1, y + 1, ColorAlpha(color_black, 225 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(text, font, 0, y, ColorAlpha(col, (col.a or 255) * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function ENT:Draw()
    self:DrawModel()
end

function ENT:DrawTranslucent()
    if not self:GetArmed() then return end

    local ct = CurTime()
    local pulse = math.abs(math.sin(ct * 6))
    local lp = self:LocalToWorld(self:OBBCenter()) + self:GetUp() * (self:OBBMaxs().z + 6)

    render.SetMaterial(glow)
    render.DrawSprite(lp, 18 + pulse * 16, 18 + pulse * 16, Color(255, 40, 40, 180 + pulse * 75))

    local d2 = EyePos():DistToSqr(self:GetPos())
    if d2 > (900 * 900) then return end
    local a = math.Clamp(1 - math.sqrt(d2) / 900, 0.2, 1)

    local ang = (EyePos() - self:GetPos()):Angle()
    local txtPos = self:LocalToWorld(self:OBBCenter()) + self:GetUp() * (self:OBBMaxs().z + 30)

    local accent = Color(255, 55 + pulse * 45, 45)
    local stCol = Color(255, 95 + pulse * 60, 75)

    local E = MNadal and MNadal.EventHUD
    local arming = E and E.armEndTime and CurTime() < E.armEndTime
    local prog = (E and E.progressVal) or 0

    local status = arming and "ARMING" or "ARMED"
    local hint = arming and "Casing locked" or "Hold E to defuse"
    local sub = (not arming and prog > 0.004) and ("DEFUSED " .. math.floor(prog * 100) .. "%") or ""

    cam.Start3D2D(txtPos, Angle(0, ang.y - 90, 90), 0.12)
    pcall(function()
        surface.SetFont("MNuke_title")
        local wTitle = surface.GetTextSize("NUCLEAR DEVICE")
        surface.SetFont("MNuke_sub")
        local wHint = surface.GetTextSize(hint)

        local innerW = math.max(wTitle, wHint)
        local boxW = innerW + 56
        local boxH = sub == "" and 94 or 114
        local x = -boxW * 0.5
        local top = -boxH * 0.5

        draw.RoundedBox(12, x + 3, top + 4, boxW, boxH, ColorAlpha(color_black, 110 * a))
        draw.RoundedBox(12, x, top, boxW, boxH, ColorAlpha(PANEL_BG, 232 * a))
        draw.RoundedBoxEx(12, x, top, boxW, 4, ColorAlpha(accent, 255 * a), true, true, false, false)

        cardText("NUCLEAR DEVICE", "MNuke_title", top + 24, Color(238, 241, 245), a)

        local ruleW = innerW + 12
        surface.SetDrawColor(accent.r, accent.g, accent.b, 220 * a)
        surface.DrawRect(-ruleW * 0.5, top + 42, ruleW, 2)

        cardText(status, "MNuke_sub", top + 60, stCol, a)

        if sub ~= "" then
            cardText(sub, "MNuke_sub", top + 82, Color(255, 205, 90), a)
        end

        cardText(hint, "MNuke_sub", top + boxH - 16, Color(212, 216, 222), a)
    end)
    cam.End3D2D()
end

