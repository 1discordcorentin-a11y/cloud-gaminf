-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_trader_toys.lua
local X = MutinyXmas
local T = X.TraderToys or {}
X.TraderToys = T

T.TreeClass = "mutiny_xmas_pocket_fir"
T.Trees = T.Trees or setmetatable({}, {__mode = "k"})
T.TreeScale = 0.42
T.PullRange = 112
T.PullReach = 84
T.PullTime = 1.05
T.OfferTime = 8
T.Reoffer = 30
T.Cooldown = 4
T.Prize = 25
T.PaidPulls = 3
T.CrownTime = 120
T.CrownKey = "MutinyXmas.CrownUntil"
T.NetPull = "MutinyXmas.TraderCrackerPull"
T.Lights = {"Candlelight", "Ice blue", "Holly red"}
T.Locks = T.Locks or {}
local treeMin, treeMax = Vector(-10, -10, 0), Vector(10, 10, 30)
local mounted = {}

function X.TraderToyModel(toy)
    if toy.workshopModel then
        if mounted[toy.workshopModel] == nil then
            mounted[toy.workshopModel] = file.Exists(toy.workshopModel, "WORKSHOP") and util.IsValidModel(toy.workshopModel)
        end
        if mounted[toy.workshopModel] then return toy.workshopModel end
    end
    return toy.model
end

function T.PlantSpot(ply)
    local eye = ply:EyePos()
    local ground = util.TraceLine({start = eye, endpos = eye + ply:GetAimVector() * 165, filter = ply, mask = MASK_SOLID})
    if not ground.HitWorld or ground.HitSky or ground.HitNormal.z < 0.78 then return end
    local pos = ground.HitPos + Vector(0, 0, 1)
    local clearance = util.TraceHull({start = pos, endpos = pos, mins = treeMin + Vector(0, 0, 3), maxs = treeMax, mask = MASK_SOLID})
    if clearance.Hit or clearance.StartSolid then return end
    for _, offset in ipairs({Vector(7, 7, 4), Vector(-7, -7, 4), Vector(7, -7, 4), Vector(-7, 7, 4)}) do
        local foot = pos + offset
        local floor = util.TraceLine({start = foot, endpos = foot - Vector(0, 0, 13), mask = MASK_SOLID_BRUSHONLY})
        if not floor.HitWorld or floor.StartSolid or floor.HitNormal.z < 0.78 then return end
    end
    return pos
end

function T.LookingAt(ply)
    local eye = ply:EyePos()
    local traced = util.TraceLine({start = eye, endpos = eye + ply:GetAimVector() * T.PullRange, filter = ply, mask = MASK_SHOT})
    return traced.Entity
end

function T.WithinReach(a, b)
    local p, q = a:GetPos(), b:GetPos()
    local dx, dy = p.x - q.x, p.y - q.y
    return dx * dx + dy * dy <= T.PullReach * T.PullReach and math.abs(p.z - q.z) <= 48
end

local function hold(ply, cmd)
    local untilAt = T.Locks[ply]
    if not untilAt then return end
    if untilAt > CurTime() then
        cmd:ClearMovement()
        cmd:RemoveKey(IN_JUMP)
        cmd:RemoveKey(IN_ATTACK)
        cmd:RemoveKey(IN_ATTACK2)
        return
    end
    T.Unlock(ply)
end

function T.Lock(ply, untilAt)
    T.Locks[ply] = untilAt
    hook.Add("StartCommand", "MutinyXmas.CrackerLock", hold)
end

function T.Unlock(ply)
    T.Locks[ply] = nil
    for other in pairs(T.Locks) do
        if not IsValid(other) then T.Locks[other] = nil end
    end
    if next(T.Locks) == nil then hook.Remove("StartCommand", "MutinyXmas.CrackerLock") end
end

function T.AimedTree(ply)
    if next(T.Trees) == nil then return end
    local eye, ray = ply:EyePos(), ply:GetAimVector() * T.PullRange
    local wall = util.TraceLine({start = eye, endpos = eye + ray, filter = ply, mask = MASK_SOLID})
    local distance = (T.PullRange * wall.Fraction) ^ 2
    local result
    for tree in pairs(T.Trees) do
        if IsValid(tree) and eye:DistToSqr(tree:GetPos()) <= (T.PullRange + 30) ^ 2 then
            local point = util.IntersectRayWithOBB(eye, ray, tree:GetPos(), angle_zero, treeMin, treeMax)
            if point and point:DistToSqr(eye) < distance then
                distance, result = point:DistToSqr(eye), tree
            end
        end
    end
    return result
end

local Tree = {
    Type = "anim", Base = "base_anim", PrintName = "Pocket Fir", Spawnable = false,
    DisableDuplicator = true, RenderGroup = RENDERGROUP_OPAQUE
}
function Tree:SetupDataTables()
    self:NetworkVar("Int", 0, "LightMode")
end
function Tree:OnRemove() T.Trees[self] = nil end
function Tree:Initialize()
    T.Trees[self] = true
    if CLIENT then
        if T.WakeHints then T.WakeHints() end
        return
    end
    self:SetModel(X.Config.Trader.Toys[2].model)
    self:SetMoveType(MOVETYPE_NONE)
    self:SetSolid(SOLID_NONE)
    self:SetLightMode(1)
    self:DrawShadow(false)
    self:SetModelScale(0.08, 0)
    self:SetModelScale(T.TreeScale, 0.55)
    self.FadesAt = CurTime() + 150
    self:NextThink(self.FadesAt)
end
function Tree:Think()
    if SERVER then
        if CurTime() >= self.FadesAt then self:Remove() return end
        self:NextThink(self.FadesAt)
        return true
    end
end
function Tree:Draw()
    if T.DrawTree then T.DrawTree(self) else self:DrawModel() end
end
scripted_ents.Register(Tree, T.TreeClass)

for _, toy in ipairs(X.Config.Trader.Toys) do
    if toy.class then
        local item = toy
        local weapon = {
            Base = "weapon_base", Category = "MUTINY Christmas", PrintName = item.name,
            Spawnable = false, AdminOnly = false, Slot = 5, SlotPos = item.id == "cracker" and 5 or 4,
            UseHands = true, ViewModel = "models/weapons/c_grenade.mdl", ViewModelFOV = 54,
            WorldModel = X.TraderToyModel(item), DrawAmmo = false, DrawCrosshair = false,
            Primary = {ClipSize = -1, DefaultClip = -1, Automatic = false, Ammo = "none"},
            Secondary = {ClipSize = -1, DefaultClip = -1, Automatic = false, Ammo = "none"},
            Toy = item, DisableDuplicator = true
        }
        function weapon:SetupDataTables()
            self:NetworkVar("Entity", 0, "PullGuest")
            self:NetworkVar("Float", 0, "PullUntil")
            self:NetworkVar("Float", 1, "PulledAt")
        end
        function weapon:Initialize()
            self:SetHoldType("grenade")
            if SERVER then self:SetPulledAt(-10) end
        end
        function weapon:OnReloaded()
            if SERVER and T.CancelOffer then T.CancelOffer(self) end
        end
        function weapon:ShouldDropOnDie() return false end
        function weapon:OnDrop() if SERVER then self:Remove() end end
        function weapon:OnRemove()
            if SERVER and T.EndPull then T.EndPull(self) end
        end
        function weapon:PrimaryAttack()
            self:SetNextPrimaryFire(CurTime() + 0.8)
            if SERVER then T.UseToy(self, false) end
        end
        function weapon:SecondaryAttack()
            self:SetNextSecondaryFire(CurTime() + 0.8)
            if SERVER then T.UseToy(self, true) end
        end
        function weapon:PreDrawViewModel(vm)
            if X.GearHand then X.GearHand(vm, true) end
        end
        function weapon:PostDrawViewModel(vm)
            if X.GearHand then X.GearHand(vm, false) end
            if T.DrawHeld then T.DrawHeld(self, vm) end
        end
        function weapon:DrawWorldModel()
            if T.DrawHeld then T.DrawHeld(self) end
        end
        function weapon:GetViewModelPosition(pos, ang)
            local shift = T.ViewShift and T.ViewShift(self) or 0
            if shift ~= 0 then pos = pos + ang:Forward() * shift end
            return pos, ang
        end
        function weapon:DrawHUD()
            if T.DrawControls then T.DrawControls(self) end
        end
        function weapon:Think()
            if SERVER and self:GetPullUntil() > 0 and self:GetPullUntil() <= CurTime() then T.CancelOffer(self) end
        end
        function weapon:Holster()
            if SERVER then
                if T.EndPull then T.EndPull(self) end
                if T.CancelOffer then T.CancelOffer(self) end
            end
            return true
        end
        weapons.Register(weapon, item.class)
    end
end

