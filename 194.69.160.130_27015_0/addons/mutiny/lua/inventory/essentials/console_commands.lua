-- oink.industries
-- lua source: addons/mutiny/lua/inventory/essentials/console_commands.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

concommand.Add("inventory_equip", function(ply, cmd, args)
  local ent = args[1]
  local inv = ply:XeninInventory()
  local tbl = inv:GetInventory()

  for i, v in pairs(tbl) do
    if (v.ent != ent) then continue end
    local item = XeninInventory:GetItem(v.dropEnt)
    if (!item) then return end
    local canEquip, reason = item:CanEquip(ply, v.ent)

    if (!canEquip) then
      ply:ChatPrint(MutinyChat.Format("Inventory", reason))
    end

    if inv:ReduceAmount(i, 1) then
      item:Equip(ply, v.ent)

      net.Start("XeninInventory.Equip")
      net.WriteUInt(i, 10)
      net.SendToServer()
    end
  end
end)

concommand.Add("inventory_drop", function(ply, cmd, args)
  local ent = args[1]
  local inv = ply:XeninInventory()
  local tbl = inv:GetInventory()

  for i, v in pairs(tbl) do
    if (v.ent != ent) then continue end
    local item = XeninInventory:GetItem(v.dropEnt)
    if (!item) then return end

    if inv:ReduceAmount(i, 1) then
      local str = XeninInventory:GetPhrase("ConCommand.Drop", {
      item = item:GetName(v) })
      XeninUI:Notify(str, NOTIFY_GENERIC, 4, XeninUI.Theme.Green)
      MutinyChat.AddText("Inventory", XeninInventory.Config.PrefixCol, XeninInventory.Config.PrefixText .. " ", color_white, str)

      net.Start("XeninInventory.Drop")
      net.WriteUInt(i, 10)
      net.SendToServer()
    end
  end
end)

