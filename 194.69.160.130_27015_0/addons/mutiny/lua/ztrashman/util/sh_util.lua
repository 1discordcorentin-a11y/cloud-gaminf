-- oink.industries
-- lua source: addons/mutiny/lua/ztrashman/util/sh_util.lua
ztm = ztm or {}
ztm.util = ztm.util or {}

local EntMeta = FindMetaTable("Entity")
local EntGetPos = EntMeta.GetPos

function ztm.Print(msg)
	print("[Zero´s Trashman] " .. msg)
end

if (CLIENT) then

	function ztm.util.UpdateEntityVisuals(ent)
		if zclib.util.InDistance(EntGetPos(LocalPlayer()), ent:GetPos(), 1000) then

			local curDraw = CurTime()

			if ent.LastDraw == nil then
				ent.LastDraw = CurTime()
			end

			if ent.LastDraw < (curDraw - 1) then

				ent:UpdateVisuals()
			end

			ent.LastDraw = curDraw
		end
	end
end

