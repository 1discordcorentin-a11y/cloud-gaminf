-- oink.industries
-- lua source: addons/mutiny/lua/inventory/configuration/config.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

RARITY_COMMON = 1
RARITY_UNCOMMON = 2
RARITY_RARE = 3
RARITY_EPIC = 4
RARITY_LEGENDARY = 5

XeninInventory.Config = XeninInventory.Config or {}
function XeninInventory.Config:AddRarity(entClass, rarity)
  self.Rarities[entClass] = rarity
end
XeninInventory.Config.Items = XeninInventory.Config.Items or {}
XeninInventory.Config.Rarities = {}

XeninInventory.Config.PickUpWithALT = true

XeninInventory.Config.ModifierKey = KEY_LALT

XeninInventory.Config.ModifierKeyStr = "ALT"

XeninInventory.Config.AltKey = KEY_E

XeninInventory.Config.AltKeyStr = "E"

XeninInventory.Config.GiveAmmoClip = false

XeninInventory.Config.InventoryKey = KEY_I

XeninInventory.Config.SpawnWithInventorySWEP = false

XeninInventory.Config.PrefixCol = Color(46, 204, 113)

XeninInventory.Config.PrefixText = "[MUTINY INVENTORY]"

XeninInventory.Config.NPCModel = "models/humans/group02/female_01.mdl"

XeninInventory.Config.NPCColor = Color(201, 176, 15)

XeninInventory.Config.NPCText = "Bank"

XeninInventory.Config.NPCIcon = Material("xenin/inventory/icon.png", "smooth")

XeninInventory.Config.EasySkinsEnabled = true

XeninInventory.Config.BankItemsPerRow = 6

XeninInventory.Config.BankSlots = {
  Free = 10,
  Paid = {
    ["vip"] = 30,
    ["vip+"] = 60,
    ["mvp"] = 80,
    ["mvp+"] = 80,
    ["reserve-staff"] = 80,
    ["t-moderator"] = 80,
    ["moderator"] = 80,
    ["senior-moderator"] = 80,
    ["senioradmin"] = 80,
    ["administrator"] = 80,
    ["headadmin"] = 80,
    ["serverdirector"] = 80,
    ["superadmin"] = 80

  }
}

XeninInventory.Config.ItemsPerRow = 8

XeninInventory.Config.Slots = {
  Free = 10,
  Paid = {
    ["vip"] = 30,
    ["vip+"] = 60,
    ["mvp"] = 80,
    ["mvp+"] = 80,
    ["reserve-staff"] = 80,
    ["t-moderator"] = 80,
    ["moderator"] = 80,
    ["senior-moderator"] = 80,
    ["senioradmin"] = 80,
    ["administrator"] = 80,
    ["headadmin"] = 80,
    ["serverdirector"] = 80,
    ["superadmin"] = 80

  }
}

XeninInventory.Config.Admins = {
  ["superadmin"] = true
}

XeninInventory.Config.Categories = {
  [1] = { name = "Common", color = Color(125, 125, 125), maxStack = 50 },
  [2] = { name = "Uncommon", color = Color(46, 204, 113), maxStack = 30 },
  [3] = { name = "Rare", color = Color(41, 128, 185), maxStack = 20 },
  [4] = { name = "Epic", color = Color(142, 68, 173), maxStack = 10 },
  [5] = { name = "Legendary", color = Color(251, 197, 49), maxStack = 5, amountBackgroundColor = Color(0, 0, 0, 225) },
}

XeninInventory.Config.EnableRaritySorting = false

XeninInventory.Config.WhitelistEntities = {

}

XeninInventory.Config.Blacklist = {
  ["zpn_candy"] = true,
  ["weapon_fists"] = true,
  ["sprinter_bag"] = true,
  ["rocketboots"] = true,
  ["spiderman's_swepalt2"] = true,
  ["drilldo"] = true,
  ["m9k_damascus"] = true,
  ["weapon_sh_doorcharge"] = true,
  ["spawned_money"] = true,
  ["zmlab2_item_meth"] = true,
  ["zgo2_jar"] = true,
  ["dab"] = true,
  ["facepunch"] = true,
  ["middlefinger"] = true,
  ["salute"] = true,
  ["surrender"] = true,
  ["bkeypads_cracker"] = true,
  ["weapon_lightsaber"] = true,
  ["spiderman's_swepalt"] = true,
  ["spiderman's_swep"] = true,
  ["m9k_harpoon"] = true,
}

XeninInventory.Config.WipeInventoryOnDisconnect = false

XeninInventory.Config.SlotColor = XeninUI.Theme.Navbar

XeninInventory.Config.SlotNameColor = XeninUI.Theme.Primary

XeninInventory.Config.SlotNameTextColor = Color(225, 225, 225)

XeninInventory.Config.ContextMenuSize = {
  Width = 1000,
  Height = 534
}

XeninInventory.Config.HolsterTime = {

}

XeninInventory.Config.ContextMenuDisabled = false

XeninInventory.Config.ContextMenuColumns = 6

local funcHolster = function(ply)
  if (!IsValid(ply)) then return end
  if (!ply:IsPlayer()) then return end
  if (!ply:Alive()) then return end
  if (!XeninInventory:CanUseInventory(ply)) then
    return ply:XeninInventory():Message(XeninInventory:GetPhrase("ChatCommand.AccessRestricted"))
  end
  local activeWep = ply:GetActiveWeapon()
  if (!IsValid(activeWep)) then return end
  local inv = ply:XeninInventory()
  local amt = table.Count(inv:GetInventory())
  local slots = inv:GetSlots()
  if (amt >= slots) then
    return XeninUI:Notify(ply, XeninInventory:GetPhrase("ChatCommand.Holster.Unable"), 1, 4, XeninUI.Theme.Red)
  end
  if (activeWep.ignoreInv) then return end
  if (activeWep.isPerma) then return end
  if (XeninInventory.Config.Blacklist[activeWep:GetClass()]) then
    return XeninUI:Notify(ply, XeninInventory:GetPhrase("ChatCommand.Blacklisted"), 1, 4, XeninUI.Theme.Red)
  end

  ply:dropDRPWeapon(activeWep, function(wep)
    ply:XeninInventory():Pickup(wep)
  end, true)
end

local openMenu = function(ply)
  ply:ConCommand("inventory")
end
local openAdmin = function(ply)
  ply:ConCommand("inventory_admin")
end

XeninInventory.Config.ChatCommands = {
  ["/holster"] = funcHolster,
  ["/holsterwep"] = funcHolster,
  ["/gunholster"] = funcHolster,
  ["/invholster"] = funcHolster,
  ["/drop"] = function(ply)
    if not IsValid(ply) then return end
    if not ply:IsPlayer() then return end
    if not ply:Alive() then return end

    local curTime = CurTime()
    if ply.lastDropTime and (curTime - ply.lastDropTime) < 5 then
      local remaining = math.ceil(5 - (curTime - ply.lastDropTime))
      DarkRP.notify(ply, 1, 5, "Please wait " .. remaining .. " more second(s) before dropping another weapon.")
      return
    end

    local activeWep = ply:GetActiveWeapon()
    if not IsValid(activeWep) then return end

    ply:dropDRPWeapon(activeWep)
    ply.lastDropTime = curTime
  end,
  ["/inventory"] = openMenu,
  ["!inventory"] = openMenu,
  ["/inv"] = openMenu,
  ["!inv"] = openMenu,
  ["/invadmin"] = openAdmin,
  ["!invadmin"] = openAdmin,
  ["/inventoryadmin"] = openAdmin,
  ["!inventoryadmin"] = openAdmin
}
