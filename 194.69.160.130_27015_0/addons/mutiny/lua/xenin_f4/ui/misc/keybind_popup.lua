-- oink.industries
-- lua source: addons/mutiny/lua/xenin_f4/ui/misc/keybind_popup.lua

local IsValid = IsValid
local RealTime = RealTime
local ipairs = ipairs
local pairs = pairs

local C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Muted = Color(150, 150, 150),
    Red = Color(230, 58, 64),
    Orange = Color(255, 140, 45),
    Row = Color(49, 49, 49),
    Raised = Color(60, 60, 60)
}

local KINDS = {
    confirm = { Color(46, 204, 113), Color(60, 220, 128), Color(21, 21, 21) },
    secondary = { Color(49, 49, 49), Color(56, 56, 56), Color(220, 220, 220) },
    disabled = { Color(41, 41, 41), Color(41, 41, 41), Color(105, 105, 105) }
}

local MOUSE_KEYS = { MOUSE_4, MOUSE_5 }

local function S(v)
    return math.Round(v * (ScrH() / 1080))
end

local fonts = {}

local function jf(n)
    local size = math.Clamp(math.Round(n * (ScrH() / 1080)), 12, 100)

    if not fonts[size] then
        fonts[size] = true
        XeninUI:CreateFont("JobCreator:" .. size, size)
    end

    return "JobCreator:" .. size
end

local function Fit(text, font, maxW)
    text = tostring(text or "")
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxW then return text end

    for n = #text - 1, 1, -1 do
        local b = string.byte(text, n + 1)

        if b < 128 or b >= 192 then
            local cut = string.sub(text, 1, n) .. "..."
            if surface.GetTextSize(cut) <= maxW then return cut end
        end
    end

    return "..."
end

local function KeyName(code)
    local name = string.upper(input.GetKeyName(code) or "")
    if name == "" then return "Key " .. code end

    local n = string.match(name, "^MOUSE(%d)$")

    return n and ("Mouse " .. n) or name
end

local function BoundKey(command)
    local name = input.LookupBinding(command)

    return name and input.GetKeyCode(name) or nil
end

local function Reserved(key)
    if key == BoundKey("gm_showspare2") then return "That key opens the F4 menu" end
    if key == KEY_BACKQUOTE or key == BoundKey("toggleconsole") then return "That key opens the console" end

    local blocked = F4Menu.Config and F4Menu.Config.BlockedKeybindKeys
    if istable(blocked) and blocked[key] then return "That key cannot be bound" end
end

local function Holders(itemId, key)
    local list = {}

    for id, code in pairs(F4Menu.KeybindManager:GetAllBinds()) do
        if code == key and isstring(id) and id ~= itemId then
            list[#list + 1] = id
        end
    end

    table.sort(list)

    return list
end

local function PaintLabel(btn, w, h)
    local font = jf(16)
    draw.SimpleText(Fit(btn.Label, font, w - S(12)), font, w / 2, h / 2, btn.LabelColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
end

local function SetKind(btn, kind)
    if btn.Kind == kind then return end

    local def = KINDS[kind]
    btn.Kind = kind
    btn.LabelColor = def[3]
    btn:Stop()
    btn:SetSolidColor(def[1])
    btn:SetHoverColor(def[2])
    btn:SetCursor(kind == "disabled" and "arrow" or "hand")

    if btn:IsHovered() then
        btn:OnCursorEntered()
    end
end

local function Button(parent, label, kind, onClick)
    local btn = vgui.Create("XeninUI.ButtonV2", parent)
    btn:SetText("")
    btn:SetRoundness(S(6))
    btn:SetKeyboardInputEnabled(false)
    btn.Label = label
    btn.PaintOver = PaintLabel
    btn.DoClick = function(s)
        if s.Kind ~= "disabled" then onClick() end
    end

    SetKind(btn, kind)

    return btn
end

local PANEL = {}

function PANEL:Init()
    self.NameTop = S(10)
    self.CapTop = self.NameTop + draw.GetFontHeight(jf(18)) + S(10)
    self.CapTall = math.max(S(46), draw.GetFontHeight(jf(26)) + S(14))
    self.LineTop = self.CapTop + self.CapTall + S(10)
    self.LineTall = draw.GetFontHeight(jf(14)) + S(2)

    local contentTall = self.LineTop + self.LineTall * 2

    self:SetSize(ScrW(), ScrH())
    self:SetBackgroundWidth(S(420))
    self:SetBackgroundHeight(S(40) + S(6) + contentTall + S(12) + S(40) + S(14))
    self:SetTitle("Set keybind")
    self:SetAlpha(0)
    self:AlphaTo(255, 0.15)

    self.Held = {}
    for _, code in ipairs(MOUSE_KEYS) do
        self.Held[code] = input.IsMouseDown(code)
    end

    local frame = F4Menu.Frame
    if IsValid(frame) and frame:IsVisible() then
        self.F4Frame = frame
    end

    local bg = self.background
    F4Menu:ScaleFrame(bg)
    bg.PerformLayout = function(pnl)
        F4Menu:LayoutFrame(pnl)
    end
    bg.closeBtn.DoClick = function()
        self:Close()
    end

    local body = vgui.Create("Panel", bg)
    body:Dock(FILL)
    body:DockPadding(S(16), S(6), S(16), S(14))

    local buttons = vgui.Create("Panel", body)
    buttons:Dock(BOTTOM)
    buttons:DockMargin(0, S(12), 0, 0)
    buttons:SetTall(S(40))

    local cancel = Button(buttons, "Cancel", "secondary", function()
        self:Close()
    end)
    cancel:Dock(LEFT)
    cancel:SetWide(S(110))

    self.UnbindButton = Button(buttons, "Unbind", "secondary", function()
        self:Commit(nil)
    end)
    self.UnbindButton:Dock(LEFT)
    self.UnbindButton:DockMargin(S(8), 0, 0, 0)
    self.UnbindButton:SetWide(S(110))
    self.UnbindButton:SetVisible(false)

    self.SaveButton = Button(buttons, "Save", "disabled", function()
        self:Commit(self.PressedKey)
    end)
    self.SaveButton:Dock(FILL)
    self.SaveButton:DockMargin(S(8), 0, 0, 0)

    local content = vgui.Create("Panel", body)
    content:Dock(FILL)
    content:SetMouseInputEnabled(false)
    content.Paint = function(_, w)
        self:PaintContent(w)
    end

    self:MakePopup()
    bg:SetKeyboardInputEnabled(false)
    self:RequestFocus()
    self:Capture(nil)
end

function PANEL:SetItem(itemName, itemType)
    self.ItemName = itemName
    self.ItemType = itemType
    self.ItemId = tostring(itemType) .. ":" .. tostring(itemName)
    self.Current = tonumber((F4Menu.KeybindManager:GetBind(self.ItemId)))

    self.UnbindButton:SetVisible(self.Current ~= nil)
    self.UnbindButton:InvalidateParent()
    self:Capture(self.Current)
end

function PANEL:Capture(key)
    self.PressedKey = key
    self.Taken = (key and self.ItemId) and Holders(self.ItemId, key) or {}
    self.Measured = nil

    local ready = key and not Reserved(key) and (key ~= self.Current or #self.Taken > 0)
    SetKind(self.SaveButton, ready and "confirm" or "disabled")
end

function PANEL:Measure(w)
    self.Measured = w

    local key = self.PressedKey
    local maxW = w - S(24)
    local font = jf(14)

    self.NameText = Fit(self.ItemName, jf(18), maxW)
    self.CapFont = key and jf(26) or jf(15)
    self.CapColor = key and C.Text or C.Muted
    self.CapFill = key and C.Raised or C.Row

    local label = key and KeyName(key) or "Press a key"
    surface.SetFont(self.CapFont)
    self.CapW = math.min(math.max(S(120), surface.GetTextSize(label) + S(40)), w)
    self.CapText = Fit(label, self.CapFont, self.CapW - S(16))

    local lines = {}
    local reserved = key and Reserved(key)
    local taken = self.Taken

    if reserved then
        lines[1] = { reserved, C.Red }
    elseif #taken > 0 then
        local name = string.match(taken[1], "^[^:]+:(.+)$") or taken[1]
        local more = #taken > 1 and (" and " .. (#taken - 1) .. " more") or ""
        lines[1] = { "Used by " .. name .. more, C.Orange }
        lines[2] = { "Saving moves it here", C.Muted }
    elseif key then
        if key == self.Current then
            lines[1] = { "Current keybind", C.Muted }
        elseif self.Current then
            lines[1] = { "Replaces " .. KeyName(self.Current), C.Muted }
        end

        local bind = input.LookupKeyBinding(key)
        if isstring(bind) and bind ~= "" then
            lines[#lines + 1] = { "Also bound to " .. bind, C.Muted }
        end
    end

    for _, line in ipairs(lines) do
        line[1] = Fit(line[1], font, maxW)
    end

    self.Lines = lines
    self.RefusedLines = self.RefusedText and { { Fit(self.RefusedText, font, maxW), C.Red } } or {}
end

function PANEL:PaintContent(w)
    if self.Measured ~= w then
        self:Measure(w)
    end

    draw.SimpleText(self.NameText, jf(18), w / 2, self.NameTop, C.Body, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)

    draw.RoundedBox(S(6), math.floor((w - self.CapW) / 2), self.CapTop, self.CapW, self.CapTall, self.CapFill)
    draw.SimpleText(self.CapText, self.CapFont, w / 2, self.CapTop + self.CapTall / 2, self.CapColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    local lines = (self.RefusedUntil and RealTime() < self.RefusedUntil) and self.RefusedLines or self.Lines
    local font = jf(14)

    for i, line in ipairs(lines) do
        draw.SimpleText(line[1], font, w / 2, self.LineTop + (i - 1) * self.LineTall, line[2], TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end
end

function PANEL:Refuse(text)
    self.RefusedText = text
    self.RefusedUntil = RealTime() + 2
    self.Measured = nil
    surface.PlaySound("buttons/button10.wav")
end

function PANEL:OnKeyCodePressed(key)
    if self.Closing then return true end

    if key == KEY_ESCAPE or (self.F4Frame and key == BoundKey("gm_showspare2")) then
        self:Close()

        return true
    end

    local reserved = Reserved(key)
    if reserved then
        self:Refuse(reserved)

        return true
    end

    self.RefusedUntil = nil
    self:Capture(key)
    surface.PlaySound("buttons/button15.wav")

    return true
end

function PANEL:Think()
    if self.Closing then return end

    local frame = self.F4Frame
    if frame and not (IsValid(frame) and frame:IsVisible()) then
        self:Close()

        return
    end

    local menu = gui.IsGameUIVisible()

    for _, code in ipairs(MOUSE_KEYS) do
        local down = input.IsMouseDown(code)
        if down and not self.Held[code] and not menu then
            self:OnKeyCodePressed(code)
        end

        self.Held[code] = down
    end
end

function PANEL:Commit(key)
    if self.Closing then return end

    local onConfirm, id, previous = self.OnConfirm, self.ItemId, self.Current
    self:Close()
    if not onConfirm or not id then return end

    local manager = F4Menu.KeybindManager
    local moved = key and Holders(id, key) or {}

    for _, other in ipairs(moved) do
        manager:RemoveBind(other)
    end

    ProtectedCall(function()
        onConfirm(key)
    end)

    if manager:GetBind(id) ~= key then
        for _, other in ipairs(moved) do
            manager:SetBind(other, key)
        end

        return
    end

    if previous and previous ~= key and not manager:GetItemByKey(previous) then
        local heir = Holders(id, previous)[1]
        if heir then
            manager:SetBind(heir, previous)
        end
    end
end

function PANEL:Close()
    if self.Closing then return end
    self.Closing = true

    self:SetMouseInputEnabled(false)
    self:SetKeyboardInputEnabled(false)
    self:Stop()
    self:AlphaTo(0, 0.15, 0, function()
        if IsValid(self) then
            self:Remove()
        end
    end)
end

vgui.Register("F4Menu.KeybindPopup", PANEL, "XeninUI.Popup")

