-- oink.industries
-- lua source: addons/mutiny/lua/entities/zgw_goldwasher/shared.lua
ENT.Type = "anim"
ENT.Base = "base_anim"
ENT.AutomaticFrameAdvance = true
ENT.Model = "models/zerochain/props_goldwash/zgw_goldwasher01.mdl"
ENT.Spawnable = true
ENT.AdminSpawnable = false
ENT.PrintName = "GoldWasher"
ENT.Category = "Zeros GoldWasher"
ENT.RenderGroup = RENDERGROUP_OPAQUE

function ENT:SetupDataTables()

    self:NetworkVar("Bool", 1, "HasWater")

    self:NetworkVar("Int", 1, "Dirt")

    self:NetworkVar("Int",2, "GoldRatio")

    self:NetworkVar("Bool", 2, "HasExtension")

    self:NetworkVar("Int", 3, "MaxDirt")

    if (SERVER) then
        self:SetHasWater(false)
        self:SetDirt(0)
        self:SetGoldRatio(0)
        self:SetMaxDirt(zgw.config.GoldWasher.MaxDirt)
        self:SetHasExtension(false)
    end
end

local function InField(lp,minLeft,maxLeft,minUp,maxUp,minDepth,maxDepth)
    if lp.x > minLeft and lp.x < maxLeft and lp.z > minUp and lp.z < maxUp and lp.y > minDepth  and lp.y < maxDepth then
        return true
    else
        return false
    end
end

function ENT:OnWaterButton(ply)
    local trace = ply:GetEyeTrace()
    local lp = self:WorldToLocal(trace.HitPos)
    return InField(lp,20,28,16,23,-15,-14)
end

function ENT:OnUpgradeButton(ply)
    local trace = ply:GetEyeTrace()
    local lp = self:WorldToLocal(trace.HitPos)
    return InField(lp,-10,-8,47.5,53,-7,7)
end

