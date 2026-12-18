-- oink.industries
-- lua source: addons/mutiny/lua/zmcook/item/sh_item.lua

zmc = zmc or {}
zmc.Item = zmc.Item or {}

zmc.Item.Components = {}

local function AddComponent(id,data) zmc.Item.Components[id] = data end

AddComponent("fridge",{
	name = zmc.language["comp_title_fridge"],
	desc = zmc.language["comp_desc_fridge"],

	price = 10,
	ranks = {}
})

AddComponent("cut",{
	icon = Material("materials/zerochain/zmc/cut.png", "smooth noclamp"),
	name = zmc.language["comp_title_cut"],
	desc = zmc.language["comp_desc_cut"],

	cycle = 3,
	items = {},
})

AddComponent("knead",{
	icon = Material("materials/zerochain/zmc/knead.png", "smooth noclamp"),
	name = zmc.language["comp_title_knead"],
	desc = zmc.language["comp_desc_knead"],

	cycle = 3,
	amount = 1,
	item = "75a75dga3",
})

AddComponent("bake",{
	name = zmc.language["comp_title_bake"],
	desc = zmc.language["comp_desc_bake"],

	time = 50,

	temp = {
		start = 50,
		range = 25,
	},
	item = "75a75dga3"
})

AddComponent("mix",{
	name = zmc.language["comp_title_mix"],
	desc = zmc.language["comp_desc_mix"],

	time = 50,

	speed = 1,

	items = {}
})

AddComponent("grill",{
	name = zmc.language["comp_title_grill"],
	desc = zmc.language["comp_desc_grill"],

	time = 50,
	item = "75a75dga3"
})

AddComponent("wok",{
	name = zmc.language["comp_title_wok"],
	desc = zmc.language["comp_desc_wok"],

	appearance = {
		mdl = "models/props_debris/concrete_debris128pile001a.mdl",
		scale = 1,
		skin = 0,
		color = Color(255,255,255),
		material = "models/debug/debugwhite",
		lpos = Vector(-0.5, 0.5,0),
	},

	cycle = 3,
	range = 0.25,
	amount = 3,
	items = {},
})

AddComponent("soup",{
	name = zmc.language["comp_title_soup"],
	desc = zmc.language["comp_desc_soup"],

	appearance = {
		mdl = "models/zerochain/props_kitchen/zmc_liquid.mdl",
		scale = 1,
		skin = 0,
		color = Color(255,255,255),
		material = "zerochain/props_kitchen/liquid/zmc_soup",
		lpos = Vector(-0.5, 0.5,0),
	},

	time = 15,
	amount = 3,
	items = {},
})

AddComponent("boil",{
	name = zmc.language["comp_title_boil"],
	desc = zmc.language["comp_desc_boil"],

	time = 50,

	temp = {
		start = 50,
		range = 25,
	},
	item = "75a75dga3"
})

AddComponent("craft",{
	name = zmc.language["comp_title_craft"],
	desc = zmc.language["comp_desc_craft"],

	items = {},
	amount = 3,
})

AddComponent("sell",{
	name = zmc.language["comp_title_sell"],
	desc = zmc.language["comp_desc_sell"],

	price = 50,
})

local function HungerModBaseInstalled()
	return scripted_ents.Get( "hungermod_base_loot" ) ~= nil
end

AddComponent("edible",{
	name = zmc.language["comp_title_edible"],
	desc = zmc.language["comp_desc_edible"],

	health = 5,
	health_cap = 100,

	toxic_amount = 0,
	thirst_amount = 0,
	alcoholic_amount = 0,

	definition = {
		["health"] = {name = zmc.language["health_title"],tooltip = zmc.language["health_tooltip"]},
	    ["health_cap"] = {name = zmc.language["health_cap_title"],tooltip = zmc.language["health_cap_tooltip"]},

		["toxic_amount"] = {name = zmc.language["comp_title_toxic"],tooltip = zmc.language["comp_desc_toxic"], show = function() return HungerModBaseInstalled() end,},
		["thirst_amount"] = {name = zmc.language["comp_title_thirst"],tooltip = zmc.language["comp_desc_thirst"], show = function() return HungerModBaseInstalled() end,},
		["alcoholic_amount"] = {name = zmc.language["comp_title_alcoholic"],tooltip = zmc.language["comp_desc_alcoholic"]},
	},

	func = function(ItemID,ItemData,_health,_cap,ply)

		if HungerModBaseInstalled() and ItemData.edible and ItemData.edible.toxic_amount then
			HungerModAddToxicity( ply, ItemData.edible.toxic_amount or 0 )
		end

		if HungerModBaseInstalled() and ItemData.edible and ItemData.edible.thirst_amount then
			HungerModAddWater( ply, ItemData.edible.thirst_amount or 0 )
		end

		if ItemData.edible and ItemData.edible.alcoholic_amount and ItemData.edible.alcoholic_amount > 0 then
			zmc.Item.DrunkEffect.Create(ItemData.edible.alcoholic_amount or 5,ply)
		end

		if hook.Run("zmc_Overwrite_Hungermod",ItemID,ItemData,_health,_cap,ply) then return end

		if HungerModBaseInstalled() then
			HungerModAddFood( ply, _health or 5 )
		elseif zclib.Gamemode.Hungermod(ply) then
			local newEnergy = math.Clamp((ply:getDarkRPVar("Energy") or 100) + _health, 1, _cap)
			ply:setDarkRPVar("Energy", newEnergy)
		else
			local newHealth = ply:Health() + _health
			newHealth = math.Clamp(newHealth, 1, _cap)
			ply:SetHealth(newHealth)
		end
	end
})

function zmc.Item.Validate(data)
    if data == nil then return false end
    if data.mdl == nil then return false end
    if data.name == nil then return false end
    return true
end

function zmc.Item.GetListID(UniqueID)
    return zmc.config.Items_ListID[UniqueID]
end

function zmc.Item.GetData(UniqueID)
    if UniqueID == nil then return end

    if isnumber(UniqueID) and zmc.config.Items[UniqueID] then
        return zmc.config.Items[UniqueID]
    end

    local id = zmc.Item.GetListID(tostring(UniqueID))

    if UniqueID and id and zmc.config.Items[id] then
        return zmc.config.Items[id]
    end
end

function zmc.Item.GetName(UniqueID)
    local data = zmc.Item.GetData(UniqueID)
    if data and data.name then

		if zmc.language[ data.name ] then return zmc.language[ data.name ] end

        return data.name
    else
        return "Unkown"
    end
end

function zmc.Item.UpdateVisual(ent,ItemData,update_scale)
    if ItemData == nil then return end

    ent:SetModel(ItemData.mdl)

    if ItemData.skin then ent:SetSkin(ItemData.skin) end
    if ItemData.color then ent:SetColor(ItemData.color) end
    if update_scale == true and ItemData.scale then ent:SetModelScale(ItemData.scale) end
    if ItemData.material then ent:SetMaterial(ItemData.material) end

    if ItemData.bgs then
        for id, val in pairs(ItemData.bgs) do
            ent:SetBodygroup(id, val)
        end
    end

    if SERVER then
        ent:Activate()

        local phys = ent:GetPhysicsObject()
        if IsValid(phys) then
            phys:Wake()
            phys:SetMass(15)
            phys:EnableDrag(true)
            phys:SetDragCoefficient(500)
            phys:SetAngleDragCoefficient(50000)
            phys:SetDamping(5,5)
            phys:SetMaterial( "default_silent" )
        end
    end

    return ent
end

if SERVER then
    util.AddNetworkString("zmc_config_open")

    concommand.Add("zmc_config_open", function(ply, cmd, args)
        if zclib.Player.IsAdmin(ply) then
            net.Start("zmc_config_open")
            net.Send(ply)
        end
    end)
end

zmc.config.Items_ListID = zmc.config.Items_ListID or {}
file.CreateDir( "zmc" )

function zmc.Item.LoadModule(data)
    table.insert(zmc.Modules.Append.Items,data)
end

timer.Simple(0,function()
    zclib.Data.Setup("zmc_item_config", "[Zero´s MasterCook]", "zmc/item_config.txt",function()
        return zmc.config.Items
    end, function(data)

        zmc.config.Items = table.Copy(data)
    end, function()

    end, function(data)

        zmc.config.Items = table.Copy(data)
    end, function(list)

        zmc.config.Items_ListID = table.Copy(list)
    end)
end)

function zmc.Item.LimitCheck(ply)
    local class = "zmc_item"
    local limit = hook.Run("zmc_GetItemLimit",ply) or zmc.config.Item.Limit

    local count = 0
    for k, v in pairs(zclib.EntityTracker.GetList()) do
        if IsValid(v) and v:GetClass() == class and zclib.Player.IsOwner(ply, v) then
            count = count + 1
        end
    end

    if count >= limit then
        return false
    else
        return true
    end
end

