-- oink.industries
-- lua source: addons/mutiny/lua/zmcook/dish/sh_dish.lua

zmc = zmc or {}
zmc.Dish = zmc.Dish or {}

zmc.Dish.Structure = {
    uniqueid = "47247wwhf",
    name = "Cooked Ham",
    mdl = "models/props_borealis/bluebarrel001.mdl",
    items = {
        [1] = {
            uniqueid = "dgsdgs",
            lpos = vector_origin,
            lang = angle_zero
        }
    }
}

zmc.config.Dishs_ListID = zmc.config.Dishs_ListID or {}
file.CreateDir( "zmc" )

function zmc.Dish.LoadModule(data)
    table.insert(zmc.Modules.Append.Dishs,data)
end

timer.Simple(0,function()
    zclib.Data.Setup("zmc_dish_config", "[Zero´s MasterCook]", "zmc/dish_config.txt",function()
        return zmc.config.Dishs
    end, function(data)

        zmc.config.Dishs = table.Copy(data)
    end, function()

    end, function(data)

        zmc.config.Dishs = table.Copy(data)
    end, function(list)

        zmc.config.Dishs_ListID = table.Copy(list)
    end)
end)

function zmc.Dish.GetUniqueID(id)
    local dat = zmc.Dish.GetData(id)
    if dat == nil then return false end
    return tostring(dat.uniqueid)
end

function zmc.Dish.GetListID(UniqueID)
    return zmc.config.Dishs_ListID[UniqueID]
end

function zmc.Dish.GetData(UniqueID)
    if UniqueID == nil then return end

    if isnumber(UniqueID) and zmc.config.Dishs[UniqueID] then
        return zmc.config.Dishs[UniqueID]
    end

    local id = zmc.Dish.GetListID(tostring(UniqueID))
    if id and zmc.config.Dishs[id] then
        return zmc.config.Dishs[id]
    end
end

function zmc.Dish.GetHealth(Dish)
    local Health, Health_Cap
    local Cap_Count = 0
    local DishData = zmc.Dish.GetData(Dish:GetDishID())
    if DishData == nil then return end

    for k, v in pairs(DishData.items) do
        if v and v.uniqueid then
            local itemData = zmc.Item.GetData(v.uniqueid)

            if itemData and itemData.edible and itemData.edible.health then
                Health = (Health or 0) + itemData.edible.health
                Health_Cap = (Health_Cap or 0) + itemData.edible.health_cap
                Cap_Count = (Cap_Count or 0) + 1
            end
        end
    end

    if Health_Cap and Cap_Count then
        Health_Cap = Health_Cap / Cap_Count
    end

    return Health, Health_Cap
end

function zmc.Dish.GetPrice(DishID)
    local Money = 0
    local DishData = zmc.Dish.GetData(DishID)
    if DishData == nil then return end

    if DishData.price and DishData.price > 0 then return DishData.price end

    for k, v in pairs(DishData.items) do
        if v and v.uniqueid then
            local itemData = zmc.Item.GetData(v.uniqueid)

            if itemData and itemData.sell and itemData.sell.price then
                Money = Money + itemData.sell.price
            end
        end
    end

    return Money
end

function zmc.Dish.GetOrderTime(DishID)
    local Time = 60
    local DishData = zmc.Dish.GetData(DishID)

    if DishData and DishData.time then
        Time = DishData.time
    end

    return Time
end

function zmc.Dish.GetName(DishID)
    local DishData = zmc.Dish.GetData(DishID)
    if DishData and DishData.name then

		if zmc.language[ DishData.name ] then return zmc.language[ DishData.name ] end

        return DishData.name
    else
        return "Unkown"
    end
end

