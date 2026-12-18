-- oink.industries
-- lua source: addons/mutiny/lua/entities/unified_vault_display/cl_init.lua
include("shared.lua")

local function makeFont(name, size, bold)
    surface.CreateFont(name, {
        font = "Montserrat " .. (bold and "Bold" or "Medium"),
        size = size,
        weight = bold and 800 or 500,
        antialias = true,
        extended = true,
    })
end

makeFont("UVD_Title",  46, true)
makeFont("UVD_Sub",    20, false)
makeFont("UVD_Big",    140, true)
makeFont("UVD_Target", 22, false)
makeFont("UVD_Foot",   24, true)

local DRAW_DIST_SQR = 2000 * 2000

local THEMES = {
    bank = {
        accent = Color(255, 215, 110),
        title  = "BANK VAULT",
        sub    = "Banker reward pool",
    },
    pd = {
        accent = Color(230, 70, 80),
        title  = "PD VAULT",
        sub    = "Mayor reward pool",
    },
}

local C_BG     = Color(13, 13, 13, 240)
local C_TRACK  = Color(40, 40, 42, 255)
local C_TEXT   = Color(245, 245, 245)
local C_MUTED  = Color(170, 170, 175)

local function fmtMoney(amount)
    if DarkRP and DarkRP.formatMoney then return DarkRP.formatMoney(amount) end
    return "$" .. tostring(math.floor(amount))
end

function ENT:Draw() end

local function drawPanel(theme, total, threshold, ratio, pct)
    local W, H = 1100, 700

    draw.RoundedBox(16, -W/2, -H/2, W, H, C_BG)

    surface.SetDrawColor(theme.accent)
    surface.DrawRect(-W/2, -H/2, 5, H)

    local pad = 50
    draw.SimpleText(theme.title, "UVD_Title", -W/2 + pad, -H/2 + pad - 4, C_TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(theme.sub,   "UVD_Sub",   -W/2 + pad, -H/2 + pad + 56, C_MUTED, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    draw.SimpleText(fmtMoney(total), "UVD_Big", 0, -10, theme.accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText("of " .. fmtMoney(threshold), "UVD_Target", 0, 90, C_MUTED, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local barX = -W/2 + pad
    local barW = W - pad * 2
    local barY = H/2 - 110
    local barH = 10

    draw.RoundedBox(barH/2, barX, barY, barW, barH, C_TRACK)
    if ratio > 0 then
        draw.RoundedBox(barH/2, barX, barY, math.max(barH, barW * ratio), barH, theme.accent)
    end

    draw.SimpleText(pct .. "%", "UVD_Foot", barX, barY + barH + 18, C_TEXT, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    local footRight = ratio >= 1 and "READY TO PAY" or (fmtMoney(threshold - total) .. " until payout")
    draw.SimpleText(footRight, "UVD_Foot", barX + barW, barY + barH + 18, theme.accent, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
end

function ENT:DrawTranslucent()
    local lp = LocalPlayer()
    if not IsValid(lp) then return end
    if lp:GetPos():DistToSqr(self:GetPos()) > DRAW_DIST_SQR then return end

    local mode = self:GetMode()
    if mode == "" then mode = "bank" end
    local theme = THEMES[mode] or THEMES.bank

    local total
    if mode == "bank" then
        total = (UnifiedVault and UnifiedVault.GetBank and UnifiedVault.GetBank()) or 0
    else
        total = (UnifiedVault and UnifiedVault.GetPD and UnifiedVault.GetPD()) or (CH_Mayor and CH_Mayor.VaultMoney) or 0
    end

    local threshold = (UnifiedVault and UnifiedVault.PAYOUT_THRESHOLD) or 100000000
    local ratio = math.Clamp(total / threshold, 0, 1)
    local pct = math.floor(ratio * 100)

    local entPos = self:GetPos()
    local entAng = self:GetAngles()

    local pos = entPos + self:GetUp() * 4
    local ang = Angle(entAng.p, entAng.y, entAng.r)
    ang:RotateAroundAxis(ang:Up(), 90)
    ang:RotateAroundAxis(ang:Forward(), 90)

    cam.Start3D2D(pos, ang, 0.07)
        drawPanel(theme, total, threshold, ratio, pct)
    cam.End3D2D()

    local angBack = Angle(entAng.p, entAng.y, entAng.r)
    angBack:RotateAroundAxis(angBack:Up(), -90)
    angBack:RotateAroundAxis(angBack:Forward(), -90)

    cam.Start3D2D(pos, angBack, 0.07)
        drawPanel(theme, total, threshold, ratio, pct)
    cam.End3D2D()
end

