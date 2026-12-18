-- oink.industries
-- lua source: addons/mutiny/lua/inventory/configuration/items/variant_weapon.lua
local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local ITEM = XeninInventory:CreateItemV2()
ITEM.MaxStack = 1

ITEM:SetDescription(function(self, item, ent)
    local wep = weapons.Get(item.ent)
    if not wep then return "Unknown weapon" end

    local tbl = {}
    local data = item.data or {}
    local rarityName = data.variantRarity or "Common"
    tbl[#tbl + 1] = rarityName .. " Variant"
    tbl[#tbl + 1] = ""

    local boosts = data.variantBoosts
    if boosts then
        for _, stat in ipairs({"damage", "rpm", "accuracy", "mag", "recoil"}) do
            local val = boosts[stat]
            if val then
                local pct = math.Round((val - 1) * 100)
                local prefix = pct >= 0 and "+" or ""
                local labels = {damage = "Damage", rpm = "RPM", accuracy = "Accuracy", mag = "Mag Size", recoil = "Recoil"}
                tbl[#tbl + 1] = labels[stat] .. ": " .. prefix .. pct .. "%"
            end
        end
    end

    tbl[#tbl + 1] = ""
    tbl[#tbl + 1] = "Temporary Variant"

    return tbl
end)

function ITEM:GetName(tbl)
    local wep = weapons.Get(tbl.ent)
    local name = wep and wep.PrintName or tbl.ent
    local data = tbl.data or {}
    local rarityName = data.variantRarity or "Common"
    return rarityName .. " " .. name
end

ITEM:AddEquip(function(self, ply, tbl)
    if CLIENT then return true end

    local ent = tbl.ent
    local wep = ply:Give(ent, true)
    ply:SelectWeapon(ent)

    if IsValid(wep) then
        local data = tbl.data or {}
        local clip1 = data.Clip1
        local clip2 = data.Clip2

        if clip1 and clip1 ~= -1 then
            wep:SetClip1(clip1)
        end
        if clip2 and clip2 ~= -1 then
            wep:SetClip2(clip2)
        end

        local boosts = data.variantBoosts
        if boosts and EliteShelves and EliteShelves.Variants then
            EliteShelves.Variants.ApplyBoosts(wep, boosts)
        end

        wep.isVariantWeapon = true
        wep.variantRarity = data.variantRarity
        wep.variantBoosts = boosts

        local rarityInfo = EliteShelves and EliteShelves.Variants and EliteShelves.Variants.RarityByName[data.variantRarity]
        if rarityInfo then
            net.Start("EliteShelves_VariantHUD")
            net.WriteString(ent)
            net.WriteString(data.variantRarity)
            net.WriteUInt(rarityInfo.color.r, 8)
            net.WriteUInt(rarityInfo.color.g, 8)
            net.WriteUInt(rarityInfo.color.b, 8)
            net.Send(ply)
        end
    end

    return true
end, function(self, ply, slot)
    local ent = slot.ent
    local name = self:GetName(slot)
    return not ply:HasWeapon(ent), "You already have a(n) " .. name .. " equipped"
end)

ITEM:AddDrop(function(self, ply, ent, tbl, tr)
    local mdl = self:GetModel(tbl.ent)
    ent:SetModel(mdl)
    ent:SetWeaponClass(tbl.ent)
    ent.clip1 = tbl.data.Clip1
    ent.clip2 = tbl.data.Clip2
end)

ITEM:AddDrop(function(self, ply, ent, tbl, tr, amt)
    local mdl = self:GetModel(tbl.ent)
    ent:SetModel(mdl)
    ent:SetWeaponClass(tbl.ent)
    ent:Setamount(amt or 1)
    ent.clip1 = tbl.data.Clip1
    ent.clip2 = tbl.data.Clip2
end, ITEM.DROP_ALL)

function ITEM:GetData(ent)
    return {
        Clip1 = ent.clip1,
        Clip2 = ent.clip2
    }
end

function ITEM:GetEntityClass(ent)
    return ent:GetWeaponClass()
end

function ITEM:GetEntityAmount(ent)
    return ent:Getamount()
end

function ITEM:CanStack(newItem, invItem)
    return false
end

ITEM:AddAction("View Stats", 0, function() end, function() return true end)

ITEM:Register("variant_weapon")

