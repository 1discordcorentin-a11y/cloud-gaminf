-- oink.industries
-- lua source: addons/mutiny/lua/threebow/database/sh_migrations.lua
local managerMeta = {}
managerMeta.__index = managerMeta

function managerMeta:InitTable(callback)
	self.DB:CreateTable(self.Options.tableName, function(bp)
		bp:Increments()
		bp:String("migration", 255):Unique()
	end):Execute(callback)
end

function managerMeta:GetRanMigrations(callback)
	self.DB:Query(self.Options.tableName)
		:Select()
		:OrderBy("migration", "DESC")
		:Execute(function(data)
			local tbl = {}

			for k, v in ipairs(data) do
				table.insert(tbl, v.migration)
			end

			callback(tbl)
		end)
end

function managerMeta:GetAllMigrations()
	if(!file.IsDir(self.Options.migrationsPath, "LUA")) then self.DB:Log("Migration path "..self.Options.migrationsPath.." does not exist!") end
	return file.Find(self.Options.migrationsPath.."/*.lua", "LUA")
end

function managerMeta:GetPendingMigrations(callback)
	if(self.RunningMigrations) then self.DB:Log("Tried to run migrations while already running migrations!") return end
	self.RunningMigrations = true

	self:GetRanMigrations(function(ran)
		local all = self:GetAllMigrations()
		local pending = {}

		for _, name in ipairs(all) do
			local isPending = true

			for _, name2 in ipairs(ran) do
				if(name == name2) then
					isPending = false
					break
				end
			end

			if(isPending) then table.insert(pending, name) end
		end

		self.RunningMigrations = false
		callback(pending)
	end)
end

function managerMeta:OperateMigration(name, action, query, callback)
	local path = self.Options.migrationsPath..name
	if(!file.Exists(path, "LUA")) then self.DB:Log("Tried to "..action.." nonexistant migration:", name) return end

	local tbl = include(path)
	tbl[action](self.DB, function()
		query:Execute(callback)
	end)
end

function managerMeta:RunMigration(name, callback)
	local query = self.DB:Query(self.Options.tableName):Insert({"migration"}, {name})
	self:OperateMigration(name, "up", query, callback)
end

function managerMeta:RollbackMigration(name, callback)
	local query = self.DB:Query(self.Options.tableName):Delete():Where({"migration", "=", name})
	self:OperateMigration(name, "down", query, callback)
end

function managerMeta:RollbackLatestMigration(callback)
	self:GetRanMigrations(function(migrations)
		local first = migrations[1]
		if(!first) then return callback(false) end

		self:RollbackMigration(first, function() callback(first) end)
	end)
end

function managerMeta:RunPendingMigrations(callback, preMigration, postMigration)
	self:GetPendingMigrations(function(pending)
		local function recurse(num)
			local migration = pending[num]
			if(!migration) then callback() return end

			preMigration(migration)
			self:RunMigration(migration, function()
				postMigration(migration)
				recurse(num+1)
			end)
		end

		recurse(1)
	end)
end

function Threebow.MigrationManager(database, options)
	return setmetatable({
		DB = database,
		Options = options
	}, managerMeta)
end
