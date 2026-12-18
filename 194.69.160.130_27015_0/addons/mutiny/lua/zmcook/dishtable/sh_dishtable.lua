-- oink.industries
-- lua source: addons/mutiny/lua/zmcook/dishtable/sh_dishtable.lua

zmc = zmc or {}
zmc.Dishtable = zmc.Dishtable or {}

function zmc.Dishtable.GetMissingIngredients(Dishtable)
    local DishData = zmc.Dish.GetData(Dishtable:GetDishID())
    if DishData == nil then return {} end
    local temp = {}
    for k,v in pairs(DishData.items) do
        table.insert(temp,v.uniqueid)
    end
    for k,v in pairs(zmc.Inventory.Get(Dishtable)) do
        table.RemoveByValue(temp,v.itm)
    end
    local missing = {}
    for k,v in pairs(temp) do
        table.insert(missing,{itm = v})
    end
    return missing
end


