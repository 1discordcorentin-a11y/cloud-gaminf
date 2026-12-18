-- oink.industries
-- lua source: addons/mutiny/lua/eradication/eradication_store_items.lua

    if not SERVER then return end

    local PlyMeta = FindMetaTable("Player")
    local EntMeta = FindMetaTable("Entity")

    local IsValid = IsValid
    local CurTime = CurTime
    local pairs = pairs
    local ipairs = ipairs

    Eradication.AddStoreItem( "m9k_rpg7", "models/weapons/w_rl7.mdl", 1500, "RPG" )
    Eradication.AddStoreItem( "heavy_shield", "models/props_junk/cardboard_box003b_gib01.mdl", 2500, "Heavy Shield", nil, 30 )
Eradication.AddStoreItem( "m9k_m61_frag", "models/props_junk/cardboard_box003b_gib01.mdl", 2500, "Frag", nil, 30 )
Eradication.AddStoreItem( "m9k_machete", "models/props_junk/cardboard_box003b_gib01.mdl", 2500, "Machete", nil, 30 )
Eradication.AddStoreItem( "m9k_damascus", "models/props_junk/cardboard_box003b_gib01.mdl", 2500, "Damascus Sword", nil, 30 )


