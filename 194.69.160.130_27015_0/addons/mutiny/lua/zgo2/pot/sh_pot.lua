-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/pot/sh_pot.lua
zgo2 = zgo2 or {}
zgo2.Pot = zgo2.Pot or {}

zgo2.Pot.Types = {}
local function AddPotType(data) table.insert(zgo2.Pot.Types,data) end
AddPotType({
	mdl = "models/zerochain/props_growop2/zgo2_pot01.mdl",
	uv = Material("materials/zerochain/zgo2/pot/pot01_uv.png", "noclamp smooth"),
	diff = zgo2.util.PaintMaterial("zerochain/props_growop2/pots/zgo2_pot01_diff"),
	nrm = "zerochain/props_growop2/pots/zgo2_pot01_nrm"
})

AddPotType({
	mdl = "models/zerochain/props_growop2/zgo2_pot02.mdl",
	uv = Material("materials/zerochain/zgo2/pot/pot02_uv.png", "noclamp smooth"),
	diff = zgo2.util.PaintMaterial("zerochain/props_growop2/pots/zgo2_pot02_diff"),
	nrm = "zerochain/props_growop2/pots/zgo2_pot02_nrm"
})

AddPotType({
	mdl = "models/zerochain/props_growop2/zgo2_pot03.mdl",
	uv = Material("materials/zerochain/zgo2/pot/pot03_uv.png", "noclamp smooth"),
	diff = zgo2.util.PaintMaterial("zerochain/props_growop2/pots/zgo2_pot03_diff"),
	nrm = "zerochain/props_growop2/pots/zgo2_pot03_nrm"
})

AddPotType({
	mdl = "models/zerochain/props_growop2/zgo2_pot04.mdl",
	uv = Material("materials/zerochain/zgo2/pot/pot04_uv.png", "noclamp smooth"),
	diff = zgo2.util.PaintMaterial("zerochain/props_growop2/pots/zgo2_pot04_diff"),
	nrm = "zerochain/props_growop2/pots/zgo2_pot04_nrm"
})

AddPotType({
	mdl = "models/zerochain/props_growop2/zgo2_pot05.mdl",
	uv = Material("materials/zerochain/zgo2/pot/pot05_uv.png", "noclamp smooth"),
	diff = zgo2.util.PaintMaterial("zerochain/props_growop2/pots/zgo2_pot05_diff"),
	nrm = "zerochain/props_growop2/pots/zgo2_pot05_nrm"
})

AddPotType({
	mdl = "models/zerochain/props_growop2/zgo2_pot06.mdl",
	uv = Material("materials/zerochain/zgo2/pot/pot06_uv.png", "noclamp smooth"),
	diff = zgo2.util.PaintMaterial("zerochain/props_growop2/pots/zgo2_pot06_diff"),
	nrm = "zerochain/props_growop2/pots/zgo2_pot06_nrm"
})

function zgo2.Pot.GetID(ListID)
    return zgo2.Pot.GetData(ListID).uniqueid
end

function zgo2.Pot.GetListID(UniqueID)
    return zgo2.config.Pots_ListID[UniqueID] or 0
end

function zgo2.Pot.GetData(UniqueID)
    if UniqueID == nil then return end

    if zgo2.config.Pots[UniqueID] then return zgo2.config.Pots[UniqueID] end

    local id = zgo2.Pot.GetListID(UniqueID)
    if UniqueID and id and zgo2.config.Pots[id] then
        return zgo2.config.Pots[id]
    end
end

function zgo2.Pot.GetModel(UniqueID)
	local dat = zgo2.Pot.GetData(UniqueID)
	return zgo2.Pot.Types[dat.type].mdl
end

function zgo2.Pot.GetWaterLimit(Pot)
	local dat = zgo2.Pot.GetData(Pot:GetPotID())
	if not dat then return 1000 end
	return dat.water_capacity
end

function zgo2.Pot.GetScale(Pot)
	local dat = zgo2.Pot.GetData(Pot:GetPotID())
	return dat.scale or 1
end

function zgo2.Pot.GetName(UniqueID)
	local dat = zgo2.Pot.GetData(UniqueID)
	if not dat then return "Unkown" end
	return dat.name
end

function zgo2.Pot.HasHoseConnection(Pot)
	local dat = zgo2.Pot.GetData(Pot:GetPotID())
	return dat.hose == true
end

function zgo2.Pot.GotPlaced(Pot)
	if not zgo2.config.Pot.RequiereRack then return true end
	if not IsValid(Pot) then return false end
	local par = Pot:GetParent()
	if not IsValid(par) then return false end
	if par:GetClass() ~= "zgo2_tent" and par:GetClass() ~= "zgo2_rack" then return false end
	return true
end

function zgo2.Pot.VerifyData(Data)
	local PotData = table.Copy(Data)

	PotData.class = "zgo2_pot"

	PotData.type = PotData.type or 1
	PotData.name = PotData.name or "Pot"
	PotData.price = PotData.price or 1000

	PotData.water_capacity = PotData.water_capacity or 500

	PotData.scale = PotData.scale or 1

	PotData.boost_time = PotData.boost_time or 1
	PotData.boost_amount = PotData.boost_amount or 1

	PotData.ranks = PotData.ranks or {}
	PotData.jobs = PotData.jobs or {}

	PotData.style = PotData.style or {}
	PotData.style.color = PotData.style.color or color_white
	PotData.style.blendmode = PotData.style.blendmode or 0
	PotData.style.url = PotData.style.url or ""
	PotData.style.scale = PotData.style.scale or 1
	PotData.style.img_color = PotData.style.img_color or color_white
	PotData.style.pos_x = PotData.style.pos_x or 0
	PotData.style.pos_y = PotData.style.pos_y or 0

	PotData.style.phongexponent = PotData.style.phongexponent or 15
	PotData.style.phongboost = PotData.style.phongboost or 0.5
	PotData.style.phongtint = PotData.style.phongtint or color_white
	PotData.style.fresnel = PotData.style.fresnel or 1

	return PotData
end

function zgo2.Pot.GetNiceAmountBoost(UniqueID)
	local dat = zgo2.Pot.GetData(UniqueID)
	local val = dat.boost_amount or 1
	local txt = (100 * val) - 100

	if val < 1 then
		txt = "-" .. txt .. "%"
	elseif val > 1 then
		txt = "+" .. txt .. "%"
	elseif val == 1 then
		txt = "--%"
	end

	return txt
end

function zgo2.Pot.GetNiceTimeBoost(UniqueID)
	local dat = zgo2.Pot.GetData(UniqueID)
	local val = dat.boost_time or 1
	local txt = (100 * val) - 100

	if val < 1 then
		txt = "-" .. txt .. "%"
	elseif val > 1 then
		txt = "+" .. txt .. "%"
	elseif val == 1 then
		txt = "--%"
	end

	return txt
end

function zgo2.Pot.RandomizeData(PotData)

	PotData.style.url = imgid
	PotData.style.scale = math.Rand(0.1,1.5)
	PotData.style.color = ColorRand(false)

	return PotData
end

file.CreateDir( "zgo2" )
local function LoadPotData(data)

	data = zgo2.util.ConvertJobCommandToJobID(data)

	zgo2.config.Pots = table.Copy(data)

	for k,v in pairs(zgo2.config.Pots) do zgo2.config.Pots[k] = zgo2.Pot.VerifyData(v) end

	if CLIENT then
		zgo2.Print("Loading Imgur images!")

		timer.Simple(1,function()
			for k, v in pairs(zgo2.config.Pots) do

				zclib.Imgur.GetMaterial(tostring(v.style.url), function(result)
					zgo2.Pot.RebuildMaterial(v)
				end)
			end
		end)
	end
	hook.Run("zgo2_OnPotConfigLoaded")
end

timer.Simple(0, function()
	zclib.Data.Setup("zgo2_pot_config", "[Zero´s GrowOP - 2]", "zgo2/config_pot.txt", function() return zgo2.config.Pots end, function(data)

		LoadPotData(data)
	end, function()

	end, function(data)

		LoadPotData(data)
	end, function(list)

		zgo2.config.Pots_ListID = table.Copy(list)
	end,function(data)

		data = zgo2.util.ConvertJobIDToCommand(data)

		return data
	end)
end)

if SERVER then
	concommand.Add("zgo2_pot_factory_reset", function(ply, cmd, args)
		if zclib.Player.IsAdmin(ply) then

			zgo2.util.ConfirmAction(ply,function()
				zclib.Data.Remove(ply,"zgo2_pot_config")

				include("zgo2/sh_zgo2_config_pot.lua")

				zclib.Data.UpdateConfig("zgo2_pot_config")

				zclib.Notify(ply, "Pot config reset, restart server to have full effect.", 0)

				zclib.Snapshoter.Delete("zgo2")
			end)
		end
	end)
end

