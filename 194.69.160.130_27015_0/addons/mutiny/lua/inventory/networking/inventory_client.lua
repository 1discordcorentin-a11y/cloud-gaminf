-- oink.industries
-- lua source: addons/mutiny/lua/inventory/networking/inventory_client.lua

local LocalPlayer = LocalPlayer

net.Receive("XeninInventory.Slot", function(len)
  local ply = LocalPlayer()
  local inv = ply:XeninInventory()
  local id = net.ReadUInt(10)
  local tbl = net.ReadTable()

  if (table.Count(tbl) == 0) then
    tbl = nil
  end

  inv:Set(id, tbl)

  hook.Run("XeninInventory.SlotUpdateFromServer", id, tbl)
end)

net.Receive("XeninInventory.Bank.Slot", function(len)
  local ply = LocalPlayer()
  local inv = ply:XeninInventory()
  local id = net.ReadUInt(10)
  local tbl = net.ReadTable()

  if (table.Count(tbl) == 0) then
    tbl = nil
  end

  inv:Set(id, tbl, true)

  hook.Run("XeninInventory.SlotUpdateFromServer", id, tbl, true)
end)

net.Receive("XeninInventory.FullSync", function(len)
  local ply = LocalPlayer()
  local inv = ply:XeninInventory()

  local size = net.ReadUInt(32)
  local raw = net.ReadData(size)
  local decompressed = raw and util.Decompress(raw)
  if not decompressed or decompressed == "" then return end
  local data = util.JSONToTable(decompressed)
  if not data then return end

  local function unpackKeyed(list)
    local out = {}
    for _, pair in ipairs(list or {}) do
      out[tonumber(pair[1]) or pair[1]] = pair[2]
    end
    return out
  end

  inv:SetInventory(unpackKeyed(data.inv))
  inv:SetBank(unpackKeyed(data.bank))
end)

net.Receive("XeninInventory.Message", function(len)
  local str = net.ReadString()
  local ply = LocalPlayer()
  local inv = ply:XeninInventory()
  inv:Message(str)
end)

net.Receive("XeninInventory.Admin.Search", function(len)
  local ply = LocalPlayer()
  local data = net.ReadTable()

  hook.Run("XeninInventory.Admin.Search", data)
end)

net.Receive("XeninInventory.RequestSync", function(len)
  local data = net.ReadTable()

  LocalPlayer():XeninInventory():SetInventory(data)

  hook.Run("XeninInventory.InventorySynced")
end)

