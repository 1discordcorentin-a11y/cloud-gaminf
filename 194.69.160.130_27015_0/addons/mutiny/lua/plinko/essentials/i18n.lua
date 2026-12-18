-- oink.industries
-- lua source: addons/mutiny/lua/plinko/essentials/i18n.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local i18n
do
    local _class_0
    local _base_0 = {
        setLanguage = function(self, lang, tbl)
            self.lang:SetActiveLanguage(lang)
            self.lang:SetLocalLanguage(lang, Plinko.Lang[lang])
        end,
        get = function(self, phrase, replacement, default)
            if replacement == nil then replacement = {} end
            local cache = self.lang:GetPhrase(phrase, replacement)
            if (cache and !istable(cache) and cache != "") then
                return cache
            end

            for i, v in pairs(replacement) do
                default = default:Replace(":" .. tostring(i) .. ":", v)
            end

            return default
        end
    }
    _base_0.__index = _base_0
    _class_0 = setmetatable({
        __init = function(self)
            self.lang = XeninUI:Language("xenin_plinko")
        end,
        __base = _base_0
    }, {
        __index = _base_0,
        __call = function(cls, ...)
            local _self_0 = setmetatable({}, _base_0)
            cls.__init(_self_0, ...)
            return _self_0
        end
    })
    i18n = _class_0
end

Plinko.i18n = i18n()
