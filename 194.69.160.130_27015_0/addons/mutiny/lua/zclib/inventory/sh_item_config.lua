-- oink.industries
-- lua source: addons/mutiny/lua/zclib/inventory/sh_item_config.lua
zclib = zclib or {}
zclib.ItemDefinition = zclib.ItemDefinition or {}
zclib.ItemDefinition.List = {}

zclib.ItemDefinition.Register({
    Name = "HealthKit",
    Class = "item_healthkit",
    Model = "models/weapons/w_medkit.mdl",
    IsObject = true,
})

