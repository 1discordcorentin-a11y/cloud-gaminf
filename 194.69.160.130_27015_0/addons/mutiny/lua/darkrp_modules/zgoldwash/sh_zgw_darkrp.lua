-- oink.industries
-- lua source: addons/mutiny/lua/darkrp_modules/zgoldwash/sh_zgw_darkrp.lua
TEAM_ZGW_GOLDWASHER = DarkRP.createJob("Gold Digger", {
    color = Color(255, 179, 0, 255),
    model = {"models/player/alyx.mdl"},
    description = [[<center><b>You dig for gold!</b><br/>Job Rules:<br/>Can Raid: &#10060;<br/>Can Mug: &#10060;<br/> Can Base: &#10060;</center>]],
    weapons = {"zgw_shovel","zgw_sieve"},
    command = "zgw_golddigger",
    max = 5,
    salary = 25,
    admin = 0,
    vote = false,
    isHTML = true,
    category = "Citizens",
    hasLicense = false,
    PlayerSpawn = function(ply) ply:SetPlayerColor(Vector(1,0.6,0)) end
})

DarkRP.createCategory{
    name = "Gold Digger",
    categorises = "entities",
    startExpanded = true,
    color = Color(234, 189, 53, 255),
    canSee = function(ply) return true end,
    sortOrder = 104
}

DarkRP.createEntity("Gold Washer", {
    ent = "zgw_goldwasher",
    model = "models/zerochain/props_goldwash/zgw_goldwasher01.mdl",
    price = 5000,
    max = 1,
    cmd = "buyzgw_goldwasher",
    allowed = {TEAM_ZGW_GOLDWASHER},
    category = "Gold Digger"
})

DarkRP.createEntity("Bucket", {
    ent = "zgw_bucket",
    model = "models/zerochain/props_goldwash/zgw_bucket.mdl",
    price = 1000,
    max = 5,
    cmd = "buyzgw_bucket",
    allowed = {TEAM_ZGW_GOLDWASHER},
    category = "Gold Digger"
})

DarkRP.createEntity("Bucket - Follow", {
    ent = "zgw_bucket_follow",
    model = "models/zerochain/props_goldwash/zgw_bucket.mdl",
    price = 10000,
    max = 5,
    cmd = "buyzgw_bucket_follow",
    allowed = {TEAM_ZGW_GOLDWASHER},
    category = "Gold Digger"
})

DarkRP.createEntity("Rubber Mat", {
    ent = "zgw_mat",
    model = "models/zerochain/props_goldwash/zgw_mat.mdl",
    price = 1000,
    max = 9,
    cmd = "buyzgw_mat",
    allowed = {TEAM_ZGW_GOLDWASHER},
    category = "Gold Digger"
})

DarkRP.createEntity("Lantern", {
    ent = "zgw_lantern",
    model = "models/zerochain/props_goldwash/zgw_lantern.mdl",
    price = 1000,
    max = 3,
    cmd = "buyzgw_lantern",
    allowed = {TEAM_ZGW_GOLDWASHER},
    category = "Gold Digger"
})

