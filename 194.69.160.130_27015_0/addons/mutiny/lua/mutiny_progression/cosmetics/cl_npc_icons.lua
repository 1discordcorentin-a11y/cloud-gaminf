-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/cosmetics/cl_npc_icons.lua
MutinyNPCIcons = MutinyNPCIcons or {}

local CDN = "https://cdn.mty.gg/mutinymap/"
local DIR = "mutiny_map/icons"

file.CreateDir(DIR)

local mats = {}
local fetching = {}
local retryAt = {}

local function IconPath(name)
	return DIR .. "/" .. string.gsub(name, "[^%w_%-]", "_") .. ".png"
end

local function IsPNG(head)
	return head and #head >= 4 and head:sub(1, 4) == "\137PNG"
end

local function LoadIcon(name)
	local path = IconPath(name)
	if not file.Exists(path, "DATA") then return nil end

	local handle = file.Open(path, "rb", "DATA")
	if handle then
		local head = handle:Read(4)
		handle:Close()
		if not IsPNG(head) then
			file.Delete(path)
			return nil
		end
	end

	local mat = Material("../data/" .. path, "smooth mips")
	if mat and not mat:IsError() then
		mats[name] = mat
		return mat
	end

	file.Delete(path)

	return nil
end

function MutinyNPCIcons.Get(name, fallback)
	if not name or name == "" then return fallback end
	if mats[name] then return mats[name] end

	if (retryAt[name] or 0) > CurTime() then return fallback end

	local mat = LoadIcon(name)
	if mat then return mat end

	if not fetching[name] then
		fetching[name] = true

		http.Fetch(CDN .. name .. ".png", function(body, _, _, code)
			fetching[name] = nil

			if code == 200 and IsPNG(body) then
				file.Write(IconPath(name), body)
				LoadIcon(name)
			else
				retryAt[name] = CurTime() + 120
			end
		end, function()
			fetching[name] = nil
			retryAt[name] = CurTime() + 120
		end)
	end

	return fallback
end

