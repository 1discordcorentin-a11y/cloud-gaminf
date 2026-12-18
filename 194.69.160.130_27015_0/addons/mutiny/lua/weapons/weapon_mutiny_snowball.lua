-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_mutiny_snowball.lua
AddCSLuaFile()

SWEP.PrintName = "Snowballs"
SWEP.Author = "MUTINY"
SWEP.Purpose = ""
SWEP.Instructions = ""
SWEP.Category = "MUTINY"

SWEP.Spawnable = true
SWEP.AdminOnly = true

SWEP.ViewModel = "models/weapons/c_grenade.mdl"
SWEP.WorldModel = "models/hunter/misc/sphere025x025.mdl"
SWEP.UseHands = true
SWEP.ViewModelFOV = 54
SWEP.ViewModelFlip = false
SWEP.HoldType = "grenade"

SWEP.Slot = 4
SWEP.SlotPos = 8
SWEP.Weight = 1
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.DrawAmmo = true
SWEP.DrawCrosshair = true

SWEP.Primary.ClipSize = 10
SWEP.Primary.DefaultClip = 10
SWEP.Primary.Automatic = true
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = true
SWEP.Secondary.Ammo = "none"

local THROW_SOUND = "weapons/iceaxe/iceaxe_swing1.wav"
local HIDE_AFTER = 0.1
local REDRAW_AFTER = 0.42

local function Snow()
    return MutinyXmas and MutinyXmas.Snowball
end

local function Cfg(key, default)
    local S = Snow()
    local value = S and S.Config and S.Config[key]
    if value == nil then return default end

    return value
end

function SWEP:SetupDataTables()
    self:NetworkVar("Float", 0, "ThrownAt")
    self:NetworkVar("Float", 1, "RedrawAt")
    self:NetworkVar("Float", 2, "IdleAt")
    self:NetworkVar("Bool", 0, "Blocked")
end

function SWEP:Initialize()
    self:SetHoldType(self.HoldType)
end

local function ViewModelOf(self)
    local owner = self:GetOwner()
    if not IsValid(owner) or not owner:IsPlayer() then return end

    local vm = owner:GetViewModel()
    if IsValid(vm) then return vm end
end

function SWEP:PlayAnim(act, rate)
    self:SendWeaponAnim(act)

    local vm = ViewModelOf(self)
    if not vm then return 0 end

    vm:SetPlaybackRate(rate or 1)

    return vm:SequenceDuration() / math.max(rate or 1, 0.01)
end

function SWEP:Deploy()
    self:SetHoldType(self.HoldType)

    local now = CurTime()
    local len = self:PlayAnim(ACT_VM_DRAW, 1.4)

    self:SetThrownAt(0)
    self:SetRedrawAt(0)
    self:SetIdleAt(now + math.max(len, 0.2))
    self:SetNextPrimaryFire(now + 0.3)
    self:SetNextSecondaryFire(now + 0.3)

    if SERVER then
        local S = Snow()
        self:SetBlocked(S ~= nil and S.Blocked(self:GetOwner()) == true)
        self.NextBlockCheck = now + 0.5
    end

    return true
end

function SWEP:Holster()
    if CLIENT then self:RestoreBones() end

    return true
end

function SWEP:ShouldDropOnDie()
    return false
end

function SWEP:CanBePickedUpByNPCs()
    return false
end

function SWEP:Reload()
end

function SWEP:Throw(lob)
    local owner = self:GetOwner()
    if not IsValid(owner) or not owner:IsPlayer() then return end

    local now = CurTime()
    local delay = Cfg("Delay", 0.55)

    self:SetNextPrimaryFire(now + delay)
    self:SetNextSecondaryFire(now + delay)

    if self:GetBlocked() then
        self:SetNextPrimaryFire(now + 1)
        self:SetNextSecondaryFire(now + 1)

        if SERVER and (owner.MutinyXmasSnowBlockedAt or 0) <= now and MutinyXmas and MutinyXmas.Notice then
            owner.MutinyXmasSnowBlockedAt = now + 4
            MutinyXmas.Notice(owner, "Snowballs are put away in here.")
        end

        return
    end

    if self:Clip1() <= 0 then
        self:SetNextPrimaryFire(now + 0.4)
        self:SetNextSecondaryFire(now + 0.4)
        return
    end

    self:TakePrimaryAmmo(1)
    self:PlayAnim(lob and ACT_VM_HAULBACK or ACT_VM_THROW, 1.5)
    owner:SetAnimation(PLAYER_ATTACK1)

    self:SetThrownAt(now)
    self:SetRedrawAt(now + REDRAW_AFTER)
    self:SetIdleAt(0)

    self:EmitSound(THROW_SOUND, 60, lob and math.random(95, 105) or math.random(118, 132), 0.45)

    if SERVER then
        local S = Snow()
        if S and S.Launch then S.Launch(owner, lob) end
    end
end

function SWEP:PrimaryAttack()
    self:Throw(false)
end

function SWEP:SecondaryAttack()
    self:Throw(true)
end

function SWEP:Think()
    local owner = self:GetOwner()
    if not IsValid(owner) then return end

    local now = CurTime()
    local redraw = self:GetRedrawAt()

    if redraw > 0 and now >= redraw then
        self:SetRedrawAt(0)

        if self:Clip1() > 0 then
            local len = self:PlayAnim(ACT_VM_DRAW, 1.8)
            self:SetIdleAt(now + math.max(len, 0.15))
        else
            self:SetIdleAt(now + 0.3)
        end
    end

    local idle = self:GetIdleAt()
    if idle > 0 and now >= idle then
        self:SetIdleAt(0)
        self:PlayAnim(ACT_VM_IDLE, 1)
    end

    if SERVER and (self.NextBlockCheck or 0) <= now then
        self.NextBlockCheck = now + 0.5

        local S = Snow()
        self:SetBlocked(S ~= nil and S.Blocked(owner) == true)
    end
end

function SWEP:BallInHand()
    local thrown = self:GetThrownAt()
    local now = CurTime()

    if thrown > 0 and now < thrown + HIDE_AFTER then return true end
    if self:Clip1() <= 0 then return false end
    if self:GetRedrawAt() > 0 then return false end

    return true
end

if SERVER then return end

local GRENADE = "ValveBiped.Grenade_body"
local PIN = "ValveBiped.Pin"
local TINY = Vector(0.01, 0.01, 0.01)
local ONE = Vector(1, 1, 1)
local BALL_OFFSET = Vector(-0.15, 0.03, -0.64)
local WORLD_OFFSET = Vector(2, 0, 0)
local DEBUG_WHITE = Material("models/debug/debugwhite")

local function SnowMaterial()
    local S = Snow()
    if S and S.Material then return S.Material() end

    return DEBUG_WHITE
end

function SWEP:Ball()
    if IsValid(self.BallProp) then return self.BallProp end

    local cs = ClientsideModel(Cfg("BallModel", "models/hunter/misc/sphere025x025.mdl"), RENDERGROUP_OPAQUE)
    if not IsValid(cs) then return end

    cs:SetNoDraw(true)
    self.BallProp = cs

    return cs
end

local function DrawBall(cs, pos, ang, scale)
    local m = Matrix()
    m:Scale(Vector(scale, scale, scale))

    cs:EnableMatrix("RenderMultiply", m)
    cs:SetPos(pos)
    cs:SetAngles(ang)
    cs:SetupBones()

    render.MaterialOverride(SnowMaterial())
    cs:DrawModel()
    render.MaterialOverride()
end

function SWEP:SetGrenadeScale(vm, scale)
    if not IsValid(vm) or vm:GetModel() ~= self.ViewModel then return end

    for _, name in ipairs({ GRENADE, PIN }) do
        local bone = vm:LookupBone(name)
        if bone then vm:ManipulateBoneScale(bone, scale) end
    end
end

function SWEP:RestoreBones()
    local vm = ViewModelOf(self)
    if vm then self:SetGrenadeScale(vm, ONE) end
end

function SWEP:PreDrawViewModel(vm)
    self:SetGrenadeScale(vm, TINY)
    vm:InvalidateBoneCache()
end

function SWEP:PostDrawViewModel(vm)
    if not IsValid(vm) then return end

    local bone = vm:LookupBone(GRENADE)
    local matrix = bone and vm:GetBoneMatrix(bone)

    self:SetGrenadeScale(vm, ONE)

    if not matrix or not self:BallInHand() then return end

    local cs = self:Ball()
    if not cs then return end

    local fwd = matrix:GetForward()
    local left = -matrix:GetRight()
    local up = matrix:GetUp()
    fwd:Normalize()
    left:Normalize()
    up:Normalize()

    local pos = matrix:GetTranslation() + fwd * BALL_OFFSET.x + left * BALL_OFFSET.y + up * BALL_OFFSET.z

    DrawBall(cs, pos, angle_zero, Cfg("HandScale", 0.42))
end

function SWEP:DrawWorldModel()
    local owner = self:GetOwner()
    local cs = self:Ball()
    if not cs then return end

    local scale = Cfg("BallScale", 0.55)

    if not IsValid(owner) then
        DrawBall(cs, self:GetPos(), self:GetAngles(), scale)
        return
    end

    if not self:BallInHand() then return end

    local pos, ang
    local att = owner:LookupAttachment("anim_attachment_RH")
    local data = att and att > 0 and owner:GetAttachment(att)

    if data then
        pos, ang = LocalToWorld(WORLD_OFFSET, angle_zero, data.Pos, data.Ang)
    else
        local bone = owner:LookupBone("ValveBiped.Bip01_R_Hand")
        if not bone then return end
        pos, ang = owner:GetBonePosition(bone)
        if not pos then return end
        pos = pos + ang:Forward() * 4
    end

    DrawBall(cs, pos, ang, scale * 0.9)
end

function SWEP:DrawWorldModelTranslucent()
end

function SWEP:DrawHUD()
    if self:Clip1() > 0 and not self:GetBlocked() then return end

    local ss = ScrH() / 1080
    local font = MutinyHUD and MutinyHUD.Font and MutinyHUD.Font(15, ss) or "DermaDefault"
    local text = self:GetBlocked() and "Snowballs are put away in here" or "Out of snowballs"

    draw.SimpleText(text, font, ScrW() * 0.5 + 1, ScrH() * 0.5 + 41 * ss, Color(0, 0, 0, 180), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    draw.SimpleText(text, font, ScrW() * 0.5, ScrH() * 0.5 + 40 * ss, Color(166, 171, 176), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

function SWEP:OnRemove()
    self:RestoreBones()

    if IsValid(self.BallProp) then
        self.BallProp:Remove()
        self.BallProp = nil
    end
end

