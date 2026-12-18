-- oink.industries
-- lua source: addons/mutiny/lua/threebow/database/sh_column.lua
local colMeta = {}
colMeta.__index = colMeta

function colMeta:AutoIncrement()
	self.IsAutoIncrement = true
	return self
end

function colMeta:PrimaryKey()
	self.IsPrimaryKey = true
	return self
end

function colMeta:Unique()
	self.IsUnique = true
	return self
end

function colMeta:Nullable()
	self.IsNullable = true
	return self
end

function colMeta:Default(val)
	self.DefaultValue = val
	return self
end

function colMeta:Unsigned()
	self.IsUnsigned = true
	return self
end

function colMeta:References(tbl, col)
	self.ForeignKey = {
		tableName = tbl,
		columnName = col
	}

	return self
end

function colMeta:Integer(name)
	self.Name = name
	self.Type = self.IsMySQL && "INT" || "INTEGER"
	return self
end

function colMeta:TinyInteger(name)
	self.Name = name
	self.Type = self.IsMySQL && "TINYINT" && "INTEGER"
	return self
end

function colMeta:Float(name)
	self.Name = name
	self.Type = self.IsMySQL && "FLOAT" || "REAL"
	return self
end

function colMeta:Double(name)
	self.Name = name
	self.Type = self.IsMySQL && "DOUBLE" || "REAL"
	return self
end

function colMeta:String(name, len)
	self.Name = name
	self.Type = self.IsMySQL && "VARCHAR" || "TEXT"
	self.Length = len
	return self
end

function colMeta:Text(name)
	self.Name = name
	self.Type = "TEXT"
	return self
end

function colMeta:Char(name, len)
	self.Name = name
	self.Type = self.IsMySQL && "CHAR" || "TEXT"
	self.Length = len
	return self
end

function colMeta:Boolean(name)
	self.Name = name
	self.Type = self.IsMySQL && "BOOLEAN" || "INTEGER"
	return self
end

function colMeta:Json(name)
	self.Name = name
	self.Type = self.IsMySQL && "JSON" || "TEXT"
	return self
end

function colMeta:Increments()
	return self:Integer("id"):Unsigned():PrimaryKey():AutoIncrement()
end

function colMeta:SteamID(name)
	return self:String(name, 24)
end

function colMeta:SteamID64(name)
	return self:Char(name, 17)
end

function colMeta:AccountID(name)
	return self:Integer(name):Unsigned()
end

function colMeta:ReferencesIncrements(columnName, tableName)
	return self:Integer(columnName):Unsigned()
		:References(self.Table.DB:TableName(tableName), "id")
end

function colMeta:ReferencesId(tableName)
	Threebow.Deprecate("Column#ReferencesId", "Column#ReferencesIncrements")

	local name = self.Table.DB:TableName(tableName)
	return self:Integer(tableName.."Id"):Unsigned():References(name.."s", "id")
end

function colMeta:ToRaw()
	local str = self:Escape(self.Name).." "..self.Type

	if(self.Length) then
		str = str .. ("(%s)"):format(self.Length)
	end

	local keywords = {}
	if(self.IsUnsigned && self.IsMySQL) then table.insert(keywords, "UNSIGNED") end
	if(self.IsUnique) then table.insert(keywords, "UNIQUE") end
	if(self.IsPrimaryKey) then table.insert(keywords, "PRIMARY KEY") end
	if(self.IsAutoIncrement) then table.insert(keywords, self.IsMySQL && "AUTO_INCREMENT" || "AUTOINCREMENT") end
	if(!self.IsNullable) then table.insert(keywords, "NOT NULL") end
	if(self.DefaultValue) then table.insert(keywords, "DEFAULT '"..self.Table.DB:Escape(self.DefaultValue).."'") end

	return str.." "..(" "):Implode(keywords)
end

function colMeta:Escape(str)
	return "`"..self.Table.DB:Escape(str).."`"
end

function Threebow.Column(tbl)
	return setmetatable({
		Table = tbl,
		IsMySQL = tbl.DB.IsMySQL,
		IsNullable = false
	}, colMeta)
end
