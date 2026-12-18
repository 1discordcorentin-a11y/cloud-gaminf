-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/vgui/cl_jobmaker.lua
local UI = JobCreator.UI

local STEPS = {
    { panel = "JobCreator:PageOne", label = "Basics" },
    { panel = "JobCreator:PageTwo", label = "Weapons" },
    { panel = "JobCreator:PageThree", label = "Abilities" },
    { panel = "JobCreator:PageFour", label = "Model" },
    { panel = "JobCreator:PageFive", label = "Players" },
    { panel = "JobCreator:PageSix", label = "Checkout" },
}

local function OwnedJob(field, value)
    if value == nil then return end

    for _, job in ipairs(JobCreator.OurJobs or {}) do
        if job[field] == value then return job end
    end
end

local PANEL = {}

PANEL.UIVersion = 2026101101

function PANEL:Init()
    local S = UI.S

    local job = JobCreator.CurrentJob
    job.ActualModels = job.ActualModels or {}
    job.Weapons = job.Weapons or {}
    job.Extras = job.Extras or {}
    job.People = job.People or {}

    local parent = self:GetParent()
    self.IsWizard = true
    self.AdminID = IsValid(parent) and parent.IsAdminEditing or nil
    self.EditJob = (self.AdminID == nil and istable(JobCreator.Editing)) and JobCreator.Editing or nil
    self.EditName = tostring((self.EditJob and self.EditJob.name) or job.Name or "")
    JobCreator.ActiveWizard = self

    local editing = self.AdminID ~= nil or self.EditJob ~= nil

    self.Steps = {}
    for _, step in ipairs(STEPS) do
        if not (editing and step.panel == "JobCreator:PageFive") then
            self.Steps[#self.Steps + 1] = step
        end
    end
    self.Current = 1
    self.MaxVisited = editing and #self.Steps or 1

    self:DockPadding(S(12), S(12), S(12), S(12))

    self.Header = UI.Header(self, {
        title = function() return self:TitleText() end,
        sub = function() return self:SubText() end,
        back = "Back",
        onBack = function() self:Exit() end,
        credits = self.AdminID == nil,
    })
    self.GoBack = self.Header.Back

    local labels = {}
    for i, step in ipairs(self.Steps) do
        labels[i] = step.label
    end

    self.StepBar = UI.Steps(self, labels, function()
        return self.Current
    end, function(i)
        return self:CanPick(i)
    end, function(i)
        self:SetPanel(i)
    end)
    self.StepBar:DockMargin(0, 0, 0, S(10))

    self.Bar = UI.Card(self, S(8))
    self.Bar:Dock(BOTTOM)
    self.Bar:SetTall(S(58))
    self.Bar:DockMargin(0, S(10), 0, 0)
    self.Bar.Think = function()
        self:UpdateBar()
    end

    self.Prev = UI.Button(self.Bar, "Previous", "disabled", function()
        if self.Current > 1 then self:SetPanel(self.Current - 1) end
    end)
    self.Prev:Dock(LEFT)
    self.Prev:SetWide(S(120))

    self.Next = UI.Button(self.Bar, "", "confirm", function()
        self:DoNext()
    end)
    self.Next:Dock(RIGHT)
    self.Next:SetWide(S(200))

    local nextPaint = self.Next.PaintOver
    self.Next.PaintOver = function(s, w, h)
        local c = self.Content
        if IsValid(c) and c.PaintCTA and c:PaintCTA(s, w, h) then return end

        nextPaint(s, w, h)
    end
    self.Next.CTAHook = true

    self.Total = vgui.Create("Panel", self.Bar)
    self.Total:Dock(FILL)
    self.Total:SetMouseInputEnabled(false)
    self.Total:SetVisible(self.AdminID == nil)
    self.Total.Paint = function(s, w, h)
        self:PaintTotal(w, h)
    end

    self.Body = vgui.Create("Panel", self)
    self.Body:Dock(FILL)

    self:SetPanel(1)
end

function PANEL:TitleText()
    if self.Done and self.DoneName then return self.DoneName end

    if self.AdminID ~= nil or self.EditJob then
        return self.EditName ~= "" and ("Edit " .. self.EditName) or "Edit job"
    end

    return JobCreator.CurrentJob.JobType == "police" and "New police job" or "New civilian job"
end

function PANEL:SubText()
    local step = self.Steps[self.Current]
    if self.Done or not step then return end

    return "Step " .. self.Current .. " of " .. #self.Steps .. ", " .. step.label
end

function PANEL:CanPick(i)
    if self.Done or i == self.Current then return false end

    return i <= self.MaxVisited
end

function PANEL:SetPanel(i)
    local step = self.Steps[i]
    if self.Done or not step then return end

    local old = self.Content
    local dir = i >= (self.Current or 1) and 1 or -1

    self.Current = i
    if i > self.MaxVisited then self.MaxVisited = i end

    local content = vgui.Create(step.panel, self.Body)
    self.Content = content
    self.NextBar = 0

    if IsValid(old) then
        UI.Transition(self.Body, content, old, dir)
    else
        content:Dock(FILL)
        content:SetAlpha(0)
        content:AlphaTo(255, 0.2, 0)
    end

    return content
end

function PANEL:DoNext()
    local content = self.Content

    if IsValid(content) and content.GetCTA then
        if content.DoCTA then content:DoCTA() end
        self.NextBar = 0
        return
    end

    if self.Steps[self.Current + 1] then
        self:SetPanel(self.Current + 1)
    end
end

function PANEL:UpdateBar()
    local now = RealTime()
    if now < (self.NextBar or 0) then return end
    self.NextBar = now + 0.1

    local S = UI.S
    local content = self.Content
    local nextStep = self.Steps[self.Current + 1]
    local label, kind, show

    if IsValid(content) and content.GetCTA then
        label, kind = content:GetCTA()
        show = true
    elseif nextStep then
        label, kind, show = "Next: " .. nextStep.label, "confirm", true
    else
        show = false
    end

    if self.Next:IsVisible() ~= show then
        self.Next:SetVisible(show)
    end

    if show then
        label = tostring(label or "")
        kind = kind or "confirm"

        if self.Next.Label ~= label then self.Next:SetLabel(label) end
        if self.Next.Kind ~= kind then self.Next:SetKind(kind) end

        local want = math.max(S(200), UI.TextW(label, UI.Font(16)) + S(40))
        local room = self.Bar:GetWide() - S(16) - self.Prev:GetWide() - S(8) - (self.Total:IsVisible() and S(150) or 0)
        if room > S(120) then want = math.min(want, room) end
        if self.Next:GetWide() ~= want then self.Next:SetWide(want) end
    end

    local prevKind = self.Current > 1 and "secondary" or "disabled"
    if self.Prev.Kind ~= prevKind then self.Prev:SetKind(prevKind) end
end

function PANEL:PriceLabel(value)
    local C = UI.C

    if not self.EditJob then
        return JobCreator:FormatCurrency(math.max(0, value)), C.Credits
    end

    if value > 0 then
        return "+" .. JobCreator:FormatCurrency(value), C.Credits
    end

    if value < 0 then
        return "Refund " .. JobCreator:FormatCurrency(-value), C.Green
    end

    return "No cost", C.Muted
end

function PANEL:PaintTotal(w, h)
    local S = UI.S
    local now = RealTime()

    if now >= (self.NextPrice or 0) then
        self.NextPrice = now + 0.25
        self.PriceTarget = JobCreator:FindPrice(JobCreator.CurrentJob, JobCreator.Editing) or 0
        if self.PriceShown == nil then self.PriceShown = self.PriceTarget end
    end

    local target = self.PriceTarget or 0
    local shown = Lerp(math.min(FrameTime() * 12, 1), self.PriceShown or target, target)
    if math.abs(shown - target) < 0.5 then shown = target end
    self.PriceShown = shown

    local value = math.Round(shown)
    if value ~= self.PriceValue or not self.PriceText then
        self.PriceValue = value
        self.PriceText, self.PriceCol = self:PriceLabel(value)
    end

    local x = S(16)
    local mid = math.floor(h / 2)
    UI.Kick(self.EditJob and "Change" or "Total", x, mid - S(1), TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    UI.Num(self.PriceText, UI.Font(20), x, mid - S(3), self.PriceCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
end

function PANEL:Exit()
    if self.OnExit then return self.OnExit() end

    local main = UI.Main(self)
    if not IsValid(main) then return end

    if self.EditJob then
        local job = OwnedJob("id", self.EditJob.id) or self.EditJob
        local page = main:SetPanel("JobCreator:Inspect")
        if IsValid(page) and page.SetData then page:SetData(job) end
        return
    end

    main:SetPanel("JobCreator:TypeSelector")
end

function PANEL:ShowSuccess(isEdit)
    if self.Done then return end
    self.Done = true

    local S, C = UI.S, UI.C
    local job = JobCreator.CurrentJob
    local admin = self.AdminID ~= nil
    local name = tostring(job.Name or "")
    local color = job.Color
    local title = admin and "Job saved" or (isEdit and "Changes saved" or "Job created")
    local line = (isEdit or admin) and "Everyone on the job was moved back to Citizen" or "Find it under Custom Jobs in the F4 menu"

    if IsValid(self.Body.Slide) then self.Body.Slide:Finish() end
    if IsValid(self.Content) then self.Content:Remove() end
    self.Content = nil

    self.StepBar:SetVisible(false)
    self.Bar:SetVisible(false)
    if IsValid(self.Header.Back) then self.Header.Back:SetVisible(false) end
    if name ~= "" then
        self.DoneName = name
        self.Header.Dot = istable(color) and color.r and color or nil
    end
    self:InvalidateLayout()

    local born = RealTime()

    local function Owned()
        if admin then return end
        if isEdit and self.EditJob then return OwnedJob("id", self.EditJob.id) end

        return OwnedJob("name", name)
    end

    local card = UI.Card(self.Body)
    card:Dock(FILL)
    card:SetAlpha(0)
    card:AlphaTo(255, 0.2, 0)
    self.Success = card

    local buttons = vgui.Create("Panel", card)
    buttons:Dock(BOTTOM)
    buttons:SetTall(S(42))
    buttons:SetAlpha(0)
    buttons:AlphaTo(255, 0.25, 0.5)

    local done = UI.Button(buttons, "Done", "secondary", function()
        if self.OnExit then return self.OnExit() end
        if IsValid(JobCreator.Menu) and self:HasParent(JobCreator.Menu) then
            JobCreator.Menu:Remove()
        end
    end)

    local view
    if Owned() then
        view = UI.Button(buttons, "View job", "confirm", function()
            local found = Owned()
            local main = UI.Main(self)
            if not found or not IsValid(main) then return end

            local page = main:SetPanel("JobCreator:Inspect")
            if IsValid(page) and page.SetData then page:SetData(found) end
        end)
    end

    buttons.PerformLayout = function(s, w, h)
        local gap = S(8)
        local bw = math.min(S(180), math.floor(IsValid(view) and (w - gap) / 2 or w))
        local total = IsValid(view) and (bw * 2 + gap) or bw
        local x = math.floor((w - total) / 2)

        done:SetPos(x, 0)
        done:SetSize(bw, h)

        if IsValid(view) then
            view:SetPos(x + bw + gap, 0)
            view:SetSize(bw, h)
        end
    end

    local info = vgui.Create("Panel", card)
    info:Dock(BOTTOM)
    info:SetTall(S(94))
    info:DockMargin(0, 0, 0, S(12))
    info:SetMouseInputEnabled(false)
    info.Paint = function(s, w, h)
        local t = RealTime() - born
        local maxW = w - S(24)
        local tf = UI.Font(26)

        local pop = math.Clamp(t / 0.5, 0, 1)
        local scale = 0.6 + 0.4 * UI.EaseBack(pop)
        local alpha = math.Clamp(t / 0.18, 0, 1)

        if pop < 1 then
            local sx, sy = s:LocalToScreen(w / 2, S(24))
            local m = Matrix()
            m:Translate(Vector(sx, sy, 0))
            m:Scale(Vector(scale, scale, 1))
            m:Translate(Vector(-sx, -sy, 0))

            cam.PushModelMatrix(m, true)
            draw.SimpleText(UI.Fit(title, tf, maxW), tf, w / 2, S(10), ColorAlpha(C.Text, 255 * alpha), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
            cam.PopModelMatrix()
        else
            draw.SimpleText(UI.Fit(title, tf, maxW), tf, w / 2, S(10), C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        end

        local na = math.Clamp((t - 0.15) / 0.3, 0, 1)
        if name ~= "" and na > 0 then
            local nf = UI.Font(20)
            draw.SimpleText(UI.Fit(name, nf, maxW), nf, w / 2, S(44) + math.Round((1 - UI.EaseOut(na)) * S(8)), ColorAlpha(UI.Readable(color), 255 * na), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        end

        local la = math.Clamp((t - 0.3) / 0.3, 0, 1)
        if la > 0 then
            local lf = UI.Font(14)
            draw.SimpleText(UI.Fit(line, lf, maxW), lf, w / 2, S(70), ColorAlpha(C.Muted, 255 * la), TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        end
    end

    local stage = UI.Stage(card)
    stage:Dock(FILL)
    stage:DockMargin(0, 0, 0, S(4))
    stage:SetModel((job.ActualModels or {})[1], {})

    timer.Simple(0, function()
        if not IsValid(self) or not IsValid(info) then return end

        self:InvalidateLayout(true)
        self.Body:InvalidateLayout(true)
        card:InvalidateLayout(true)

        local x, y = self:ScreenToLocal(info:LocalToScreen(math.floor(info:GetWide() / 2), S(24)))
        UI.Confetti(self, { x = x, y = y, color = color })
    end)
end

function PANEL:OnRemove()
    if JobCreator.ActiveWizard == self then
        JobCreator.ActiveWizard = nil
    end
end

vgui.Register("JobCreator:CreateJob", PANEL, "EditablePanel")

if IsValid(JobCreator.Menu) then JobCreator.Menu:Remove() end

