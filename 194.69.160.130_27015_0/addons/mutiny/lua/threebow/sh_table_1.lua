-- oink.industries
-- lua source: addons/mutiny/lua/threebow/sh_table.lua

function Threebow.Map(tbl, fn)
	local new = {}
	for k, v in pairs(tbl) do
		new[k] = fn(v, k, tbl)
	end
	return new
end

function Threebow.Filter(tbl, fn, nonSequential)
	local new = {}
	for k, v in (nonSequential && pairs || ipairs)(tbl) do
		if(fn(v, k, tbl)) then
			table.insert(new, v)
		end
	end
	return new
end

function Threebow.Find(tbl, fn)
	for k, v in pairs(tbl) do
		if(fn(v, k, tbl)) then return v, k end
	end
end

function Threebow.Exists(tbl, fn)
	for k, v in pairs(tbl) do
		if(fn(v, k, tbl)) then return true end
	end

	return false
end
