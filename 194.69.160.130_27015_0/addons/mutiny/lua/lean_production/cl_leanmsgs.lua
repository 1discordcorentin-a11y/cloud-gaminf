-- oink.industries
-- lua source: addons/mutiny/lua/lean_production/cl_leanmsgs.lua
if !CLIENT then return end

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

net.Receive("lean_msg", function()
	local msg = net.ReadString()
	MutinyChat.AddText("Lean", lean_updated.prefixcol.val,lean_updated.prefix.val .. " ",Color(255,255,255),msg)
end)
