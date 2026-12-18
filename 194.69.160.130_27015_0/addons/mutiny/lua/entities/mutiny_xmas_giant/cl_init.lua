-- oink.industries
-- lua source: addons/mutiny/lua/entities/mutiny_xmas_giant/cl_init.lua
include("shared.lua")

local function Giant()
    return MutinyXmas and MutinyXmas.Giant
end

local UP, DOWN = Vector(0, 0, 1), Vector(0, 0, -1)
local glaze = CreateMaterial("mutiny_giant_glaze", "VertexLitGeneric", {
    ["$basetexture"] = "zerochain/props_christmas/snowboss/zpn_snowboss_main_diff",
    ["$bumpmap"] = "zerochain/props_christmas/snowboss/zpn_snowboss_main_nrm",
    ["$model"] = "1", ["$halflambert"] = "1", ["$color2"] = "[0.6 0.78 0.98]",
    ["$envmap"] = "env_cubemap", ["$envmaptint"] = "[0.38 0.5 0.66]",
    ["$phong"] = "1", ["$phongexponent"] = "28", ["$phongboost"] = "3", ["$phongfresnelranges"] = "[0.4 0.8 1]",
    ["$rimlight"] = "1", ["$rimlightexponent"] = "4", ["$rimlightboost"] = "0.8",
})

function ENT:Initialize()
    self:SetRenderBounds(Vector(-540, -420, -80), Vector(430, 420, 820))

    local G = Giant()
    if G and G.TrackGiant then G.TrackGiant(self) end
end

function ENT:EnsureDrift()
    local drift = self.Drift
    if IsValid(drift) and self.DriftMatrix then return end
    if not IsValid(drift) then
        if self.DriftTried then return end
        self.DriftTried = true
        local cfg = self:GiantCfg()
        local model = cfg and cfg.GroundModel
        if not model or not file.Exists(model, "GAME") then return end
        drift = ClientsideModel(model, RENDERGROUP_OPAQUE)
        if not IsValid(drift) then return end
    end

    drift:SetNoDraw(true)
    drift:DrawShadow(false)
    drift:SetModelScale(1,0)
    drift:SetAngles(Angle(0,self:GetAngles().y,0))
    self.DriftCreatedAt = CurTime()
    self.DriftMatrix = Matrix()
    self.Drift = drift
end

local function rise(age, duration)
    local t = math.Clamp(age / duration, 0, 1)
    return t * t * (3 - 2 * t)
end

function ENT:DrawDrift()
    local drift = self.Drift
    if not IsValid(drift) or not self.DriftMatrix then return end
    local now = CurTime()
    local cfg = self:GiantCfg()
    local age = now - self:GetBorn() - cfg.Arrival.Breach
    local start = GetGlobal2Float("MutinyXmas.GiantRise", -1)
    if start >= 0 then age = now - start - cfg.Arrival.Breach end
    if self:GetPhase() ~= 0 and start < 0 then age = math.huge end
    if age <= 0 then return end
    local appeared = rise(now - (self.DriftCreatedAt or now), .8)
    local width = (.79*rise(age,1.65) + .21*rise(age-1.65,.82))*appeared
    local height = (.34*rise(age,1.7) + .66*rise(age-1.32,1.44))*appeared
    if height <= 0 then return end
    local scale = self:GetModelScale()
    if width ~= self.DriftWidth or height ~= self.DriftHeight or scale ~= self.DriftScale then
        self.DriftMatrix:SetScale(Vector(scale*width,scale*width,scale*height))
        drift:EnableMatrix("RenderMultiply",self.DriftMatrix)
        self.DriftWidth,self.DriftHeight,self.DriftScale = width,height,scale
    end
    drift:SetPos(self:GetPos())
    drift:SetupBones()
    drift:DrawModel()
end

function ENT:Think()
    self:EnsureDrift()
    self:SetNextClientThink(CurTime() + 0.25)
    return true
end

function ENT:Draw()
    if self.Matrixed then
        self:DisableMatrix("RenderMultiply")
        self.Matrixed = false
    end
    local G = Giant()
    local pose = G and G.Pose
    if pose and pose.Apply then
        local name, elapsed, weight = pose.Performance(self)
        if name or self.MutinyWasPosed or pose.Fading and pose.Fading(self) then
            self:InvalidateBoneCache()
            self:SetupBones()
        end
        self.MutinyWasPosed = name and pose.Apply(self, name, elapsed, weight) or false
        if pose.Fade then
            local act = self:GetNW2String("MutinyXmas.GiantAct", "")
            local key = not name and "raw" .. self:GetPhase() or name == "Stride" and name or name .. self:GetNW2Float(act ~= "" and "MutinyXmas.GiantActAt" or "MutinyXmas.None", 0)
            pose.Fade(self, key, self.MutinyWasPosed)
        end
    end
    local tint = G and G.GiantTint
    local line = G and G.FallLine and G.FallLine(self)
    if tint then render.SetColorModulation(tint(self)) end
    if line then
        local was = render.EnableClipping(true)
        render.PushCustomClipPlane(UP, line)
        self:DrawModel()
        render.PopCustomClipPlane()
        render.SetColorModulation(1, 1, 1)
        render.PushCustomClipPlane(DOWN, -line)
        render.MaterialOverride(glaze)
        self:DrawModel()
        render.MaterialOverride()
        render.PopCustomClipPlane()
        render.EnableClipping(was)
    else
        self:DrawModel()
    end
    if tint then render.SetColorModulation(1, 1, 1) end
    if G and G.DrawIce then G.DrawIce(self) end

    self:DrawDrift()
end

function ENT:OnRemove()
    if IsValid(self.Drift) then self.Drift:Remove() end

    self.Drift = nil
    self.DriftTried = nil

    local G = Giant()
    if G and G.ForgetGiant then G.ForgetGiant(self) end
end

