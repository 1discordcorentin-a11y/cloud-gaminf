-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/sh_present_carry.lua
local SWEP = {
    Base = "weapon_base",
    PrintName = "Christmas Present",
    Category = "MUTINY",
    Spawnable = false,
    DisableDuplicator = true,
    DoNotDuplicate = true,
    ViewModel = "models/weapons/c_arms.mdl",
    WorldModel = "",
    ViewModelFOV = 54,
    UseHands = true,
    DrawAmmo = false,
    DrawCrosshair = false,
    AutoSwitchTo = false,
    AutoSwitchFrom = false,
    Primary = { ClipSize = -1, DefaultClip = -1, Automatic = false, Ammo = "none" },
    Secondary = { ClipSize = -1, DefaultClip = -1, Automatic = false, Ammo = "none" },
}

function SWEP:SetupDataTables()
    self:NetworkVar("Entity", 0, "FirstPresent")
    self:NetworkVar("Entity", 1, "SecondPresent")
end

function SWEP:Initialize()
    self:SetHoldType("slam")
end

function SWEP:Deploy()
    local owner = self:GetOwner()
    local vm = IsValid(owner) and owner:GetViewModel()
    if IsValid(vm) then
        local seq = vm:LookupSequence("fists_idle_01")
        if seq >= 0 then vm:SendViewModelMatchingSequence(seq) end
    end
    self:SetNextPrimaryFire(CurTime() + 0.3)
    return true
end

function SWEP:PrimaryAttack()
    if SERVER then MutinyXmas.DropPresents(self:GetOwner(), nil, "manual") end
end

function SWEP:SecondaryAttack() end
function SWEP:Reload() end
function SWEP:DrawWorldModel() end
function SWEP:DrawWorldModelTranslucent() end
function SWEP:ShouldDropOnDie() return false end
function SWEP:OnDrop() if SERVER then self:Remove() end end

if CLIENT then
    local function drawGift(self, key, ent, centre, ang, width)
        if not IsValid(ent) then return 0 end
        local path = ent:GetModel()
        if not path or not util.IsValidModel(path) then path = MutinyXmas.Config.Presents.FallbackModel end
        local model = self[key]
        if not IsValid(model) or model:GetModel() ~= path then
            if IsValid(model) then model:Remove() end
            model = ClientsideModel(path, RENDERGROUP_OPAQUE)
            if not IsValid(model) then return 0 end
            model:SetNoDraw(true)
            self[key] = model
            local lo, hi = model:GetModelBounds()
            local scale = width / math.max(hi.x - lo.x, hi.y - lo.y, 1)
            model:SetModelScale(scale, 0)
            model.GiftCentre = (lo + hi) * (scale * 0.5)
            model.GiftHeight = (hi.z - lo.z) * scale
        end
        local offset = model.GiftCentre * 1
        offset:Rotate(ang)
        model:SetPos(centre - offset)
        model:SetAngles(ang)
        model:SetupBones()
        local col = ent:GetColor()
        local r, g, b = render.GetColorModulation()
        render.SetColorModulation(r * col.r / 255, g * col.g / 255, b * col.b / 255)
        model:DrawModel()
        render.SetColorModulation(r, g, b)
        return model.GiftHeight
    end

    function SWEP:PostDrawViewModel(vm)
        local ang = EyeAngles()
        local pos = EyePos() + ang:Forward() * 18 - ang:Up() * 7
        local l = vm:LookupBone("ValveBiped.Bip01_L_Hand")
        local r = vm:LookupBone("ValveBiped.Bip01_R_Hand")
        local left, right = l and vm:GetBoneMatrix(l), r and vm:GetBoneMatrix(r)
        if left and right then
            pos = (left:GetTranslation() + right:GetTranslation()) * 0.5 + ang:Forward() * 3
        end
        local facing = Angle(ang.p, ang.y + 12, ang.r)
        local height = drawGift(self, "LowerGift", self:GetFirstPresent(), pos, facing, 11)
        drawGift(self, "UpperGift", self:GetSecondPresent(), pos + ang:Up() * (height * 0.75), facing, 8)
    end

    function SWEP:OnRemove()
        if IsValid(self.LowerGift) then self.LowerGift:Remove() end
        if IsValid(self.UpperGift) then self.UpperGift:Remove() end
    end
end

weapons.Register(SWEP, "weapon_mutiny_xmas_present")

