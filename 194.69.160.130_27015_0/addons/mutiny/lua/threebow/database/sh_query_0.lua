-- oink.industries
-- lua source: addons/mutiny/lua/threebow/database/sh_query.lua
local queryMeta = {}
queryMeta.__index = queryMeta

local OPS = {SELECT = 1, DELETE = 2, UPDATE = 3, INSERT = 4, TRUNCATE = 5}

function queryMeta:Select(...)
	self.Type = OPS.SELECT

	self.Attributes = {}
	for _, name in ipairs({...}) do
		local split = ("."):Explode(name)
		local escaped = Threebow.Map(split, function(s) return self:CleanTableName().."."..self:EncloseValue(s) end)
		table.insert(self.Attributes, ("."):Implode(escaped))
	end

	return self
end

function queryMeta:Delete()
	self.Type = OPS.DELETE
	return self
end

function queryMeta:Update(...)
	self.Type = OPS.UPDATE

	self.UpdateAttrs = {}
	for _, attr in ipairs({...}) do
		local col = self.DB:Escape(attr[1])
		local value = self.DB:Escape(attr[2])
		table.insert(self.UpdateAttrs, ("`%s` = '%s'"):format(col, value))
	end

	return self
end

function queryMeta:Insert(cols, values, upsert)
	self.Type = OPS.INSERT

	self.InsertColumns = {}
	for _, col in ipairs(cols) do
		table.insert(self.InsertColumns, "`"..col.."`")
	end

	values = istable(values[1]) && values || {values}

	self.InsertValues = {}
	for _, set in ipairs(values) do
		local tbl = {}
		for _, val in ipairs(set) do
			table.insert(tbl, "'"..self.DB:Escape(val).."'")
		end
		table.insert(self.InsertValues, tbl)
	end

	if(upsert) then
		self.IsUpsert = true
	end

	return self
end

function queryMeta:Truncate()
	self.Type = OPS.TRUNCATE
	return self
end

function queryMeta:Where(...)
	self.WhereConds = {}
	for _, cond in ipairs({...}) do
		local left = self.DB:Escape(cond[1])
		local op = cond[2]
		local right = self.DB:Escape(cond[3])
		table.insert(self.WhereConds, ("`%s` %s '%s'"):format(left, op, right))
	end
	return self
end

function queryMeta:Join(otherTableName, colName, otherColName)
	self.JoinConds = {
		otherTableName = self.DB:TableName(otherTableName),
		colName = colName || "id",
		otherColName = otherColName || "id"
	}
	return self
end

function queryMeta:OrderBy(...)
	local tbl = {...}
	local values = istable(tbl[1]) && tbl || {tbl}

	self.OrderClauses = {}
	for _, clause in ipairs(values) do
		table.insert(self.OrderClauses, {"`"..clause[1].."`", clause[2]})
	end

	return self
end

function queryMeta:Order(...)
	Threebow.Deprecate("Query#Order", "Query#OrderBy")
	return self:OrderBy(...)
end

function queryMeta:Limit(num)
	self.LimitTo = num
	return self
end

function queryMeta:ToRaw()
	if(self.Type == OPS.SELECT) then
		return "SELECT "..self:AttributeStr().. " FROM "..self:CleanTableName()..self:JoinStr()..self:WhereStr()..self:OrderStr()..self:LimitStr()
	elseif(self.Type == OPS.DELETE) then
		return "DELETE FROM "..self:CleanTableName()..self:JoinStr()..self:WhereStr()
	elseif(self.Type == OPS.UPDATE) then
		return "UPDATE "..self:CleanTableName().." SET "..self:UpdateStr()..self:JoinStr()..self:WhereStr()
	elseif(self.Type == OPS.INSERT) then
		return "INSERT INTO "..self:CleanTableName().." ("..self:InsertStr()..")"..self:ValueStr().." "..self:UpsertStr()
	elseif(self.Type == OPS.TRUNCATE) then
		return (self.DB.IsMySQL && "TRUNCATE TABLE " || "DELETE FROM ")..self:CleanTableName()
	end
end

function queryMeta:Execute(callback)
	if(Threebow.DEBUG) then
		print(self:ToRaw())
	end

	self.DB:RawQuery(self:ToRaw(), callback, self.IsOne)
end

function queryMeta:EncloseValue(str)
	return "`"..str.."`"
end

function queryMeta:CleanTableName()
	return self:EncloseValue(self.TableName)
end

function queryMeta:WhereStr()
	if(!self.WhereConds) then return "" end
	return " WHERE "..(" AND "):Implode(self.WhereConds)
end

function queryMeta:AttributeStr()
	if(!self.Attributes || #self.Attributes < 1) then return self.DB.IsMySQL && "`*`" || "*" end
	return (", "):Implode(self.Attributes)
end

function queryMeta:UpdateStr()
	return (", "):Implode(self.UpdateAttrs)
end

function queryMeta:InsertStr()
	return (", "):Implode(self.InsertColumns)
end

function queryMeta:UpsertStr()
	if(!self.IsUpsert) then return "" end

	if(self.DB.IsMySQL) then
		local tbl = {}

		for k, col in ipairs(self.InsertColumns) do
			tbl[k] = ("%s = %s"):format(col, self.InsertValues[1][k])
		end

		return "ON DUPLICATE KEY UPDATE "..(", "):Implode(tbl)
	else
		return ""
	end
end

function queryMeta:ValueStr()
	local str = " VALUES "

	local tbl = {}
	for _, set in ipairs(self.InsertValues) do
		table.insert(tbl, "("..(", "):Implode(set)..")")
	end

	return str..(", "):Implode(tbl)
end

function queryMeta:FormatSet(set)
	local tbl = {}
	for _, val in ipairs(set) do
		table.insert(tbl, "'"..self.DB:Escape(val).."'")
	end
	return (", "):Implode(tbl)
end

function queryMeta:JoinStr()
	if(!self.JoinConds) then return " " end

	return (" JOIN `%s` ON `%s`.`%s` = `%s`.`%s` "):format(
		self.JoinConds.otherTableName,
		self.TableName,
		self.JoinConds.colName,
		self.JoinConds.otherTableName,
		self.JoinConds.otherColName
	)
end

function queryMeta:OrderStr()
	if(!self.OrderClauses) then return " " end
	local tbl = Threebow.Map(self.OrderClauses, function(c) return (" "):Implode(c) end)
	return (" ORDER BY %s "):format((", "):Implode(tbl))
end

function queryMeta:LimitStr()
	if(!self.LimitTo) then return " " end
	return (" LIMIT %d"):format(self.LimitTo)
end

function Threebow.Query(database, tableName)
	return setmetatable({
		DB = database,
		TableName = tableName
	}, queryMeta)
end
