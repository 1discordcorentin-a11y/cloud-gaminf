-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/client/cl_unboxing_accadjust.lua
local IsValid = IsValid
local LocalPlayer = LocalPlayer

local SAVE_FILE = "bricks_unboxing_acc_adjustments.json"

local function LoadAllAdjustments()
    local raw = file.Read(SAVE_FILE, "DATA") or "{}"
    return util.JSONToTable(raw) or {}
end

local function GetMdlFromGlobalKey(globalKey)
    if not BRICKS_SERVER or not BRICKS_SERVER.UNBOXING then return end
    local configItemTable = BRICKS_SERVER.UNBOXING.Func.GetItemFromGlobalKey(globalKey)
    if not configItemTable or configItemTable.Type ~= "Accessory" then return end
    local accID = configItemTable.ReqInfo and configItemTable.ReqInfo[1]
    if not accID then return end
    local accData = SH_ACC and SH_ACC:GetAccessory(accID)
    if not accData then return end
    return accData.mdl
end

local function ApplyAdjustmentForGlobalKey(globalKey)
    local mdl = GetMdlFromGlobalKey(globalKey)
    if not mdl then return end
    local all = LoadAllAdjustments()
    local adj = all[globalKey]
    LocalPlayer().SH_AccessoryAdjust = LocalPlayer().SH_AccessoryAdjust or {}
    if adj and not table.IsEmpty(adj) then
        LocalPlayer().SH_AccessoryAdjust[mdl] = {
            px = adj.px or 0,
            py = adj.py or 0,
            pz = adj.pz or 0,
            ax = adj.ax or 0,
            ay = adj.ay or 0,
            az = adj.az or 0,
            sx = adj.sx or 1,
            sy = adj.sy or 1,
            sz = adj.sz or 1,
            cr = adj.cr,
            cg = adj.cg,
            cb = adj.cb,
            p = nil,
            a = nil,
            s = nil
        }
    end
end

local function BroadcastAllAdjustments()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply.SH_AccessoryAdjust then return end
    local delay = 0
    for mdl, adj in pairs(ply.SH_AccessoryAdjust) do
        if adj then
            timer.Simple(delay, function()
                if IsValid(ply) then
                    ply:SH_BroadcastAdjustment(mdl)
                end
            end)
            delay = delay + 0.1
        end
    end
end

local function ApplyAllSavedAdjustments()
    if not BRICKS_SERVER or not BRICKS_SERVER.UNBOXING then return end
    local all = LoadAllAdjustments()
    for globalKey in pairs(all) do
        ApplyAdjustmentForGlobalKey(globalKey)
    end
end

hook.Add("BRS.Hooks.FillUnboxingInventory", "BRS.AccAdjust.ApplyOnLoad", function()
    timer.Simple(0.5, function()
        ApplyAllSavedAdjustments()
        BroadcastAllAdjustments()
    end)
end)

hook.Add("InitPostEntity", "BRS.AccAdjust.InitApply", function()
    timer.Simple(3, function()
        ApplyAllSavedAdjustments()
        BroadcastAllAdjustments()
    end)
end)

