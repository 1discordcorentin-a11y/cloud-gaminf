-- oink.industries
-- lua source: addons/mutiny/lua/threebow/database/sh_database.lua
local dbMeta = {}
dbMeta.__index = dbMeta

function dbMeta:Connect(callback)
	if(!self.IsMySQL) then callback() return end

	self.DB = mysqloo.connect(
		self.Options.host || "localhost",
		self.Options.username || "root",
		self.Options.password,
		self.Options.database,
		self.Options.port || 3306
	)

	self.DB.onConnected = callback
	self.DB.onConnectionFailed = function(s, err)
		self:Log("Database Connection Error:", err)
	end

	self.DB:connect()
end

function dbMeta:Disconnect()
	if(self.IsMySQL) then
		self.DB:disconnect()
	end
end

function dbMeta:Query(tableName)
	return Threebow.Query(self, self:TableName(tableName))
end

function dbMeta:QueryOne(tableName)
	local q = self:Query(tableName)
	q.IsOne = true
	return q
end

function dbMeta:CreateTable(name, fn)
	local tbl = Threebow.Table(self, self:TableName(name))
	tbl:Build(fn)
	return tbl
end

function dbMeta:DropTable(name, callback)
	self:RawQuery("DROP TABLE `"..self:TableName(name).."`", callback)
end

function dbMeta:TableName(name)
	return (self.Options.tablePrefix || "")..name
end

function dbMeta:Escape(str)
	str = tostring(str)

	if(self.IsMySQL) then
		local escaped = self.DB:escape(str)
		return escaped
	else
		return sql.SQLStr(str, true)
	end
end

local function numberify(tbl)
	for k, v in pairs(tbl) do
		if(istable(v)) then
			tbl[k] = numberify(v)
		end

		local num = tonumber(v)
		if(num != nil) then tbl[k] = num end
	end

	return tbl
end

function dbMeta:RawQuery(str, callback, isOne)
	if(callback == nil) then callback = function() end end

	if(self.IsMySQL) then
		local query = self.DB:query(str)

		query.onSuccess = function(s, data)
			callback(Either(isOne, data[1], data))
		end

		query.onError = function(s, err)
			self:Log("MySQL Query Error:", err, str)
		end

		query:start()
	else
		local result = isOne && sql.QueryRow(str) || sql.Query(str)

		if(result == false) then
			self:Log("SQLite Query Error:", sql.LastError(), str)
		else
			callback(numberify(result || {}))
		end
	end
end

function dbMeta:Log(...)
	if(isfunction(self.Options.log)) then
		self.Options.log(...)
	elseif(self.Options.log == nil) then
		print(...)
	end
end

function Threebow.Database(options)
	return setmetatable({
		Options = options,
		IsMySQL = SERVER && options.driver == "mysql"
	}, dbMeta)
end
