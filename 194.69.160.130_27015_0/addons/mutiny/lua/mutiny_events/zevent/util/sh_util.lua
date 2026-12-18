-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_events/zevent/util/sh_util.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

zpn = zpn or {}

function zpn.Print(msg)
	MsgC(Color(226, 147, 45), "[Zero´s PumpkinNight] -> ", Color(255, 255, 255), msg .. "\n")
end

if (CLIENT) then

	function zpn.CandyIcon(candy,max)
		if candy >= max then
			return "zpn_candy_large"
		elseif candy >= max / 2 then
			return "zpn_candy_medium"
		else
			return "zpn_candy_small"
		end
	end
end


