-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/cl_storage.lua
MutinyHUD = MutinyHUD or {}

local DIR = "mutiny"
local FILE = DIR .. "/hud_layout.json"
local PREFIX = "MTYHUD1:"
local VERSION = 1
local MAXCODE = 32768
local MAXJSON = 262144

local function Sanitise(source)
	local clean = {}

	for id, entry in pairs(source) do
		if isstring(id) and #id <= 64 and istable(entry) then
			local element = MutinyHUD.Elements[id]
			local out = {}

			if entry.x and entry.y and entry.ax and entry.ay then
				out.x = math.Clamp(tonumber(entry.x) or 0, -20000, 20000)
				out.y = math.Clamp(tonumber(entry.y) or 0, -20000, 20000)
				out.ax = math.Clamp(tonumber(entry.ax) or 0, 0, 1)
				out.ay = math.Clamp(tonumber(entry.ay) or 0, 0, 1)
			end

			if entry.s and (not element or element.scalable) then
				out.s = math.Clamp(tonumber(entry.s) or 1, element and element.minScale or 0.25, element and element.maxScale or 4)
			end

			local opacity = tonumber(entry.opacity)
			if opacity and opacity == opacity then
				out.opacity = math.Clamp(opacity, 0, 1)
			end

			if entry.hidden and (not element or element.hideable) then
				out.hidden = true
			elseif entry.hidden == false and (not element or element.defaultHidden) then
				out.hidden = false
			end

			if next(out) then
				clean[id] = out
			end
		end
	end

	return clean
end

function MutinyHUD.Save()
	if not file.IsDir(DIR, "DATA") then
		file.CreateDir(DIR)
	end

	file.Write(FILE, util.TableToJSON({
		version = VERSION,
		elements = Sanitise(MutinyHUD.Layout),
	}))
end

function MutinyHUD.Load()
	local raw = file.Read(FILE, "DATA")

	if raw then
		local payload = util.JSONToTable(raw)
		if payload and istable(payload.elements) then
			MutinyHUD.Layout = Sanitise(payload.elements)
		end
	end

	MutinyHUD.ResolveAll()
end

function MutinyHUD.Export()
	local compressed = util.Compress(util.TableToJSON({
		version = VERSION,
		elements = Sanitise(MutinyHUD.Layout),
	}))

	if not compressed then return "" end

	return PREFIX .. util.Base64Encode(compressed, true)
end

function MutinyHUD.Import(code)
	if not isstring(code) then return false, "Nothing to import." end

	code = string.gsub(string.Trim(code), "%s", "")
	if code == "" then return false, "Nothing to import." end
	if #code > MAXCODE then return false, "That layout code is too long." end

	local body = string.match(code, "^" .. PREFIX .. "(.+)$")
	if not body then return false, "That is not a MUTINY HUD layout code." end

	local decoded = util.Base64Decode(body)
	if not decoded or decoded == "" then return false, "That layout code is corrupt." end

	local json = util.Decompress(decoded, MAXJSON)
	if not json or json == "" then return false, "That layout code is corrupt." end

	local payload = util.JSONToTable(json)
	if not payload or not istable(payload.elements) then
		return false, "That layout code is corrupt."
	end

	MutinyHUD.Layout = Sanitise(payload.elements)
	MutinyHUD.ResolveAll()
	MutinyHUD.Save()

	return true
end

hook.Add("ShutDown", "MutinyHUD.SaveOnShutdown", function()
	if not istable(MutinyHUD.Layout) or not next(MutinyHUD.Layout) then return end

	MutinyHUD.Save()
end)

