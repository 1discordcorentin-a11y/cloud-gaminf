-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/vgui/maker/cl_pageone.lua
local UI = JobCreator.UI

local PRESETS = {
    Color(231, 76, 60),
    Color(230, 126, 34),
    Color(241, 196, 15),
    Color(46, 204, 113),
    Color(26, 188, 156),
    Color(52, 152, 219),
    Color(155, 89, 182),
    Color(158, 53, 210),
    Color(232, 67, 147),
    Color(236, 240, 241),
    Color(149, 165, 166),
    Color(52, 73, 94),
}

local matTick = Material("xenin/tick.png", "smooth")

local function Luma(col)
    return 0.299 * col.r + 0.587 * col.g + 0.114 * col.b
end

local function SameColor(a, b)
    return istable(a) and istable(b) and a.r == b.r and a.g == b.g and a.b == b.b
end

local function Mix(a, b, t)
    return Color(Lerp(t, a.r, b.r), Lerp(t, a.g, b.g), Lerp(t, a.b, b.b))
end

local function EaseOut(t)
    t = 1 - math.Clamp(t, 0, 1)

    return 1 - t * t * t
end

local function EaseBack(t)
    t = math.Clamp(t, 0, 1) - 1

    return 1 + 2.70158 * t * t * t + 1.70158 * t * t
end

local function Settle(state, key, value)
    local now = RealTime()

    if state[key] ~= value then
        if state[key] ~= nil then state[key .. "At"] = now end
        state[key] = value
    end

    local at = state[key .. "At"]
    if not at then return 1 end

    return EaseOut((now - at) / 0.5)
end

local function EditingID(pnl)
    local wiz = UI.Wizard(pnl)
    if wiz and wiz.AdminID then return tostring(wiz.AdminID) end

    local editing = JobCreator.Editing

    return istable(editing) and tostring(editing.id or "") or ""
end

local function Delta(v)
    local C = UI.C

    if v > 0 then return "+" .. JobCreator:FormatCurrency(v), C.Credits end
    if v < 0 then return "Refund " .. JobCreator:FormatCurrency(-v), C.Green end

    return "No change", C.Muted
end

local function StatCost(key, oldKey, per)
    per = tonumber(per) or 0

    return function()
        local C = UI.C
        local v = tonumber(JobCreator.CurrentJob[key]) or 0
        local old = JobCreator.Editing

        if istable(old) then
            return Delta((v - (tonumber(old[oldKey]) or 0)) * per)
        end

        local cost = v * per
        if cost > 0 then return JobCreator:FormatCurrency(cost), C.Credits end

        return "Free", C.Muted
    end
end

local function EntryRing(entry, bad)
    local C = UI.C
    local inner = entry.textentry

    entry.Paint = function(s, w, h)
        local r = s:GetRounded() or UI.S(6)
        local bg = s:GetBackgroundColor() or XeninUI.Theme.Background
        local k = math.min(FrameTime() * 12, 1)

        local wantF = (IsValid(inner) and inner:HasFocus()) and 1 or 0
        local f = Lerp(k, s.FocusAmt or wantF, wantF)
        if math.abs(f - wantF) < 0.01 then f = wantF end
        s.FocusAmt = f

        local wantB = (bad and bad()) and 1 or 0
        local b = Lerp(k, s.BadAmt or wantB, wantB)
        if math.abs(b - wantB) < 0.01 then b = wantB end
        s.BadAmt = b

        if f <= 0 and b <= 0 then
            draw.RoundedBox(r, 0, 0, w, h, bg)
            return
        end

        local ring = Mix(bg, C.Accent, f * 0.9)
        if b > 0 then ring = Mix(ring, C.Red, b) end

        draw.RoundedBox(r, 0, 0, w, h, ring)
        draw.RoundedBox(math.max(0, r - 1), 1, 1, w - 2, h - 2, bg)
    end
end

local function KnobHalo(slider, col)
    local grip = IsValid(slider) and slider.grip
    if not IsValid(grip) then return end

    local base = grip.Paint

    grip.Paint = function(s, w, h)
        local a = UI.Hover(s, slider.Dragging or slider:IsHovered(), 14)

        if a > 0.01 then
            local r = math.floor(w / 2) + math.Round(UI.S(5) * a)
            draw.RoundedBox(r, math.floor(w / 2) - r, math.floor(h / 2) - r, r * 2, r * 2, ColorAlpha(col, 50 * a))
        end

        if base then base(s, w, h) end
    end
end

local function StyleChannel(slider, col)
    if not IsValid(slider) or not IsValid(slider.grip) then return end

    local S, C = UI.S, UI.C
    local knob = S(8)
    local grip = slider.grip

    slider:SetCursor("hand")
    slider.Shown = slider.fraction or 0

    grip:SetMouseInputEnabled(false)
    grip.startSize = knob
    grip.size = knob
    grip.outlineSize = knob
    grip:SetWide(knob * 2)
    grip.Paint = function(s, w, h)
        draw.RoundedBox(knob, 0, math.floor(h / 2 - knob), knob * 2, knob * 2, C.Text)
    end

    KnobHalo(slider, col)

    slider.Paint = function(s, w, h)
        local th = S(6)
        local y = math.floor((h - th) / 2)
        draw.RoundedBox(th / 2, 0, y, w, th, XeninUI.Theme.Background)

        local f = s.Shown or 0
        if f > 0 then
            draw.RoundedBox(th / 2, 0, y, math.floor(knob + f * (w - knob * 2)), th, col)
        end
    end

    slider.PerformLayout = function(s, w, h)
        grip:SetSize(knob * 2, h)
        grip:SetPos(math.floor((s.Shown or 0) * math.max(0, w - knob * 2)), 0)
    end

    slider.Think = function(s)
        local f = s.fraction or 0
        local cur = s.Shown or f

        if s.Dragging then
            cur = f
        else
            cur = Lerp(math.min(FrameTime() * 16, 1), cur, f)
            if math.abs(cur - f) < 0.002 then cur = f end
        end

        if cur ~= s.Shown then
            s.Shown = cur
            s:InvalidateLayout()
        end
    end

    local function FromCursor(s)
        local x = s:CursorPos()
        local track = math.max(1, s:GetWide() - knob * 2)
        local f = math.Clamp((x - knob) / track, 0, 1)
        if f == s.fraction then return end

        s.fraction = f
        s:OnValueChanged(f)
    end

    slider.OnMousePressed = function(s, code)
        if code ~= MOUSE_LEFT then return end

        s.Dragging = true
        s:MouseCapture(true)
        FromCursor(s)
    end

    slider.OnMouseReleased = function(s)
        s.Dragging = false
        s:MouseCapture(false)
    end

    slider.OnCursorMoved = function(s)
        if s.Dragging then FromCursor(s) end
    end
end

local PANEL = {}

PANEL.UIVersion = 2026101101

function PANEL:Init()
    local S = UI.S
    local job = JobCreator.CurrentJob

    job.ExtraHealth = tonumber(job.Health or job.ExtraHealth) or 0
    job.Health = job.ExtraHealth
    job.ExtraArmor = tonumber(job.Armor or job.ExtraArmor) or 0
    job.Armor = job.ExtraArmor
    job.Salary = tonumber(job.Salary) or 0

    local col = job.Color
    if istable(col) then
        job.Color = Color(tonumber(col.r) or 255, tonumber(col.g) or 255, tonumber(col.b) or 255)
    else
        job.Color = Color(255, 255, 255)
    end

    self.EditID = EditingID(self)
    self.Shown = Color(job.Color.r, job.Color.g, job.Color.b)

    local stats = UI.Card(self)
    stats:Dock(RIGHT)
    stats:SetWide(S(300))
    stats:DockMargin(S(10), 0, 0, 0)

    local details = UI.Card(self)
    details:Dock(FILL)

    self:BuildDetails(UI.Scroll(details))
    self:BuildStats(UI.Scroll(stats))
end

function PANEL:Think()
    local target = JobCreator.CurrentJob.Color
    if not istable(target) then return end

    local shown = self.Shown
    local k = math.min(FrameTime() * 14, 1)

    local r, g, b = tonumber(target.r) or 0, tonumber(target.g) or 0, tonumber(target.b) or 0
    shown.r = math.abs(shown.r - r) < 0.5 and r or Lerp(k, shown.r, r)
    shown.g = math.abs(shown.g - g) < 0.5 and g or Lerp(k, shown.g, g)
    shown.b = math.abs(shown.b - b) < 0.5 and b or Lerp(k, shown.b, b)
end

function PANEL:BuildDetails(scroll)
    local S, C, Font = UI.S, UI.C, UI.Font
    local job = JobCreator.CurrentJob
    local minLen, maxLen = JobCreator.MinCharacterName, JobCreator.MaxCharacterName
    local maxDesc = JobCreator.MaxDescriptionLength
    local touched, building = false, true
    local counters = {}
    local mixer

    local function NameIssue()
        local cur = JobCreator.CurrentJob
        local name = cur.Name or ""
        local len = string.len(name)

        if touched or len > 0 then
            if len < minLen then return "At least " .. minLen .. " characters" end
            if len > maxLen then return "Up to " .. maxLen .. " characters" end
        end

        if cur.NameTaken and cur.NameTaken == name then return "That name is taken" end
    end

    local function DescOver()
        return string.len(JobCreator.CurrentJob.Description or "") > maxDesc
    end

    UI.Section(scroll, "Name", function()
        local issue = NameIssue()
        local t = Settle(counters, "name", issue ~= nil)

        if issue then return issue, Mix(C.Muted, C.Red, t) end

        return string.len(JobCreator.CurrentJob.Name or "") .. " / " .. maxLen, Mix(C.Red, C.Muted, t)
    end, true)

    local nameEntry = UI.Entry(scroll, "Job name", function(val)
        if building then return end

        touched = true
        self:NameChanged(val)
    end, nil, maxLen)

    EntryRing(nameEntry, function()
        return NameIssue() ~= nil
    end)

    if isstring(job.Name) and job.Name ~= "" then
        nameEntry:SetText(job.Name)
    end

    UI.Section(scroll, "Description", function()
        local over = DescOver()
        local t = Settle(counters, "desc", over)
        local text = string.len(JobCreator.CurrentJob.Description or "") .. " / " .. maxDesc

        return text, over and Mix(C.Muted, C.Red, t) or Mix(C.Red, C.Muted, t)
    end)

    local descEntry = UI.Entry(scroll, "Short description", function(val)
        if building then return end

        JobCreator.CurrentJob.Description = val
    end, nil, maxDesc)

    EntryRing(descEntry, DescOver)

    if isstring(job.Description) and job.Description ~= "" then
        descEntry:SetText(job.Description)
    end

    UI.Section(scroll, "Colour", function()
        local c = JobCreator.CurrentJob.Color or color_white

        return string.format("#%02X%02X%02X", math.floor(c.r or 0), math.floor(c.g or 0), math.floor(c.b or 0)), C.Muted
    end)

    local swatches = vgui.Create("Panel")
    scroll:AddItem(swatches)
    swatches:Dock(TOP)
    swatches:SetTall(S(28))
    swatches:DockMargin(0, 0, 0, S(8))
    swatches.Buttons = {}

    for _, preset in ipairs(PRESETS) do
        local btn = vgui.Create("DButton", swatches)
        btn:SetText("")

        btn.Paint = function(s, w, h)
            local r = S(6)
            local sel = SameColor(JobCreator.CurrentJob.Color, preset)
            local now = RealTime()

            if s.WasSel ~= sel then
                if s.WasSel ~= nil then s.SelAt = now end
                s.WasSel = sel
            end

            draw.RoundedBox(r, 0, 0, w, h, preset)
            UI.HoverOverlay(s, w, h, r)

            local p = Lerp(math.min(FrameTime() * 20, 1), s.PressAmt or 0, s:IsDown() and 1 or 0)
            if p < 0.01 then p = 0 end
            s.PressAmt = p

            if p > 0 then
                draw.RoundedBox(r, 0, 0, w, h, Color(0, 0, 0, 45 * p))
            end

            local st = s.SelAt and math.Clamp((now - s.SelAt) / 0.24, 0, 1) or 1
            local scale = sel and EaseBack(st) or (1 - EaseOut(st))
            if scale <= 0.02 then return end

            local t = math.Round(math.min(S(14), h - S(8)) * scale)
            if t < 3 then return end

            local ink = Luma(preset) > 150 and C.Ink or C.Text
            surface.SetDrawColor(ink.r, ink.g, ink.b, 255 * math.min(1, scale))
            surface.SetMaterial(matTick)
            surface.DrawTexturedRect(math.floor((w - t) / 2), math.floor((h - t) / 2), t, t)
        end

        btn.DoClick = function()
            if IsValid(mixer) then mixer:SetValue(preset) end

            JobCreator.CurrentJob.Color = Color(preset.r, preset.g, preset.b)
        end

        swatches.Buttons[#swatches.Buttons + 1] = btn
    end

    swatches.PerformLayout = function(s, w, h)
        local n = #s.Buttons
        if n == 0 then return end

        local gap = S(6)
        local bw = (w - gap * (n - 1)) / n

        for i, btn in ipairs(s.Buttons) do
            local x0 = math.floor((i - 1) * (bw + gap))
            local x1 = math.floor((i - 1) * (bw + gap) + bw)
            btn:SetPos(x0, 0)
            btn:SetSize(math.max(1, x1 - x0), h)
        end
    end

    mixer = vgui.Create("XeninUI.ColorMixer.Fixed")
    scroll:AddItem(mixer)
    mixer:Dock(TOP)
    mixer:SetTall(S(96))

    for _, input in ipairs({ mixer.rInput, mixer.gInput, mixer.bInput }) do
        if IsValid(input) then
            input:SetBackgroundColor(XeninUI.Theme.Background)
            input.backColor = XeninUI.Theme.Background
            input:SetRounded(S(6))
            input:SetFont(Font(14))
            input.textentry:DockMargin(S(6), S(2), S(6), S(2))
            EntryRing(input)
        end
    end

    mixer.sliders:DockMargin(0, 0, S(10), 0)
    mixer.preview:DockMargin(0, 0, 0, 0)
    mixer.red:DockMargin(0, 0, 0, S(4))
    mixer.green:DockMargin(0, 0, 0, S(4))

    local channels = {
        { mixer.rSlider, XeninUI.Theme.Red },
        { mixer.gSlider, XeninUI.Theme.Green },
        { mixer.bSlider, XeninUI.Theme.Blue },
    }

    for _, ch in ipairs(channels) do
        if IsValid(ch[1]) then
            ch[1]:DockMargin(S(10), 0, 0, 0)
            StyleChannel(ch[1], ch[2])
        end
    end

    mixer.PerformLayout = function(s, w, h)
        local rowH = math.max(1, math.floor((h - S(4) * 2) / 3))

        s.sliders:SetWide(math.floor(w * 0.8))
        s.red:SetTall(rowH)
        s.green:SetTall(rowH)
        s.blue:SetTall(rowH)

        local inputW = math.max(S(48), math.floor(s.sliders:GetWide() * 0.14))
        s.rInput:SetWide(inputW)
        s.gInput:SetWide(inputW)
        s.bInput:SetWide(inputW)
    end

    mixer.preview.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, self.Shown)
    end

    mixer:SetValue(job.Color)

    for _, ch in ipairs(channels) do
        if IsValid(ch[1]) then ch[1].Shown = ch[1].fraction or 0 end
    end

    mixer.ColChanged = function(s, v)
        if building or not istable(v) then return end

        JobCreator.CurrentJob.Color = Color(v.r, v.g, v.b)
    end

    local preview = vgui.Create("Panel")
    scroll:AddItem(preview)
    preview:Dock(TOP)
    preview:SetTall(S(40))
    preview:DockMargin(0, S(8), 0, 0)
    preview:SetMouseInputEnabled(false)

    preview.Paint = function(s, w, h)
        UI.PaintWell(0, 0, w, h)

        local name = JobCreator.CurrentJob.Name or ""
        local font = Font(18)

        if name == "" then
            draw.SimpleText("Your job name", font, S(12), h / 2, C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(UI.Fit(name, font, w - S(24)), font, S(12), h / 2, self.Shown, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    building = false
end

function PANEL:BuildStats(scroll)
    local C = UI.C
    local job = JobCreator.CurrentJob

    UI.Section(scroll, "Salary", function()
        return UI.Money(JobCreator.CurrentJob.Salary), C.Green
    end, true)

    local salary = UI.Slider(scroll, 0, JobCreator.MaxSalary, job.Salary, function(v)
        JobCreator.CurrentJob.Salary = v
    end)
    KnobHalo(salary.Slider, C.Accent)

    UI.Section(scroll, "Extra health", StatCost("ExtraHealth", "health", JobCreator.PricePerHealth))

    local health = UI.Slider(scroll, 0, JobCreator.MaxExtraHealth, job.ExtraHealth, function(v)
        local cur = JobCreator.CurrentJob
        cur.ExtraHealth = v
        cur.Health = v
    end)
    KnobHalo(health.Slider, C.Accent)

    UI.Section(scroll, "Extra armour", StatCost("ExtraArmor", "armor", JobCreator.PricePerArmor))

    local armour = UI.Slider(scroll, 0, JobCreator.MaxExtraArmor, job.ExtraArmor, function(v)
        local cur = JobCreator.CurrentJob
        cur.ExtraArmor = v
        cur.Armor = v
    end)
    KnobHalo(armour.Slider, C.Accent)

    for _, pad in ipairs({ salary, health, armour }) do
        if IsValid(pad.Textentry) then EntryRing(pad.Textentry) end
    end
end

function PANEL:NameChanged(val)
    JobCreator.CurrentJob.Name = val

    timer.Remove("JobCreator:NameCheck")
    JobCreator._nameCheckCallback = nil

    local len = string.len(val)
    if len < JobCreator.MinCharacterName or len > JobCreator.MaxCharacterName then return end

    local editID = self.EditID or ""

    timer.Create("JobCreator:NameCheck", 0.5, 1, function()
        JobCreator._nameCheckCallback = function(isDuplicate)
            local cur = JobCreator.CurrentJob
            if cur.Name ~= val then return end

            cur.NameTaken = isDuplicate and val or nil
        end

        net.Start("JobCreator:CheckDuplicateName")
        net.WriteString(val)
        net.WriteString(editID)
        net.SendToServer()
    end)
end

vgui.Register("JobCreator:PageOne", PANEL, "EditablePanel")

net.Receive("JobCreator:CheckDuplicateName", function()
    local isDuplicate = net.ReadBool()
    local callback = JobCreator._nameCheckCallback
    JobCreator._nameCheckCallback = nil

    if callback then callback(isDuplicate) end
end)

