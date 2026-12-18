-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_fuel_rod/cl_init.lua
include("shared.lua")

surface.CreateFont("MFuel_title", { font = "Open Sans Bold", size = 18, weight = 800, extended = true, antialias = true })
surface.CreateFont("MFuel_status", { font = "Open Sans Bold", size = 22, weight = 800, extended = true, antialias = true })

local function cardText(text, font, y, col, a)
    draw.SimpleText(text, font, 1, y + 1, ColorAlpha(color_black, 225 * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(text, font, 0, y, ColorAlpha(col, (col.a or 255) * a), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function poisonPct(xe)
    local C = MReactor and MReactor.Config
    if not C then return 0 end
    local ln2 = 0.6931471805599453
    local LambdaXe = ln2 / C.XenonHalfLife
    local XeEquilFull = (C.XenonYield + C.IodineYield) / (LambdaXe + C.XenonAbsorption)
    if XeEquilFull <= 0 then return 0 end
    return math.Clamp(math.Round(xe / XeEquilFull * 100), 0, 999)
end

function ENT:Draw()
    self:DrawModel()

    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    local center = self:LocalToWorld(self:OBBCenter())
    local d2 = center:DistToSqr(EyePos())
    if d2 > (360 * 360) then return end

    local pct = poisonPct(self:GetXenon())
    local burn = self:GetBurn()
    if pct < 1 and burn < 0.01 then return end

    local a = math.Clamp(1 - math.sqrt(d2) / 360, 0.2, 1)
    local cool = pct < 15
    local accent = cool and Color(120, 220, 130) or Color(232, 170, 70)

    local top = center + Vector(0, 0, 15)
    local ang = (top - EyePos()):Angle()
    ang:RotateAroundAxis(ang:Up(), -90)
    ang:RotateAroundAxis(ang:Forward(), 90)

    cam.Start3D2D(top, ang, 0.1)
    pcall(function()
        local w, h = 178, 58
        local x, y = -w * 0.5, -h * 0.5

        draw.RoundedBox(8, x + 2, y + 3, w, h, ColorAlpha(color_black, 110 * a))
        draw.RoundedBox(8, x, y, w, h, ColorAlpha(Color(10, 12, 14), 235 * a))
        draw.RoundedBoxEx(8, x, y, w, 3, ColorAlpha(accent, 235 * a), true, true, false, false)

        cardText("SPENT FUEL ROD", "MFuel_title", y + 15, Color(176, 182, 190), a)
        cardText(cool and "READY TO SELL" or ("COOLING  " .. pct .. "%"), "MFuel_status", y + 35, accent, a)

        local bw = w - 26
        surface.SetDrawColor(40, 44, 48, 255 * a)
        surface.DrawRect(-bw * 0.5, y + h - 13, bw, 5)
        surface.SetDrawColor(accent.r, accent.g, accent.b, 255 * a)
        surface.DrawRect(-bw * 0.5, y + h - 13, bw * (cool and 1 or math.Clamp(pct / 150, 0, 1)), 5)
    end)
    cam.End3D2D()
end

