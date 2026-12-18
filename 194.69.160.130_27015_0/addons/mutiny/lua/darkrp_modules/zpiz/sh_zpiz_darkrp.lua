-- oink.industries
-- lua source: addons/mutiny/lua/darkrp_modules/zpiz/sh_zpiz_darkrp.lua
TEAM_ZPIZ_CHEF = DarkRP.createJob("Pizza Chef", {
    color = Color(0, 128, 255, 255),
    model = {"models/fearless/chef1.mdl"},
    description = [[<center><b>You bake Pizza's and sell them to your customers!</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {},
    command = "zpiz_pizzachef01",
    max = 4,
    salary = 15,
    isHTML = true,
    admin = 0,
    vote = false,
    category = "Citizens",
    hasLicense = false
})

DarkRP.createCategory{
    name = "Pizza Chef",
    categorises = "entities",
    startExpanded = true,
    color = Color(255, 107, 0, 255),
    canSee = function(ply) return true end,
    sortOrder = 0
}

DarkRP.createEntity("Pizza Oven", {
    ent = "zpiz_oven",
    model = "models/zerochain/props_pizza/zpizmak_oven.mdl",
    price = 250,
    max = 3,
    cmd = "buyzpiz_PizzaOven",
    allowed = TEAM_ZPIZ_CHEF,
    category = "Pizza Chef"
})

DarkRP.createEntity("Fridge", {
    ent = "zpiz_fridge",
    model = "models/props_c17/FurnitureFridge001a.mdl",
    price = 100,
    max = 1,
    cmd = "buyzpiz_fridge",
    allowed = TEAM_ZPIZ_CHEF,
    category = "Pizza Chef"
})

DarkRP.createEntity("Customer Table", {
    ent = "zpiz_customertable",
    model = "models/props_c17/FurnitureTable001a.mdl",
    price = 200,
    max = 3,
    cmd = "buyzpiz_customertable",
    allowed = TEAM_ZPIZ_CHEF,
    category = "Pizza Chef"
})

DarkRP.createEntity("Open Sign", {
    ent = "zpiz_opensign",
    model = "models/props_trainstation/TrackSign02.mdl",
    price = 50,
    max = 1,
    cmd = "buyzpiz_opensign",
    allowed = TEAM_ZPIZ_CHEF,
    category = "Pizza Chef"
})

