-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_hud/cl_core.lua
MutinyHUD = MutinyHUD or {}

MutinyHUD.Elements = MutinyHUD.Elements or {}
MutinyHUD.Order = MutinyHUD.Order or {}
MutinyHUD.Groups = MutinyHUD.Groups or {}
MutinyHUD.Layout = MutinyHUD.Layout or {}
MutinyHUD.Resolved = MutinyHUD.Resolved or {}

local Elements = MutinyHUD.Elements
local Order = MutinyHUD.Order
local Groups = MutinyHUD.Groups
local Resolved = MutinyHUD.Resolved

function MutinyHUD.DesignScale()
	return ScrH() / 1080
end

local DesignScale = MutinyHUD.DesignScale

local function GroupIndex(name)
	for i = 1, #Groups do
		if Groups[i] == name then return i end
	end
	Groups[#Groups + 1] = name
	return #Groups
end

function MutinyHUD.Register(id, def)
	if not isstring(id) or not istable(def) then return end

	local element = Elements[id]

	if not element then
		element = {}
		Elements[id] = element
		Order[#Order + 1] = id
	end

	element.id = id
	element.label = def.label or id
	element.group = def.group or "General"
	element.x = def.x or 0
	element.y = def.y or 0
	element.w = def.w or 200
	element.h = def.h or 60
	element.ax = def.ax or 0
	element.ay = def.ay or 0
	element.minScale = def.minScale or 0.6
	element.maxScale = def.maxScale or 2
	element.scalable = def.scalable ~= false
	element.hideable = def.hideable ~= false
	element.defaultHidden = def.defaultHidden == true
	element.bounds = def.bounds
	element.available = def.available
	element.apply = def.apply or element.apply

	GroupIndex(element.group)

	MutinyHUD.Resolve(id)

	return element
end

function MutinyHUD.Bind(id, apply)
	local element = Elements[id]
	if not element then return end

	element.apply = apply
	MutinyHUD.Resolve(id)
end

function MutinyHUD.Available(id)
	local element = Elements[id]
	if not element then return false end
	if not element.available then return true end

	local ok, result = pcall(element.available)
	if not ok then return false end

	return result and true or false
end

function MutinyHUD.Resolve(id)
	local element = Elements[id]
	if not element then return end

	local entry = MutinyHUD.Layout[id]
	local ss = DesignScale()
	local scrw, scrh = ScrW(), ScrH()

	local ax = entry and entry.ax or element.ax
	local ay = entry and entry.ay or element.ay
	local ox = entry and entry.x or element.x
	local oy = entry and entry.y or element.y

	local scale = 1
	if element.scalable and entry and entry.s then
		scale = math.Clamp(entry.s, element.minScale, element.maxScale)
	end

	local defaultX = element.ax * scrw + element.x * ss
	local defaultY = element.ay * scrh + element.y * ss

	local rawX = ax * scrw + ox * ss
	local rawY = ay * scrh + oy * ss

	local state = Resolved[id] or {}
	state.x = math.Round(rawX)
	state.y = math.Round(rawY)
	state.dx = defaultX
	state.dy = defaultY
	state.scale = scale
	state.opacity = math.Clamp(tonumber(entry and entry.opacity) or 1, 0, 1)
	if entry and entry.hidden ~= nil then
		state.hidden = entry.hidden
	else
		state.hidden = element.defaultHidden or false
	end
	state.tx = math.Round(rawX - defaultX * scale)
	state.ty = math.Round(rawY - defaultY * scale)

	local bw, bh = element.w, element.h
	if element.bounds then
		local ok, cw, ch = pcall(element.bounds)
		if ok and cw and ch then bw, bh = cw, ch end
	end

	state.w = bw * ss * scale
	state.h = bh * ss * scale

	Resolved[id] = state

	if element.apply then
		local ok, err = pcall(element.apply, state.x, state.y, state.w, state.h, scale, state.hidden)
		if not ok then
			ErrorNoHalt("[MUTINY HUD] apply failed for " .. id .. ": " .. tostring(err) .. "\n")
		end
	end

	return state
end

function MutinyHUD.ResolveAll()
	for i = 1, #Order do
		MutinyHUD.Resolve(Order[i])
	end
end

function MutinyHUD.Get(id)
	return Resolved[id]
end

function MutinyHUD.Opacity(id)
	local state = Resolved[id]
	return state and state.opacity or 1
end

function MutinyHUD.Origin(id)
	local state = Resolved[id]
	if not state then return 0, 0, 1 end
	return state.x, state.y, state.scale
end

function MutinyHUD.Hidden(id)
	local state = Resolved[id]
	return state and state.hidden or false
end

local function Entry(id)
	local entry = MutinyHUD.Layout[id]
	if not entry then
		entry = {}
		MutinyHUD.Layout[id] = entry
	end
	return entry
end

local function PickAnchor(value, size)
	local frac = value / size
	if frac < 0.34 then return 0 end
	if frac > 0.66 then return 1 end
	return 0.5
end

function MutinyHUD.SetOrigin(id, screenX, screenY)
	local element = Elements[id]
	if not element then return end

	local ss = DesignScale()
	local scrw, scrh = ScrW(), ScrH()
	local state = Resolved[id]

	local ax = PickAnchor(screenX + (state and state.w or 0) * 0.5, scrw)
	local ay = PickAnchor(screenY + (state and state.h or 0) * 0.5, scrh)

	local entry = Entry(id)
	entry.ax = ax
	entry.ay = ay
	entry.x = (screenX - ax * scrw) / ss
	entry.y = (screenY - ay * scrh) / ss

	MutinyHUD.Resolve(id)
end

function MutinyHUD.SetScale(id, scale)
	local element = Elements[id]
	if not element or not element.scalable then return end

	local entry = Entry(id)
	entry.s = math.Clamp(scale, element.minScale, element.maxScale)

	if not entry.ax then
		entry.ax = element.ax
		entry.ay = element.ay
		entry.x = element.x
		entry.y = element.y
	end

	MutinyHUD.Resolve(id)
end

function MutinyHUD.SetOpacity(id, opacity)
	if not Elements[id] then return end
	opacity = tonumber(opacity)
	if not opacity or opacity ~= opacity then return end
	Entry(id).opacity = math.Clamp(opacity, 0, 1)
	MutinyHUD.Resolve(id)
end

function MutinyHUD.SetHidden(id, hidden)
	local element = Elements[id]
	if not element or not element.hideable then return end

	Entry(id).hidden = hidden and true or false

	MutinyHUD.Resolve(id)
end

function MutinyHUD.Reset(id)
	if id then
		MutinyHUD.Layout[id] = nil
		MutinyHUD.Resolve(id)
		return
	end

	MutinyHUD.Layout = {}
	MutinyHUD.ResolveAll()
end

hook.Add("OnScreenSizeChanged", "MutinyHUD.Rescale", function()
	MutinyHUD.ResolveAll()
end)

