-- oink.industries
-- lua source: addons/mutiny/lua/zgoldwash/sieve/sh_sieve.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

zgw = zgw or {}
zgw.Sieve = zgw.Sieve or {}

function zgw.Sieve.HasWater(swep)
    local HasWater = true
    if zgw.config.Sieve.NeedsWater == true then

        HasWater = false
        local ply = swep:GetOwner()
        HasWater = ply:WaterLevel() > 0
    end
    return HasWater
end

