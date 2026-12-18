-- oink.industries
-- lua source: addons/mutiny/lua/threebow/sh_npcsaving.lua

local function setupServer(ENT, db, languageManager)
	function ENT:SetSaved()
		self:SetSavedPos(self:GetPos())
		self:SetSavedAng(self:GetAngles())
	end

	function ENT:Save(ply)
		if(self.Saving) then return end
		self.Saving = true

		local pos = tostring(self:GetPos())
		local ang = tostring(self:GetAngles())

		local query = db:Query("npcs")

		if(self.ID) then
			query:Update(
					{"position", pos},
					{"angle", ang}
				)
				:Where({"id", "=", self.ID})
		else
			query:Insert({"position", "angle"}, {pos, ang})
		end

		query:Execute(function()
			if(!self.ID) then
				db:Query("npcs")
					:Select("id")
					:OrderBy("id", "DESC")
					:Limit(1)
					:Execute(function(tbl)
						self.ID = tbl[1].id
						self:FinishSaving(ply)
					end)
			else self:FinishSaving(ply) end
		end)
	end

	function ENT:Delete(ply)
		if(!self.ID) then
			self:RemoveAndNotify(ply)
			return
		end

		db:Query("npcs")
			:Delete()
			:Where({"id", "=", self.ID})
			:Execute(function()
				self:RemoveAndNotify(ply)
			end)
	end

	function ENT:RemoveAndNotify(ply)
		if(!IsValid(ply)) then return end
		self:Remove()
		Threebow.Notify(ply, NOTIFY_GENERIC, 3, languageManager("npc_removed"))
	end

	function ENT:FinishSaving(ply)
		if(!IsValid(ply)) then return end
		self.Saving = false
		self:SetSaved()
		Threebow.Notify(ply, NOTIFY_GENERIC, 3, languageManager("npc_saved"))
	end
end

local function setupShared(ENT)
	function ENT:SetupDataTables()
		self:NetworkVar("Vector", 0, "SavedPos")
		self:NetworkVar("Angle", 0,"SavedAng")
	end

	function ENT:HasDeviated()
		local ang1 = self:GetSavedAng()
		local ang2 = self:GetAngles()

		return self:GetSavedPos():DistToSqr(self:GetPos()) > 0.01
			|| math.abs(ang1.y - ang2.y) > 0.05
			|| math.abs(ang1.p - ang2.p) > 0.05
			|| math.abs(ang1.r - ang2.r) > 0.05
	end
end

function Threebow.SetupSavedNPC(ENT, db, languageManager)
	if(SERVER) then
		setupServer(ENT, db, languageManager)
	end

	setupShared(ENT)
end

function Threebow.NPCSpawner(db, class)
	return function()
		db:Query("npcs")
			:Select()
			:Execute(function(npcs)
				for _, data in pairs(npcs) do
					local npc = ents.Create(class)
					npc:SetPos(util.StringToType(data.position, "Vector"))
					npc:SetAngles(util.StringToType(data.angle, "Angle"))
					npc:SetSaved()
					npc:Spawn()

					npc.ID = data.id
				end
			end)
	end
end
