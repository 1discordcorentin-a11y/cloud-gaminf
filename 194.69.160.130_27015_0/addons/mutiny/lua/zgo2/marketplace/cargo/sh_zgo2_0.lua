-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/marketplace/cargo/sh_zgo2.lua

zgo2.Cargo.Add("zgo2_weedblock",{

	HasSpillage = true,

	GetData = function(ent)
		local id = ent:GetWeedID()
		if id <= 0 then return end
		return {"zgo2_weedblock",ent:GetWeedID(),zgo2.config.Packer.Capacity}
	end,

	GetAll = function()
		local list = {}
		for k,v in pairs(zgo2.Plant.GetAll()) do table.insert(list,{"zgo2_weedblock",k,1000}) end
		return list
	end,

	CanMerge = function(data01,data02)
		return data01[1] == data02[1] and data01[2] == data02[2]
	end,

	Merge = function(data01,data02)
		return {"zgo2_weedblock",data01[2],data01[3] + data02[3]}
	end,

	GetThumbnailData = function(cargo_data)
		if not cargo_data then return end
		local WeedData = zgo2.Plant.GetData(cargo_data[2])
		if not WeedData then return end
		return {
			class = "zgo2_weedblock",
			model = "models/zerochain/props_growop2/zgo2_weedblock.mdl",
			PlantID = WeedData.uniqueid,
		}
	end,

	GetName = function(cargo_data)
		return zgo2.Plant.GetName(cargo_data[2])
	end,

	GetFullName = function(cargo_data)
		return zgo2.Plant.GetName(cargo_data[2])
	end,

	SetAmount = function(cargo_data,val)
		cargo_data[3] = val
	end,

	GetAmount = function(cargo_data)
		return cargo_data[3]
	end,

	DisplayAmount = function(val)
		return val .. zgo2.config.UoM
	end,

	GetSellValue = function(cargo_data)
		return zgo2.Plant.GetSellValue(cargo_data[2])
	end,

	GetShippingCost = function(cargo_data)
		return 0.5
	end,

	PreSave = function(cargo_data)

		return { "zgo2_weedblock",zgo2.Plant.GetID(cargo_data[2]),cargo_data[3] }
	end,

	PostLoad = function(cargo_data)
		local listid = zgo2.Plant.GetListID(cargo_data[2])

		if not listid then return nil end

		return { "zgo2_weedblock", listid ,cargo_data[3] }
	end,

	GetRandom = function()
		return {"zgo2_weedblock",zgo2.Plant.GetRandomID(),math.random(10) * 1000}
	end,

	CanSell = function(cargo_data,ply)
		return zgo2.Player.IsWeedGrower(ply)
	end,

	ContractCheck = function(contract_id,contract_data,cargo_data,ply)

		return true
	end,
})

hook.Add("zgo2_CargoPickUp_Overwrite","zgo2_CargoPickUp_Overwrite_zgo2",function(ent,ply,ExportCargo)

	if ent:GetClass() == "zgo2_palette" then

		local CargoConfig = zgo2.Cargo.Get("zgo2_weedblock")

		local AddedCargo = false

		for _,weed_id in pairs(ent.WeedList) do

			local CargoData = {"zgo2_weedblock",weed_id,zgo2.config.Packer.Capacity}

			if not zgo2.Cargo.CanSell(CargoData,ply) then continue end

			for id,dat in pairs(ExportCargo) do
				if CargoConfig.CanMerge(dat,CargoData) then
					ExportCargo[id] = CargoConfig.Merge(dat,CargoData)
					CargoData = nil
					AddedCargo = true
					break
				end
			end

			if not CargoData then continue end

			table.insert(ExportCargo,CargoData)
			AddedCargo = true
		end

		if AddedCargo then ent:Remove() end

		return ExportCargo
	end
end)

