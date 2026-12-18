-- oink.industries
-- lua source: addons/mutiny/lua/dupemarketplace/client/cl_ghost.lua
DupeMarket.GhostEntities = DupeMarket.GhostEntities or {}
DupeMarket.GhostToSpawn = {}
DupeMarket.GhostMode = 0
DupeMarket.GhostPurchaseId = 0
DupeMarket.Ghosting = false
DupeMarket.CurrentGhost = 1

local function MakeGhostFromTable(entData)
	if not entData.Model or entData.Model == "" then return nil end

	local ghost = ClientsideModel(entData.Model, RENDERGROUP_TRANSLUCENT)
	if not IsValid(ghost) then return nil end

	ghost:SetRenderMode(RENDERMODE_TRANSALPHA)
	ghost:SetColor(Color(255, 255, 255, 150))
	ghost:SetNoDraw(false)
	ghost:DestroyShadow()

	return ghost
end

function DupeMarket.RemoveGhosts()
	for _, ghost in pairs(DupeMarket.GhostEntities) do
		if IsValid(ghost) then
			ghost:Remove()
		end
	end

	DupeMarket.GhostEntities = {}
	DupeMarket.GhostToSpawn = {}
	DupeMarket.HeadGhost = nil
	DupeMarket.Ghosting = false
	DupeMarket.CurrentGhost = 1
	DupeMarket.GhostMode = 0
	DupeMarket.GhostPurchaseId = 0

	hook.Remove("Think", "DupeMarket.UpdateGhosts")
	hook.Remove("KeyPress", "DupeMarket.GhostControls")
	hook.Remove("PostDrawOpaqueRenderables", "DupeMarket.GhostHUD")
	timer.Remove("DupeMarket.PreviewTimeout")
end

function DupeMarket.StartGhosting()
	if not DupeMarket.GhostToSpawn or table.Count(DupeMarket.GhostToSpawn) == 0 then return end

	local headIdx = DupeMarket.HeadEntIndex or 1
	if DupeMarket.GhostToSpawn[headIdx] then
		local ghost = MakeGhostFromTable(DupeMarket.GhostToSpawn[headIdx])
		if IsValid(ghost) then
			DupeMarket.HeadGhost = ghost
			DupeMarket.GhostEntities[headIdx] = ghost
		end
	end

	DupeMarket.Ghosting = true
	DupeMarket.CurrentGhost = 1

	local sorted = {}
	for k, _ in pairs(DupeMarket.GhostToSpawn) do
		if k ~= headIdx then
			table.insert(sorted, k)
		end
	end

	local spawnIdx = 1
	hook.Add("Think", "DupeMarket.SpawnGhosts", function()
		if spawnIdx > #sorted then
			hook.Remove("Think", "DupeMarket.SpawnGhosts")
			return
		end

		local k = sorted[spawnIdx]
		local v = DupeMarket.GhostToSpawn[k]
		if v then
			local ghost = MakeGhostFromTable(v)
			if IsValid(ghost) then
				DupeMarket.GhostEntities[k] = ghost
			end
		end

		spawnIdx = spawnIdx + 1
	end)

	hook.Add("Think", "DupeMarket.UpdateGhosts", function()
		if not DupeMarket.Ghosting then return end

		local ply = LocalPlayer()
		if not IsValid(ply) then return end

		local trace = ply:GetEyeTrace()
		local pos = trace.HitPos
		local ang = Angle(0, ply:EyeAngles().y, 0)

		if DupeMarket.HeadZ then
			pos = pos + Vector(0, 0, DupeMarket.HeadZ)
		end

		local curHead = DupeMarket.HeadEntIndex or 1
		if IsValid(DupeMarket.HeadGhost) then
			DupeMarket.HeadGhost:SetPos(pos)
			DupeMarket.HeadGhost:SetAngles(ang)
		end

		for k, ghost in pairs(DupeMarket.GhostEntities) do
			if k == curHead then continue end
			if not IsValid(ghost) then continue end

			local entData = DupeMarket.GhostToSpawn[k]
			if not entData or not entData.PhysicsObjects or not entData.PhysicsObjects[0] then continue end

			local localPos = entData.PhysicsObjects[0].Pos
			local localAng = entData.PhysicsObjects[0].Angle

			local worldPos, worldAng = LocalToWorld(localPos, localAng, pos, ang)
			ghost:SetPos(worldPos)
			ghost:SetAngles(worldAng)
		end
	end)

	hook.Add("KeyPress", "DupeMarket.GhostControls", function(ply, key)
		if key == IN_ATTACK and DupeMarket.GhostMode == 1 then
			local trace = ply:GetEyeTrace()
			net.Start("DupeMarket.ConfirmSpawn")
			net.WriteUInt(DupeMarket.GhostPurchaseId, 32)
			net.WriteVector(trace.HitPos)
			net.WriteAngle(Angle(0, ply:EyeAngles().y, 0))
			net.SendToServer()

			DupeMarket.RemoveGhosts()

			if IsValid(DupeMarket.Frame) then
				DupeMarket.Frame:Remove()
			end
		elseif key == IN_ATTACK2 then
			DupeMarket.RemoveGhosts()
		end
	end)

	if DupeMarket.GhostMode == 0 then
		timer.Create("DupeMarket.PreviewTimeout", 30, 1, function()
			DupeMarket.RemoveGhosts()
			XeninUI:Notify("Preview expired", NOTIFY_GENERIC, 5, XeninUI.Theme.Accent)
		end)
	end

	hook.Add("PostDrawOpaqueRenderables", "DupeMarket.GhostHUD", function()
		if not DupeMarket.Ghosting then return end

		local ply = LocalPlayer()
		if not IsValid(ply) then return end

		local trace = ply:GetEyeTrace()
		local pos = trace.HitPos + Vector(0, 0, 50)

		local UI = DupeMarket.UI

		cam.Start3D2D(pos, Angle(0, ply:EyeAngles().y - 90, 90), 0.1)
			if DupeMarket.GhostMode == 1 then
				draw.SimpleTextOutlined("Left click to spawn", "DupeMarket.Ghost48", 0, 0, UI.Colors.Green, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, color_black)
				draw.SimpleTextOutlined("Right click to cancel", "DupeMarket.Ghost48", 0, 60, UI.Colors.Red, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, color_black)
			else
				draw.SimpleTextOutlined("Preview mode", "DupeMarket.Ghost48", 0, 0, XeninUI.Theme.Accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, color_black)
				draw.SimpleTextOutlined("Right click to close", "DupeMarket.Ghost48", 0, 60, UI.Colors.Red, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, color_black)
				local left = timer.TimeLeft("DupeMarket.PreviewTimeout")
				if left then
					draw.SimpleTextOutlined("Preview closes in " .. math.max(0, math.ceil(left)) .. "s", "DupeMarket.Ghost48", 0, 120, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER, 2, color_black)
				end
			end
		cam.End3D2D()
	end)
end

net.Receive("DupeMarket.GhostData", function()
	DupeMarket.RemoveGhosts()

	DupeMarket.GhostMode = net.ReadUInt(2)
	DupeMarket.GhostPurchaseId = net.ReadUInt(32)
	DupeMarket.HeadEntIndex = net.ReadUInt(16)
	DupeMarket.HeadZ = net.ReadFloat()
	DupeMarket.HeadOffset = net.ReadVector()
	DupeMarket.HeadAngle = net.ReadAngle()

	local cacheCount = net.ReadUInt(16)
	local cache = {}
	for i = 1, cacheCount do
		cache[i] = net.ReadString()
	end

	local entCount = net.ReadUInt(16)
	DupeMarket.GhostToSpawn = {}

	for i = 1, entCount do
		local entIdx = net.ReadUInt(16)
		local modelIdx = net.ReadUInt(16)

		local physCount = net.ReadUInt(8)
		local physObjs = {}
		for j = 1, physCount do
			local pIdx = net.ReadUInt(8)
			local pPos = net.ReadVector()
			local pAng = net.ReadAngle()
			physObjs[pIdx] = {Pos = pPos, Angle = pAng}
		end

		DupeMarket.GhostToSpawn[entIdx] = {
			Model = cache[modelIdx] or "",
			PhysicsObjects = physObjs,
		}
	end

	if IsValid(DupeMarket.Frame) then
		DupeMarket.Frame:Remove()
	end

	DupeMarket.StartGhosting()
end)

