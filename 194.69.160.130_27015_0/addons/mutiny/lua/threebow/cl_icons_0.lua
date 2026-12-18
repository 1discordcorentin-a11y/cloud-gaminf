-- oink.industries
-- lua source: addons/mutiny/lua/threebow/cl_icons.lua

function Threebow.IconSet(iconUrls, path, cb)
	local set = {}
	local count = 0
	local iconAmt = table.Count(iconUrls)

	local function settled()
		count = count + 1

		if(count == iconAmt && cb) then
			cb(set)
		end
	end

	for name, url in pairs(iconUrls) do
		Threebow.Download((path || "")..util.CRC(name..url).."."..string.GetExtensionFromFilename(url), url, function(path)
			set[name] = Material(path, "unlitgeneric")
			settled()
		end, function(reason)
			ErrorNoHalt("Threebow Lib: icon download failed ("..url..") ("..tostring(reason)..")\n")
			settled()
		end)
	end

	return set
end
