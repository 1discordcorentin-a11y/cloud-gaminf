-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/shared/sh_customisation.lua
BRS_CUSTOMISATION = BRS_CUSTOMISATION or {}
local C = BRS_CUSTOMISATION
C.Version = 20261007
C.Messages = {
    nametag = "BRS.Net.ApplyNametag",
    remove_nametag = "BRS.Net.RemoveNametag",
    spray = "BRS.Net.ApplySprayCan",
    charm = "BRS.Net.ApplyCharm"
}

function C.SanitizeName(name)
    if not isstring(name) or #name > 256 or not utf8.len(name) then return nil end
    name = string.gsub(name, "[%c]", "")
    name = string.gsub(name, "\226\128[\139-\143\170-\174]", "")
    name = string.gsub(name, "\226\129[\160\166-\169]", "")
    name = string.gsub(name, "\239\187\191", "")
    name = string.Trim(utf8.sub(name, 1, 24))
    return name ~= "" and name or nil
end

function C.ValidKey(key)
    return isstring(key) and #key > 0 and #key <= 128 and not string.find(key, "[%c]")
end

function C.Target(key, allowPermanent)
    if not C.ValidKey(key) then return nil end
    local booster = string.StartWith(key, "BC_")
    if not booster and not (allowPermanent and string.match(key, "^ITEM_%d+$")) then return nil end
    local cfg = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(key)
    if not cfg then return nil end
    if booster and cfg.Type == "BoosterCard" and isstring(cfg.wep) and cfg.wep ~= "" then return cfg end
    if not booster and (cfg.Type == "PermWeapon" or cfg.Type == "SpecialPermWeapon") then return cfg end
end

if CLIENT then
    function C.DeferSlot(panel, slot, fill)
        panel.pendingSlots = panel.pendingSlots or {}
        panel.pendingSlots[slot] = fill
        slot.Paint = function(_, w, h)
            draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
        end
        panel.scrollPanel.Think = function(scroll)
            local _, top = scroll:LocalToScreen(0, 0)
            local bottom, filled = top + scroll:GetTall(), 0
            for pending, callback in pairs(panel.pendingSlots) do
                if not IsValid(pending) then
                    panel.pendingSlots[pending] = nil
                else
                    local _, y = pending:LocalToScreen(0, 0)
                    if y + pending:GetTall() >= top - 100 and y <= bottom + 100 then
                        panel.pendingSlots[pending] = nil
                        pending.Paint = nil
                        callback()
                        filled = filled + 1
                        if filled >= 3 then break end
                    end
                end
            end
        end
    end

    function C.Request(panel, action, key, write)
        if C.Pending then return false end
        C.Pending = { panel = panel, action = action, key = key }
        panel.applyPending = true
        net.Start(C.Messages[action])
        write()
        net.SendToServer()
        timer.Create("BRS.Customisation.Timeout", 10, 1, function()
            local pending = C.Pending
            C.Pending = nil
            if pending and IsValid(pending.panel) then pending.panel.applyPending = false end
            BRICKS_SERVER.Func.CreateTopNotification("No confirmation yet. Check your inventory before trying again.", 5, XeninUI.Theme.Red)
        end)
        return true
    end

    net.Receive("BRS.Net.CustomisationResult", function()
        local action, key, success = net.ReadString(), net.ReadString(), net.ReadBool()
        local pending = C.Pending
        if not pending or pending.action ~= action or (key ~= "" and pending.key ~= key) then return end
        timer.Remove("BRS.Customisation.Timeout")
        C.Pending = nil
        if IsValid(pending.panel) then
            pending.panel.applyPending = false
            if success then pending.panel:Remove() end
        end
    end)
end

