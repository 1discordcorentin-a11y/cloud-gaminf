-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_golden_pumpkin/cl_init.lua
include("shared.lua")

local glow = Material("sprites/light_glow02_add")
local fallbackIcon = Material("icon16/star.png", "smooth")
local plateCol = Color(0, 0, 0, 100)
local glintCol = Color(255, 196, 40, 255)

local function Cfg()
    return zpn and zpn.config and zpn.config.Golden
end

local function Pulse(cfg)
    return 0.5 + 0.5 * math.sin(CurTime() * cfg.PulseSpeed)
end

function ENT:Think()
    local cfg = Cfg()
    if not cfg or self:IsDormant() or self:GetNoDraw() then return end

    local pos = self:GetPos()
    if pos:DistToSqr(EyePos()) > cfg.LightDistance * cfg.LightDistance then return end

    local dl = DynamicLight(self:EntIndex())
    if not dl then return end

    local pulse = Pulse(cfg)

    dl.pos = pos + Vector(0, 0, 24)
    dl.r = cfg.Color.r
    dl.g = cfg.Color.g
    dl.b = cfg.Color.b
    dl.brightness = cfg.LightBrightness * (0.7 + 0.3 * pulse)
    dl.size = cfg.LightSize * (0.85 + 0.15 * pulse)
    dl.decay = cfg.LightSize * 4
    dl.dietime = CurTime() + 0.1
end

function ENT:Draw()
    self:DrawModel()
end

function ENT:DrawTranslucent()
    local cfg = Cfg()
    if not cfg then return end

    local pulse = Pulse(cfg)
    local top = self:OBBMaxs().z
    local size = cfg.GlintSize * (0.7 + 0.5 * pulse)

    glintCol:SetUnpacked(cfg.Color.r, cfg.Color.g, cfg.Color.b, 150 + 105 * pulse)
    render.SetMaterial(glow)
    render.DrawSprite(self:LocalToWorld(Vector(0, 0, top + cfg.GlintHeight)), size, size, glintCol)

    if not Threebow then return end

    local maxDist = cfg.LabelDistance * cfg.LabelDistance
    local distance = LocalPlayer():GetPos():DistToSqr(self:GetPos())
    if distance > maxDist then return end

    local icon = zpn.default_materials and zpn.default_materials["zpn_candy_medium"] or fallbackIcon
    local text = cfg.Name

    surface.SetAlphaMultiplier(1 - distance / maxDist)

    local pos = self:LocalToWorld(Vector(0, 0, top + 16 + Threebow.Wave(3) * 3))
    local ang = (self:GetPos() - EyePos()):Angle()

    cam.Start3D2D(pos, Angle(0, ang.y - 90, 90), 0.06)
        local is = 64
        local tw, th = Threebow.TextSize("ABTNPCOverhead", text)
        tw = tw + is + 16
        local ty = -th * 0.5
        local padding = 20

        Threebow.DrawRoundedBox(16, -tw / 2 - padding, ty - padding, tw + padding * 2, th + padding * 2, plateCol)
        Threebow.DrawShadowMaterial(icon, -tw / 2, ty + 5, is, is, color_white)
        Threebow.DrawShadowText(text, "ABTNPCOverhead", 32, 0, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    cam.End3D2D()

    surface.SetAlphaMultiplier(1)
end

