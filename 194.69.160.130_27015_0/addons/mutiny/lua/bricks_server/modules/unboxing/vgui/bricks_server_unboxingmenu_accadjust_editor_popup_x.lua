-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/vgui/bricks_server_unboxingmenu_accadjust_editor_popup_x.lua
local EntMeta = FindMetaTable("Entity")
local PlyGetModel = EntMeta.GetModel
local LocalPlayer = LocalPlayer

local PANEL = {}

local function Scale(n, mn, mx) return BRICKS_SERVER.Func.XScale(n, mn, mx) end

local SAVE_FILE = "bricks_unboxing_acc_adjustments.json"

function PANEL:Init()
    self.globalKey = nil
    self.accID = nil
    self.adjustData = {}
end

function PANEL:LoadAdjustments()
    local raw = file.Read(SAVE_FILE, "DATA") or "{}"
    return util.JSONToTable(raw) or {}
end

function PANEL:SaveAdjustments(data)
    file.Write(SAVE_FILE, util.TableToJSON(data, true))
end

function PANEL:GetAdjustmentForKey(globalKey)
    local all = self:LoadAdjustments()
    return all[globalKey] or {}
end

function PANEL:SetAdjustmentForKey(globalKey, adj)
    local all = self:LoadAdjustments()
    all[globalKey] = adj
    self:SaveAdjustments(all)
end

function PANEL:DeleteAdjustmentForKey(globalKey)
    local all = self:LoadAdjustments()
    all[globalKey] = nil
    self:SaveAdjustments(all)
end

function PANEL:ApplyToPlayer(adj)
    if not self.accID then return end
    local accData = SH_ACC:GetAccessory(self.accID)
    if not accData then return end
    local mdl = accData.mdl
    LocalPlayer().SH_AccessoryAdjust = LocalPlayer().SH_AccessoryAdjust or {}
    if table.IsEmpty(adj) then
        LocalPlayer().SH_AccessoryAdjust[mdl] = nil
    else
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

function PANEL:CreatePopout()
    self.panelWide, self.panelTall = self:GetWide(), self:GetTall()
    self.popoutWide, self.popoutTall = self.panelWide * 0.85, self.panelTall * 0.9
    self.popoutPanel = BRICKS_SERVER.Func.CreatePopoutPanel(self, self.panelWide, self.panelTall, self.popoutWide, self.popoutTall)
    self.popoutPanel.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(2))
    end
    self.popoutPanel.OnRemove = function()
        self:Remove()
    end
    self.mainPanel = TDLib("XeninUI.Panel", self.popoutPanel)
    self.mainPanel:Stick(FILL)
    self.mainPanel:DockPadding(Scale(15), Scale(15), Scale(15), Scale(15))
end

function PANEL:FillPanel(globalKey, configItemTable, data)
    self.globalKey = globalKey
    self.configItemTable = configItemTable
    self.accID = configItemTable.ReqInfo and configItemTable.ReqInfo[1]
    local existing = data or self:GetAdjustmentForKey(globalKey)
    self.adjustData = {
        px = existing.px or 0,
        py = existing.py or 0,
        pz = existing.pz or 0,
        ax = existing.ax or 0,
        ay = existing.ay or 0,
        az = existing.az or 0,
        sx = existing.sx or 1,
        sy = existing.sy or 1,
        sz = existing.sz or 1,
        cr = existing.cr,
        cg = existing.cg,
        cb = existing.cb
    }
    self:ApplyToPlayer(self.adjustData)
    local titleTall, nameTall = draw.GetFontHeight("BRS_X_Unboxing_20"), draw.GetFontHeight("BRS_X_Unboxing_16")
    local topBar = TDLib("XeninUI.Panel", self.mainPanel)
    topBar:Stick(TOP)
    topBar:SetTall(math.max(Scale(50), titleTall + nameTall + Scale(12)))
    topBar:DockMargin(0, 0, 0, Scale(10))
    local rarityInfo = BRICKS_SERVER.Func.GetRarityInfo(configItemTable.Rarity or "Common")
    local rarityCol = BRICKS_SERVER.Func.GetRarityColor(rarityInfo)
    topBar.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, BRICKS_SERVER.Func.GetTheme(1))
        local y = (h - titleTall - nameTall) / 2
        draw.SimpleText("Accessory Editor", "BRS_X_Unboxing_20", Scale(15), y, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        draw.SimpleText(configItemTable.Name, "BRS_X_Unboxing_16", Scale(15), y + titleTall, rarityCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end
    local contentPanel = TDLib("XeninUI.Panel", self.mainPanel)
    contentPanel:Stick(FILL)
    contentPanel:DockMargin(0, 0, 0, Scale(10))
    local leftPanel = TDLib("XeninUI.Panel", contentPanel)
    leftPanel:Stick(LEFT)
    leftPanel:SetWide(self.popoutWide * 0.45)
    leftPanel:DockMargin(0, 0, Scale(10), 0)
    self:CreateColour(leftPanel)
    self:CreateModelPreview(leftPanel)
    local rightPanel = TDLib("XeninUI.Panel", contentPanel)
    rightPanel:Stick(FILL)
    self:CreateSliders(rightPanel)
    local bottomBar = TDLib("XeninUI.Panel", self.mainPanel)
    bottomBar:Stick(BOTTOM)
    bottomBar:SetTall(Scale(45))
    bottomBar:DockMargin(0, 0, 0, 0)
    self:CreateButtons(bottomBar)
end

function PANEL:CreateModelPreview(parent)
    local previewBack = TDLib("bricks_server_raritybox", parent)
    previewBack:Stick(FILL)
    previewBack:SetRarityName(self.configItemTable.Rarity or "Common")
    previewBack:SetCornerRadius(4)
    local panelCol = Color(49, 49, 49, 240)
    local previewInner = TDLib("XeninUI.Panel", previewBack)
    previewInner:Stick(FILL)
    previewInner:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    previewInner.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, panelCol)
    end
    local mdlPanel = TDLib("DModelPanel", previewInner)
    mdlPanel:Stick(FILL)
    mdlPanel:DockMargin(Scale(10), Scale(10), Scale(10), Scale(10))
    mdlPanel:SetModel(PlyGetModel(LocalPlayer()))
    mdlPanel:SetFOV(35)
    mdlPanel:SetCamPos(Vector(60, 0, 60))
    mdlPanel:SetLookAt(Vector(0, 0, 60))
    local oldPaint = mdlPanel.Paint
    mdlPanel.Paint = function(s, w, h)
        if not IsValid(s.Entity) then return end
        s.Entity:SetSequence(s.Entity:LookupSequence("idle_all_01"))
        oldPaint(s, w, h)
    end
    mdlPanel.PostDrawModel = function(s, ent)
        if SH_ACC and SH_ACC.DrawAccessories then
            SH_ACC:DrawAccessories(ent, LocalPlayer())
        end
    end
    mdlPanel.LayoutEntity = function(s, ent)
        if s.bAnimated then s:RunAnimation() end
        if s:IsHovered() and input.IsMouseDown(MOUSE_LEFT) then
            local mx, my = input.GetCursorPos()
            if not s.lastMouseX then s.lastMouseX = mx end
            local diff = mx - s.lastMouseX
            s.camAngle = (s.camAngle or 0) + diff * 0.5
            s.lastMouseX = mx
        else
            s.lastMouseX = nil
        end
        local ang = s.camAngle or 0
        local dist = 60
        local camPos = Vector(math.cos(math.rad(ang)) * dist, math.sin(math.rad(ang)) * dist, 60)
        s:SetCamPos(camPos)
        s:SetLookAt(Vector(0, 0, 60))
    end
    self.modelPanel = mdlPanel
end

function PANEL:CreateSliders(parent)
    local scrollPanel = TDLib("XeninUI.ScrollPanel", parent)
    scrollPanel:Stick(FILL)
    local sections = {
        {title = "Position", fields = {
            {key = "px", label = "X", min = -20, max = 20, default = 0},
            {key = "py", label = "Y", min = -20, max = 20, default = 0},
            {key = "pz", label = "Z", min = -20, max = 20, default = 0}
        }},
        {title = "Rotation", fields = {
            {key = "ax", label = "Pitch", min = -180, max = 180, default = 0},
            {key = "ay", label = "Yaw", min = -180, max = 180, default = 0},
            {key = "az", label = "Roll", min = -180, max = 180, default = 0}
        }}
    }
    local backCol = Color(40, 40, 40, 200)
    local headerCol = BRICKS_SERVER.Func.GetTheme(3, 200)
    for _, section in ipairs(sections) do
        local sectionPanel = TDLib("XeninUI.Panel", scrollPanel)
        sectionPanel:Dock(TOP)
        sectionPanel:SetTall(Scale(30) + #section.fields * Scale(55))
        sectionPanel:DockMargin(0, 0, 0, Scale(10))
        sectionPanel.Paint = function(s, w, h)
            draw.RoundedBox(4, 0, 0, w, h, backCol)
            draw.RoundedBoxEx(4, 0, 0, w, Scale(28), headerCol, true, true, false, false)
            draw.SimpleText(section.title, "BRS_X_Unboxing_16", Scale(10), Scale(14), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
        local fieldsContainer = TDLib("XeninUI.Panel", sectionPanel)
        fieldsContainer:Dock(FILL)
        fieldsContainer:DockMargin(Scale(10), Scale(30), Scale(10), Scale(10))
        for _, field in ipairs(section.fields) do
            local fieldRow = TDLib("XeninUI.Panel", fieldsContainer)
            fieldRow:Dock(TOP)
            fieldRow:SetTall(Scale(45))
            fieldRow:DockMargin(0, 0, 0, Scale(5))
            local labelPanel = TDLib("DPanel", fieldRow)
            labelPanel:Dock(LEFT)
            labelPanel:SetWide(Scale(60))
            labelPanel.Paint = function(s, w, h)
                draw.SimpleText(field.label, "BRS_X_Unboxing_14", Scale(5), h / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            end
            local valueDisplay = TDLib("DPanel", fieldRow)
            valueDisplay:Dock(RIGHT)
            valueDisplay:SetWide(Scale(60))
            valueDisplay.Paint = function(s, w, h)
                local val = self.adjustData[field.key] or field.default
                local txt = field.decimals and string.format("%." .. field.decimals .. "f", val) or tostring(math.Round(val, 1))
                draw.SimpleText(txt, "BRS_X_Unboxing_14", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            local sliderContainer = TDLib("XeninUI.Panel", fieldRow)
            sliderContainer:Dock(FILL)
            sliderContainer:DockMargin(Scale(5), Scale(5), Scale(5), Scale(5))
            local slider = TDLib("DNumSlider", sliderContainer)
            slider:Dock(FILL)
            slider:SetMin(field.min)
            slider:SetMax(field.max)
            slider:SetDecimals(field.decimals or 1)
            slider:SetValue(self.adjustData[field.key] or field.default)
            slider.Label:SetVisible(false)
            slider.TextArea:SetVisible(false)
            slider.OnValueChanged = function(s, val)
                self.adjustData[field.key] = val
                self:ApplyToPlayer(self.adjustData)
            end
            local resetBtn = TDLib("DButton", fieldRow)
            resetBtn:Dock(RIGHT)
            resetBtn:SetWide(Scale(30))
            resetBtn:DockMargin(Scale(5), Scale(5), Scale(5), Scale(5))
            resetBtn:SetText("")
            resetBtn.Paint = function(s, w, h)
                local col = s:IsHovered() and XeninUI.Theme.Red or Color(80, 80, 80)
                draw.RoundedBox(4, 0, 0, w, h, col)
                draw.SimpleText("R", "BRS_X_Unboxing_12", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
            end
            resetBtn.DoClick = function()
                self.adjustData[field.key] = field.default
                slider:SetValue(field.default)
                self:ApplyToPlayer(self.adjustData)
            end
        end
    end
end

local swatches = {
    Color(255, 255, 255), Color(35, 35, 38), Color(220, 60, 60), Color(240, 140, 40), Color(240, 210, 60),
    Color(80, 200, 100), Color(60, 200, 210), Color(70, 120, 240), Color(150, 90, 230), Color(240, 110, 180)
}

function PANEL:CreateColour(parent)
    local backCol = Color(40, 40, 40, 200)
    local headerCol = BRICKS_SERVER.Func.GetTheme(3, 200)
    local section = TDLib("XeninUI.Panel", parent)
    section:Dock(BOTTOM)
    section:SetTall(Scale(38) + Scale(30) + Scale(10) + Scale(120) + Scale(10))
    section:DockMargin(0, Scale(10), 0, 0)
    section.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, backCol)
        draw.RoundedBoxEx(4, 0, 0, w, Scale(28), headerCol, true, true, false, false)
        draw.SimpleText("Colour", "BRS_X_Unboxing_16", Scale(10), Scale(14), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end
    local body = TDLib("XeninUI.Panel", section)
    body:Dock(FILL)
    body:DockMargin(Scale(10), Scale(38), Scale(10), Scale(10))
    local row = TDLib("XeninUI.Panel", body)
    row:Dock(TOP)
    row:SetTall(Scale(30))
    row:DockMargin(0, 0, 0, Scale(10))
    local mixer = TDLib("DColorMixer", body)
    mixer:Dock(TOP)
    mixer:SetTall(Scale(120))
    mixer:SetPalette(false)
    mixer:SetAlphaBar(false)
    mixer:SetWangs(false)
    mixer:InvalidateLayout(true)
    local quiet = true
    local current = SH_ACC:AdjustmentColor(color_white, self.adjustData)
    mixer:SetColor(Color(current.r, current.g, current.b))
    quiet = false
    mixer.ValueChanged = function(s, col)
        if quiet then return end
        self.adjustData.cr = math.Clamp(math.Round(col.r), 0, 255)
        self.adjustData.cg = math.Clamp(math.Round(col.g), 0, 255)
        self.adjustData.cb = math.Clamp(math.Round(col.b), 0, 255)
        self:ApplyToPlayer(self.adjustData)
    end
    local resetCol, hoverCol = Color(80, 80, 80), Color(150, 150, 150)
    local resetBtn = TDLib("DButton", row)
    resetBtn:SetText("")
    resetBtn.Paint = function(s, w, h)
        draw.RoundedBox(4, 0, 0, w, h, s:IsHovered() and XeninUI.Theme.Red or resetCol)
        draw.SimpleText("R", "BRS_X_Unboxing_12", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    resetBtn.DoClick = function()
        quiet = true
        mixer:SetColor(Color(255, 255, 255))
        quiet = false
        self.adjustData.cr, self.adjustData.cg, self.adjustData.cb = nil, nil, nil
        self:ApplyToPlayer(self.adjustData)
    end
    local buttons = {}
    for i, col in ipairs(swatches) do
        local swatch = TDLib("DButton", row)
        swatch:SetText("")
        swatch.Paint = function(s, w, h)
            local adj = self.adjustData
            local picked = adj.cr == col.r and adj.cg == col.g and adj.cb == col.b
            if picked or s:IsHovered() then
                draw.RoundedBox(4, 0, 0, w, h, picked and color_white or hoverCol)
            end
            local inset = Scale(2)
            draw.RoundedBox(4, inset, inset, w - inset * 2, h - inset * 2, col)
        end
        swatch.DoClick = function()
            mixer:SetColor(Color(col.r, col.g, col.b))
        end
        buttons[i] = swatch
    end
    row.PerformLayout = function(s, w, h)
        local gap = Scale(6)
        local size = math.max(1, math.min(h, math.floor((w - h - gap * #buttons) / #buttons)))
        for i, swatch in ipairs(buttons) do
            swatch:SetSize(size, size)
            swatch:SetPos((i - 1) * (size + gap), (h - size) / 2)
        end
        resetBtn:SetSize(h, h)
        resetBtn:SetPos(w - h, 0)
    end
end

function PANEL:CreateButtons(parent)
    local buttonW = (self.popoutWide - 30 - 40) / 4
    local saveBtn = TDLib("DButton", parent)
    saveBtn:Dock(LEFT)
    saveBtn:SetWide(buttonW)
    saveBtn:DockMargin(0, 0, Scale(10), 0)
    saveBtn:SetText("")
    saveBtn.Alpha = 0
    saveBtn.Paint = function(s, w, h)
        local baseCol = XeninUI.Theme.Green
        s.Alpha = Lerp(FrameTime() * 20, s.Alpha, s:IsHovered() and 255 or 0)
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(baseCol, 150))
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(baseCol, s.Alpha))
        draw.SimpleText("Save", "BRS_X_Unboxing_18", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    saveBtn.DoClick = function()
        self:SetAdjustmentForKey(self.globalKey, self.adjustData)
        self:ApplyToPlayer(self.adjustData)
        local accData = SH_ACC:GetAccessory(self.accID)
        if accData then
            LocalPlayer():SH_BroadcastAdjustment(accData.mdl)
        end
        BRICKS_SERVER.Func.CreateTopNotification("Adjustment saved!", 3, XeninUI.Theme.Green)
        self.popoutPanel:ClosePopout()
    end
    local resetBtn = TDLib("DButton", parent)
    resetBtn:Dock(LEFT)
    resetBtn:SetWide(buttonW)
    resetBtn:DockMargin(0, 0, Scale(10), 0)
    resetBtn:SetText("")
    resetBtn.Alpha = 0
    resetBtn.Paint = function(s, w, h)
        local baseCol = XeninUI.Theme.Orange
        s.Alpha = Lerp(FrameTime() * 20, s.Alpha, s:IsHovered() and 255 or 0)
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(baseCol, 150))
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(baseCol, s.Alpha))
        draw.SimpleText("Reset All", "BRS_X_Unboxing_18", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    resetBtn.DoClick = function()
        self.adjustData = {px = 0, py = 0, pz = 0, ax = 0, ay = 0, az = 0, sx = 1, sy = 1, sz = 1}
        self:ApplyToPlayer(self.adjustData)
        self.mainPanel:Clear()
        self:FillPanel(self.globalKey, self.configItemTable, self.adjustData)
    end
    local deleteBtn = TDLib("DButton", parent)
    deleteBtn:Dock(LEFT)
    deleteBtn:SetWide(buttonW)
    deleteBtn:DockMargin(0, 0, Scale(10), 0)
    deleteBtn:SetText("")
    deleteBtn.Alpha = 0
    deleteBtn.Paint = function(s, w, h)
        local baseCol = XeninUI.Theme.Red
        s.Alpha = Lerp(FrameTime() * 20, s.Alpha, s:IsHovered() and 255 or 0)
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(baseCol, 150))
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(baseCol, s.Alpha))
        draw.SimpleText("Delete", "BRS_X_Unboxing_18", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    deleteBtn.DoClick = function()
        XeninUI:SimpleQuery("Delete Adjustment", "Are you sure you want to delete this adjustment?", "Delete", function()
            self:DeleteAdjustmentForKey(self.globalKey)
            self:ApplyToPlayer({})
            local accData = SH_ACC:GetAccessory(self.accID)
            if accData then
                net.Start("SH_ACC_ADJUST_RESET")
                    net.WriteString(accData.mdl)
                net.SendToServer()
            end
            BRICKS_SERVER.Func.CreateTopNotification("Adjustment deleted!", 3, XeninUI.Theme.Red)
            self.popoutPanel:ClosePopout()
        end, "Cancel")
    end
    local closeBtn = TDLib("DButton", parent)
    closeBtn:Dock(FILL)
    closeBtn:SetText("")
    closeBtn.Alpha = 0
    closeBtn.Paint = function(s, w, h)
        local baseCol = BRICKS_SERVER.Func.GetTheme(5)
        s.Alpha = Lerp(FrameTime() * 20, s.Alpha, s:IsHovered() and 255 or 0)
        draw.RoundedBox(4, 0, 0, w, h, baseCol)
        draw.RoundedBox(4, 0, 0, w, h, ColorAlpha(BRICKS_SERVER.Func.GetTheme(4), s.Alpha))
        draw.SimpleText("Close", "BRS_X_Unboxing_18", w / 2, h / 2, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end
    closeBtn.DoClick = function()
        local existing = self:GetAdjustmentForKey(self.globalKey)
        self:ApplyToPlayer(existing)
        self.popoutPanel:ClosePopout()
    end
end

function PANEL:Paint(w, h)
end

vgui.Register("bricks_server_unboxingmenu_accadjust_editor_popup_x", PANEL, "DPanel")

