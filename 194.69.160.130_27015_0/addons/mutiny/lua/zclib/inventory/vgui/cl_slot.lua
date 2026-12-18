-- oink.industries
-- lua source: addons/mutiny/lua/zclib/inventory/vgui/cl_slot.lua
local VGUIItem = {}

function VGUIItem:Init()
    self.LastHoveredByDragPanel = CurTime()
end

function VGUIItem:DoClick()
    zclib.vgui.PlaySound("UI/buttonclick.wav")
    self:OnClick()
    if self:CanSelect() == false then return end
    self:OnSelect()
end

function VGUIItem:OnClick()
end

function VGUIItem:PostDraw(w, h)
end

function VGUIItem:PreDraw(w, h)
end

function VGUIItem:CanSelect()
end

function VGUIItem:OnSelect()
end

function VGUIItem:GotSelected()
end

function VGUIItem:Paint(w, h)

    if self:CanSelect() then
        if self:IsHovered() or self:GotSelected() then
            draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui_highlight"])
        else
            draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui00"])
        end
    else
        draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui00"])
    end

    if (CurTime() - self.LastHoveredByDragPanel) <= 0 then
        draw.RoundedBox(5, 0, 0, w, h, zclib.colors["ui_highlight"])
    end

    if self.ItemData and self.ItemData.BG_Image then
        surface.SetDrawColor(self.ItemData.BG_Color or color_white)
        surface.SetMaterial(self.ItemData.BG_Image)
        surface.DrawTexturedRect(0, 0, w, h)
    end

    self:PreDraw(w, h)
end

function VGUIItem:PaintOver(w, h)

    if self.ItemData then

        if self:IsHovered() then
            self.YPos = Lerp(FrameTime() * 15,self.YPos or 1,1)
            self.XPos = Lerp(FrameTime() * 15,self.XPos or 1,1)
        else
            self.YPos = Lerp(FrameTime() * 15,self.YPos or 1.25,1.25)
            self.XPos = Lerp(FrameTime() * 15,self.XPos or 1.5,1.5)
        end

        self.XPos = 1

        if self.ItemData.Name then
            draw.RoundedBox(0, 0, (h * 0.8) * self.YPos, w, h * 0.25, zclib.colors["black_a100"])

            if self.font_name == nil then self.font_name = zclib.GetFont("zclib_font_mediumsmall") end
            local txtW = zclib.util.GetTextSize(self.ItemData.Name, self.font_name)
            if txtW > w * 0.9 then
                if self.font_name == zclib.GetFont("zclib_font_mediumsmall") then
                    self.font_name = zclib.GetFont("zclib_font_small")
                elseif self.font_name == zclib.GetFont("zclib_font_small") then
                    self.font_name = zclib.GetFont("zclib_font_tiny")
                elseif self.font_name == zclib.GetFont("zclib_font_tiny") then
                    self.font_name = zclib.GetFont("zclib_font_nano")
                end
            end
            draw.SimpleText(self.ItemData.Name, self.font_name, w / 2, (h * 0.9) * self.YPos, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            if self.ItemData.Health and self.ItemData.Health > 0 and (self.ItemData.MaxHealth and self.ItemData.MaxHealth > 0) then
                local fract = (1 / (self.ItemData.MaxHealth or 100)) * self.ItemData.Health
                draw.RoundedBox(0, 0, (h * 0.8) * self.YPos - h * 0.08, w, h * 0.08, zclib.colors["black_a100"])
                draw.RoundedBox(0, 0, (h * 0.8) * self.YPos - h * 0.08, w * fract, h * 0.08, zclib.util.LerpColor(fract, zclib.colors["red01"], zclib.colors["green01"]))
            end
        end

        if self.ItemData.Amount and self.ItemData.Amount > 1 then

            draw.SimpleText("x" .. self.ItemData.Amount, zclib.GetFont("zclib_font_small"), (w * 0.93) * self.XPos, h * 0.12, color_white, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end

    self:PostDraw(w, h)

    return true
end

function VGUIItem:Update(ItemData)

    self.ItemData = ItemData

    if self:IsEmpty() then
        self:SetTooltip(false)
        self:SetImage("nil")
        self:SetImageVisible(false)
        return
    end
    self:SetImageVisible(true)

    if ItemData.Name then
        self:SetTooltip(ItemData.Name)
    end

    local ItemClass = ItemData.Class

    local DefinitionData = zclib.ItemDefinition.Get(ItemClass)
    if DefinitionData then
        if DefinitionData.BG_Image then
            self.ItemData.BG_Image = DefinitionData.BG_Image
        end

        if DefinitionData.BG_Color then
            self.ItemData.BG_Color = DefinitionData.BG_Color
        end

        if DefinitionData.GetAmount then
            self.ItemData.Amount = DefinitionData.GetAmount(ItemData)
        end
    end

    if DefinitionData and DefinitionData.Image then
        self:SetImage(DefinitionData.Image)
        return
    end

    local RenderData = {
        data = ItemData.Data,
        class = ItemData.Class,
        model = zclib.ItemDefinition.GetModel(ItemClass,ItemData),
        model_color = zclib.ItemDefinition.GetColor(ItemClass,ItemData),
        model_material = zclib.ItemDefinition.GetMaterial(ItemClass,ItemData),
        model_skin = zclib.ItemDefinition.GetSkin(ItemClass,ItemData),
        model_bg = zclib.ItemDefinition.GetBodyGroups(ItemClass,ItemData),
    }

    local img = zclib.Snapshoter.Get(RenderData, self)
    if img then
        self:SetImage(img)
    else
        self:SetImage("materials/zerochain/zerolib/ui/icon_loading.png")
    end
end

function VGUIItem:IsEmpty()
    return self.ItemData == nil or table.Count(self.ItemData) <= 0
end

function VGUIItem:OnDrop()

    zclib.Sound.EmitFromEntity("inv_add", LocalPlayer())

    self.DropScale = 1.5
end

derma.DefineControl("zclib_inventory_slot", "A inventory slot panel", VGUIItem, "DImageButton")

