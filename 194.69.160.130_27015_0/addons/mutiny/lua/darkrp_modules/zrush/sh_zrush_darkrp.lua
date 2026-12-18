-- oink.industries
-- lua source: addons/mutiny/lua/darkrp_modules/zrush/sh_zrush_darkrp.lua
TEAM_ZRUSH_FUELPRODUCER = DarkRP.createJob("Oil Refiner", {
    color = Color(225, 75, 75, 255),
    model = {"models/player/group03/male_04.mdl"},
    description = [[<center><b>You are making Fuel!</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No)</center>]],
    weapons = {},
    command = "zrush_fuelrefiner",
    max = 4,
    salary = 15,
    isHTML = true,
    admin = 0,
    vote = false,
    category = "Citizens",
    hasLicense = false
})

DarkRP.createCategory{
    name = "Fuel Refiner",
    categorises = "entities",
    startExpanded = true,
    color = Color(255, 107, 0, 255),
    canSee = function(ply) return true end,
    sortOrder = 0
}

DarkRP.createEntity("Build Kit", {
    ent = "zrush_machinecrate",
    model = "models/zerochain/props_oilrush/zor_machinecrate.mdl",
    price = 250,
    max = 8,
    cmd = "buyzrushmachinecrate",
    allowed = TEAM_ZRUSH_FUELPRODUCER,
    category = "Fuel Refiner"
})

DarkRP.createEntity("Barrel", {
    ent = "zrush_barrel",
    model = "models/zerochain/props_oilrush/zor_barrel.mdl",
    price = 100,
    max = 10,
    cmd = "buyzrushbarrel",
    allowed = TEAM_ZRUSH_FUELPRODUCER,
    category = "Fuel Refiner"
})

DarkRP.createEntity("10x Pipes", {
    ent = "zrush_drillpipe_holder",
    model = "models/zerochain/props_oilrush/zor_drillpipe_holder.mdl",
    price = 100,
    max = 10,
    cmd = "buyzrushdrillpipeholder",
    allowed = TEAM_ZRUSH_FUELPRODUCER,
    category = "Fuel Refiner"
})

