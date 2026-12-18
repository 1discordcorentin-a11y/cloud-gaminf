-- oink.industries
-- lua source: addons/mutiny/lua/bkeypads/bkeypads_custom_access.lua
bKeypads.CustomAccess:Reset()

bKeypads:AddCustomGroup("Police", function(keypad, ply, keycard)
	return ply:isCP()
end)

bKeypads:AddCustomGroup("Party", function(keypad, ply, keycard)
	local owner = keypad:CPPIGetOwner()
	if not owner:GetParty() or not ply:GetParty() then return false end
	if owner:GetParty() == ply:GetParty() then return true else return false end
end)

bKeypads:AddCustomGroup("Gang", function(keypad, ply, keycard)
	local ply2 = keypad:CPPIGetOwner()
	return ply:GangGetGroupDataCheck(ply2)
end)
