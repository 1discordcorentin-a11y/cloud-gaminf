-- oink.industries
-- lua source: addons/mutiny/lua/ztrashman/trashbag/cl_trashbag.lua
if SERVER then return end

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer

ztm = ztm or {}
ztm.Trashbag = ztm.Trashbag or {}

function ztm.Trashbag.Initialize(Trashbag)
    zclib.EntityTracker.Add(Trashbag)
end

function ztm.Trashbag.Draw(Trashbag)
    local lp = LocalPlayer()
    if zclib.Convar.Get("zclib_cl_drawui") == 1 and zclib.util.InDistance(EntGetPos(lp), EntGetPos(Trashbag), 300) and ztm.Player.IsTrashman(lp) then
        ztm.HUD.DrawTrash(Trashbag:GetTrash(),EntGetPos(Trashbag) + Vector(0, 0, 35))
    end
end

function ztm.Trashbag.OnRemove(Trashbag)
    local pos = EntGetPos(Trashbag)
    ztm.Effects.Trash(pos)
    ztm.Effects.Trash(pos)
    ztm.Effects.Trash(pos)
end

