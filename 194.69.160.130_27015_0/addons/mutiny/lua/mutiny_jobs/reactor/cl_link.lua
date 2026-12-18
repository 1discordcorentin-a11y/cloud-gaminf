-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_jobs/reactor/cl_link.lua
MReactor = MReactor or {}
MReactor.Link = MReactor.Link or {}

local function startSelector(src, targetClass, label)
    if not IsValid(src) or not zclib.PointerSystem then return end
    zclib.PointerSystem.Start(src, function()
        zclib.PointerSystem.Data.MainColor = Color(225, 175, 70)
        zclib.PointerSystem.Data.ActionName = label
        zclib.PointerSystem.Data.CancelName = "Cancel"
    end, function()
        local ent = zclib.PointerSystem.Data.HitEntity
        if IsValid(ent) and ent:GetClass() == targetClass then
            net.Start("mr_link_confirm")
            net.WriteEntity(src)
            net.WriteEntity(ent)
            net.SendToServer()
        end
        zclib.PointerSystem.Stop()
    end, function()
        local pm = zclib.PointerSystem.Data.PreviewModel
        if not IsValid(pm) then return end
        local ent = zclib.PointerSystem.Data.HitEntity
        local dist = (MReactor.Config and MReactor.Config.LinkDistance) or 600
        local ok = IsValid(src) and IsValid(ent) and ent:GetClass() == targetClass
            and zclib.util.InDistance(src:GetPos(), ent:GetPos(), dist)
        if ok then
            zclib.PointerSystem.Data.MainColor = Color(120, 220, 120)
            pm:SetModel(ent:GetModel())
            pm:SetPos(ent:GetPos())
            pm:SetAngles(ent:GetAngles())
            pm:SetNoDraw(false)
        else
            pm:SetNoDraw(true)
            if zclib.PointerSystem.Data.Pos then pm:SetPos(zclib.PointerSystem.Data.Pos) end
            zclib.PointerSystem.Data.MainColor = Color(220, 80, 70)
        end
    end)
end

net.Receive("mr_link_pump", function()
    local pump = net.ReadEntity()
    if IsValid(pump) then startSelector(pump, "mutiny_reactor_core", "Aim at your reactor - connect") end
end)

net.Receive("mr_link_gen", function()
    local gen = net.ReadEntity()
    if IsValid(gen) then startSelector(gen, "mutiny_reactor_pump", "Aim at a coolant pump - wire") end
end)

