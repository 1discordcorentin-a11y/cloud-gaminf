-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/emotes/cl_runtime.lua
local E = MUTINY_EMOTES
E.Wheel = E.Wheel or {}
E.Key = CreateClientConVar("mutiny_emotes_key", tostring(KEY_F1), true, false)
E.ThirdPerson = CreateClientConVar("mutiny_emotes_camera", "1", true, false)
E.LastRequest = {}

function E.Request(action, first, second)
    if action ~= 0 and RealTime() < (E.LastRequest[action] or 0) then return false end
    E.LastRequest[action] = RealTime() + .17
    net.Start("MTY.Emotes.Action")
    net.WriteUInt(action, 2)
    if action == 1 then net.WriteUInt(first, 10) end
    if action == 2 then net.WriteUInt(first, 4) net.WriteUInt(second, 10) end
    net.SendToServer()
    return true
end

net.Receive("MTY.Emotes.Wheel", function()
    for slot = 1, E.Slots do E.Wheel[slot] = net.ReadUInt(10) end
    hook.Run("MutinyEmotes.WheelChanged")
end)

net.Receive("MTY.Emotes.Message", function()
    notification.AddLegacy(net.ReadString(), NOTIFY_ERROR, 5)
end)

hook.Add("BRS.Hooks.FillUnboxingInventory", "MutinyEmotes.Ownership", function()
    if not IsValid(LocalPlayer()) then return end
    E.Wheel = E.CleanWheel(LocalPlayer(), E.Wheel)
    hook.Run("MutinyEmotes.WheelChanged")
end)

local function wheelBlocked(ply)
    if not IsValid(ply) or not ply:Alive() then return true end
    local backrooms = MutinyBackrooms and MutinyBackrooms.HUD
    return backrooms and backrooms.Hidden and backrooms.Hidden() or false
end

hook.Add("PlayerButtonDown", "MutinyEmotes.Wheel", function(ply, key)
    if ply ~= LocalPlayer() or not IsFirstTimePredicted() or key ~= E.Key:GetInt() then return end
    if IsValid(vgui.GetKeyboardFocus()) or gui.IsGameUIVisible() or gui.IsConsoleVisible() then return end
    local panel = E.Panel
    if IsValid(panel) then
        if panel.Quick and not panel.Held and not panel.Bound then panel:Remove() end
        return
    end
    if wheelBlocked(ply) then return end
    E.Open(false, true)
end)

concommand.Add("emotes", function() E.Open(true) end)
concommand.Add("emote", function(ply, _, args)
    local id = tonumber(args[1])
    if id and id == math.floor(id) and E.Catalog[id] then E.Request(1, id) elseif not wheelBlocked(ply) then E.Open(false) end
end)
concommand.Add("+mutiny_emotes", function(ply) if not wheelBlocked(ply) then E.Open(false, true, true) end end)
concommand.Add("-mutiny_emotes", function() if IsValid(E.Panel) and E.Panel.Bound then E.Panel:Release() end end)
concommand.Add("mutiny_emotes_stop", function() E.Request(0) end)

hook.Add("ShouldDrawLocalPlayer", "MutinyEmotes.Camera", function(ply)
    if E.ThirdPerson:GetBool() and E.GetState(ply) then return true end
end)

local cameraLift = Vector(0, 0, 46)
local cameraTrace = {mins = Vector(-5, -5, -5), maxs = Vector(5, 5, 5), mask = MASK_SOLID}
hook.Add("CalcView", "MutinyEmotes.Camera", function(ply, origin, angles, fov)
    if not E.ThirdPerson:GetBool() or not E.GetState(ply) or not ply:Alive() or ply:InVehicle() then return end
    local target = ply:GetPos()
    target:Add(cameraLift)
    cameraTrace.start, cameraTrace.endpos, cameraTrace.filter = target, target - angles:Forward() * 155 + angles:Right() * 25, ply
    local trace = util.TraceHull(cameraTrace)
    cameraTrace.filter = nil
    return {origin = trace.HitPos, angles = angles, fov = fov, drawviewer = true}
end)

local hintPlate = Color(13, 13, 13, 220)
local hintMuted = Color(150, 150, 150)
local groupColour = Color(158, 53, 210)
local hintLabel = "Move to stop"
local hintCache, hintHeight = {}, -1

local function hintText(text, font, x, y, colour, offset)
    surface.SetFont(font)
    surface.SetTextColor(0, 0, 0, 200)
    surface.SetTextPos(x + offset, y + offset)
    surface.DrawText(text)
    surface.SetTextColor(colour.r, colour.g, colour.b, colour.a)
    surface.SetTextPos(x, y)
    surface.DrawText(text)
end

hook.Add("HUDPaint", "MutinyEmotes.Hint", function()
    local ply = LocalPlayer()
    if not IsValid(ply) or IsValid(E.Panel) or not E.UIFont then return end
    local current = E.GetState(ply)
    local entry = current and E.Catalog[current.id]
    if not entry then return end
    local scrH = ScrH()
    if hintHeight ~= scrH then hintHeight, hintCache = scrH, {} end
    local ss = scrH / 1080
    local nameFont, labelFont = E.UIFont(16), E.UIFont(14)
    local layout = hintCache[entry.id]
    if not layout then
        surface.SetFont(nameFont)
        local nameW, nameH = surface.GetTextSize(entry.name)
        surface.SetFont(labelFont)
        local labelW, labelH = surface.GetTextSize(hintLabel)
        local pad, gap = math.Round(14 * ss), math.Round(12 * ss)
        layout = {w = nameW + gap + labelW + pad * 2, h = math.Round(34 * ss), pad = pad, gap = gap, nameW = nameW, nameH = nameH, labelH = labelH, shadow = math.max(1, math.Round(2 * ss)), radius = math.Round(8 * ss)}
        hintCache[entry.id] = layout
    end
    local w, h = layout.w, layout.h
    local x, y = math.Round((ScrW() - w) * .5), scrH - math.Round(72 * ss) - h
    if E.Glass then E.Glass(x, y, w, h, layout.radius, ss, hintPlate) end
    hintText(entry.name, nameFont, x + layout.pad, y + math.Round((h - layout.nameH) * .5), E.RarityColour and E.RarityColour(entry.rarity) or color_white, layout.shadow)
    hintText(hintLabel, labelFont, x + layout.pad + layout.nameW + layout.gap, y + math.Round((h - layout.labelH) * .5), hintMuted, layout.shadow)
end)

if not E.InventoryIntegration then
    E.InventoryIntegration = {wrapped = setmetatable({}, {__mode = "k"})}
    if E.InventoryAddSlot then
        for index = 1, 16 do
            local name, value = debug.getupvalue(E.InventoryAddSlot, index)
            if not name then break end
            if name == "original" and isfunction(value) then
                E.InventoryIntegration.legacy = E.InventoryAddSlot
                E.InventoryIntegration.original = value
                break
            end
        end
    end
end

local integration = E.InventoryIntegration

function integration.Filter(panel)
    if not panel.groupChoices or not panel.groupChoiceOrder then return end
    panel.groupChoices.emotes = {
        Title = "Emotes",
        Color = groupColour,
        GroupFunc = function(item) return item.Type == "Emote" end
    }
    local order = panel.groupChoiceOrder
    for index = #order, 1, -1 do
        if order[index] == "emotes" then table.remove(order, index) end
    end
    local position = #order + 1
    for index, key in ipairs(order) do
        if key == "cases" then position = index break end
    end
    table.insert(order, position, "emotes")
end

function integration.AddSlot(original, self, key, amount, actions, ...)
    local entry = E.ByItem[key]
    if entry then
        local choices = {}
        for _, action in ipairs(actions or {}) do
            if action[1] ~= "Assign to emote wheel" then choices[#choices + 1] = action end
        end
        table.insert(choices, 1, {"Assign to emote wheel", function()
            local panel = E.Open(true)
            if IsValid(panel) and panel.Focus then panel:Focus(entry.id) end
        end})
        actions = choices
    end
    return original(self, key, amount, actions, ...)
end

function integration.FillPanel(original, self, ...)
    local result = original(self, ...)
    integration.Filter(self)
    return result
end

local function wrapInventory(panel)
    if not panel or not panel.AddSlot or not panel.FillPanel then return false end
    for _, method in ipairs({"AddSlot", "FillPanel"}) do
        local original = panel[method]
        if not integration.wrapped[original] then
            if original == integration.legacy then original = integration.original end
            local wrapped = function(self, ...) return integration[method](original, self, ...) end
            integration.wrapped[wrapped] = true
            panel[method] = wrapped
            E["Inventory" .. method] = wrapped
        end
    end
    return true
end

local function inventoryActions()
    local ready = wrapInventory(vgui.GetControlTable("bricks_server_unboxingmenu_inventory_x"))
    if IsValid(BRS_OpenInventoryPanel) then
        wrapInventory(BRS_OpenInventoryPanel)
        integration.Filter(BRS_OpenInventoryPanel)
    end
    return ready
end

local function queueInventoryActions()
    timer.Remove("MutinyEmotes.InventoryActions")
    if inventoryActions() then return end
    timer.Create("MutinyEmotes.InventoryActions", .5, 60, function()
        if inventoryActions() then timer.Remove("MutinyEmotes.InventoryActions") end
    end)
end
hook.Add("OnReloaded", "MutinyEmotes.InventoryActions", queueInventoryActions)
hook.Add("BRS.Hooks.ConfigReceived", "MutinyEmotes.InventoryActions", queueInventoryActions)
hook.Add("BRS.Hooks.RefreshUnboxMenu", "MutinyEmotes.InventoryActions", function() timer.Simple(0, queueInventoryActions) end)
queueInventoryActions()

