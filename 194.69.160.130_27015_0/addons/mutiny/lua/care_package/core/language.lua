-- oink.industries
-- lua source: addons/mutiny/lua/care_package/core/language.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

CarePackage.Languages = CarePackage.Languages or {}

function CarePackage:CreateLanguage(name, tbl)
	self.Languages[name] = tbl
end

function CarePackage:GetPhrase(phrase, replacement)
	local str = self.Languages[CarePackage.Config.Language][phrase] or "No Phrase"

	if (replacement) then
		for i, v in pairs(replacement) do
			str = str:Replace(":" .. i .. ":", v)
		end
	end

	return str
end
