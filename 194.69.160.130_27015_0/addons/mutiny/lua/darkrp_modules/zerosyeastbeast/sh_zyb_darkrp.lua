-- oink.industries
-- lua source: addons/mutiny/lua/darkrp_modules/zerosyeastbeast/sh_zyb_darkrp.lua
TEAM_ZYB_DISTILLER = DarkRP.createJob("Moonshine Distiller", {
    color = Color(225, 75, 75, 255),
    model = {"models/player/group03/male_04.mdl"},
    description = [[<center><b>You are distilling Moonshine!</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#9989; (Yes)</center>]],
    weapons = {},
    command = "zyb_moonshinedistiller",
    max = 2,
    salary = 15,
    isHTML = true,
    admin = 0,
    vote = false,
    category = "Gangsters",
    hasLicense = false
})

DarkRP.createCategory{
    name = "Moonshine Distiller",
    categorises = "entities",
    startExpanded = true,
    color = Color(255, 107, 0, 255),
    canSee = function(ply) return true end,
    sortOrder = 0
}

DarkRP.createEntity("Distillery", {
    ent = "zyb_distillery",
    model = "models/zerochain/props_yeastbeast/yb_distillery_heater.mdl",
    price = 5000,
    max = 1,
    cmd = "buyzyb_distillery",
    allowed = {TEAM_ZYB_DISTILLER,TEAM_ZYB_MASTER_DISTILLER},
    category = "Moonshine Distiller"
})

DarkRP.createEntity("Distillery - Cooler", {
    ent = "zyb_constructionkit_cooler",
    model = "models/zerochain/props_yeastbeast/yb_distillery_cooler.mdl",
    price = 3000,
    max = 1,
    cmd = "buyzyb_constructionkit_cooler",
    allowed = {TEAM_ZYB_DISTILLER,TEAM_ZYB_MASTER_DISTILLER},
    category = "Moonshine Distiller"
})

DarkRP.createEntity("Distillery - Condenser", {
    ent = "zyb_constructionkit_condenser",
    model = "models/zerochain/props_yeastbeast/yb_distillery_condenser.mdl",
    price = 3000,
    max = 1,
    cmd = "buyzyb_constructionkit_condenser",
    allowed = {TEAM_ZYB_DISTILLER,TEAM_ZYB_MASTER_DISTILLER},
    category = "Moonshine Distiller"
})

DarkRP.createEntity("Fermentation Barrel", {
    ent = "zyb_fermbarrel",
    model = "models/zerochain/props_yeastbeast/yb_barrel.mdl",
    price = 500,
    max = 3,
    cmd = "buyzyb_fermbarrel",
    allowed = {TEAM_ZYB_DISTILLER,TEAM_ZYB_MASTER_DISTILLER},
    category = "Moonshine Distiller"
})

DarkRP.createEntity("Wood", {
    ent = "zyb_fuel",
    model = "models/zerochain/props_yeastbeast/yb_wood.mdl",
    price = 50,
    max = 10,
    cmd = "buyzyb_fuel",
    allowed = {TEAM_ZYB_DISTILLER,TEAM_ZYB_MASTER_DISTILLER},
    category = "Moonshine Distiller"
})

DarkRP.createEntity("Jar Pack", {
    ent = "zyb_jarpack",
    model = "models/zerochain/props_yeastbeast/yb_jarpack.mdl",
    price = 200,
    max = 4,
    cmd = "buyzyb_jarpack",
    allowed = {TEAM_ZYB_DISTILLER,TEAM_ZYB_MASTER_DISTILLER},
    category = "Moonshine Distiller"
})

DarkRP.createEntity("Jar Crate", {
    ent = "zyb_jarcrate",
    model = "models/zerochain/props_yeastbeast/yb_jarcrate.mdl",
    price = 200,
    max = 4,
    cmd = "buyzyb_jarcrate",
    allowed = {TEAM_ZYB_DISTILLER,TEAM_ZYB_MASTER_DISTILLER},
    category = "Moonshine Distiller"
})

DarkRP.createEntity("Grinder", {
    ent = "zyb_yeastgrinder",
    model =   "models/zerochain/props_yeastbeast/yb_grinder.mdl",
    price = 2000,
    max = 2,
    cmd = "buyzyb_yeastgrinder",
    allowed = {TEAM_ZYB_DISTILLER,TEAM_ZYB_MASTER_DISTILLER},
    category = "Moonshine Distiller"
})

DarkRP.createEntity("Grinder Motor", {
    ent = "zyb_motor",
    model =  "models/zerochain/props_yeastbeast/yb_motor.mdl",
    price = 5000,
    max = 2,
    cmd = "buyzyb_motor",
    allowed = {TEAM_ZYB_DISTILLER},
    category = "Moonshine Distiller"
})

DarkRP.createEntity("Paper Bag", {
    ent = "zyb_paperbag",
    model =  "models/zerochain/props_yeastbeast/yb_paperbag.mdl",
    price = 100,
    max = 10,
    cmd = "buyzyb_paperbag",
    allowed = {TEAM_ZYB_DISTILLER,TEAM_ZYB_MASTER_DISTILLER},
    category = "Moonshine Distiller"
})

DarkRP.createEntity("Sugar", {
    ent = "zyb_sugar",
    model =  "models/zerochain/props_yeastbeast/yb_sugar.mdl",
    price = 100,
    max = 10,
    cmd = "buyzyb_sugar",
    allowed = {TEAM_ZYB_DISTILLER,TEAM_ZYB_MASTER_DISTILLER},
    category = "Moonshine Distiller"
})

DarkRP.createEntity("Water", {
    ent = "zyb_water",
    model =  "models/zerochain/props_yeastbeast/yb_water.mdl",
    price = 100,
    max = 10,
    cmd = "buyzyb_water",
    allowed = {TEAM_ZYB_DISTILLER,TEAM_ZYB_MASTER_DISTILLER},
    category = "Moonshine Distiller"
})

DarkRP.createEntity("Yeast", {
    ent = "zyb_yeast",
    model =  "models/zerochain/props_yeastbeast/yb_yeast.mdl",
    price = 100,
    max = 10,
    cmd = "buyzyb_yeast",
    allowed = {TEAM_ZYB_DISTILLER,TEAM_ZYB_MASTER_DISTILLER},
    category = "Moonshine Distiller"
})

