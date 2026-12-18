-- oink.industries
-- lua source: addons/mutiny/lua/zclib/generic/cl_avatar.lua
if SERVER then return end
zclib = zclib or {}
zclib.Avatar = zclib.Avatar or {}

local AVATAR_IMAGE_CACHE_EXPIRES = 86400
local default = Material("vgui/avatar_default")
function zclib.Avatar.GetMaterial(steamid64, callback)

	if steamid64 == nil then
		return callback(default)
	end

	local fallback
	if os.time() - file.Time("avatars/" .. steamid64 .. ".png", "DATA") > AVATAR_IMAGE_CACHE_EXPIRES then
		fallback = Material("../data/avatars/" .. steamid64 .. ".png", "smooth")
	elseif os.time() - file.Exists("avatars/" .. steamid64 .. ".jpg", "DATA") > AVATAR_IMAGE_CACHE_EXPIRES then
		fallback = Material("../data/avatars/" .. steamid64 .. ".jpg", "smooth")
	end

	if not fallback or fallback:IsError() then
		fallback = default
	else

		return callback(fallback)
	end

	http.Fetch("https://steamcommunity.com/profiles/" .. steamid64 .. "?xml=1",

		function(body, size, headers, code)

			if size == 0 or code < 200 or code > 299 then return callback(fallback, steamid64) end

			local url, fileType = body:match("<avatarFull>.-(https?://%S+%f[%.]%.)(%w+).-</avatarFull>")
			if not url or not fileType then return callback(fallback, steamid64) end
			if fileType == "jpeg" then fileType = "jpg" end

			http.Fetch(url .. fileType,

				function(body, size, headers, code)
					if size == 0 or code < 200 or code > 299 then return callback(fallback, steamid64) end

					local cachePath = "avatars/" .. steamid64 .. "." .. fileType
					file.CreateDir("avatars")
					file.Write(cachePath, body)

					local material = Material("../data/" .. cachePath, "smooth")
					if material:IsError() then

						file.Delete(cachePath)
						callback(fallback, steamid64)
					else

						callback(material, steamid64)
					end

				end,

				function() callback(fallback, steamid64) end

			)
		end,

		function() callback(fallback, steamid64) end
	)
end

local function clearCachedAvatars()
    for _, f in ipairs(file.Find("avatars/*", "DATA")) do
        file.Delete("avatars/" .. f)
    end

    hook.Remove("InitPostEntity", "clearCachedAvatars")
end
hook.Add("InitPostEntity", "clearCachedAvatars", clearCachedAvatars)

