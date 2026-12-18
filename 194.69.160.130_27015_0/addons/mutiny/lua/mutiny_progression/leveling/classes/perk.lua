-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/leveling/classes/perk.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

Leveling.Perks = Leveling.Perks or {}

local Perk = {
    __tostring = function(self)
        return "Perk[" .. self.__id .. "]"
    end,
    __id = "",
    __name = "",
    __description = "",
    __icon = "",
    __maxLevel = 1,
    __valuePerLevel = 1,
    __category = "",
    __color = Color(255, 255, 255),
    __unlock = 1,
    __step = 1,

    GetID = function(self)
        return self.__id
    end,

    GetName = function(self)
        return self.__name
    end,

    GetDescription = function(self)
        return self.__description
    end,

    GetIcon = function(self)
        return self.__icon
    end,

    GetMaxLevel = function(self)
        return self.__maxLevel
    end,

    GetValuePerLevel = function(self)
        return self.__valuePerLevel
    end,

    GetCategory = function(self)
        return self.__category
    end,

    GetColor = function(self)
        return self.__color
    end,

    GetTier = function(self)
        return self.__tier
    end,

    IsSignature = function(self)
        return self.__kind == "signature"
    end,

    IsLegacy = function(self)
        return self.__kind == "legacy"
    end,

    IsPick = function(self)
        return self.__kind ~= nil
    end,

    GetRequiredLevel = function(self, rank)
        return self.__unlock + self.__step * (rank - 1)
    end,

    GetRankAtLevel = function(self, level)
        if level < self.__unlock then return 0 end
        return math.min(self.__maxLevel, math.floor((level - self.__unlock) / self.__step) + 1)
    end,

    GetEffect = function(self, rank)
        if self.__effect then return self.__effect(rank) end
        return self.__description
    end,

    GetCost = function(self, level)
        if self.__cost then return self.__cost end
        local baseCost = Leveling.Config.BasePerkCost
        local perTier = Leveling.Config.PerkCostPerTier
        return baseCost + (perTier * (level - 1))
    end,

    GetTotalValue = function(self, level)
        return level * self.__valuePerLevel
    end,

    Upgrade = function(self, ply)
        if CLIENT then
            Leveling:UpgradePerk(self.__id)
        else
            ply:UpgradePerk(self.__id)
        end
    end
}

Perk.__index = Perk

function Perk:New(data)
    local perk = setmetatable({}, Perk)

    perk.__id = data.ID
    perk.__name = data.Name
    perk.__description = data.Description
    perk.__icon = data.Icon or "bCYl046"
    perk.__maxLevel = data.MaxLevel or 1
    perk.__valuePerLevel = data.ValuePerLevel or 1
    perk.__category = data.Category or "Other"
    perk.__color = data.Color or Color(255, 255, 255)
    perk.__unlock = data.Unlock or 1
    perk.__step = data.Step or 1
    perk.__effect = data.Effect
    perk.__kind = data.Kind
    perk.__tier = data.Tier
    perk.__cost = data.Cost

    return perk
end

function Leveling:NewPerk(data)
    local perk = Perk:New(data)
    return perk
end

function Leveling:GetPerk(id)
    return self.Perks[id]
end

function Leveling:GetAllPerks()
    return self.Perks
end

function Leveling:InitializePerks()
    table.Empty(Leveling.Perks)
    for _, perkData in ipairs(Leveling.PerkConfig.Perks) do
        local perk = Leveling:NewPerk(perkData)
        Leveling.Perks[perk:GetID()] = perk
    end
end

Leveling:InitializePerks()

