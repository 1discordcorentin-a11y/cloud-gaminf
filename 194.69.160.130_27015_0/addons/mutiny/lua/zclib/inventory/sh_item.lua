-- oink.industries
-- lua source: addons/mutiny/lua/zclib/inventory/sh_item.lua
zclib = zclib or {}
zclib.ItemDefinition = zclib.ItemDefinition or {}
zclib.ItemDefinition.List = zclib.ItemDefinition.List or {}

function zclib.ItemDefinition.Register(data)

    zclib.ItemDefinition.List[data.Class] = data

end

function zclib.ItemDefinition.Get(class)
    return zclib.ItemDefinition.List[class]
end

function zclib.ItemDefinition.IsAllowed(class)
    return zclib.ItemDefinition.List[class] ~= nil
end

function zclib.ItemDefinition.GetModel(Class,SlotData)
    local dat = zclib.ItemDefinition.Get(Class)
    if dat == nil then
        return SlotData.Model or "error.mdl"
    end
    return dat.Model or SlotData.Model or "error.mdl"
end

function zclib.ItemDefinition.GetSkin(Class,SlotData)
    local dat = zclib.ItemDefinition.Get(Class)
    if dat == nil then
        return SlotData.Skin or 0
    end
    return dat.Skin or SlotData.Skin or 0
end

function zclib.ItemDefinition.GetBodyGroups(Class,SlotData)
    local dat = zclib.ItemDefinition.Get(Class)
    if dat == nil then
        return SlotData.BodyG or {}
    end
    return dat.BodyG or SlotData.BodyG or {}
end

function zclib.ItemDefinition.GetColor(Class,SlotData)
    local dat = zclib.ItemDefinition.Get(Class)
    if dat == nil then
        return SlotData.Color or color_white
    end
    return dat.Color or SlotData.Color or color_white
end

function zclib.ItemDefinition.GetMaterial(Class,SlotData)
    local dat = zclib.ItemDefinition.Get(Class)
    if dat == nil then
        return SlotData.Material or ""
    end
    return dat.Material or SlotData.Material or ""
end

function zclib.ItemDefinition.GetName(Class,SlotData)
    if zclib.config.PredefinedNames[Class] then return zclib.config.PredefinedNames[Class] end

    if SlotData and SlotData.Name then
        return SlotData.Name
    end

    local DefinitionData = zclib.ItemDefinition.Get(Class)
    if DefinitionData and DefinitionData.Name then

        return isfunction(DefinitionData.Name) and DefinitionData.Name(SlotData) or DefinitionData.Name
    end

    return Class
end

function zclib.ItemDefinition.GetAmount(Class,SlotData)
    local DefinitionData = zclib.ItemDefinition.Get(Class)
    if DefinitionData and DefinitionData.GetAmount then return DefinitionData.GetAmount(SlotData) end
    return 1
end

function zclib.ItemDefinition.GetData(Class,SlotData)
    local DefinitionData = zclib.ItemDefinition.Get(Class)
    if DefinitionData and DefinitionData.GetData then return DefinitionData.GetData(SlotData) end
    return {}
end

function zclib.ItemDefinition.SetData(ent,SlotData)
    local DefinitionData = zclib.ItemDefinition.Get(ent:GetClass())
    if DefinitionData and DefinitionData.SetData then return DefinitionData.SetData(SlotData,ent) end
    return {}
end

function zclib.ItemDefinition.GetStackLimit(Class,SlotData)
    local DefinitionData = zclib.ItemDefinition.Get(Class)
    if DefinitionData and DefinitionData.GetStackLimit then return DefinitionData.GetStackLimit(SlotData) end
end

function zclib.ItemDefinition.GetUniqueID(Class,SlotData)
    local DefinitionData = zclib.ItemDefinition.Get(Class)
    if DefinitionData and DefinitionData.GetUniqueID then
        return DefinitionData.GetUniqueID(SlotData)
    end
end

function zclib.ItemDefinition.Compare(ItemData01, ItemData02)
    if ItemData01.Class ~= ItemData02.Class then return false end
    if zclib.ItemDefinition.GetUniqueID(ItemData01.Class, ItemData01) ~= zclib.ItemDefinition.GetUniqueID(ItemData02.Class, ItemData02) then return false end
    return true
end

function zclib.ItemDefinition.GetPrice(class,SlotData)

    local DefinitionData = zclib.ItemDefinition.Get(class)
    if DefinitionData and DefinitionData.Price then

        return isfunction(DefinitionData.Price) and DefinitionData.Price(SlotData) or DefinitionData.Price
    end

    return SlotData.Price or 10
end

function zclib.ItemDefinition.IsObject(Class)
    local DefinitionData = zclib.ItemDefinition.Get(Class)

    if zclib.ItemDefinition.IsWeapon(Class) then return true end

    if DefinitionData == nil then return true end

    return DefinitionData.IsObject == true
end

function zclib.ItemDefinition.IsWeapon(Class,SlotData)
    local DefinitionData = zclib.ItemDefinition.Get(Class)
    if DefinitionData and DefinitionData.IsWeapon ~= nil then return DefinitionData.IsWeapon end
    if SlotData then return SlotData.IsWeapon == true end
    return false
end

