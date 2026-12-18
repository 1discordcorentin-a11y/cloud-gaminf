-- oink.industries
-- lua source: addons/mutiny/lua/xenin_deathscreen/classes/compatibility/i18n.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")
local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local ENGLISH = [==[{
  "phrases": {
    "shop": {
      "staticCards": "Static cards",
      "animatedCards": "Animated cards",
      "search": "Name",
      "sort": {
        "priceAscending": "Price up",
        "priceDescending": "Price down",
        "alphabetical": "Alphabetical"
      },
      "unpurchasable": "Show unpurchasable",
      "unowned": "Show unowned",
      "owned": "Owned",
      "equipped": "EQUIPPED",
      "purchase": {
        "canAfford": {
          "title": "Purchase :name:",
          "desc": "Are you sure you want to purchase :name: for :price:?",
          "yes": "Purchase",
          "no": "No"
        },
        "cantAfford": {
          "title": "Purchase :name:",
          "desc": "You can't afford :name:, it costs :price:",
          "btn": "Understood"
        }
      },
      "card": {
        "unpurchasable": "Unpurchasable",
        "level": "(lvl: :level:)",
        "popup": {
          "title": "Unpurchasable",
          "desc": "This card is unpurchasable",
          "btn": "Understood"
        },
        "dontMeetRequirements": {
          "title": "Rank requirements",
          "desc": "You don't meet the usergroup requirements for this card.",
          "btn:": "Understood"
        },
        "dontMeetLevel": {
          "title": "Level requirement",
          "desc": "You need to be level :level: to purchase this.",
          "btn:": "Understood"
        }
      }
    },
    "card": {
      "phrases": {
        "suicide": "Mistakes were made",
        "world": "That hurt, eh?",
        "player": "You were killed by"
      },
      "level": "Lvl. :level:",
      "suicide": "Suicide",
      "world": "World",
      "dmg": "You dealt :dealtDmg: damage in :dealtHits: and received :receivedDmg: damage in :receivedHits:.",
      "hits": {
        "singular": "hit",
        "plural": "hits"
      },
      "respawn": {
          "msg": "Respawning in :time:",
          "skip": {
              "msg": "Press :key: to respawn",
              "key": "SPACE"
          },
          "plural": "seconds",
          "singular": "second"
      }
    },
    "killfeed": {
      "dmg": "You dealt :dealtDmg: damage in :dealtHits:.",
      "killed": "You killed",
      "level": "Level"
    }
  }
}]==]

local i18n
do
  local _class_0
  local _base_0 = {
    __name = "i18n",
    get = function(self, phrase, replacement, default)
      if replacement == nil then replacement = {}
      end
      local cache = self.lang:GetPhrase(phrase, replacement)
      if (cache and !istable(cache) and cache != "") then
        return cache
      end

      for i, v in pairs(replacement) do
        default = default:Replace(":" .. tostring(i) .. ":", v)
      end

      return default
    end,
    __type = function(self)
      return "XeninDS.i18n"end
  }
  _base_0.__index = _base_0
  _class_0 = setmetatable({
    __init = function(self)
      self.lang = XeninUI:Language("xenin_deathscreen")
      self.lang:SetLocalLanguage("english", ENGLISH)
      self.lang:SetActiveLanguage("english")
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

XeninDS.i18n = i18n()

