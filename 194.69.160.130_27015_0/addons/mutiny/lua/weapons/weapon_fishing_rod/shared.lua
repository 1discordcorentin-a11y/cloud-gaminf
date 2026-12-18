-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_fishing_rod/shared.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs

local PlyGetViewModel = PlyMeta.GetViewModel
local PlyLookupBone = PlyMeta.LookupBone
local PlyGetBonePosition = PlyMeta.GetBonePosition
local EntGetOwner = EntMeta.GetOwner
local EntGetPos = EntMeta.GetPos
local EntSetRenderOrigin = EntMeta.SetRenderOrigin
local EntSetRenderAngles = EntMeta.SetRenderAngles
local EntSetupBones = EntMeta.SetupBones
local EntDrawModel = EntMeta.DrawModel
local EntGetBoneMatrix = EntMeta.GetBoneMatrix
local EntLookupBone = EntMeta.LookupBone

SWEP.PrintName = "Fishing Rod"
SWEP.Author = ""
SWEP.Purpose = ""
SWEP.Category = "Fishing"

SWEP.Spawnable = true
SWEP.AdminOnly = false

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

SWEP.Weight = 5
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false

SWEP.Slot = 1
SWEP.SlotPos = 1
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true

SWEP.ViewModel = "models/fishing/pole.mdl"
SWEP.WorldModel = "models/fishing/pole.mdl"
SWEP.UseHands = false

SWEP.HoldType = "revolver"

SWEP.ViewModelFlip = false
SWEP.ViewModelFOV = 54

function SWEP:GetBoneOrientation(basetab, tab, ent, bone_override)
    local bone, pos, ang
    if (tab.rel and tab.rel != "") then
        local v = basetab[tab.rel]
        if (!v) then return end
        pos, ang = self:GetBoneOrientation(basetab, v, ent)
        if (!pos) then return end
        pos = pos + ang:Forward() * v.pos.x + ang:Right() * v.pos.y + ang:Up() * v.pos.z
        if (v.angle) then
            ang:RotateAroundAxis(ang:Up(), v.angle.y)
            ang:RotateAroundAxis(ang:Right(), v.angle.p)
            ang:RotateAroundAxis(ang:Forward(), v.angle.r)
        end
    else
        bone = ent:LookupBone(bone_override or tab.bone)
        if (!bone) then return end
        pos, ang = Vector(0,0,0), Angle(0,0,0)
        local m = ent:GetBoneMatrix(bone)
        if (m) then
            pos, ang = m:GetTranslation(), m:GetAngles()
        end
    end
    return pos, ang
end

function SWEP:DrawWorldModel()
    local owner = self:GetOwner()
    if IsValid(owner) then
        local bone = owner:LookupBone("ValveBiped.Bip01_R_Hand")
        if bone then
            local pos, ang = owner:GetBonePosition(bone)
            if pos and ang then
                ang:RotateAroundAxis(ang:Right(), -55)
                pos = pos - ang:Forward()*6.5 + ang:Up()*1.275 + ang:Right()*1.5

                self:SetRenderOrigin(pos)
                self:SetRenderAngles(ang)
                self:SetupBones()
                self:DrawModel()
                self:SetRenderOrigin()
                self:SetRenderAngles()
                return
            end
        end
    end

    self:DrawModel()
end

function SWEP:Initialize()
    self:SetHoldType(self.HoldType)
    self.NextNotification = 0
    self.NextBaitMenu = 0
    self.BaitMenuOpen = false

    if SERVER then
        self.ActiveBobber = nil
        self.FishingStartTime = 0
        self.TargetFish = nil
        self.CurrentFish = {}
        self.HasNotifiedCast = false
        self.HookedFish = nil

        self.NextRealFishSpawn = 0
        self.NextFakeFishSpawn = 0
        self.MaxFishActive = 6

        self.CastPosition = nil
        self.MaxFishingDistance = 2500
        self.NextDistanceCheck = 0
    end
end

function SWEP:SetupDataTables()
    self:NetworkVar("Bool", 0, "Fishing")
    self:NetworkVar("Entity", 0, "Bobber")
    self:NetworkVar("Bool", 1, "FishHooked")
end

function SWEP:Deploy()
    self:SetHoldType(self.HoldType)

    if CLIENT then
        local vm = self:GetOwner():GetViewModel()
        if IsValid(vm) then
            vm:SendViewModelMatchingSequence(vm:LookupSequence("idle"))
        end
    end

    return true
end

function SWEP:Holster()
    if SERVER then
        self:CleanupFishing()
    end
    return true
end

function SWEP:OnRemove()
    if SERVER then
        self:CleanupFishing()
    end
end

function SWEP:Reload()
    if not self.NextReload then self.NextReload = 0 end
    if self.NextReload > CurTime() then return end

    if CLIENT then
        net.Start("Fishing:OpenMenu")
        net.SendToServer()
    end

    self.NextReload = CurTime() + 1
end

function IsLookingAtWater(trace)
    if not trace or not trace.Hit then return false end

    local waterMaterials = {
        [MAT_SLOSH] = true,
        [83] = true,
    }

    if trace.MatType and waterMaterials[trace.MatType] then
        return true
    end

    if IsValid(trace.Entity) then
        local class = trace.Entity:GetClass()
        if class == "func_water_analog" or class == "func_water" then
            return true
        end
    end

    local textureName = trace.HitTexture
    if textureName then
        textureName = string.lower(textureName)
        if string.find(textureName, "water") or
           string.find(textureName, "lake") or
           string.find(textureName, "ocean") or
           string.find(textureName, "river") then
            return true
        end
    end

    if trace.HitPos.z < trace.StartPos.z - 50 and trace.HitNormal.z > 0.7 then
        local contents = util.PointContents(trace.HitPos + Vector(0, 0, 10))
        if bit.band(contents, CONTENTS_WATER) ~= 0 then
            return true
        end
    end

    local waterTrace = util.TraceLine({
        start = trace.HitPos + Vector(0, 0, 200),
        endpos = trace.HitPos,
        mask = MASK_WATER
    })
    if waterTrace.Hit then
        return true
    end

    return false
end

function IsPositionInWater(pos)
    local contents = util.PointContents(pos)
    if bit.band(contents, CONTENTS_WATER) ~= 0 then
        return true
    end

    local waterTrace = util.TraceLine({
        start = pos + Vector(0, 0, 50),
        endpos = pos - Vector(0, 0, 50),
        filter = nil,
        mask = MASK_WATER
    })

    return waterTrace.Hit
end
