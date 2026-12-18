-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/bricks_unboxing/sh_devconfig.lua
BRICKS_SERVER.DEVCONFIG.UnboxingFeaturedAmount = 3

BRICKS_SERVER.DEVCONFIG.UnboxingItemTypes = {
    ["Currency"] = {
        Name = "Currency",
        ReqInfo = {
            [1] = { "Currency", "table", "currencies" },
            [2] = { "Amount", "integer" }
        },
        UseMultiple = true,
        UseFunction = function( ply, reqInfo, amount )
            if( not BRICKS_SERVER.DEVCONFIG.Currencies[reqInfo[1]] ) then return end

            BRICKS_SERVER.DEVCONFIG.Currencies[reqInfo[1]].addFunction( ply, (reqInfo[2] or 0)*amount )

            return "Currency added from inventory!"
        end
    },
    ["Weapon"] = {
        Name = "Weapon",
        ReqInfo = {
            [1] = { "Weapon", "table", "weapons", function( itemTable )
                if( itemTable.ReqInfo and itemTable.ReqInfo[1] ) then
                    itemTable.Name = BRICKS_SERVER.Func.GetWeaponName( itemTable.ReqInfo[1] ) or itemTable.Name

                    local newModel = BRICKS_SERVER.Func.GetWeaponModel( itemTable.ReqInfo[1] )
                    if( newModel ) then
                        itemTable.Icon = nil
                        itemTable.Model = newModel
                    end

                    return itemTable
                end
            end }
        },
        UseFunction = function( ply, reqInfo )
            ply:Give( reqInfo[1] or "" )
            ply:SelectWeapon( reqInfo[1] or "" )

            return "Weapon equipped from inventory!"
        end
    },
    ["SpecialPermWeapon"] = {
        Name = "Special Permanent Weapon",
        TagName = "Special",
        ReqInfo = {
            [1] = { "Weapon", "table", "weapons", function( itemTable )
                if( itemTable.ReqInfo and itemTable.ReqInfo[1] ) then
                    itemTable.Name = BRICKS_SERVER.Func.GetWeaponName( itemTable.ReqInfo[1] ) or itemTable.Name

                    local newModel = BRICKS_SERVER.Func.GetWeaponModel( itemTable.ReqInfo[1] )
                    if( newModel ) then
                        itemTable.Icon = nil
                        itemTable.Model = newModel
                    end

                    return itemTable
                end
            end }
        },
        EquipFunction = function( ply, reqInfo )
            if( not BRICKS_SERVER.UNBOXING.LUACFG.TTT ) then
                local weaponClass = reqInfo[1] or ""
                ply:Give( weaponClass )
                ply:SelectWeapon( weaponClass )
                timer.Simple(.3 , function()
                    if not IsValid(ply) or weaponClass == "" then return end
                    local wep = ply:GetWeapon(weaponClass)
                    if(IsValid(wep)) then
                        wep.isPerma = true
                    end

                end)
            end

            return "Weapon equipped from inventory!"
        end,
        UnEquipFunction = function( ply, reqInfo )
            ply:StripWeapon( reqInfo[1] or "" )
            ply:RemoveRocketBoots()
            return "Weapon unequipped from inventory!"
        end
    },
    ["ConCommand"] = {
        Name = "Console Command",
        ReqInfo = {
            [1] = { "Command", "string" },
            [2] = { "Argument", "table", false, "Add Argument" }
        },
        UseFunction = function( ply, reqInfo )
            local arguments = {}
            for k, v in ipairs( reqInfo[2] or {} ) do
                arguments[k] = string.Replace( v, "{steamid64}", ply:SteamID64() )
                arguments[k] = string.Replace( arguments[k], "{steamid}", ply:SteamID() )
                arguments[k] = string.Replace( arguments[k], "{name}", ply:Nick() )
            end

            RunConsoleCommand( reqInfo[1] or "", unpack( arguments ) )

            return "Item used!"
        end
    },
    ["BoosterCard"] = {
        Name = "BoosterCard",
        ReqInfo = {},
        UseFunction = function( ply, itemconfig, cardKey )
            if (ply:IsBoosterCardActive(cardKey)) then
                local originalwep = itemconfig.wep
                ply:SetBoosterCard(cardKey,false)
                ply:StripWeapon(originalwep)

                if ply.Unboxing_PurgeEquipped == cardKey then
                    ply.Unboxing_PurgeEquipped = nil

                    net.Start("BRS_Unboxing_PurgeEquip")
                        net.WriteString( "" )
                    net.Send( ply )
                end

                return "Weapon un-equipped", true
            else
                local originalwep = itemconfig.wep
                local prevEquipped
                local plyInventory = ply:GetUnboxingInventory()

                for k, v in pairs( plyInventory ) do
                    if ( not string.StartWith( k, "BC_" ) ) then continue end

                    local itemKey = BRICKS_SERVER.UNBOXING.Func.GetItemIDFromGlobalKey(k)

                    local configItemTable = BRICKS_SERVER.CONFIG.UNBOXING.Items[itemKey]

                    if (not configItemTable) then continue end
                    if (configItemTable.Type ~= "BoosterCard") then continue end
                    if (k == cardKey) then continue end

                    if (configItemTable.wep == originalwep and ply:IsBoosterCardActive(k)) then
                        prevEquipped = k
                    end
                end

                if (prevEquipped) then
                    ply:StripWeapon(originalwep)
                    ply:SetBoosterCard(prevEquipped,false)
                end

                ply:SetBoosterCard(cardKey,true)
                local wep = ply:Give(originalwep)

                if (IsValid(wep)) then
                    wep.isPerma = true
                end

                return "Weapon equipped" , true
            end
        end,
        PurgeEquipFunction = function( ply, itemGlobalKey )

                if (not ply:IsBoosterCardActive(itemGlobalKey)) then
                    return "You need to equip this weapon before selecting it as a Purge Primary!"
                end

                ply.Unboxing_PurgeEquipped = wep
                ply.Unboxing_PurgeEquippedKey = itemGlobalKey
                net.Start("BRS_Unboxing_PurgeEquip")
                    net.WriteString( itemGlobalKey or "" )
                net.Send( ply )

                return "Weapon equipped as Purge Primary!"
            end,
        PurgeUnEquipFunction = function( ply, itemGlobalKey )
            ply.Unboxing_PurgeEquipped = nil
            ply.Unboxing_PurgeEquippedKey = nil
            net.Start("BRS_Unboxing_PurgeUnEquip")
            net.Send( ply )

            return "Weapon unequipped as Purge Primary!"
        end
    },
    ["StatKnife"] = {
        Name = "Stat Knife",
        ReqInfo = {
            [1] = { "Weapon", "table", "weapons", function( itemTable )
                if( itemTable.ReqInfo and itemTable.ReqInfo[1] ) then
                    itemTable.Name = BRICKS_SERVER.Func.GetWeaponName( itemTable.ReqInfo[1] ) or itemTable.Name
                    local newModel = BRICKS_SERVER.Func.GetWeaponModel( itemTable.ReqInfo[1] )
                    if( newModel ) then
                        itemTable.Icon = nil
                        itemTable.Model = newModel
                    end
                    return itemTable
                end
            end }
        },
        EquipFunction = function( ply, reqInfo, configItemTable )
            local class = (reqInfo and reqInfo[1]) or (configItemTable and configItemTable.wep_base) or ""
            if class == "" then
                return "Stat Knife missing weapon class!"
            end
            if( not BRICKS_SERVER.UNBOXING.LUACFG.TTT ) then
                ply:Give( class )
                ply:SelectWeapon( class )
            end
            timer.Simple(1, function()
                if not IsValid(ply) then return end
                ply:SendLua([[hook.Run("BRS.Hooks.FillUnboxingInventory")]])
            end)
            return "Stat Knife equipped from inventory!"
        end,
        UnEquipFunction = function( ply, reqInfo, configItemTable )
            local class = (reqInfo and reqInfo[1]) or (configItemTable and configItemTable.wep_base) or ""
            if class ~= "" then
                ply:StripWeapon( class )
            end
            if SERVER and BRICKS_SERVER.UNBOXING.StatKnives and BRICKS_SERVER.UNBOXING.StatKnives.RemoveStateExternal then
                BRICKS_SERVER.UNBOXING.StatKnives.RemoveStateExternal( ply )
            end
            timer.Simple(1, function()
                if not IsValid(ply) then return end
                ply:SendLua([[hook.Run("BRS.Hooks.FillUnboxingInventory")]])
            end)
            return "Stat Knife unequipped from inventory!"
        end
    },
    ["PermWeapon"] = {
        Name = "Permanent Weapon",
        ReqInfo = {
            [1] = { "Weapon", "table", "weapons", function( itemTable )
                if( itemTable.ReqInfo and itemTable.ReqInfo[1] ) then
                    itemTable.Name = BRICKS_SERVER.Func.GetWeaponName( itemTable.ReqInfo[1] ) or itemTable.Name

                    local newModel = BRICKS_SERVER.Func.GetWeaponModel( itemTable.ReqInfo[1] )
                    if( newModel ) then
                        itemTable.Icon = nil
                        itemTable.Model = newModel
                    end

                    return itemTable
                end
            end }
        },
        EquipFunction = function( ply, reqInfo )
            if( not BRICKS_SERVER.UNBOXING.LUACFG.TTT ) then
                ply:Give( reqInfo[1] or "" )
                ply:SelectWeapon( reqInfo[1] or "" )
            end

            timer.Simple(1, function()
                ply:SendLua([[hook.Run("BRS.Hooks.FillUnboxingInventory")]])
            end)

            return "Weapon equipped from inventory!"
        end,
        UnEquipFunction = function( ply, reqInfo )
            ply:StripWeapon( reqInfo[1] or "" )

            timer.Simple(1, function()
                ply:SendLua([[hook.Run("BRS.Hooks.FillUnboxingInventory")]])
            end)

            return "Weapon unequipped from inventory!"
        end,
        PurgeEquipFunction = function( ply, itemGlobalKey )
            ply.Unboxing_PurgeEquipped = itemGlobalKey

            net.Start("BRS_Unboxing_PurgeEquip")
                net.WriteString( itemGlobalKey or "" )
            net.Send( ply )

            return "Weapon equipped as Purge Primary!"
        end,
        PurgeUnEquipFunction = function( ply )
            ply.Unboxing_PurgeEquipped = nil

            net.Start("BRS_Unboxing_PurgeEquip")
                net.WriteString( "" )
            net.Send( ply )

            return "Weapon unequipped as Purge Primary!"
        end
    },
    ["PermPlayermodel"] = {
        Name = "Permanent Playermodel",
        TagName = "Permanent",
        ReqInfo = {
            [1] = { "Playermodel", "string" }
        },
        EquipFunction = function( ply, reqInfo )
            ply.BRS_UNBOXING_OLDMODEL = ply:GetModel()
            ply:SetModel( reqInfo[1] or "" )
            ply:SetupHands()

            return "Playermodel equipped from inventory!"
        end,
        UnEquipFunction = function( ply, reqInfo )
            local oldModel = ply.BRS_UNBOXING_OLDMODEL

            if( DarkRP ) then
                local darkRPModel = (RPExtraTeams[ply:Team()] or {}).model or {}
                oldModel = istable( darkRPModel ) and darkRPModel[1] or darkRPModel
            end

            if( oldModel ) then
                ply:SetModel( oldModel )
                ply:SetupHands()
            end

            return "Playermodel unequipped from inventory!"
        end
    },
    ["Entity"] = {
        Name = "Entity",
        ReqInfo = {
            [1] = { "Entity", "string" }
        },
        UseFunction = function( ply, reqInfo )
            local ent = ents.Create( reqInfo[1] )
            if( not IsValid( ent ) ) then return end
            ent:SetPos( ply:GetPos()+Vector( 0, 0, 30 )+(ply:GetForward()*30) )
            ent:Spawn()
            ent:DropToFloor()

            return "Entity spawned from inventory!"
        end
    },
    ["Accessory"] = {
        Name = "Accessory",
        ReqInfo = {
            [1] = { "ID", "string" },
        },
        AccEquipFunction = function( ply, reqInfo )
            local dequip = ply:SH_HasAccessoryEquipped( reqInfo[1] )
            SH_ACC:ChangeEquipment(ply, reqInfo[1], not dequip)
            timer.Simple(0.7, function()
                ply:SendLua([[hook.Run("BRS.Hooks.FillUnboxingInventory")]])
            end)
        end,
        GetAcc = function( reqInfo )
            local accInfo = SH_ACC:GetAccessory( reqInfo[1] )
            if( not accInfo ) then return end

            return accInfo
        end,
        ModelDisplay = function( panel, reqInfo )
            local accInfo = SH_ACC:GetAccessory( reqInfo[1] )
            if( not accInfo ) then return end

            local entity = panel
            if not IsEntity(entity) then
                entity = panel and (panel.GetEntity and panel:GetEntity() or panel.Entity)
            end
            if not IsValid(entity) then return end

            if( accInfo.skin ) then
                entity:SetSkin( accInfo.skin )
            end
        end
    },
    ["Pet"] = {
        Name = "Pet",
        ReqInfo = {
            [1] = { "ID", "string" },
        },
        PetEquipFunction = function( ply, reqInfo, ep )
            DPets:ChoosePet(ply, reqInfo[1], ep)
            timer.Simple(1, function()
                ply:SendLua([[hook.Run("BRS.Hooks.FillUnboxingInventory")]])
            end)
        end
    },
    ["GrowthPet"] = {
        Name = "GrowthPet",
        ReqInfo = {
            [1] = { "ID", "string" },
        },
        PetEquipFunction = function( ply, reqInfo, ep )
            DPets:ChoosePet(ply, reqInfo[1], ep)
            timer.Simple(1, function()
                if IsValid(ply) then ply:SendLua([[hook.Run("BRS.Hooks.FillUnboxingInventory")]]) end
            end)
        end
    },
    ["Storage"] = {
        Name = "Storage Unit",
        ReqInfo = {}
    }
}

if( BRICKS_SERVER.Func.IsSubModuleEnabled( "essentials", "boosters" ) ) then
    BRICKS_SERVER.DEVCONFIG.UnboxingItemTypes["Booster"] = {
        Name = "Booster",
        ReqInfo = {
            [1] = { "Booster", "table", "boosters" }
        },
        UseFunction = function( ply, reqInfo )
            ply:AddBooster( reqInfo[1] )

            return "Booster added to your inventory!"
        end
    }
end

if SH_EASYSKINS then
    BRICKS_SERVER.DEVCONFIG.UnboxingItemTypes["SprayCan"] = {
        Name = "Spray Can",
        ReqInfo = {
            [1] = { "Material", "table", "easySkinMaterials", function( itemTable )
                if itemTable.ReqInfo and itemTable.ReqInfo[1] then
                    local mat = SH_EASYSKINS.ResolveMaterial(itemTable.ReqInfo[1])
                    if mat then
                        itemTable.Name = mat.name .. " Spray Can"
                    end
                    return itemTable
                end
            end }
        },
        ModelDisplay = function( panel, reqInfo )
            if not reqInfo or not reqInfo[1] then return end

            local skinPath
            if isstring(reqInfo[1]) then
                skinPath = reqInfo[1]
            else
                local mat = SH_EASYSKINS.ResolveMaterial(reqInfo[1])
                if mat and mat.path then
                    skinPath = mat.path
                end
            end
            if not skinPath then return end

            if not file.Exists("materials/" .. skinPath, "GAME") then
                local searchName = string.match(skinPath, "([^/]+)%.vmt$") or ""
                local lowerSearch = string.gsub(string.lower(searchName), "[_%-]", "")
                if lowerSearch ~= "" then
                    local matList = SH_EASYSKINS.GetMaterialList()
                    local bestMatch = nil
                    local bestLen = 0
                    for i = 1, #matList do
                        local entryName = string.match(matList[i].path, "([^/]+)%.vmt$") or ""
                        local entryNorm = string.gsub(string.lower(entryName), "[_%-]", "")
                        if entryNorm == lowerSearch or string.find(entryNorm, lowerSearch, 1, true) then
                            skinPath = matList[i].path
                            bestMatch = nil
                            break
                        end
                        local prefixLen = 0
                        for c = 1, math.min(#lowerSearch, #entryNorm) do
                            if string.sub(lowerSearch, c, c) == string.sub(entryNorm, c, c) then
                                prefixLen = c
                            else
                                break
                            end
                        end
                        if prefixLen >= 4 and prefixLen > bestLen then
                            bestLen = prefixLen
                            bestMatch = matList[i].path
                        end
                    end
                    if bestMatch then
                        skinPath = bestMatch
                    end
                end
            end

            panel.Entity:SetBodygroup(1, 1)
            panel.Entity:SetSubMaterial(0, skinPath)
            panel.Entity:SetSubMaterial(1, skinPath)
        end,
        UseFunction = function( ply, reqInfo )
            return "Open your inventory and use the Spray Can on a weapon!"
        end
    }
end

BRICKS_SERVER.DEVCONFIG.UnboxingItemTypes["Crystal"] = {
    Name = "Crystal",
    ReqInfo = {
        [1] = { "Effect", "string" }
    },
    ModelDisplay = function( panel, reqInfo )
        if not CLIENT or not reqInfo or not reqInfo[1] or not BRS_CRYSTALS then return end
        local key = reqInfo[1]
        panel.Paint = function( s, w, h )
            BRS_CRYSTALS.PaintItem( s, key, w, h )
        end
    end,
    UseFunction = function( ply, reqInfo )
        return "Open your inventory and apply the Crystal to a weapon!"
    end
}

BRICKS_SERVER.DEVCONFIG.UnboxingItemTypes["Charm"] = {
    Name = "Charm",
    ReqInfo = {
        [1] = { "Charm", "table", function( itemTable )
            local choices = {}
            if BRS_CHARMS and BRS_CHARMS.Catalogue then
                for k, v in pairs( BRS_CHARMS.Catalogue ) do
                    choices[k] = v.Name
                end
            end
            return choices
        end, function( itemTable )
            if itemTable.ReqInfo and itemTable.ReqInfo[1] then
                local charm = BRS_CHARMS and BRS_CHARMS.Get( itemTable.ReqInfo[1] )
                if charm then
                    itemTable.Name  = charm.Name .. " Charm"
                    itemTable.Model = charm.Model
                end
                return itemTable
            end
        end }
    },
    ModelDisplay = function( panel, reqInfo )
        if not reqInfo or not reqInfo[1] then return end
        local charm = BRS_CHARMS and BRS_CHARMS.Get( reqInfo[1] )
        if not charm or not panel.Entity or not IsValid( panel.Entity ) then return end
        panel.Entity:SetModel( charm.Model )
    end,
    UseFunction = function( ply, reqInfo )
        return "Open your inventory and use the Charm on a booster card weapon!"
    end
}

hook.Add( "Initialize", "BricksServerHooks_Initialize_UnboxingDevCfg", function()
    timer.Simple( 10, function()
        if( SH_EASYSKINS ) then
            BRICKS_SERVER.DEVCONFIG.UnboxingItemTypes["EasySkin"] = {
                Name = "Easy Skin",
                TagName = "Skin",
                ReqInfo = {
                    [1] = { "Skin", "table", "easySkins", function( itemTable )
                        if( itemTable.ReqInfo ) then
                            itemTable.ReqInfo[2] = nil
                            return itemTable
                        end
                    end },
                    [2] = { "Weapon", "table", function( itemTable )
                        local skinTable = SH_EASYSKINS.GetSkins()[(itemTable.ReqInfo or {})[1] or 0] or {}
                        local weapons = {}
                        for k, v in pairs( skinTable.weaponTbl or {} ) do
                            weapons[v] = v
                        end

                        return weapons
                    end, function( itemTable )
                        if( itemTable.ReqInfo and itemTable.ReqInfo[1] ) then
                            itemTable.Name = BRICKS_SERVER.Func.GetWeaponName( itemTable.ReqInfo[2] ) or itemTable.Name
                            itemTable.Model = BRICKS_SERVER.Func.GetWeaponModel( itemTable.ReqInfo[2] ) or itemTable.Model
                            return itemTable
                        end
                    end }
                },
                ModelDisplay = function( panel, reqInfo )
                    local skin = SH_EASYSKINS.GetSkin( reqInfo[1] or 0 )

                    if( not skin or not skin.material or not skin.material.path ) then return end

                    panel.Entity:SetMaterial( skin.material.path )
                end,
                UseFunction = function( ply, reqInfo )
                    SV_EASYSKINS.GiveSkinToPlayer( ply:SteamID64(), reqInfo[1], { reqInfo[2] } )

                    return "Weapon skin redeemed from inventory!"
                end
            }
        end

        if( PROJECT0 ) then
            BRICKS_SERVER.DEVCONFIG.UnboxingItemTypes["Project0Skin"] = {
                Name = "Project0 Skin",
                ReqInfo = {
                    [1] = { "Skin", "table", function()
                        local skins = {}
                        for k, v in pairs( PROJECT0.DEVCONFIG.WeaponSkins ) do
                            skins[k] = v.Name
                        end

                        return skins
                    end },
                    [2] = { "Weapon", "table", "weapons", function( itemTable )
                        itemTable.Name = BRICKS_SERVER.Func.GetWeaponName( itemTable.ReqInfo[2] ) or itemTable.Name
                        itemTable.Model = BRICKS_SERVER.Func.GetWeaponModel( itemTable.ReqInfo[2] ) or itemTable.Model
                        return itemTable
                    end }
                },
                ModelDisplay = function( panel, reqInfo )
                    local weaponConfig = PROJECT0.FUNC.GetConfiguredWeapon( reqInfo[2] )
                    local skinPath = (PROJECT0.DEVCONFIG.WeaponSkins[reqInfo[1]] or {}).Material
                    if( not skinPath or not weaponConfig ) then return end

                    for k, v in ipairs( weaponConfig.Skin.WorldModelMats ) do
                        panel.Entity:SetSubMaterial( v, skinPath )
                    end
                end,
                UseFunction = function( ply, reqInfo )
                    ply:Project0():AddWeaponSkin( reqInfo[1], reqInfo[2] )

                    return "Weapon skin redeemed from inventory!"
                end
            }

            BRICKS_SERVER.DEVCONFIG.UnboxingItemTypes["Project0Charm"] = {
                Name = "Project0 Charm",
                ReqInfo = {
                    [1] = { "Charm", "table", function()
                        local charms = {}
                        for k, v in pairs( PROJECT0.CONFIG.CUSTOMISER.Charms ) do
                            charms[k] = v.Name
                        end

                        return charms
                    end, function( itemTable )
                        local charmConfig = PROJECT0.CONFIG.CUSTOMISER.Charms[itemTable.ReqInfo[1]]
                        if( not charmConfig ) then return itemTable end

                        itemTable.Name = charmConfig.Name
                        itemTable.Model = charmConfig.Model
                        return itemTable
                    end }
                },
                UseFunction = function( ply, reqInfo )
                    ply:Project0():AddCosmeticItem( 1, reqInfo[1] )

                    return "Weapon charm redeemed from inventory!"
                end
            }

            BRICKS_SERVER.DEVCONFIG.UnboxingItemTypes["Project0Sticker"] = {
                Name = "Project0 Sticker",
                ReqInfo = {
                    [1] = { "Sticker", "table", function()
                        local stickers = {}
                        for k, v in pairs( PROJECT0.CONFIG.CUSTOMISER.Stickers ) do
                            stickers[k] = v.Name
                        end

                        return stickers
                    end, function( itemTable )
                        local stickerConfig = PROJECT0.CONFIG.CUSTOMISER.Stickers[itemTable.ReqInfo[1]]
                        if( not stickerConfig ) then return itemTable end

                        itemTable.Name = stickerConfig.Name
                        itemTable.Model = nil
                        itemTable.Icon = stickerConfig.Icon
                        return itemTable
                    end }
                },
                UseFunction = function( ply, reqInfo )
                    ply:Project0():AddCosmeticItem( 2, reqInfo[1] )

                    return "Weapon sticker redeemed from inventory!"
                end
            }
        end
    end )
end )

BRICKS_SERVER.DEVCONFIG.UnboxingStatTypes = {
    ["cases"] = {},
    ["trades"] = {},
    ["items"] = {}
}

BRICKS_SERVER.DEVCONFIG.UnboxingCaseModels = {
    [1] = {
        Name = "Plastic Case",
        Model = "models/sterling/brickwall_lootbox_plastic.mdl",
        FOV = 60
    },
    [2] = {
        Name = "Egg",
        Model = "models/extinct_egg_of_dino_on_ice.mdl",
        FOV = 60
    },
    [3] = {
        Name = "Bag",
        Model = "models/freeman/duffel_bag.mdl",
        FOV = 60
    },
    [4] = {
        Name = "Artic Egg",
        Model = "models/egg_of_frost.mdl",
        FOV = 60
    },
    [5] = {
        Name = "Summer Egg",
        Model = "models/beehive_egg_of_infinite_stings.mdl",
        FOV = 60
    },
      [6] = {
        Name = "Spooky Egg",
        Model = "models/merlin_the_meggical.mdl",
        FOV = 60
    },
    [7] = {
        Name = "Jungle Pet Egg",
        Model = "models/roblox_assets/treasured_egg_of_the_wookong_jungle.mdl",
        FOV = 60
    },
}

BRICKS_SERVER.DEVCONFIG.UnboxingKeyModels = {
    [1] = {
        Name = "Plastic Key",
        Model = "models/sterling/brickwall_lootbox_plastic_key.mdl"
    }
}

BRICKS_SERVER.DEVCONFIG.NPCTypes = BRICKS_SERVER.DEVCONFIG.NPCTypes or {}
BRICKS_SERVER.DEVCONFIG.NPCTypes["Unboxing"] = {
    UseFunction = function( ply, ent, NPCKey )
        BRICKS_SERVER.UNBOXING.Func.OpenMenu( ply )
    end
}
