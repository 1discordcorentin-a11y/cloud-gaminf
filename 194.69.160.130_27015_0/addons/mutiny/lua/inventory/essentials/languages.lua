-- oink.industries
-- lua source: addons/mutiny/lua/inventory/essentials/languages.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

XeninInventory.Languages = XeninInventory.Languages or {}

function XeninInventory:CreateLanguage(name, tbl)
  self.Languages[name] = tbl
end

function XeninInventory:GetPhrase(phrase, replacement)
  local str = self.Languages["English"][phrase]
  if (!str) then return phrase end

  if replacement then
    for i, v in pairs(replacement) do
      str = str:Replace(":" .. i .. ":", v)
    end
  end

  return str
end

