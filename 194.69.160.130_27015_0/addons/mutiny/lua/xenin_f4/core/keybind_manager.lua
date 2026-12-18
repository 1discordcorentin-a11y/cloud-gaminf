-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/core/keybind_manager.lua

local PlyMeta = FindMetaTable("Player")
local EntMeta = FindMetaTable("Entity")

local IsValid = IsValid
local CurTime = CurTime
local pairs = pairs
local ipairs = ipairs

F4Menu.KeybindManager = F4Menu.KeybindManager or {}
local KeybindManager = F4Menu.KeybindManager

KeybindManager.Binds = KeybindManager.Binds or {}
KeybindManager.KeyToItem = KeybindManager.KeyToItem or {}

local SAVE_FILE = "xenin_f4_keybinds.txt"

function KeybindManager:Load()
    local data = file.Read(SAVE_FILE, "DATA")
    if not data then return end

    local binds = util.JSONToTable(data)
    if not binds then return end

    self.Binds = binds
    self:RebuildKeymap()
end

function KeybindManager:Save()
    local data = util.TableToJSON(self.Binds, true)
    file.CreateDir("xenin_f4")
    file.Write(SAVE_FILE, data)
end

function KeybindManager:RebuildKeymap()
    self.KeyToItem = {}
    for itemId, keyCode in pairs(self.Binds) do
        self.KeyToItem[keyCode] = itemId
    end
end

function KeybindManager:GetBind(itemId)
    return self.Binds[itemId]
end

function KeybindManager:SetBind(itemId, keyCode)

    local oldKey = self.Binds[itemId]
    if oldKey then
        self.KeyToItem[oldKey] = nil
    end

    self.Binds[itemId] = keyCode
    self.KeyToItem[keyCode] = itemId
    self:Save()
end

function KeybindManager:RemoveBind(itemId)
    local keyCode = self.Binds[itemId]
    if keyCode then
        self.KeyToItem[keyCode] = nil
        self.Binds[itemId] = nil
        self:Save()
    end
end

function KeybindManager:IsKeyBound(keyCode)
    return self.KeyToItem[keyCode] ~= nil
end

function KeybindManager:GetItemByKey(keyCode)
    return self.KeyToItem[keyCode]
end

function KeybindManager:GetAllBinds()
    return table.Copy(self.Binds)
end

function KeybindManager:ExecuteBind(keyCode)
    local itemId = self.KeyToItem[keyCode]
    if not itemId then return false end

    local itemType, itemName = string.match(itemId, "^(.+):(.+)$")
    if not itemType or not itemName then return false end

    if itemType == "entities" then
        local ent = F4Menu:GetEntityByName(itemName)
        if ent then
            RunConsoleCommand("darkrp", ent.cmd)
            return true
        end
    elseif itemType == "weapons" then
        RunConsoleCommand("darkrp", "buy", itemName)
        return true
    elseif itemType == "shipments" then
        RunConsoleCommand("darkrp", "buyshipment", itemName)
        return true
    elseif itemType == "vehicles" then
        local veh = F4Menu:GetVehicleByName(itemName)
        if veh then
            RunConsoleCommand("darkrp", "buyvehicle", veh.command or itemName)
            return true
        end
    elseif itemType == "food" then
        RunConsoleCommand("darkrp", "buyfood", itemName)
        return true
    elseif itemType == "ammo" then
        local ammo = F4Menu:GetAmmoByName(itemName)
        if ammo then
            RunConsoleCommand("darkrp", "buyammo", ammo.id)
            return true
        end
    end

    return false
end

function F4Menu:GetEntityByName(name)
    local ply = LocalPlayer()
    local fallback
    for _, v in pairs(DarkRPEntities or {}) do
        if v.name == name then
            fallback = fallback or v
            local allowedOk = not istable(v.allowed) or table.HasValue(v.allowed, ply:Team())
            local customOk = not v.customCheck or v.customCheck(ply)
            if allowedOk and customOk then return v end
        end
    end
    return fallback
end

function F4Menu:GetVehicleByName(name)
    for _, v in pairs(CustomVehicles or {}) do
        if v.name == name then return v end
    end
end

function F4Menu:GetAmmoByName(name)
    for k, v in pairs(CustomShipments or {}) do
        if v.name == name and not v.separate then

            if not v.id then
                v.id = k
            end
            return v
        end
    end
end

hook.Add("InitPostEntity", "F4Menu.LoadKeybinds", function()
    KeybindManager:Load()
end)

local function IsTypingFocused()
    local focus = vgui.GetKeyboardFocus()
    if not IsValid(focus) then return false end

    local pnl = focus
    while IsValid(pnl) do
        if not pnl:IsVisible() then return false end
        pnl = pnl:GetParent()
    end

    return true
end

hook.Add("PlayerButtonDown", "F4Menu.Keybinds", function(ply, key)
    if ply ~= LocalPlayer() then return end
    if IsTypingFocused() then return end
    if not IsFirstTimePredicted() then return end

    if KeybindManager:ExecuteBind(key) then
        surface.PlaySound("buttons/button9.wav")
    end
end)

concommand.Add("f4_keybinds_list", function(ply)
    print("=== F4 Menu Keybinds ===")
    local binds = F4Menu.KeybindManager:GetAllBinds()
    if table.IsEmpty(binds) then
        print("No keybinds set.")
        return
    end

    for itemId, keyCode in pairs(binds) do
        local itemType, itemName = string.match(itemId, "^(.+):(.+)$")
        print(string.format("[%s] %s (%s) -> %s",
            input.GetKeyName(keyCode),
            itemName or "Unknown",
            itemType or "Unknown",
            itemId
        ))
    end
    print("=======================")
end)

concommand.Add("f4_keybinds_clear", function(ply)
    F4Menu.KeybindManager.Binds = {}
    F4Menu.KeybindManager.KeyToItem = {}
    F4Menu.KeybindManager:Save()
    print("All F4 keybinds cleared!")
end)

concommand.Add("f4_keybinds_reload", function(ply)
    F4Menu.KeybindManager:Load()
    print("F4 keybinds reloaded from file!")
end)
