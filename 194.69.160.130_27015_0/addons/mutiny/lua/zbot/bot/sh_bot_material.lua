-- oink.industries
-- lua source: addons/mutiny/lua/zbot/bot/sh_bot_material.lua
zbf = zbf or {}
zbf.Bot = zbf.Bot or {}

zbf.Bot.Models = {}
local function AddBotModel(mdl,id) table.insert(zbf.Bot.Models,{mdl = mdl,id = id}) end
AddBotModel("models/zerochain/props_clickfarm/zcf_bot_lvl01.mdl",1)
AddBotModel("models/zerochain/props_clickfarm/zcf_bot_lvl02.mdl",1)
AddBotModel("models/zerochain/props_clickfarm/zcf_bot_lvl03.mdl",1)
AddBotModel("models/zerochain/props_clickfarm/zcf_bot_lvl04.mdl",1)
AddBotModel("models/zerochain/props_clickfarm/zcf_bot_lvl05.mdl",2)

AddBotModel("models/zerochain/props_clickfarm/zcf_bot_neuro_lvl01.mdl",1)
AddBotModel("models/zerochain/props_clickfarm/zcf_bot_neuro_lvl02.mdl",1)
AddBotModel("models/zerochain/props_clickfarm/zcf_bot_neuro_lvl03.mdl",1)

zbf.Bot.NormalMaps = {}
local function AddNormalMap(path,name) table.insert(zbf.Bot.NormalMaps,{path = path,name = name}) end
AddNormalMap("zerochain/props_clickfarm/bot/zcf_bot_mat01_nrm", zbf.language[ "Paint" ])
AddNormalMap("zerochain/props_clickfarm/bot/zcf_bot_mat01_metal_nrm", zbf.language[ "Metal" ])
AddNormalMap("zerochain/props_clickfarm/bot/zcf_bot_mat01_carbon_nrm", zbf.language[ "Carbon Fiber" ])
AddNormalMap("zerochain/props_clickfarm/bot/zcf_bot_mat01_plastic_nrm", zbf.language[ "Plastic" ])
AddNormalMap("zerochain/props_clickfarm/bot/zcf_bot_mat01_plate_nrm", zbf.language[ "Diamond Plate" ])

