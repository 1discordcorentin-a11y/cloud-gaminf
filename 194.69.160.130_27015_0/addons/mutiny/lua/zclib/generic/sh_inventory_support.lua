-- oink.industries
-- lua source: addons/mutiny/lua/zclib/generic/sh_inventory_support.lua
zclib = zclib or {}
zclib.Inventory = zclib.Inventory or {}

if SERVER then

    function zclib.Inventory.Pickup(ply,ent,class)
        local success = false
        if XeninInventory then

            local inv = ply:XeninInventory()
            local amt = table.Count(inv:GetInventory())
            local slots = inv:GetSlots()
            if (amt >= slots) then return false end
            if ply:XeninInventory():Pickup(ent) == true then
                success = true
            end
        elseif idinv then
            local inv = ply:GetInventory()
            if inv then
                idinv.item:Create(ent, nil, function(item, id)
                    inv:addItem(id)
                end)
            end
        elseif BRICKS_SERVER then

            if IsValid(ent) then

                local inventoryTable = ply:GetInventory()
                if (table.Count(inventoryTable) >= BRICKS_SERVER.Func.GetInventorySlots(ply)) then
                    return
                end

                local itemData = BRICKS_SERVER.Func.GetEntTypeField(ent:GetClass(), "GetItemData")(ent)
                ply:BRS_InventoryAdd(itemData, 1)

                ent:Remove()
                success = true
            end
        elseif engine.ActiveGamemode() == "underdone" then
            ply:AddItem(class,1)
        end

        return success
    end
end

