-- oink.industries
-- lua source: addons/mutiny/lua/zgo2/marketplace/sh_cargo.lua
zgo2 = zgo2 or {}
zgo2.Cargo = zgo2.Cargo or {}
zgo2.Cargo.List = zgo2.Cargo.List or {}

function zgo2.Cargo.Add(class,data)
	zgo2.Cargo.List[class] = data
end

function zgo2.Cargo.Get(class)
	return zgo2.Cargo.List[class]
end

function zgo2.Cargo.CanSell(data,ply)
	local Config = zgo2.Cargo.Get(data[1])
	return Config.CanSell(data,ply)
end

function zgo2.Cargo.GetAllowed(ply)

	local AllowedList = {}

	for cargo_type,cargo_config in pairs(zgo2.Cargo.List) do

		for _,cargo_data in pairs(cargo_config.GetAll()) do

			if cargo_config.CanSell(cargo_data,ply) then
				table.insert(AllowedList,cargo_data)
			end
		end
	end

	return AllowedList
end


