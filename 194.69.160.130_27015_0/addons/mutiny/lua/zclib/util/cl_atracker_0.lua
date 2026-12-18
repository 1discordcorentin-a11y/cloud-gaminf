-- oink.industries
-- lua source: addons/mutiny/lua/zclib/util/cl_atracker.lua
if SERVER then return end
zclib = zclib or {}

zclib.CachedFonts = zclib.CachedFonts or {}
local oldFontFunc = surface.CreateFont
function surface.CreateFont(name,data)

	zclib.CachedFonts[name] = true
	oldFontFunc(name,data)
end

zclib.CachedEffects = zclib.CachedEffects or {}
local oldPrecacheFunc = PrecacheParticleSystem
function PrecacheParticleSystem(name)
	zclib.CachedEffects[name] = true
	hook.Run("zclib_OnParticleSystemPrecached", name)
	oldPrecacheFunc(name)
end

function zclib.GetCachedEffects()
	local FoundEffects = {}

	for k, v in pairs(zclib.CachedEffects) do
		table.insert(FoundEffects, k)
	end

	return FoundEffects
end

timer.Simple(2,function()
	for k,v in pairs(zclib.CachedEffects) do
		hook.Run("zclib_OnParticleSystemPrecached", k)
	end
end)

