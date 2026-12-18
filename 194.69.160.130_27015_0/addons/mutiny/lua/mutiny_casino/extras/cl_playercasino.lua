-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/extras/cl_playercasino.lua
local EntMeta = FindMetaTable("Entity")
local EntGetClass = EntMeta.GetClass
local IsValid = IsValid
local pairs = pairs
local ipairs = ipairs

PlayerCasinoSettings = PlayerCasinoSettings or {}

local playerMachines = {}
local casinoBalance = 0
local confirmedSpins = {}

local slotMachines = {"double_or_nothing", "wheel_of_luck", "redsushi_slot", "pcasino_wheel_slot_machine"}
local tableMachines = {"pcasino_roulette_table", "pcasino_blackjack_table"}

local EDITORS = {
    ["double_or_nothing"]          = "PlayerCasino:EditDOBPanel",
    ["wheel_of_luck"]              = "PlayerCasino:EditWheelOfLuckSettingsPanel",
    ["redsushi_slot"]              = "PlayerCasino:EditSushiSettingsPanel",
    ["pcasino_wheel_slot_machine"] = "PlayerCasino:EditWheelSlotPanel",
    ["pcasino_roulette_table"]     = "PlayerCasino:EditRouletteSettingsPanel",
    ["pcasino_blackjack_table"]    = "PlayerCasino:EditBlackjackSettingsPanel",
}

local function S(n)
    return math.Round(n * (ScrH() / 1080))
end

local function JFont(n)
    return "JobCreator:" .. S(n)
end

local function GetCasinoRoot(pnl)
    while IsValid(pnl) do
        if pnl.IsCasinoRoot then return pnl end
        pnl = pnl:GetParent()
    end
end

local accentCol = Color(158, 53, 210)

local function FormatShort(n)
    n = tonumber(n) or 0
    local neg = n < 0
    n = math.abs(n)
    local s
    if n >= 1e12 then
        s = string.format("%.2fT", n / 1e12)
    elseif n >= 1e9 then
        s = string.format("%.2fB", n / 1e9)
    elseif n >= 1e6 then
        s = string.format("%.2fM", n / 1e6)
    elseif n >= 1e3 then
        s = string.format("%.1fK", n / 1e3)
    else
        s = string.format("%.0f", n)
    end
    return (neg and "-$" or "$") .. s
end

local function MakeDimmer()
    local dim = vgui.Create("EditablePanel")
    dim:SetSize(ScrW(), ScrH())
    dim:SetPos(0, 0)
    dim:MakePopup()
    dim:SetKeyboardInputEnabled(false)
    dim.startT = SysTime()
    dim.Paint = function(s, w, h)
        Derma_DrawBackgroundBlur(s, s.startT)
        surface.SetDrawColor(0, 0, 0, 200)
        surface.DrawRect(0, 0, w, h)
    end
    return dim
end

local function CleanupPlayerMachines()
    for i = #playerMachines, 1, -1 do
        if not IsValid(playerMachines[i].entity) then
            table.remove(playerMachines, i)
        end
    end
end

timer.Create("PlayerCasino:CleanupMachines", 5, 0, CleanupPlayerMachines)

local function OpenMachineUI(ent)
    if not IsValid(ent) then return end

    local managed = ent:GetNWBool("pcasino_managed", false)
    if ent.GetPCManaged then managed = ent:GetPCManaged() end

    local existingName
    for _, m in ipairs(playerMachines) do
        if IsValid(m.entity) and m.entity == ent then
            existingName = m.name
            break
        end
    end

    local frame = vgui.Create("XeninUI.Frame")
    frame:SetSize(S(470), S(managed and 220 or 280))
    frame:SetTitle("Casino Machine")
    frame:Center()
    frame:MakePopup()

    local body = frame:Add("DPanel")
    body:Dock(FILL)
    body:DockPadding(S(15), S(10), S(15), S(15))
    body.Paint = nil

    local nameLabel = body:Add("DLabel")
    nameLabel:Dock(TOP)
    nameLabel:SetTall(S(22))
    nameLabel:SetText(managed and "Machine Name" or "Name This Machine")
    nameLabel:SetFont(JFont(15))
    nameLabel:SetTextColor(Color(200, 200, 200))

    local nameEntry
    if managed then
        local nameVal = body:Add("DLabel")
        nameVal:Dock(TOP)
        nameVal:SetTall(S(28))
        nameVal:SetText(existingName or "Machine")
        nameVal:SetFont(JFont(20))
        nameVal:SetTextColor(color_white)
    else
        nameEntry = body:Add("XeninUI.TextEntry")
        nameEntry:Dock(TOP)
        nameEntry:SetTall(S(30))
        nameEntry:DockMargin(0, S(4), 0, 0)
        nameEntry:SetPlaceholder("e.g. Lucky Sevens")
    end

    local enabled = ent:GetNWBool("pcasino_enabled", false)
    if ent.GetPCEnabled then enabled = ent:GetPCEnabled() end

    local toggle = body:Add("XeninUI.ButtonV2")
    toggle:Dock(TOP)
    toggle:SetTall(S(38))
    toggle:DockMargin(0, S(12), 0, 0)
    toggle:SetRoundness(10)

    local function refreshToggle()
        if enabled then
            toggle:SetText("Enabled - Players Can Play")
            toggle:SetSolidColor(Color(34, 139, 34))
        else
            toggle:SetText("Disabled - Click To Enable")
            toggle:SetSolidColor(Color(70, 70, 70))
        end
    end
    refreshToggle()

    toggle.DoClick = function()
        if not IsValid(ent) then return end
        enabled = not enabled
        refreshToggle()
        net.Start("PlayerCasino:SetMachineEnabled")
        net.WriteEntity(ent)
        net.WriteBool(enabled)
        net.SendToServer()
    end

    if not managed then
        local addBtn = body:Add("XeninUI.ButtonV2")
        addBtn:Dock(BOTTOM)
        addBtn:SetTall(S(38))
        addBtn:SetRoundness(10)
        addBtn:SetText("Add to Casino Manager")
        addBtn:SetSolidColor(XeninUI.Theme.Blue)
        addBtn.DoClick = function()
            local name = nameEntry and nameEntry:GetText() or ""
            if not name or name:Trim() == "" then
                addBtn:SetText("Please enter a name first")
                timer.Simple(2.5, function() if IsValid(addBtn) then addBtn:SetText("Add to Casino Manager") end end)
                return
            end
            for _, m in ipairs(playerMachines) do
                if m.name == name then
                    addBtn:SetText("That name is already taken")
                    timer.Simple(2.5, function() if IsValid(addBtn) then addBtn:SetText("Add to Casino Manager") end end)
                    return
                end
            end
            net.Start("PlayerSlots:MakePlayer")
            net.WriteBool(true)
            net.WriteEntity(ent)
            net.WriteString(string.sub(name, 1, 32))
            net.SendToServer()
            frame:Remove()
        end
    end
end

local function AddSectionHeader(panel, title, description)
    local header = panel:Add("DLabel")
    header:Dock(TOP)
    header:SetText(title)
    header:SetFont(JFont(25))
    header:SizeToContentsY()
    header:SetTall(header:GetTall() + 5)
    header:SetTextColor(Color(255, 255, 255))
    header:DockMargin(0, 5, 0, 0)

    local desc = panel:Add("DLabel")
    desc:Dock(TOP)
    desc:SetText(description)
    desc:SetFont(JFont(15))
    desc:SetTextColor(Color(200, 200, 200))
    desc:DockMargin(0, 0, 0, 5)

    local line = panel:Add("DPanel")
    line:Dock(TOP)
    line:SetTall(2)
    line:DockMargin(0, 5, 0, 15)
    line.Paint = function(_, w, h)
        surface.SetDrawColor(50, 50, 50)
        surface.DrawRect(0, 0, w, h)
    end
end

local function AddSetting(panel, title, description, placeholder, isNumeric)
    local label = panel:Add("DLabel")
    label:Dock(TOP)
    label:SetText(title)
    label:SetFont(JFont(17))
    label:SetTextColor(color_white)
    label:DockMargin(0, 0, 0, 5)

    local desc = panel:Add("DLabel")
    desc:Dock(TOP)
    desc:SetText(description)
    desc:SetFont(JFont(15))
    desc:SetTextColor(Color(200, 200, 200))
    desc:DockMargin(0, 0, 0, 10)

    local entry = panel:Add("XeninUI.TextEntry")
    entry:Dock(TOP)
    entry:SetTall(S(30))
    entry:SetNumeric(isNumeric or false)
    entry:SetPlaceholder(placeholder)
    entry:DockMargin(0, 0, 0, 15)

    return entry
end

function OpenTextInputPopup(title, text, onAccept)
    local dim = MakeDimmer()
    local popup = vgui.Create("XeninUI.Frame")
    popup:SetSize(S(400), S(170))
    popup:Center()
    popup:SetTitle(title)
    popup:MakePopup()
    dim.Think = function(s) if not IsValid(popup) then s:Remove() end end

    local label = popup:Add("DLabel")
    label:Dock(TOP)
    label:SetText(text)
    label:SetFont(JFont(16))
    label:SetTextColor(color_white)
    label:SetContentAlignment(5)
    label:DockMargin(10, 10, 10, 0)
    label:SizeToContentsY()

    local entry = popup:Add("XeninUI.TextEntry")
    entry:Dock(TOP)
    entry:DockMargin(10, 5, 10, 0)
    entry:SetTall(S(30))
    entry:SetText("")

    local buttonContainer = popup:Add("DPanel")
    buttonContainer:Dock(BOTTOM)
    buttonContainer:DockMargin(10, 0, 10, 10)
    buttonContainer:SetTall(S(40))
    buttonContainer.Paint = nil

    local confirmButton = buttonContainer:Add("XeninUI.ButtonV2")
    confirmButton:Dock(LEFT)
    confirmButton:DockMargin(0, 0, 5, 0)
    confirmButton:SetWide((popup:GetWide() - 30) / 2)
    confirmButton:SetRoundness(10)
    confirmButton:SetText("Confirm")
    confirmButton:SetSolidColor(Color(34, 139, 34))
    confirmButton.DoClick = function()
        local inputText = entry:GetText()
        if not inputText or inputText:Trim() == "" then
            notification.AddLegacy("Please enter a valid name!", NOTIFY_ERROR, 5)
            return
        end
        onAccept(inputText:Trim())
        popup:Remove()
    end

    local cancelButton = buttonContainer:Add("XeninUI.ButtonV2")
    cancelButton:Dock(RIGHT)
    cancelButton:DockMargin(5, 0, 0, 0)
    cancelButton:SetWide((popup:GetWide() - 30) / 2)
    cancelButton:SetRoundness(10)
    cancelButton:SetText("Cancel")
    cancelButton:SetSolidColor(Color(255, 69, 58))
    cancelButton.DoClick = function()
        popup:Remove()
    end
end

local function OpenAmountPopup(title, text, onAccept)
    local dim = MakeDimmer()
    local popup = vgui.Create("XeninUI.Frame")
    popup:SetSize(S(400), S(170))
    popup:Center()
    popup:SetTitle(title)
    popup:MakePopup()
    dim.Think = function(s) if not IsValid(popup) then s:Remove() end end

    local label = popup:Add("DLabel")
    label:Dock(TOP)
    label:SetText(text)
    label:SetFont(JFont(16))
    label:SetTextColor(color_white)
    label:SetContentAlignment(5)
    label:DockMargin(10, 10, 10, 0)
    label:SizeToContentsY()

    local entry = popup:Add("XeninUI.TextEntry")
    entry:Dock(TOP)
    entry:DockMargin(10, 5, 10, 0)
    entry:SetTall(S(30))
    entry:SetText("")
    entry:SetNumeric(true)

    local buttonContainer = popup:Add("DPanel")
    buttonContainer:Dock(BOTTOM)
    buttonContainer:DockMargin(10, 0, 10, 10)
    buttonContainer:SetTall(S(40))
    buttonContainer.Paint = nil

    local confirmButton = buttonContainer:Add("XeninUI.ButtonV2")
    confirmButton:Dock(LEFT)
    confirmButton:DockMargin(0, 0, 5, 0)
    confirmButton:SetWide((popup:GetWide() - 30) / 2)
    confirmButton:SetRoundness(10)
    confirmButton:SetText("Confirm")
    confirmButton:SetSolidColor(Color(34, 139, 34))
    confirmButton.DoClick = function()
        local amount = tonumber(entry:GetText())
        if not amount or amount <= 0 then
            notification.AddLegacy("Please enter a valid amount!", NOTIFY_ERROR, 5)
            return
        end
        onAccept(amount)
        popup:Remove()
    end

    local cancelButton = buttonContainer:Add("XeninUI.ButtonV2")
    cancelButton:Dock(RIGHT)
    cancelButton:DockMargin(5, 0, 0, 0)
    cancelButton:SetWide((popup:GetWide() - 30) / 2)
    cancelButton:SetRoundness(10)
    cancelButton:SetText("Cancel")
    cancelButton:SetSolidColor(Color(255, 69, 58))
    cancelButton.DoClick = function()
        popup:Remove()
    end
end

local PANEL = {}

function PANEL:Init()
    self.IsCasinoRoot = true
    CleanupPlayerMachines()

    self.Background = self:Add("DPanel")
    self.Background:Dock(FILL)
    self.Background.Paint = nil

    self.Navbar = self.Background:Add("XeninUI.Navbar")
    self.Navbar:Dock(TOP)
    self.Navbar:SetTall(45)
    self.Navbar:SetBody(self.Background)

    self.Navbar:AddTab("Slots", "PlayerCasino:Slots")
    self.Navbar:AddTab("Tables", "PlayerCasino:Tables")
    self.Navbar:AddTab("Money", "PlayerCasino:Money")
    self.Navbar:AddTab("Configs", "PlayerCasino:Settings")
    self.Navbar.startHeight = 45
    self.Navbar:SetActive("Slots")

    self.Money = self.Navbar:Add("DLabel")
    self.Money:Dock(RIGHT)
    self.Money:SetFont(JFont(20))
    self.Money:SetTextColor(XeninUI.Theme.Green)
    self.Money:DockMargin(0, 0, 10, 0)
    self.Money:SetText("Money: " .. DarkRP.formatMoney(casinoBalance))
    self.Money:SizeToContentsX()
    self.Money.Think = function(lbl)
        lbl:SetText("Money: " .. DarkRP.formatMoney(casinoBalance))
        lbl:SizeToContentsX()
    end
end

function PANEL:SetPanel(str)
    if IsValid(self.Background) then
        self.Background:Remove()
    end

    self.Background = self:Add("DPanel")
    self.Background:Dock(FILL)
    self.Background.Paint = nil

    local panel = self.Background:Add(str)
    panel:Dock(FILL)
    return panel
end

vgui.Register("PlayerCasino:MainPanel", PANEL, "EditablePanel")

local function BuildMachineList(self, classList)
    self:DockPadding(5, 0, 5, 5)

    self.tbl = {}

    local entries = {}
    for _, machine in ipairs(playerMachines) do
        if not IsValid(machine.entity) then continue end
        if not table.HasValue(classList, EntGetClass(machine.entity)) then continue end
        entries[#entries + 1] = machine
    end

    if #entries == 0 then
        local empty = self:Add("DLabel")
        empty:Dock(FILL)
        empty:SetText("No machines added yet. Press E on one of your placed machines to add it.")
        empty:SetFont(JFont(17))
        empty:SetTextColor(Color(120, 120, 120))
        empty:SetContentAlignment(5)
        return
    end

    self.HScroll = self:Add("HorizontalScrollPanel")
    self.HScroll:Dock(FILL)

    for _, machine in ipairs(entries) do
        local panel = self.HScroll:Add("PlayerCasino:EntPanel")
        panel:SetEnt(machine.entity)
        panel:SetName(machine.name)

        table.insert(self.tbl, panel)
    end
end

local function LayoutMachineList(self, w, h)
    w = w - 10

    local panelw = ((w - 10) / 3)
    local x = 0

    for _, v in ipairs(self.tbl) do
        v:SetSize(panelw, h - 10 - 25)
        v:SetPos(x, 5)
        x = x + 5 + panelw
    end
end

local PANEL = {}
function PANEL:Init()
    BuildMachineList(self, slotMachines)
end
function PANEL:PerformLayout(w, h)
    LayoutMachineList(self, w, h)
end
vgui.Register("PlayerCasino:Slots", PANEL, "EditablePanel")

local PANEL = {}
function PANEL:Init()
    BuildMachineList(self, tableMachines)
end
function PANEL:PerformLayout(w, h)
    LayoutMachineList(self, w, h)
end
vgui.Register("PlayerCasino:Tables", PANEL, "EditablePanel")

local PANEL = {}

function PANEL:Init()
    self.Ent = nil
    self.EntName = nil
    self.Hovered = false

    self.Model = self:Add("DModelPanel")
    self.Model:Dock(FILL)
    self.CreateNew = self:Add("XeninUI.Button")
    self.CreateNew:Dock(FILL)
    self.CreateNew.Paint = function(s, w, h)
        self.Hovered = s:IsHovered()

        if self.Ent then
            local font = JFont(20)
            surface.SetFont(font)
            local tw, th = surface.GetTextSize("Edit")
            tw = tw + 24
            th = th + 10

            XeninUI:MaskInverse(function()
                local th = th - 4
                local tw = tw - 4
                XeninUI:DrawRoundedBox(th / 2, w / 2 - tw / 2, h - th - 10 - 2, tw, th, color_white)
            end, function()
                XeninUI:DrawRoundedBox(th / 2, w / 2 - tw / 2, h - th - 10, tw, th, self.Hovered and Color(128, 128, 128) or XeninUI.Theme.Primary)
            end)
            draw.SimpleText("Edit", font, w / 2, h - th + 5, s:IsHovered() and color_white or Color(128, 128, 128), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            draw.SimpleText(self.EntName, font, w / 2, 5, XeninUI.Theme.Accent, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

            local enabled = IsValid(self.Ent) and self.Ent:GetNWBool("pcasino_enabled", false)
            if IsValid(self.Ent) and self.Ent.GetPCEnabled then enabled = self.Ent:GetPCEnabled() end
            if not enabled then
                draw.SimpleText("TURNED OFF", JFont(15), w / 2, S(30), Color(252, 29, 59), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
            end
            return
        end
    end

    self.CreateNew.DoClick = function(s)
        if not IsValid(self.Ent) then return end

        local editor = EDITORS[EntGetClass(self.Ent)]
        if not editor then return end

        local root = GetCasinoRoot(self)
        if not root then return end

        local panel = root:SetPanel(editor)
        if IsValid(panel) then
            panel:SetEntity(self.Ent)
        end
    end
end

function PANEL:LoadModel(ent)
    if not IsValid(self) or not IsValid(ent) then return end
    self.Model:SetModel(ent:GetModel())
    self.Model:SetMouseInputEnabled(false)
    self.Model.LayoutEntity = function() end

    local mn, mx = self.Model.Entity:GetRenderBounds()
    local size = 0
    size = math.max(size, math.abs(mn.x) + math.abs(mx.x))
    size = math.max(size, math.abs(mn.y) + math.abs(mx.y))
    size = math.max(size, math.abs(mn.z) + math.abs(mx.z))
    self.Model:SetFOV(20)
    self.Model:SetCamPos(Vector(size, size, size))
    self.Model:SetLookAt((mn + mx) * 0.5)
    self.Model.Entity:SetAngles(Angle(-8, 45, 0))
end

function PANEL:SetEnt(ent)
    if not IsValid(ent) then return end
    self.Ent = ent
    self:LoadModel(ent)
end

function PANEL:SetName(name)
    self.EntName = name
end

function PANEL:Paint(w, h)
    XeninUI:MaskInverse(function()
        XeninUI:DrawRoundedBox(6, 1, 1, w - 2, h - 2, color_white)
    end, function()
        XeninUI:DrawRoundedBox(6, 0, 0, w, h, self.Hovered and color_white or XeninUI.Theme.Primary)
    end)
end
vgui.Register("PlayerCasino:EntPanel", PANEL, "EditablePanel")

local PANEL = {}

function PANEL:Init()
    self:DockPadding(10, 10, 10, 10)

    local buttonContainer = self:Add("DPanel")
    buttonContainer:Dock(TOP)
    buttonContainer:SetTall(S(50))
    buttonContainer:DockMargin(10, 10, 10, 0)
    buttonContainer.Paint = nil

    local addButton = buttonContainer:Add("XeninUI.ButtonV2")
    addButton:Dock(LEFT)
    addButton:DockMargin(0, 0, 5, 0)
    addButton:SetWide(S(200))
    addButton:SetRoundness(10)
    addButton:SetText("Add Money")
    addButton:SetSolidColor(Color(34, 139, 34))
    addButton.DoClick = function()
        OpenAmountPopup("Add Money", "Enter amount", function(amount)
            net.Start("PlayerCasino:AddMoney")
            net.WriteDouble(amount)
            net.SendToServer()
        end)
    end

    local withdrawButton = buttonContainer:Add("XeninUI.ButtonV2")
    withdrawButton:Dock(RIGHT)
    withdrawButton:DockMargin(5, 0, 0, 0)
    withdrawButton:SetWide(S(200))
    withdrawButton:SetRoundness(10)
    withdrawButton:SetText("Withdraw Money")
    withdrawButton:SetSolidColor(Color(255, 69, 58))
    withdrawButton.DoClick = function()
        OpenAmountPopup("Withdraw Money", "Enter amount", function(amount)
            net.Start("PlayerCasino:RemoveMoney")
            net.WriteDouble(amount)
            net.SendToServer()
        end)
    end

    local scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    scroll:Dock(FILL)

    local totals = scroll:Add("DPanel")
    totals:Dock(TOP)
    totals:SetTall(S(82))
    totals:DockMargin(10, 12, 10, 8)
    totals.Paint = function(_, w, h)
        local gain, loss = 0, 0
        for _, data in ipairs(playerMachines) do
            if not IsValid(data.entity) then continue end
            gain = gain + (data.gain or 0)
            loss = loss + (data.loss or 0)
        end
        local net = gain - loss
        local netCol = net >= 0 and Color(64, 220, 120) or Color(255, 90, 80)
        XeninUI:DrawRoundedBox(10, 0, 0, w, h, XeninUI.Theme.Navbar)
        draw.RoundedBoxEx(10, 0, 0, S(4), h, accentCol, true, false, true, false)
        draw.SimpleText("CASINO BALANCE", JFont(12), S(24), S(24), Color(160, 160, 168), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText(FormatShort(casinoBalance), JFont(32), S(24), S(54), color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        draw.SimpleText("NET PROFIT", JFont(12), w - S(24), S(24), Color(160, 160, 168), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText(FormatShort(net), JFont(22), w - S(24), S(47), netCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText("In " .. FormatShort(gain) .. "     Out " .. FormatShort(loss), JFont(11), w - S(24), S(66), Color(150, 150, 158), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
    end

    for _, data in ipairs(playerMachines) do
        if not IsValid(data.entity) then continue end

        local panel = scroll:Add("DPanel")
        panel:Dock(TOP)
        panel:SetTall(S(58))
        panel:DockMargin(10, 5, 10, 3)
        panel.Paint = function(_, w, h)
            local net = (data.gain or 0) - (data.loss or 0)
            local netCol = net >= 0 and Color(64, 220, 120) or Color(255, 90, 80)
            XeninUI:DrawRoundedBox(8, 0, 0, w, h, XeninUI.Theme.Primary)
            draw.RoundedBoxEx(8, 0, 0, S(3), h, accentCol, true, false, true, false)
            draw.SimpleText(data.name or "Machine", JFont(16), S(16), h / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(FormatShort(net), JFont(17), w - S(16), h / 2 - S(9), netCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            draw.SimpleText("In " .. FormatShort(data.gain or 0) .. "     Out " .. FormatShort(data.loss or 0), JFont(11), w - S(16), h / 2 + S(11), Color(150, 150, 158), TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end
    end
end

vgui.Register("PlayerCasino:Money", PANEL, "EditablePanel")

local function SaveAllProfiles()
    OpenTextInputPopup("Save All Configs", "Enter a name for this casino profile:", function(name)
        local profile = {}
        local saved = 0
        for _, data in ipairs(playerMachines) do
            if not IsValid(data.entity) then continue end
            local settings = PlayerCasinoSettings[data.entity:EntIndex()]
            if istable(settings) and data.name and data.name ~= "" then
                profile[data.name] = settings
                saved = saved + 1
            end
        end

        if saved == 0 then
            notification.AddLegacy("No machine settings to save. Configure your machines first.", NOTIFY_ERROR, 5)
            return
        end

        file.Write("mutinyprofile_" .. name .. ".txt", util.TableToJSON(profile, true))
        notification.AddLegacy("Saved profile with " .. saved .. " machine config(s): " .. name, NOTIFY_GENERIC, 5)
    end)
end

local function LoadAllProfiles()
    local configs = file.Find("mutinyprofile_*.txt", "DATA")
    if #configs == 0 then
        notification.AddLegacy("No saved casino profiles found.", NOTIFY_ERROR, 5)
        return
    end

    local dropdown = XeninUI:DropdownPopup(input.GetCursorPos())
    for _, config in ipairs(configs) do
        local displayName = string.sub(config, 15, -5)
        dropdown:AddChoice(displayName, function()
            local raw = file.Read(config, "DATA")
            if not raw then
                notification.AddLegacy("Failed to read profile: " .. config, NOTIFY_ERROR, 5)
                return
            end

            local decoded = util.JSONToTable(raw)
            if not istable(decoded) then
                notification.AddLegacy("Invalid profile file: " .. config, NOTIFY_ERROR, 5)
                return
            end

            net.Start("PlayerCasino:ApplyProfile")
            net.WriteTable(decoded)
            net.SendToServer()
        end)
    end
end

local PANEL = {}

function PANEL:Init()
    self:DockPadding(10, 10, 10, 10)

    local scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    scroll:Dock(FILL)

    AddSectionHeader(scroll, "Machine Management", "Add and toggle all of your placed machines at once.")

    local manageRow = scroll:Add("DPanel")
    manageRow:Dock(TOP)
    manageRow:SetTall(S(40))
    manageRow:DockMargin(0, 0, 10, 15)
    manageRow.Paint = nil

    local addAll = manageRow:Add("XeninUI.ButtonV2")
    addAll:Dock(LEFT)
    addAll:DockMargin(0, 0, 5, 0)
    addAll:SetWide(S(200))
    addAll:SetRoundness(10)
    addAll:SetText("Add All Machines")
    addAll:SetSolidColor(XeninUI.Theme.Blue)
    addAll.DoClick = function()
        net.Start("PlayerSlots:AddAllMachines")
        net.SendToServer()
    end

    local enableAll = manageRow:Add("XeninUI.ButtonV2")
    enableAll:Dock(LEFT)
    enableAll:DockMargin(0, 0, 5, 0)
    enableAll:SetWide(S(200))
    enableAll:SetRoundness(10)
    enableAll:SetText("Enable All")
    enableAll:SetSolidColor(Color(34, 139, 34))
    enableAll.DoClick = function()
        net.Start("PlayerCasino:SetAllMachinesEnabled")
        net.WriteBool(true)
        net.SendToServer()
    end

    local disableAll = manageRow:Add("XeninUI.ButtonV2")
    disableAll:Dock(LEFT)
    disableAll:SetWide(S(200))
    disableAll:SetRoundness(10)
    disableAll:SetText("Disable All")
    disableAll:SetSolidColor(Color(255, 69, 58))
    disableAll.DoClick = function()
        net.Start("PlayerCasino:SetAllMachinesEnabled")
        net.WriteBool(false)
        net.SendToServer()
    end

    AddSectionHeader(scroll, "Casino Profiles", "Save every machine's settings as one profile and apply it back later.")

    local profileRow = scroll:Add("DPanel")
    profileRow:Dock(TOP)
    profileRow:SetTall(S(40))
    profileRow:DockMargin(0, 0, 10, 15)
    profileRow.Paint = nil

    local saveProfile = profileRow:Add("XeninUI.ButtonV2")
    saveProfile:Dock(LEFT)
    saveProfile:DockMargin(0, 0, 5, 0)
    saveProfile:SetWide(S(200))
    saveProfile:SetRoundness(10)
    saveProfile:SetText("Save All Configs")
    saveProfile:SetSolidColor(XeninUI.Theme.Purple)
    saveProfile.DoClick = function() SaveAllProfiles() end

    local loadProfile = profileRow:Add("XeninUI.ButtonV2")
    loadProfile:Dock(LEFT)
    loadProfile:SetWide(S(200))
    loadProfile:SetRoundness(10)
    loadProfile:SetText("Load Configs")
    loadProfile:SetSolidColor(XeninUI.Theme.Orange)
    loadProfile.DoClick = function() LoadAllProfiles() end

    AddSectionHeader(scroll, "Saved Configurations", "Manage all saved configuration files for machines.")

    self.ConfigList = scroll:Add("DListLayout")
    self.ConfigList:Dock(TOP)
    self.ConfigList:DockMargin(0, 0, 0, 0)

    self:LoadConfigs()
end

function PANEL:LoadConfigs()
    self.ConfigList:Clear()

    local configs = file.Find("mutiny*.txt", "DATA")

    if #configs == 0 then
        local noConfigLabel = self.ConfigList:Add("DLabel")
        noConfigLabel:Dock(TOP)
        noConfigLabel:SetText("No saved configurations found.")
        noConfigLabel:SetFont(JFont(16))
        noConfigLabel:SetTextColor(Color(255, 255, 255))
        noConfigLabel:DockMargin(10, 10, 10, 0)
        noConfigLabel:SizeToContentsY()
        return
    end

    for _, config in ipairs(configs) do
        local configPanel = self.ConfigList:Add("DPanel")
        configPanel:SetTall(S(50))
        configPanel:DockMargin(10, 10, 10, 5)
        configPanel.Paint = function(_, w, h)
            XeninUI:DrawRoundedBox(6, 0, 0, w, h, XeninUI.Theme.Primary)
            draw.RoundedBoxEx(6, 0, 0, S(3), h, accentCol, true, false, true, false)
            draw.SimpleText(config, JFont(16), S(14), h / 2, color_white, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        local deleteButton = configPanel:Add("XeninUI.ButtonV2")
        deleteButton:Dock(RIGHT)
        deleteButton:SetWide(S(100))
        deleteButton:SetText("Delete")
        deleteButton:SetSolidColor(Color(255, 69, 58))
        deleteButton:DockMargin(5, 5, 5, 5)
        deleteButton.DoClick = function()
            file.Delete(config)
            notification.AddLegacy("Deleted configuration: " .. config, NOTIFY_GENERIC, 5)
            self:LoadConfigs()
        end
    end
end

vgui.Register("PlayerCasino:Settings", PANEL, "EditablePanel")

local function AddEditButtons(self, onSave, savePrefix, buildConfigData, applyConfigData)
    local buttonContainer = self:Add("DPanel")
    buttonContainer:Dock(BOTTOM)
    buttonContainer:SetTall(S(50))
    buttonContainer:DockMargin(10, 0, 10, 10)
    buttonContainer.Paint = nil

    local backButton = buttonContainer:Add("XeninUI.ButtonV2")
    backButton:Dock(LEFT)
    backButton:SetWide(S(125))
    backButton:SetText("Back")
    backButton:SetSolidColor(XeninUI.Theme.Blue)
    backButton:DockMargin(5, 10, 5, 0)
    backButton.DoClick = function()
        local root = GetCasinoRoot(self)
        if root then
            root:SetPanel("PlayerCasino:MainPanel")
        end
    end

    local saveButton = buttonContainer:Add("XeninUI.ButtonV2")
    saveButton:Dock(LEFT)
    saveButton:SetWide(S(125))
    saveButton:SetText("Save")
    saveButton:SetSolidColor(XeninUI.Theme.Green)
    saveButton:DockMargin(5, 10, 5, 0)
    saveButton.DoClick = onSave

    local saveConfigButton = buttonContainer:Add("XeninUI.ButtonV2")
    saveConfigButton:Dock(RIGHT)
    saveConfigButton:SetWide(S(125))
    saveConfigButton:DockMargin(5, 10, 5, 0)
    saveConfigButton:SetText("Save Config")
    saveConfigButton:SetSolidColor(XeninUI.Theme.Purple)
    saveConfigButton.DoClick = function()
        OpenTextInputPopup("Save Config", "Enter a name for this configuration:", function(name)
            file.Write(savePrefix .. name .. ".txt", util.TableToJSON(buildConfigData(), true))
            notification.AddLegacy("Configuration saved as: " .. name, NOTIFY_GENERIC, 5)
        end)
    end

    local loadConfigButton = buttonContainer:Add("XeninUI.ButtonV2")
    loadConfigButton:Dock(RIGHT)
    loadConfigButton:SetWide(S(125))
    loadConfigButton:SetText("Load Config")
    loadConfigButton:SetSolidColor(XeninUI.Theme.Orange)
    loadConfigButton:DockMargin(5, 10, 5, 0)
    loadConfigButton.DoClick = function()
        local configs = file.Find(savePrefix .. "*.txt", "DATA")
        if #configs == 0 then
            notification.AddLegacy("No saved configurations found.", NOTIFY_ERROR, 5)
            return
        end

        local dropdown = XeninUI:DropdownPopup(input.GetCursorPos())
        for _, config in ipairs(configs) do
            local displayName = string.sub(config, #savePrefix + 1, -5)
            dropdown:AddChoice(displayName, function()
                local data = file.Read(config, "DATA")
                if not data then
                    notification.AddLegacy("Failed to load configuration: " .. config, NOTIFY_ERROR, 5)
                    return
                end

                local decoded = util.JSONToTable(data)
                if not decoded then
                    notification.AddLegacy("Invalid configuration file: " .. config, NOTIFY_ERROR, 5)
                    return
                end

                applyConfigData(decoded)
                notification.AddLegacy("Configuration loaded: " .. displayName, NOTIFY_GENERIC, 5)
            end)
        end
    end
end

local PANEL = {}

function PANEL:Init()
    self:DockPadding(10, 10, 10, 10)

    local scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    scroll:Dock(FILL)

    AddSectionHeader(scroll, "Winning Chances", "Configure the chance of winning and progression to jackpot.")
    self.ChanceEntry = AddSetting(scroll, "Chance to Win (%)", "Percentage chance to go up 1x. A player will need to do this 10x to hit Jackpot.", "Enter percentage", true)

    AddSectionHeader(scroll, "Cost Settings", "Set the cost to play and jackpot configurations.")
    self.CostEntry = AddSetting(scroll, "Cost to Play", "Enter the cost to play the machine.", "Enter cost", true)
    self.minJackpotEntry = AddSetting(scroll, "Jackpot Minimum", "Enter the minimum jackpot amount players can win. This must be at least 10x the cost to play.", "Enter minimum jackpot amount", true)
    self.maxJackpotEntry = AddSetting(scroll, "Jackpot Maximum", "Enter the maximum jackpot amount players can win. Actual jackpot will be between the min and max.", "Enter maximum jackpot amount", true)

    AddEditButtons(self, function()
        local chance = tonumber(self.ChanceEntry:GetText())
        local cost = tonumber(self.CostEntry:GetText())
        local jackpotMin = tonumber(self.minJackpotEntry:GetText())
        local jackpotMax = tonumber(self.maxJackpotEntry:GetText())

        if not chance or not cost or not jackpotMin or not jackpotMax then
            notification.AddLegacy("Please fill in all fields!", NOTIFY_ERROR, 5)
            return
        end

        if chance < 1 or chance > 100 then
            notification.AddLegacy("Chance to Win must be between 1 and 100.", NOTIFY_ERROR, 5)
            return
        end

        if jackpotMin < cost * 10 then
            notification.AddLegacy("Jackpot Minimum must be at least 10x the Cost to Play.", NOTIFY_ERROR, 5)
            return
        end

        if jackpotMax < jackpotMin then
            notification.AddLegacy("Jackpot Maximum must be at least equal to or greater than Jackpot Minimum.", NOTIFY_ERROR, 5)
            return
        end

        if not IsValid(self.Entity) then
            notification.AddLegacy("Invalid entity reference. Please try again.", NOTIFY_ERROR, 5)
            return
        end

        net.Start("PlayerCasino:SaveDOBSettings")
        net.WriteEntity(self.Entity)
        net.WriteDouble(chance)
        net.WriteDouble(cost)
        net.WriteDouble(jackpotMin)
        net.WriteDouble(jackpotMax)
        net.SendToServer()
    end, "mutinydob_", function()
        return {
            ChanceToWin = tonumber(self.ChanceEntry:GetText()) or 0,
            CostToPlay = tonumber(self.CostEntry:GetText()) or 0,
            JackpotMin = tonumber(self.minJackpotEntry:GetText()) or 0,
            JackpotMax = tonumber(self.maxJackpotEntry:GetText()) or 0,
        }
    end, function(decoded)
        self.ChanceEntry:SetText(decoded.ChanceToWin or "")
        self.CostEntry:SetText(decoded.CostToPlay or "")
        self.minJackpotEntry:SetText(decoded.JackpotMin or "")
        self.maxJackpotEntry:SetText(decoded.JackpotMax or "")
    end)
end

function PANEL:SetEntity(ent)
    if not IsValid(ent) then return end

    self.Entity = ent
    local settings = PlayerCasinoSettings[ent:EntIndex()] or {}
    self.ChanceEntry:SetText(settings.ChanceToWin or 48.5)
    self.CostEntry:SetText(settings.CostToPlay or 5000)
    self.minJackpotEntry:SetText(settings.JackpotMin or 500000)
    self.maxJackpotEntry:SetText(settings.JackpotMax or 2500000)
end

vgui.Register("PlayerCasino:EditDOBPanel", PANEL, "EditablePanel")

local PANEL = {}

function PANEL:Init()
    self:DockPadding(10, 10, 10, 10)

    local scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    scroll:Dock(FILL)

    AddSectionHeader(scroll, "General Settings", "Edit general table settings.")
    self.Timing = AddSetting(scroll, "Time to start", "How long it takes for a game to start after a bet has been placed.", "Enter time in seconds", true)
    self.BettingIncreaseEntry = AddSetting(scroll, "Betting Increase", "Enter the amount by which bets increase incrementally.", "Enter Betting Increase", true)

    AddSectionHeader(scroll, "Betting Limits", "Configure the betting limits for roulette.")
    self.MaxBetEntry = AddSetting(scroll, "Max Bet", "Enter the maximum bet a player can place on one tile.", "Enter Max Bet", true)
    self.MaxBetPerRoundEntry = AddSetting(scroll, "Max Bet Per Round", "Enter the maximum amount that a player can bet combined in one round.", "Enter Max Bet Per Round", true)
    self.MinBetValueEntry = AddSetting(scroll, "Minimum Betting Value", "Enter the minimum value a player can bet.", "Enter Minimum Betting Value", true)
    self.DefaultBetValueEntry = AddSetting(scroll, "Default Betting Value", "Enter the default value for bets when the game starts.", "Enter Default Betting Value", true)

    AddEditButtons(self, function()
        local maxBet = tonumber(self.MaxBetEntry:GetText())
        local maxBetPerRound = tonumber(self.MaxBetPerRoundEntry:GetText())
        local bettingIncrease = tonumber(self.BettingIncreaseEntry:GetText())
        local minBetValue = tonumber(self.MinBetValueEntry:GetText())
        local defaultBetValue = tonumber(self.DefaultBetValueEntry:GetText())
        local timing = tonumber(self.Timing:GetText())

        if not maxBet or not maxBetPerRound or not bettingIncrease or not minBetValue or not defaultBetValue or not timing then
            notification.AddLegacy("Please fill in all fields!", NOTIFY_ERROR, 5)
            return
        end

        if maxBet > maxBetPerRound then
            notification.AddLegacy("Max Bet cannot be greater than Max Bet Per Round.", NOTIFY_ERROR, 5)
            return
        end

        if bettingIncrease > maxBet then
            notification.AddLegacy("Betting Increase cannot be greater than Max Bet.", NOTIFY_ERROR, 5)
            return
        end

        if minBetValue > maxBet then
            notification.AddLegacy("Minimum Betting Value cannot be greater than Max Bet.", NOTIFY_ERROR, 5)
            return
        end

        if defaultBetValue > maxBet then
            notification.AddLegacy("Default Betting Value cannot be greater than Max Bet.", NOTIFY_ERROR, 5)
            return
        end

        if not IsValid(self.Entity) then
            notification.AddLegacy("Invalid entity reference. Please try again.", NOTIFY_ERROR, 5)
            return
        end

        net.Start("PlayerCasino:SaveRouletteSettings")
        net.WriteEntity(self.Entity)
        net.WriteDouble(maxBet)
        net.WriteDouble(maxBetPerRound)
        net.WriteDouble(bettingIncrease)
        net.WriteDouble(minBetValue)
        net.WriteDouble(defaultBetValue)
        net.WriteDouble(timing)
        net.SendToServer()
    end, "mutinyroulette_", function()
        return {
            MaxBet = tonumber(self.MaxBetEntry:GetText()) or 0,
            MaxBetPerRound = tonumber(self.MaxBetPerRoundEntry:GetText()) or 0,
            BettingIncrease = tonumber(self.BettingIncreaseEntry:GetText()) or 0,
            MinBetValue = tonumber(self.MinBetValueEntry:GetText()) or 0,
            DefaultBetValue = tonumber(self.DefaultBetValueEntry:GetText()) or 0,
            Timing = tonumber(self.Timing:GetText()) or 0,
        }
    end, function(decoded)
        self.MaxBetEntry:SetText(decoded.MaxBet or "")
        self.MaxBetPerRoundEntry:SetText(decoded.MaxBetPerRound or "")
        self.BettingIncreaseEntry:SetText(decoded.BettingIncrease or "")
        self.MinBetValueEntry:SetText(decoded.MinBetValue or "")
        self.DefaultBetValueEntry:SetText(decoded.DefaultBetValue or "")
        self.Timing:SetText(decoded.Timing or "")
    end)
end

function PANEL:SetEntity(ent)
    if not IsValid(ent) then return end

    self.Entity = ent
    local settings = PlayerCasinoSettings[ent:EntIndex()] or {}
    self.MaxBetEntry:SetText(settings.MaxBet or 7500000)
    self.MaxBetPerRoundEntry:SetText(settings.MaxBetPerRound or 7500000)
    self.BettingIncreaseEntry:SetText(settings.BettingIncrease or 100000)
    self.MinBetValueEntry:SetText(settings.MinBettingValue or 100000)
    self.DefaultBetValueEntry:SetText(settings.DefaultBettingValue or 100000)
    self.Timing:SetText(settings.Timing or 30)
end

vgui.Register("PlayerCasino:EditRouletteSettingsPanel", PANEL, "EditablePanel")

local PANEL = {}

function PANEL:Init()
    self:DockPadding(10, 10, 10, 10)

    local scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    scroll:Dock(FILL)

    AddSectionHeader(scroll, "General Settings", "Edit general table settings.")
    self.BetPeriod = AddSetting(scroll, "Bet Period", "Time (in seconds) before bets close and the game starts.", "Enter time in seconds", true)
    self.TurnTimeout = AddSetting(scroll, "Turn Timeout", "Time (in seconds) for a player to make their move.", "Enter timeout in seconds", true)

    AddSectionHeader(scroll, "Betting Limits", "Configure betting limits for Blackjack.")
    self.MaxBetEntry = AddSetting(scroll, "Max Bet", "Maximum amount a player can bet in one game.", "Enter max bet", true)
    self.MinBetValueEntry = AddSetting(scroll, "Minimum Bet", "Minimum amount a player can bet.", "Enter minimum bet", true)
    self.DefaultBetValueEntry = AddSetting(scroll, "Default Bet", "Default value for bets when the game starts.", "Enter default bet", true)
    self.BettingIncreaseEntry = AddSetting(scroll, "Bet Increment", "Amount by which bets increase incrementally.", "Enter bet increment", true)

    AddSectionHeader(scroll, "Payout Settings", "Set the payout multipliers for wins.")
    self.WinPayout = AddSetting(scroll, "Win Payout", "Multiplier for a regular win.", "Enter payout multiplier", true)
    self.BlackjackPayout = AddSetting(scroll, "Blackjack Payout", "Multiplier for a blackjack win.", "Enter payout multiplier", true)

    local function collect()
        return {
            MaxBet = tonumber(self.MaxBetEntry:GetText()) or 0,
            BettingIncrement = tonumber(self.BettingIncreaseEntry:GetText()) or 0,
            MinBet = tonumber(self.MinBetValueEntry:GetText()) or 0,
            DefaultBet = tonumber(self.DefaultBetValueEntry:GetText()) or 0,
            TurnTimeout = tonumber(self.TurnTimeout:GetText()) or 0,
            BetPeriod = tonumber(self.BetPeriod:GetText()) or 0,
            WinPayout = tonumber(self.WinPayout:GetText()) or 0,
            BlackjackPayout = tonumber(self.BlackjackPayout:GetText()) or 0
        }
    end

    AddEditButtons(self, function()
        local settings = collect()

        if settings.MaxBet < settings.MinBet then
            notification.AddLegacy("Max Bet cannot be less than Minimum Bet.", NOTIFY_ERROR, 5)
            return
        end

        if settings.MaxBet < settings.BettingIncrement then
            notification.AddLegacy("Betting Increment cannot be bigger than Max Bet", NOTIFY_ERROR, 5)
            return
        end

        if settings.MinBet > settings.BettingIncrement then
            notification.AddLegacy("Betting Increment cannot be smaller than Min Bet", NOTIFY_ERROR, 5)
            return
        end

        if settings.DefaultBet > settings.MaxBet or settings.DefaultBet < settings.MinBet then
            notification.AddLegacy("Default Bet must be between Minimum Bet and Max Bet.", NOTIFY_ERROR, 5)
            return
        end

        if not IsValid(self.Entity) then
            notification.AddLegacy("Invalid entity reference. Please try again.", NOTIFY_ERROR, 5)
            return
        end

        net.Start("PlayerCasino:SaveBlackjackSettings")
        net.WriteEntity(self.Entity)
        net.WriteTable(settings)
        net.SendToServer()
    end, "mutinyblackjack_", collect, function(decoded)
        self.MaxBetEntry:SetText(decoded.MaxBet or "")
        self.BettingIncreaseEntry:SetText(decoded.BettingIncrement or "")
        self.MinBetValueEntry:SetText(decoded.MinBet or "")
        self.DefaultBetValueEntry:SetText(decoded.DefaultBet or "")
        self.TurnTimeout:SetText(decoded.TurnTimeout or "")
        self.BetPeriod:SetText(decoded.BetPeriod or "")
        self.WinPayout:SetText(decoded.WinPayout or "")
        self.BlackjackPayout:SetText(decoded.BlackjackPayout or "")
    end)
end

function PANEL:SetEntity(ent)
    if not IsValid(ent) then return end

    self.Entity = ent
    local settings = PlayerCasinoSettings[ent:EntIndex()] or {}
    self.MaxBetEntry:SetText(settings.MaxBet or 7500000)
    self.BettingIncreaseEntry:SetText(settings.Iteration or 100000)
    self.MinBetValueEntry:SetText(settings.MinBet or 100000)
    self.DefaultBetValueEntry:SetText(settings.DefaultBet or 100000)
    self.TurnTimeout:SetText(settings.Timeout or 30)
    self.BetPeriod:SetText(settings.BetPeriod or 30)
    self.WinPayout:SetText(settings.WinPayout or 2)
    self.BlackjackPayout:SetText(settings.BlackjackPayout or 2.5)
end

vgui.Register("PlayerCasino:EditBlackjackSettingsPanel", PANEL, "EditablePanel")

local PANEL = {}

local DEFAULT_VALUES = {
    CreditValue = 750,
    RedscreenChance = 0,
    RedscreenRetriggerChance = 25,
    DefaultChances = {
        JACKPOT = 3,
        CHERRY = 10,
        SEVEN = 5,
        BAR = 9,
        BARBAR = 7,
        BARBARBAR = 6,
        VOID = 68.6
    },
    Payouts = {
        THREE_JACKPOTS = 425,
        THREE_SEVENS = 100,
        THREE_BARBARBAR = 80,
        THREE_BARBAR = 52,
        THREE_BAR = 30,
        THREE_CHERRY = 45,
        ANY_THREE_BAR = 36,
        ANY_TWO_CHERRIES = 12
    }
}

function PANEL:Init()
    self:DockPadding(10, 10, 10, 10)

    local scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    scroll:Dock(FILL)

    AddSectionHeader(scroll, "General Settings", "Configure the general behavior of the machine.")
    self.CreditValueEntry = AddSetting(scroll, "Credit Value", "The monetary value of one credit.", "Enter credit value", true)
    self.RedscreenChanceEntry = AddSetting(scroll, "Redscreen Chance (%)", "The chance of triggering a redscreen after a win.", "Enter chance (e.g., 5)", true)
    self.RedscreenRetriggerChanceEntry = AddSetting(scroll, "Redscreen Retrigger Chance (%)", "The chance of retriggering a redscreen during an active redscreen.", "Enter retrigger chance (e.g., 25)", true)

    AddSectionHeader(scroll, "Symbol Chances", "Define the probability of landing on each symbol. Must be between 0-100")
    self.SymbolEntries = {}
    for symbol, defaultChance in pairs(DEFAULT_VALUES.DefaultChances) do
        local formattedSymbol = string.gsub(symbol, "_", " "):gsub("^%l", string.upper)
        self.SymbolEntries[symbol] = AddSetting(scroll, formattedSymbol, "The chance of landing on the symbol \"" .. formattedSymbol .. "\".", "Enter chance (e.g., " .. defaultChance .. ")", true)
    end

    AddSectionHeader(scroll, "Payout Configurations", "Payouts are multiplied by the credit value. For example, a 3 payout with a $100 credit equals $300.")
    self.PayoutEntries = {}
    for payout, defaultValue in pairs(DEFAULT_VALUES.Payouts) do
        local formattedPayout = string.gsub(payout, "_", " "):gsub("^%l", string.upper)
        self.PayoutEntries[payout] = AddSetting(scroll, formattedPayout, "The payout for achieving \"" .. formattedPayout .. "\".", "Enter payout (e.g., " .. defaultValue .. ")", true)
    end

    local function collect()
        local settings = {
            CreditValue = tonumber(self.CreditValueEntry:GetText()) or DEFAULT_VALUES.CreditValue,
            RedscreenChance = tonumber(self.RedscreenChanceEntry:GetText()) or DEFAULT_VALUES.RedscreenChance,
            RedscreenRetriggerChance = tonumber(self.RedscreenRetriggerChanceEntry:GetText()) or DEFAULT_VALUES.RedscreenRetriggerChance,
            DefaultChances = {},
            Payouts = {}
        }

        for symbol, entry in pairs(self.SymbolEntries) do
            settings.DefaultChances[symbol] = tonumber(entry:GetText()) or DEFAULT_VALUES.DefaultChances[symbol]
        end

        for payout, entry in pairs(self.PayoutEntries) do
            settings.Payouts[payout] = tonumber(entry:GetText()) or DEFAULT_VALUES.Payouts[payout]
        end

        return settings
    end

    AddEditButtons(self, function()
        if not IsValid(self.Entity) then
            notification.AddLegacy("Invalid entity reference. Please try again.", NOTIFY_ERROR, 5)
            return
        end

        net.Start("PlayerCasino:SaveSushiSettings")
        net.WriteEntity(self.Entity)
        net.WriteTable(collect())
        net.SendToServer()
    end, "mutinysushi_", collect, function(decoded)
        self.CreditValueEntry:SetText(decoded.CreditValue or DEFAULT_VALUES.CreditValue)
        self.RedscreenChanceEntry:SetText(decoded.RedscreenChance or DEFAULT_VALUES.RedscreenChance)
        self.RedscreenRetriggerChanceEntry:SetText(decoded.RedscreenRetriggerChance or DEFAULT_VALUES.RedscreenRetriggerChance)

        for symbol, _ in pairs(DEFAULT_VALUES.DefaultChances) do
            local value = decoded.DefaultChances and decoded.DefaultChances[symbol] or DEFAULT_VALUES.DefaultChances[symbol]
            if self.SymbolEntries[symbol] then
                self.SymbolEntries[symbol]:SetText(value)
            end
        end

        for payout, _ in pairs(DEFAULT_VALUES.Payouts) do
            local value = decoded.Payouts and decoded.Payouts[payout] or DEFAULT_VALUES.Payouts[payout]
            if self.PayoutEntries[payout] then
                self.PayoutEntries[payout]:SetText(value)
            end
        end
    end)
end

function PANEL:SetEntity(ent)
    if not IsValid(ent) then return end

    self.Entity = ent
    local settings = PlayerCasinoSettings[ent:EntIndex()] or {}

    self.CreditValueEntry:SetText(settings.CreditValue or DEFAULT_VALUES.CreditValue)
    self.RedscreenChanceEntry:SetText(settings.RedscreenChance or DEFAULT_VALUES.RedscreenChance)
    self.RedscreenRetriggerChanceEntry:SetText(settings.RedscreenRetriggerChance or DEFAULT_VALUES.RedscreenRetriggerChance)

    for symbol, _ in pairs(DEFAULT_VALUES.DefaultChances) do
        local value = settings.DefaultChances and settings.DefaultChances[symbol] or DEFAULT_VALUES.DefaultChances[symbol]
        if self.SymbolEntries[symbol] then
            self.SymbolEntries[symbol]:SetText(value)
        end
    end

    for payout, _ in pairs(DEFAULT_VALUES.Payouts) do
        local value = settings.Payouts and settings.Payouts[payout] or DEFAULT_VALUES.Payouts[payout]
        if self.PayoutEntries[payout] then
            self.PayoutEntries[payout]:SetText(value)
        end
    end
end

vgui.Register("PlayerCasino:EditSushiSettingsPanel", PANEL, "EditablePanel")

local PANEL = {}

local WOL_DEFAULT_BONUS = {
    900, 1800, 3500, 9000, 22000, 44000, 66000, 90000, 135000,
    180000, 265000, 355000, 530000, 665000, 890000, 1330000, 1550000,
    1775000, 2665000
}

function PANEL:Init()
    self:DockPadding(10, 10, 10, 10)

    local scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    scroll:Dock(FILL)

    AddSectionHeader(scroll, "Jackpot Settings", "Configure the jackpot reset values.")
    self.JackpotMinEntry = AddSetting(scroll, "Jackpot Min", "Minimum value of the jackpot.", "Enter min jackpot", true)
    self.JackpotMaxEntry = AddSetting(scroll, "Jackpot Max", "Maximum value of the jackpot.", "Enter max jackpot", true)

    AddSectionHeader(scroll, "Spin Settings", "Configure the cost per spin.")
    self.PricePerSpinEntry = AddSetting(scroll, "Price Per Spin", "Cost of a single spin.", "Enter spin price", true)

    AddSectionHeader(scroll, "Item Chances", "Set the chances for each item appearing on the reel.")
    self.BonusChance = AddSetting(scroll, "Bonus Chance", "Chance for Bonus to appear.", "Enter chance", true)
    self.RaspberryChance = AddSetting(scroll, "Raspberry Chance", "Chance for Raspberry to appear.", "Enter chance", true)
    self.CoinsChance = AddSetting(scroll, "Coins Chance", "Chance for Coins to appear.", "Enter chance", true)
    self.DiamondChance = AddSetting(scroll, "Diamond Chance", "Chance for Diamond to appear.", "Enter chance", true)
    self.BarTwoChance = AddSetting(scroll, "Bar Two Chance", "Chance for Bar Two to appear.", "Enter chance", true)
    self.BarOneChance = AddSetting(scroll, "Bar One Chance", "Chance for Bar One to appear.", "Enter chance", true)
    self.SevenChance = AddSetting(scroll, "Seven Chance", "Chance for Seven to appear.", "Enter chance", true)
    self.NothingChance = AddSetting(scroll, "Nothing Chance", "Chance for Nothing to appear.", "Enter chance", true)

    AddSectionHeader(scroll, "Winning Payouts", "Set the payout values for different combinations.")
    self.ThreeBonusPayout = AddSetting(scroll, "Three Bonus Payout", "Payout for hitting three Bonus symbols.", "Enter payout", true)
    self.TwoBonusPayout = AddSetting(scroll, "Two Bonus Payout", "Payout for hitting two Bonus symbols.", "Enter payout", true)
    self.OneBonusPayout = AddSetting(scroll, "One Bonus Payout", "Payout for hitting one Bonus symbol.", "Enter payout", true)
    self.ThreeRaspberryPayout = AddSetting(scroll, "Three Raspberry Payout", "Payout for hitting three Raspberry symbols.", "Enter payout", true)
    self.ThreeCoinsPayout = AddSetting(scroll, "Three Coins Payout", "Payout for hitting three Coins symbols.", "Enter payout", true)
    self.TwoCoinsPayout = AddSetting(scroll, "Two Coins Payout", "Payout for hitting two Coins symbols.", "Enter payout", true)
    self.ThreeDiamondsPayout = AddSetting(scroll, "Three Diamonds Payout", "Payout for hitting three Diamonds symbols.", "Enter payout", true)
    self.TwoDiamondsPayout = AddSetting(scroll, "Two Diamonds Payout", "Payout for hitting two Diamonds symbols.", "Enter payout", true)
    self.OneDiamondPayout = AddSetting(scroll, "One Diamond Payout", "Payout for hitting one Diamond symbol.", "Enter payout", true)
    self.ThreeBar2Payout = AddSetting(scroll, "Three Bar Two Payout", "Payout for hitting three Bar Two symbols.", "Enter payout", true)
    self.ThreeBarPayout = AddSetting(scroll, "Three Bar Payout", "Payout for hitting three Bar symbols.", "Enter payout", true)
    self.ThreeSevenPayout = AddSetting(scroll, "Three Seven Payout", "Payout for hitting three Seven symbols.", "Enter payout", true)

    AddSectionHeader(scroll, "Bonus Wheel Items", "Configure bonus item payouts.")
    self.BonusItemEntries = {}
    for i, value in ipairs(WOL_DEFAULT_BONUS) do
        self.BonusItemEntries[i] = AddSetting(scroll, "Bonus Item " .. i, "Payout for bonus item " .. i, "Enter payout", true)
    end

    AddEditButtons(self, function()
        if not IsValid(self.Entity) then
            notification.AddLegacy("Invalid entity reference. Please try again.", NOTIFY_ERROR, 5)
            return
        end

        net.Start("PlayerCasino:SaveWheelOfLuckSettings")
        net.WriteEntity(self.Entity)
        net.WriteTable(self:CollectSettings())
        net.SendToServer()
    end, "mutinywol_", function()
        return self:CollectSettings()
    end, function(decoded)
        self:ApplySettings(decoded)
    end)
end

function PANEL:SetEntity(ent)
    if not IsValid(ent) then return end

    self.Entity = ent
    self:ApplySettings(PlayerCasinoSettings[ent:EntIndex()] or {})
end

function PANEL:CollectSettings()
    local bonusItems = {}
    for _, entry in ipairs(self.BonusItemEntries) do
        table.insert(bonusItems, tonumber(entry:GetText()) or 0)
    end

    return {
        JackpotMin = tonumber(self.JackpotMinEntry:GetText()) or 100,
        JackpotMax = tonumber(self.JackpotMaxEntry:GetText()) or 4500000,
        PricePerSpin = tonumber(self.PricePerSpinEntry:GetText()) or 25000,
        ItemChances = {
            tonumber(self.BonusChance:GetText()) or 1,
            tonumber(self.RaspberryChance:GetText()) or 25,
            tonumber(self.CoinsChance:GetText()) or 20,
            tonumber(self.DiamondChance:GetText()) or 15,
            tonumber(self.BarTwoChance:GetText()) or 10,
            tonumber(self.BarOneChance:GetText()) or 15,
            tonumber(self.SevenChance:GetText()) or 10,
            tonumber(self.NothingChance:GetText()) or 72
        },
        Winnings = {
            ThreeBonus = tonumber(self.ThreeBonusPayout:GetText()) or 220000,
            TwoBonus = tonumber(self.TwoBonusPayout:GetText()) or 90000,
            OneBonus = tonumber(self.OneBonusPayout:GetText()) or 44000,
            ThreeRaspberry = tonumber(self.ThreeRaspberryPayout:GetText()) or 440000,
            ThreeCoins = tonumber(self.ThreeCoinsPayout:GetText()) or 90000,
            TwoCoins = tonumber(self.TwoCoinsPayout:GetText()) or 44000,
            ThreeDiamonds = tonumber(self.ThreeDiamondsPayout:GetText()) or 220000,
            TwoDiamonds = tonumber(self.TwoDiamondsPayout:GetText()) or 66000,
            OneDiamond = tonumber(self.OneDiamondPayout:GetText()) or 22000,
            ThreeBar2 = tonumber(self.ThreeBar2Payout:GetText()) or 155000,
            ThreeBar = tonumber(self.ThreeBarPayout:GetText()) or 90000,
            ThreeSeven = tonumber(self.ThreeSevenPayout:GetText()) or 310000
        },
        BonusItems = bonusItems
    }
end

function PANEL:ApplySettings(settings)
    self.JackpotMinEntry:SetText(settings.JackpotMin or 100)
    self.JackpotMaxEntry:SetText(settings.JackpotMax or 4500000)

    self.PricePerSpinEntry:SetText(settings.PricePerSpin or 25000)

    self.BonusChance:SetText(settings.ItemChances and settings.ItemChances[1] or 1)
    self.RaspberryChance:SetText(settings.ItemChances and settings.ItemChances[2] or 25)
    self.CoinsChance:SetText(settings.ItemChances and settings.ItemChances[3] or 20)
    self.DiamondChance:SetText(settings.ItemChances and settings.ItemChances[4] or 15)
    self.BarTwoChance:SetText(settings.ItemChances and settings.ItemChances[5] or 10)
    self.BarOneChance:SetText(settings.ItemChances and settings.ItemChances[6] or 15)
    self.SevenChance:SetText(settings.ItemChances and settings.ItemChances[7] or 10)
    self.NothingChance:SetText(settings.ItemChances and settings.ItemChances[8] or 72)

    self.ThreeBonusPayout:SetText(settings.Winnings and settings.Winnings.ThreeBonus or 220000)
    self.TwoBonusPayout:SetText(settings.Winnings and settings.Winnings.TwoBonus or 90000)
    self.OneBonusPayout:SetText(settings.Winnings and settings.Winnings.OneBonus or 44000)
    self.ThreeRaspberryPayout:SetText(settings.Winnings and settings.Winnings.ThreeRaspberry or 440000)
    self.ThreeCoinsPayout:SetText(settings.Winnings and settings.Winnings.ThreeCoins or 90000)
    self.TwoCoinsPayout:SetText(settings.Winnings and settings.Winnings.TwoCoins or 44000)
    self.ThreeDiamondsPayout:SetText(settings.Winnings and settings.Winnings.ThreeDiamonds or 220000)
    self.TwoDiamondsPayout:SetText(settings.Winnings and settings.Winnings.TwoDiamonds or 66000)
    self.OneDiamondPayout:SetText(settings.Winnings and settings.Winnings.OneDiamond or 22000)
    self.ThreeBar2Payout:SetText(settings.Winnings and settings.Winnings.ThreeBar2 or 155000)
    self.ThreeBarPayout:SetText(settings.Winnings and settings.Winnings.ThreeBar or 90000)
    self.ThreeSevenPayout:SetText(settings.Winnings and settings.Winnings.ThreeSeven or 310000)

    for i, entry in ipairs(self.BonusItemEntries) do
        entry:SetText(settings.BonusItems and settings.BonusItems[i] or WOL_DEFAULT_BONUS[i])
    end
end

vgui.Register("PlayerCasino:EditWheelOfLuckSettingsPanel", PANEL, "EditablePanel")

local PANEL = {}

local WHEELSLOT_COMBO_LABELS = {
    [1] = "Three Gold",
    [2] = "Three Coins",
    [3] = "Three Emerald",
    [4] = "Three Bag",
    [5] = "Three Bar",
    [6] = "Three Coin",
    [7] = "Coin Coin (Any)",
    [8] = "(Any) Coin Coin",
    [9] = "Three Vault",
}

local WHEELSLOT_COMBO_DEFAULTS = {
    [1] = 4, [2] = 8, [3] = 12, [4] = 17, [5] = 23, [6] = 31, [7] = 13, [8] = 13, [9] = 45,
}

local WHEELSLOT_CHANCE_FIELDS = {
    { key = "gold",    label = "Gold Chance",            default = 296 },
    { key = "coins",   label = "Coins Chance",           default = 200 },
    { key = "emerald", label = "Emerald Chance",         default = 180 },
    { key = "bag",     label = "Bag Chance",             default = 160 },
    { key = "bar",     label = "Bar Chance",             default = 120 },
    { key = "coin",    label = "Coin Chance",            default = 120 },
    { key = "vault",   label = "Vault Chance",           default = 80 },
    { key = "chest",   label = "Chest (Jackpot) Chance", default = 27 },
}

function PANEL:Init()
    self:DockPadding(10, 10, 10, 10)

    local scroll = self:Add("XeninUI.Scrollpanel.Wyvern")
    scroll:Dock(FILL)

    AddSectionHeader(scroll, "General Settings", "Set the cost to play and jackpot configuration.")
    self.CostEntry = AddSetting(scroll, "Cost to Play", "How much it costs the player per spin.", "Enter cost", true)
    self.JackpotStartEntry = AddSetting(scroll, "Jackpot Start Value", "The jackpot resets to this value after it is won.", "Enter jackpot start", true)
    self.JackpotBetAddEntry = AddSetting(scroll, "Jackpot Contribution", "Amount added to the jackpot per spin (0 for a fixed jackpot).", "Enter contribution", true)

    AddSectionHeader(scroll, "Symbol Chances", "Higher numbers make a symbol appear more often. These drive the win odds.")
    self.ChanceEntries = {}
    for _, info in ipairs(WHEELSLOT_CHANCE_FIELDS) do
        self.ChanceEntries[info.key] = AddSetting(scroll, info.label, "Relative weight for the \"" .. info.key .. "\" symbol.", "e.g. " .. info.default, true)
    end

    AddSectionHeader(scroll, "Combo Payouts", "Multiplier paid for each winning combination (bet x multiplier).")
    self.PayoutEntries = {}
    for i = 1, 9 do
        self.PayoutEntries[i] = AddSetting(scroll, WHEELSLOT_COMBO_LABELS[i], "Payout multiplier for " .. WHEELSLOT_COMBO_LABELS[i] .. ".", "e.g. " .. WHEELSLOT_COMBO_DEFAULTS[i], true)
    end

    local function collect()
        local chances = {}
        for _, info in ipairs(WHEELSLOT_CHANCE_FIELDS) do
            chances[info.key] = tonumber(self.ChanceEntries[info.key]:GetText()) or info.default
        end
        local payouts = {}
        for i = 1, 9 do
            payouts[i] = tonumber(self.PayoutEntries[i]:GetText()) or WHEELSLOT_COMBO_DEFAULTS[i]
        end
        return {
            BetDefault = tonumber(self.CostEntry:GetText()) or 100000,
            JackpotStart = tonumber(self.JackpotStartEntry:GetText()) or 1000000,
            JackpotBetAdd = tonumber(self.JackpotBetAddEntry:GetText()) or 0,
            Chances = chances,
            ComboPayouts = payouts,
        }
    end

    AddEditButtons(self, function()
        if not IsValid(self.Entity) then
            notification.AddLegacy("Invalid entity reference. Please try again.", NOTIFY_ERROR, 5)
            return
        end

        local settings = collect()
        for key, val in pairs(settings.Chances) do
            settings.Chances[key] = math.max(1, math.floor(val))
        end

        net.Start("PlayerCasino:SaveWheelSlotSettings")
        net.WriteEntity(self.Entity)
        net.WriteTable(settings)
        net.SendToServer()
    end, "mutinywheelslot_", collect, function(decoded)
        self.CostEntry:SetText(decoded.BetDefault or 100000)
        self.JackpotStartEntry:SetText(decoded.JackpotStart or 1000000)
        self.JackpotBetAddEntry:SetText(decoded.JackpotBetAdd or 0)

        for _, info in ipairs(WHEELSLOT_CHANCE_FIELDS) do
            local val = (decoded.Chances and decoded.Chances[info.key]) or info.default
            self.ChanceEntries[info.key]:SetText(val)
        end

        for i = 1, 9 do
            local val = decoded.ComboPayouts and (decoded.ComboPayouts[i] or decoded.ComboPayouts[tostring(i)])
            self.PayoutEntries[i]:SetText(val or WHEELSLOT_COMBO_DEFAULTS[i])
        end
    end)
end

function PANEL:SetEntity(ent)
    if not IsValid(ent) then return end

    self.Entity = ent
    local settings = PlayerCasinoSettings[ent:EntIndex()] or {}

    self.CostEntry:SetText(settings.BetDefault or 100000)
    self.JackpotStartEntry:SetText(settings.JackpotStart or 1000000)
    self.JackpotBetAddEntry:SetText(settings.JackpotBetAdd or 0)

    for _, info in ipairs(WHEELSLOT_CHANCE_FIELDS) do
        local val = (settings.Chances and settings.Chances[info.key]) or info.default
        self.ChanceEntries[info.key]:SetText(val)
    end

    for i = 1, 9 do
        local val = settings.ComboPayouts and (settings.ComboPayouts[i] or settings.ComboPayouts[tostring(i)])
        self.PayoutEntries[i]:SetText(val or WHEELSLOT_COMBO_DEFAULTS[i])
    end
end

vgui.Register("PlayerCasino:EditWheelSlotPanel", PANEL, "EditablePanel")

net.Receive("PlayerSlots:OpenMachineUI", function()
    local ent = net.ReadEntity()
    if not IsValid(ent) then return end
    OpenMachineUI(ent)
end)

net.Receive("PlayerCasino:UpdateBalance", function()
    local newBalance = net.ReadDouble()
    local ent = net.ReadEntity()

    if IsValid(ent) then
        for _, machineData in ipairs(playerMachines) do
            if IsValid(machineData.entity) and machineData.entity == ent then
                if newBalance > casinoBalance then
                    machineData.gain = machineData.gain + (newBalance - casinoBalance)
                else
                    machineData.loss = machineData.loss + (casinoBalance - newBalance)
                end
            end
        end
    end

    casinoBalance = newBalance
end)

net.Receive("PlayerCasino:UpdateEntitySettings", function()
    local entID = net.ReadUInt(16)

    local compressedSize = net.ReadUInt(16)
    local compressedSettings = net.ReadData(compressedSize)
    local jsonSettings = util.Decompress(compressedSettings)

    if jsonSettings then
        PlayerCasinoSettings[entID] = util.JSONToTable(jsonSettings)
    end
end)

net.Receive("PlayerCasino:SyncAllSettings", function()
    local compressedSize = net.ReadUInt(16)
    local compressedSettings = net.ReadData(compressedSize)
    local jsonSettings = util.Decompress(compressedSettings)

    if jsonSettings then
        PlayerCasinoSettings = util.JSONToTable(jsonSettings) or {}
    else
        PlayerCasinoSettings = {}
    end
end)

net.Receive("PlayerCasino:RemoveEntitySettings", function()
    local entID = net.ReadUInt(16)
    if PlayerCasinoSettings then
        PlayerCasinoSettings[entID] = nil
    end
end)

net.Receive("PlayerCasino:RemoveMachine", function()
    local idx = net.ReadUInt(16)

    confirmedSpins[idx] = nil

    for i = #playerMachines, 1, -1 do
        local machineData = playerMachines[i]
        if not IsValid(machineData.entity) or machineData.entity:EntIndex() == idx then
            table.remove(playerMachines, i)
        end
    end
end)

local PlayerCasinoMenu

net.Receive("PlayerSlots:OpenCasinoUI", function()
    CleanupPlayerMachines()

    if IsValid(PlayerCasinoMenu) then
        PlayerCasinoMenu:Remove()
    end

    PlayerCasinoMenu = vgui.Create("XeninUI.Frame")
    PlayerCasinoMenu:SetSize(math.min(ScrW(), S(694)), math.min(ScrH(), S(608)))
    PlayerCasinoMenu:MakePopup()
    PlayerCasinoMenu:Center()
    PlayerCasinoMenu:SetTitle("Casino Manager")

    local panel = PlayerCasinoMenu:Add("PlayerCasino:MainPanel")
    panel:Dock(FILL)
end)

net.Receive("PlayerCasino:ConfirmSpin", function()
    local price = net.ReadFloat()
    local ent = net.ReadEntity()

    if not IsValid(ent) then return end

    local idx = ent:EntIndex()

    if confirmedSpins[idx] == price then
        net.Start("PlayerCasino:ConfirmSpin")
        net.WriteBool(true)
        net.WriteEntity(ent)
        net.SendToServer()
        return
    end

    XeninUI:SimpleQuery("Confirm Spin?", "Machine Spin Price: "..DarkRP.formatMoney(tonumber(price)), "Confirm", function()
        confirmedSpins[idx] = price
        net.Start("PlayerCasino:ConfirmSpin")
        net.WriteBool(true)
        net.WriteEntity(ent)
        net.SendToServer()
    end, "Cancel", function()
        confirmedSpins[idx] = nil
        net.Start("PlayerCasino:ConfirmSpin")
        net.WriteBool(false)
        net.WriteEntity(ent)
        net.SendToServer()
    end)
end)

net.Receive("PlayerSlots:SyncMachines", function()
    local count = net.ReadUInt(8)

    local incoming = {}
    for i = 1, count do
        incoming[i] = { ent = net.ReadEntity(), name = net.ReadString() }
    end

    local oldStats = {}
    for _, data in ipairs(playerMachines) do
        if IsValid(data.entity) then
            oldStats[data.entity] = { gain = data.gain or 0, loss = data.loss or 0 }
        end
    end

    table.Empty(playerMachines)

    for _, m in ipairs(incoming) do
        if IsValid(m.ent) then
            local stats = oldStats[m.ent] or { gain = 0, loss = 0 }
            table.insert(playerMachines, {
                name = m.name,
                playerRan = true,
                entity = m.ent,
                loss = stats.loss,
                gain = stats.gain
            })
        end
    end
end)

hook.Add("InitPostEntity", "PlayerCasino_RequestSync", function()
    timer.Simple(5, function()
        net.Start("PlayerCasino:RequestSync")
        net.SendToServer()
    end)
end)

