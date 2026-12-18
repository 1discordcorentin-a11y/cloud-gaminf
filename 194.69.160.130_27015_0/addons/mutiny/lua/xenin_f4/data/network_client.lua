-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/data/network_client.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

local Network
do
  local _class_0
  local _parent_0 = XeninUI.Network
  local _base_0 = {
    __name = "Network",
    __base = XeninUI.Network.__base,
    receiveFavourites = function(self)
      local typeSize = net.ReadUInt(6)
      local tbl = {}
      for i = 1, typeSize do
        local typeName = net.ReadString()
        tbl[typeName] = {}
        local size = net.ReadUInt(16)
        for j = 1, size do
          tbl[typeName][j] = net.ReadString()
        end
      end

      F4Menu:SetFavourites(tbl)
    end,
    receiveDailyStats = function(self)
      local data = {
        mostCases = {
          name = net.ReadString(),
          steamid = net.ReadString(),
          cases = net.ReadUInt(32)
        },
        uniquePlayers = net.ReadUInt(32)
      }

      hook.Run("F4Menu.DailyStats", data)
    end,
    sendRemoveFavourite = function(self, type, name)
      self:send("RemoveFavourite", function(self)
        net.WriteString(type)
        net.WriteString(name)
      end)
    end,
    sendSaveFavourite = function(self, type, name)
      self:send("SaveFavourite", function(self)
        net.WriteString(type)
        net.WriteString(name)
      end)
    end,
    sendRequestDailyStats = function(self)
      self:send("DailyStats", function(self) end)
    end,
    __type = function(self)
      return "F4Menu.Network"end
  }
  _base_0.__index = _base_0
  setmetatable(_base_0, _parent_0.__index)
  _class_0 = setmetatable({
    __init = function(self, ...)
      Network.__parent.__init(self, ...)

      self:setPrefix("F4Menu.")

      self:receiver("SendFavourites", self.receiveFavourites)
      self:receiver("DailyStats", self.receiveDailyStats)
    end,
    __base = _base_0,
    __parent = _parent_0
  }, {
    __index = function(cls, parent)
      local val = rawget(_base_0, parent)
      if val == nil then local _parent = rawget(cls, "__parent")
        if _parent then return _parent[parent]
        end
      else
        return val
      end
    end,
    __call = function(cls, ...)
      local _self_0 = setmetatable({}, _base_0)
      cls.__init(_self_0, ...)
      return _self_0
    end
  })
  if _parent_0.__inherited then _parent_0.__inherited(_parent_0, _class_0)
  end
  Network = _class_0
end

F4Menu.Network = Network()
