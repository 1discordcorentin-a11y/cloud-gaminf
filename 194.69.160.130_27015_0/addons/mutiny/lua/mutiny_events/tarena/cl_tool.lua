-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/tarena/cl_tool.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

net.Receive("tarena_tool_prop", function()
	local ent = net.ReadEntity()
	local ply = LocalPlayer()

	ply.tarenatool = ply.tarenatool or {}
	ply.tarenatool["props"] = ply.tarenatool["props"] or {}

	MutinyChat.AddText("Arena", Color(255, 50, 50), "tArena: ", Color(255, 255, 255), "Prop has been added!")

	ent.oldcolor = ent:GetColor()
	ent.oldmaterial = ent:GetMaterial()

	table.insert(ply.tarenatool["props"], ent)

	ent:SetColor(Color(0, 0, 50, 100))
	ent:SetMaterial("models/debug/debugwhite")
	ent:SetRenderMode(RENDERMODE_TRANSCOLOR)

	tarena.tool.propsselected:AddLine(ent:GetModel())
end)

net.Receive("tarena_tool_prop_remove", function()
	local ent = net.ReadEntity()
	local key = table.KeyFromValue(LocalPlayer().tarenatool.props, ent)

	if IsValid(ent) then
		ent:SetColor(ent.oldcolor)
		ent:SetMaterial(ent.oldmaterial)
	end

	tarena.tool.propsselected:RemoveLine(key)
	LocalPlayer().tarenatool.props[key] = nil
end)

net.Receive("tarena_tool_position", function()
	local pos = net.ReadVector()
	local ply = LocalPlayer()

	ply.tarenatool = ply.tarenatool or {}
	ply.tarenatool["positions"] = ply.tarenatool["positions"] or {}

	MutinyChat.AddText("Arena", Color(255, 50, 50), "tArena: ", Color(255, 255, 255), "Spawn point added!")
	table.insert(ply.tarenatool["positions"], pos)
	tarena.tool.posselected:AddLine(pos)
end)

net.Receive("tarena_arenacreated", function()
	tarena.tool.posselected:Clear()
	tarena.tool.arenaname:SetValue("")
	tarena.tool.arenamax:SetValue("")

	net.Start("tarena_tool_position")
		net.WriteInt(0, 8)
	net.SendToServer()
end)

net.Receive("tarena_updateclasses", function()
	tarena.config.classes = net.ReadTable()
end)
