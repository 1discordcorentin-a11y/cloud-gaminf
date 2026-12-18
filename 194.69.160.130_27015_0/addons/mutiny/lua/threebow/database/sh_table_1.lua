-- oink.industries
-- lua source: addons/mutiny/lua/threebow/database/sh_table.lua
local tblMeta = {}
tblMeta.__index = tblMeta

function tblMeta:Build(fn)
	self.Columns = {}
	fn(setmetatable({
		PrimaryKeys = function(s, ...) return self:PrimaryKeys(...) end
	}, {
		__index = function(s, key)
			local col = Threebow.Column(self)
			if(!col[key]) then error("Attempting to create column with non-existant type "..key) end
			table.insert(self.Columns, col)
			return function(s, ...) return col[key](col, ...) end
		end
	}))
end

function tblMeta:PrimaryKeys(...)
	self.PrimaryKeyList = {...}
end

function tblMeta:ToRaw()

	local lines = Threebow.Map(self.Columns, function(c) return c:ToRaw() end)

	for _, col in ipairs(self.Columns) do
		if(col.ForeignKey) then
			table.insert(lines, ("FOREIGN KEY (%s) REFERENCES %s(%s)"):format(col.Name, col.ForeignKey.tableName, col.ForeignKey.columnName))
		end
	end

	if(self.PrimaryKeyList) then
		table.insert(lines, ("PRIMARY KEY (%s)"):format((", "):Implode(self.PrimaryKeyList)))
	end

	local str = "CREATE TABLE IF NOT EXISTS %s (%s)"
	return str:format(self:CleanTableName(), (",\n"):Implode(lines))
end

function tblMeta:Execute(callback)
	self.DB:RawQuery(self:ToRaw(), callback)
end

function tblMeta:CleanTableName()
	return "`"..self.TableName.."`"
end

function Threebow.Table(database, name)
	return setmetatable({
		DB = database,
		TableName = name
	}, tblMeta)
end
