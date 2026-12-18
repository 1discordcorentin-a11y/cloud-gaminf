-- oink.industries
-- lua source: addons/mutiny/lua/inventory/configuration/items/bp_pill_bottle.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local ITEM = XeninInventory:CreateItemV2()
ITEM:SetMaxStack(1)
ITEM:SetModel("models/blues_pharm/pill_bottle.mdl")
ITEM:SetDescription("A bottle of pharmaceutical pills.")

ITEM:AddDrop(function(self, ply, ent, tbl, tr)
    local data = tbl.data
    ent:SetRecipeID(data.RecipeID)
    ent:SetUsesLeft(data.UsesLeft)
end)

function ITEM:GetData(ent)
    return {
        RecipeID = ent:GetRecipeID(),
        UsesLeft = ent:GetUsesLeft()
    }
end

function ITEM:GetName(item)
    local ent = isentity(item)

    local recipeID = ent and item:GetRecipeID() or item.data.RecipeID
    local usesLeft = ent and item:GetUsesLeft() or item.data.UsesLeft

    return BLUES_PHARMA.Medicines[recipeID].name .. " (" .. usesLeft .. " uses)"
end

function ITEM:GetCameraModifiers(tbl)
    return {
        FOV = 40,
        X = 0,
        Y = 0,
        Z = 25,
        Angles = Angle(0, -180, 0),
        Pos = Vector(0, 0, 0)
    }
end

function ITEM:GetClientsideModel(tbl, mdlPanel)

end

ITEM:Register("bp_pill_bottle")
