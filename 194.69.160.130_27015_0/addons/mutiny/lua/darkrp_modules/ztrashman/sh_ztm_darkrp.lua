-- oink.industries
-- lua source: addons/mutiny/lua/darkrp_modules/ztrashman/sh_ztm_darkrp.lua
TEAM_ZTM_TRASHMAN = DarkRP.createJob("Trashman", {
    color = Color(225, 75, 75, 255),
    model = {"models/player/group03/male_04.mdl"},
    description = [[<center><b>You clean the city.</b><br/>Job Rules:<br/>Can Raid: &#10060; (No)<br/>Can Mug: &#10060; (No)<br/> Can Base: &#10060; (No)</center>]],
    weapons = {"ztm_trashcollector"},
    command = "ztm_trashman",
    max = 6,
    salary = 25,
    admin = 0,
    isHTML = true,
    vote = false,
    category = "Citizens",
    hasLicense = false
})

DarkRP.createCategory{
    name = "Trashman",
    categorises = "entities",
    startExpanded = true,
    color = Color(255, 107, 0, 255),
    canSee = function(ply) return true end,
    sortOrder = 104
}

DarkRP.createEntity("Trash Burner", {
    ent = "ztm_trashburner",
    model = "models/zerochain/props_trashman/ztm_trashburner.mdl",
    price = 1000,
    max = 1,
    cmd = "buyztm_trashburner",
    allowed = {TEAM_ZTM_TRASHMAN},
    category = "Trashman"
})

DarkRP.createEntity("Trash Recycler", {
    ent = "ztm_recycler",
    model = "models/zerochain/props_trashman/ztm_recycler.mdl",
    price = 1000,
    max = 1,
    cmd = "buyztm_recycler",
    allowed = {TEAM_ZTM_TRASHMAN},
    category = "Trashman"
})

DarkRP.createEntity("Trash Burner", {
    ent = "ztm_trashburner",
    model = "models/zerochain/props_trashman/ztm_trashburner.mdl",
    price = 1000,
    max = 1,
    cmd = "buyztm_trashburner1",
    category = "Trashman",
    customCheck = function(ply) return (ply:getDarkRPVar("Trashman"))  end,
})

DarkRP.createEntity("Trash Recycler", {
    ent = "ztm_recycler",
    model = "models/zerochain/props_trashman/ztm_recycler.mdl",
    price = 1000,
    max = 1,
    cmd = "buyztm_recycler1",
    category = "Trashman",
    customCheck = function(ply) return (ply:getDarkRPVar("Trashman"))  end,
})

