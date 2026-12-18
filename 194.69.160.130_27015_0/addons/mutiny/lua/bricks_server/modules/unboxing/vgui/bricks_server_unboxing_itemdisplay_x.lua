-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxing_itemdisplay_x.lua
local PANEL = {}

function PANEL:Init()
    self.iconSizeAdjust = 1
end

local loadingIcon = Material("materials/bricks_server/loading.png")

function PANEL:SetLazy(lazy)
    self.lazy = lazy
end

function PANEL:Paint(w, h)
    local args = self.lazyArgs
    if not args then return end
    self.lazyArgs = nil
    self.lazy = nil
    self:SetItemData(args[1], args[2], args[3])
    self:InvalidateLayout(true)
end

function PANEL:SetItemData(type, itemTable, iconAdjust)
    self:Clear()
    if self.lazy then
        self.lazyArgs = { type, itemTable, iconAdjust }
        return
    end
    if itemTable.Type == "EasySkin" then
        local skin = SH_EASYSKINS.GetSkin(itemTable.ReqInfo[1] or 0)

        self.itemModel = vgui.Create("DModelPanel", self)
        self.itemModel:SetModel(itemTable.Model or "error.mdl")
        self.itemModel:SetCursor("arrow")

        local defaultAngle = Angle(0, 0, 0)
        function self.itemModel.LayoutEntity(s, ent)
            ent:SetAngles(defaultAngle)
        end

        local itemModelEnt = self.itemModel.Entity
        if itemModelEnt and IsValid(itemModelEnt) then
            SH_EASYSKINS.ApplySkinToModel(itemModelEnt, skin.material.path)

            local mn, mx = itemModelEnt:GetRenderBounds()
            local size = 0
            size = math.max(size, math.abs(mn.x) + math.abs(mx.x))
            size = math.max(size, math.abs(mn.y) + math.abs(mx.y))
            size = math.max(size, math.abs(mn.z) + math.abs(mx.z))

            self.itemModel:SetFOV(50)
            self.itemModel:SetCamPos(Vector(size, size, size))
            self.itemModel:SetLookAt((mn + mx) * 0.5)
        end
    else

        local isStatKnife = (type == "SK") or (itemTable.Type == "StatKnife")
        local itemModel = itemTable.Model
        if type == "CASE" then
            itemModel = (BRICKS_SERVER.DEVCONFIG.UnboxingCaseModels[itemTable.Model] or {}).Model
        elseif type == "KEY" then
            itemModel = (BRICKS_SERVER.DEVCONFIG.UnboxingKeyModels[itemTable.Model] or BRICKS_SERVER.DEVCONFIG.UnboxingKeyModels[1]).Model
        elseif type == "ITEM" and not isStatKnife then
            local devConfigTable = BRICKS_SERVER.DEVCONFIG.UnboxingItemTypes[itemTable.Type or ""]
            if itemTable.Type == "Accessory" then
                local acc = devConfigTable.GetAcc(itemTable.ReqInfo)
                if acc then
                    itemModel = devConfigTable.GetAcc(itemTable.ReqInfo).mdl
                end
            end
        elseif isStatKnife then
            local cls = itemTable.wep_base or (itemTable.ReqInfo and itemTable.ReqInfo[1])
            local stored = cls and weapons.GetStored(cls)
            if stored and stored.WorldModel and stored.WorldModel ~= "" then
                itemModel = stored.WorldModel
            end
        end

        self.itemModel = vgui.Create("DModelPanel", self)
        self.itemModel:SetModel(itemModel or "error.mdl")
        self.itemModel:SetCursor("arrow")
        local defaultAngle = Angle(0, 0, 0)
        function self.itemModel.LayoutEntity(s, ent)
            local to
            if self:IsHovered() then
                local add = 0
                local factor = 1
                if gui.MouseX() > self:LocalToScreen(0, 0) and gui.MouseX() < self:LocalToScreen(self:GetWide(), 0) then
                    factor = (gui.MouseX() - self:LocalToScreen(0, 0)) / self:GetWide() * 4 - 2
                end
                add = factor * 600 * FrameTime()
                local y = ent:GetAngles().y + add
                y = math.Clamp(y, -30, 30)
                to = ent:GetAngles()
                to.y = y
            else
                to = defaultAngle
            end
            ent:SetAngles(LerpAngle(1 - math.exp(-FrameTime() * 20), ent:GetAngles(), to))
        end

        function self.itemModel:PreDrawModel(Entity)
            render.ClearDepth()
        end

        local pnl = self
        function self.itemModel:PostDrawModel(ent)
            if not pnl.instanceCharm then return end
            if not BRS_CHARMS or not BRS_CHARMS.CreateRig or not BRS_CHARMS.DrawRigModelSpace then return end
            if not pnl.charmRig then
                pnl.charmRig = BRS_CHARMS.CreateRig(pnl.instanceCharm.id)
                if not pnl.charmRig then return end
            end
            BRS_CHARMS.DrawRigModelSpace(pnl.charmRig, ent, pnl.instanceCharm)
        end

        local itemModelEnt = self.itemModel.Entity
        if itemModelEnt and IsValid(itemModelEnt) then
            local mn, mx = itemModelEnt:GetRenderBounds()
            local size = 0
            size = math.max(size, math.abs(mn.x) + math.abs(mx.x))
            size = math.max(size, math.abs(mn.y) + math.abs(mx.y))
            size = math.max(size, math.abs(mn.z) + math.abs(mx.z))

            self.itemModel:SetFOV(50)
            self.itemModel:SetCamPos(Vector(size, size, size))
            self.itemModel:SetLookAt((mn + mx) * 0.5)

            if type == "ITEM" and not isStatKnife then
                local devConfigTable = BRICKS_SERVER.DEVCONFIG.UnboxingItemTypes[itemTable.Type or ""]
                if devConfigTable and devConfigTable.ModelDisplay then
                    devConfigTable.ModelDisplay(self.itemModel, itemTable.ReqInfo)
                end

            elseif isStatKnife then
                local cls = itemTable.wep_base or (itemTable.ReqInfo and itemTable.ReqInfo[1])
                local stored = cls and weapons.GetStored(cls)
                if stored then
                    local mat = stored.PaintMaterial or stored.Material
                    if mat and mat ~= "" then
                        itemModelEnt:SetMaterial(mat)
                    end
                    local skin = stored.SkinIndex or stored.Skin
                    if skin then
                        itemModelEnt:SetSkin(tonumber(skin) or 0)
                    end
                    if stored.Bodygroups and istable(stored.Bodygroups) then
                        for grp, val in pairs(stored.Bodygroups) do
                            itemModelEnt:SetBodygroup(tonumber(grp) or 0, tonumber(val) or 0)
                        end
                    end
                    if stored.SubMaterials and istable(stored.SubMaterials) then
                        for idx, sub in pairs(stored.SubMaterials) do
                            itemModelEnt:SetSubMaterial(tonumber(idx) or 0, tostring(sub))
                        end
                    end
                end

            elseif type == "CASE" then
                if itemTable.ModelIcon then
                    BRICKS_SERVER.Func.GetImage(itemTable.ModelIcon, function(mat)
                        itemModelEnt:SetBodygroup(2, 1)
                        self.itemModel.Entity.CaseLogo = mat
                    end)
                end

                if itemTable.Color and istable(itemTable.Color) then
                    self.itemModel.Entity:SetNWVector("CaseColor", Color(itemTable.Color.r, itemTable.Color.g, itemTable.Color.b):ToVector())
                end
            elseif type == "KEY" and itemTable.Color then
                self.itemModel:SetColor(itemTable.Color)
            end

            if self.instanceSkinMaterial and SH_EASYSKINS and (type == "BC" or type == "ITEM") then
                SH_EASYSKINS.ApplySkinToModel(itemModelEnt, self.instanceSkinMaterial)
            end
        end
    end
end

function PANEL:SetInstanceSkin(material)
    self.instanceSkinMaterial = material
end

function PANEL:SetInstanceCharm(charm)
    self.instanceCharm = charm
    if self.charmRig and (not charm or self.charmRig.id ~= charm.id) then
        BRS_CHARMS.RemoveRig(self.charmRig)
        self.charmRig = nil
    end
end

function PANEL:OnRemove()
    if self.charmRig then
        BRS_CHARMS.RemoveRig(self.charmRig)
        self.charmRig = nil
    end
end

function PANEL:SetIconSizeAdjust(iconSizeAdjust)
    self.iconSizeAdjust = 0.75
end

function PANEL:SetAmbientLight(color)
    if self.itemModel and IsValid(self.itemModel) then
        self.itemModel:SetAmbientLight(color)
    end
end

function PANEL:PerformLayout(w, h)
    if IsValid(self.itemModel) then
        self.itemModel:SetSize(w, h)
    end
end

vgui.Register("bricks_server_unboxing_itemdisplay_x", PANEL, "XeninUI.Panel")

