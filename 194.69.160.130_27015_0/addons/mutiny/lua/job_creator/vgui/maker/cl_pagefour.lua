-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/vgui/maker/cl_pagefour.lua
local UI = JobCreator.UI

local MODEL_PATTERN = "player_manager%.AddValidModel%(%s*[\"'](.-)[\"']%s*,%s*[\"'](%g-)[\"']%s*%g*%)"
local MAX_PILLS = 8

local function MB(n)
    return tostring(math.Round(tonumber(n) or 0, 1))
end

local function Playermodels(n)
    return n .. (n == 1 and " playermodel" or " playermodels")
end

local function FirstID(model)
    return string.match(tostring(model or ""), "^%s*(%d+)")
end

local function EditingID(pnl)
    local wiz = UI.Wizard(pnl)
    if wiz and wiz.AdminID then return tostring(wiz.AdminID) end

    local editing = JobCreator.Editing

    return istable(editing) and tostring(editing.id or "") or ""
end

local function ConfigureError(self, top, status)
    local S, C, Font = UI.S, UI.C, UI.Font
    self.TopCard, self.ErrorStatus = top, status
    status.LayoutError = nil
    status.LayoutWidth = nil
    status.Paint = function(s, w, h)
        local font = Font(14)
        local lineHeight = s.ErrorLineHeight or S(18)
        local offset = 0
        if s.QuoteText then
            draw.SimpleText(s.QuoteText, font, S(2), lineHeight / 2, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            offset = lineHeight
        end
        if not self.Error then
            s.ErrKey = nil
            return
        end

        if s.ErrKey ~= self.Error then
            s.ErrKey, s.ErrAt = self.Error, RealTime()
        end

        local a = UI.EaseOut((RealTime() - s.ErrAt) / 0.22)
        for i, line in ipairs(s.ErrorLines or {}) do
            draw.SimpleText(line, font, S(2) - math.Round((1 - a) * S(6)), offset + (i - 0.5) * lineHeight, ColorAlpha(C.Red, 255 * a), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    status.Think = function(s)
        local font = Font(14)
        local width = math.max(1, s:GetWide() - S(4))
        local quote = self.PackQuote
        if quote and UI.ParseWorkshopID(self.Entry:GetText()) ~= quote.id then quote = nil end
        if s.LayoutError == self.Error and s.LayoutWidth == width and s.LayoutFont == font and s.LayoutQuote == quote then return end
        s.LayoutError, s.LayoutWidth, s.LayoutFont, s.LayoutQuote = self.Error, width, font, quote
        s.QuoteText = quote and UI.Fit(quote.text, font, width)
        local wrap = XeninUI and XeninUI.TopNotifyWrap or UI.Wrap
        s.ErrorLines = self.Error and wrap(self.Error, font, width) or {}
        local _, textHeight = UI.TextW("Ag", font)
        s.ErrorLineHeight = math.ceil(textHeight + S(2))
        local height = math.max(S(22), (#s.ErrorLines + (quote and 1 or 0)) * s.ErrorLineHeight)
        s:SetTall(height)
        top:SetTall(S(12) + S(22) + S(4) + S(40) + S(4) + S(12) + height)
        top:InvalidateLayout(true)
        self:InvalidateLayout(true)
    end

end

local PANEL = {}

PANEL.UIVersion = 2026112801

function PANEL:Init()
    local S, C, Font = UI.S, UI.C, UI.Font
    local job = JobCreator.CurrentJob
    job.ActualModels = job.ActualModels or {}

    self.EditID = EditingID(self)
    self.Index = 1

    local top = UI.Card(self)
    self.TopCard = top
    top:Dock(TOP)
    top:SetTall(S(12) + S(22) + S(4) + S(40) + S(4) + S(22) + S(12))

    UI.Section(top, "Workshop model", "Up to " .. (JobCreator.MaxModelMB or 100) .. " MB, first " .. (JobCreator.FreeModelMB or 25) .. " MB free", true)

    local row = vgui.Create("Panel", top)
    row:Dock(TOP)
    row:SetTall(S(40))

    self.LoadButton = UI.Button(row, "Load", "confirm", function()
        self:Load()
    end)
    self.LoadButton:Dock(RIGHT)
    self.LoadButton:SetWide(S(110))
    self.LoadButton:DockMargin(S(8), 0, 0, 0)

    self.Entry = UI.Entry(row, "Workshop ID or link", nil, function()
        self:Load()
    end)
    self.Entry:Dock(FILL)

    local current = FirstID(job.Model)
    if current then self.Entry:SetText(current) end

    local status = vgui.Create("Panel", top)
    self.ErrorStatus = status
    status:Dock(TOP)
    status:SetTall(S(22))
    status:DockMargin(0, S(4), 0, 0)
    status:SetMouseInputEnabled(false)

    ConfigureError(self, top, status)

    local stageCard = UI.Card(self)
    stageCard:Dock(FILL)
    stageCard:DockMargin(0, S(10), 0, 0)

    local stage = UI.Stage(stageCard)
    stage:Dock(FILL)
    stage:SetMouseInputEnabled(true)
    self.Stage = stage

    stage.PaintOver = function(s, w, h)
        self:PaintCaption(w, h)
    end

    self.Pills = vgui.Create("Panel", stage)
    self.Pills:SetTall(S(20))
    self.Pills:SetVisible(false)

    local basePerform = stage.PerformLayout
    stage.PerformLayout = function(s, w, h)
        if basePerform then basePerform(s, w, h) end

        if IsValid(self.Pills) then
            self.Pills:SetPos(w - S(14) - self.Pills:GetWide(), h - S(14) - self.Pills:GetTall())
        end
    end

    self:ShowCurrent()
end

function PANEL:Models()
    local job = JobCreator.CurrentJob
    if tostring(job.Model or "") == "" then return {} end

    return job.ActualModels or {}
end

function PANEL:StageOpts()
    local id = FirstID(JobCreator.CurrentJob.Model)

    if not self.Opts or self.Opts.workshop ~= id then
        self.Opts = { workshop = id, reveal = true, ambient = 6 }
    end

    return self.Opts
end

function PANEL:ShowCurrent()
    local models = self:Models()

    if #models == 0 then
        self.Index = 1
        self.Stage:SetEmpty("No model loaded", "Paste a workshop ID above")
    else
        self.Index = math.Clamp(self.Index or 1, 1, #models)
        self.Stage:SetModel(models[self.Index], self:StageOpts())
    end

    self:BuildPills()
end

function PANEL:ShowIndex(i)
    local models = self:Models()
    if self.Busy or not models[i] or self.Index == i then return end

    self.Index = i
    self.Stage:SetModel(models[i], self:StageOpts())
end

function PANEL:BuildPills()
    local S, C = UI.S, UI.C
    local bar = self.Pills
    bar:Clear()

    local models = self:Models()
    if self.Busy or #models < 2 then
        bar:SetVisible(false)
        return
    end

    local h, gap, x = S(20), S(6), 0

    for i = 1, math.min(#models, MAX_PILLS) do
        local text = tostring(i)
        local w = UI.PillWidth(text)

        local pill = vgui.Create("DButton", bar)
        pill:SetText("")
        pill:SetPos(x, 0)
        pill:SetSize(w, h)

        pill.Paint = function(s, pw, ph)
            local current = self.Index == i
            UI.Pill(0, 0, text, current and C.Accent or C.Muted, current, ph)

            if not current then
                UI.HoverOverlay(s, pw, ph, ph / 2)
            end
        end

        pill.Think = function(s)
            s:SetCursor(self.Index == i and "arrow" or "hand")
        end

        pill.DoClick = function()
            self:ShowIndex(i)
        end

        x = x + w + gap
    end

    if #models > MAX_PILLS then
        local text = "+" .. (#models - MAX_PILLS)
        local w = UI.PillWidth(text)

        local more = vgui.Create("Panel", bar)
        more:SetPos(x, 0)
        more:SetSize(w, h)
        more:SetMouseInputEnabled(false)

        more.Paint = function(s, pw, ph)
            UI.Pill(0, 0, text, C.Faint, false, ph)
        end

        x = x + w + gap
    end

    bar:SetWide(math.max(0, x - gap))
    bar:SetVisible(true)
    self.Stage:InvalidateLayout()
end

function PANEL:PaintCaption(w, h)
    if self.Busy then return end

    local models = self:Models()
    if #models == 0 then return end

    local S, C, Font = UI.S, UI.C, UI.Font
    local job = JobCreator.CurrentJob
    local title, sub

    if job.ModelTitle then
        local price = JobCreator:CalculateModelPrice(job.ModelMB)
        title = job.ModelTitle ~= "" and tostring(job.ModelTitle) or ("Workshop " .. tostring(job.Model))
        sub = MB(job.ModelMB) .. " MB, " .. (price > 0 and JobCreator:FormatCurrency(price) or "free") .. ", " .. Playermodels(#models)
    else
        title = "Current model"
        sub = (FirstID(job.Model) and ("Workshop " .. tostring(job.Model)) or "Default model") .. ", " .. Playermodels(#models)
    end

    local pad = S(14)
    local maxW = math.max(S(60), math.floor(w / 2) - pad - S(40))
    local tf, sf = Font(18), Font(14)
    local _, sh = UI.TextW("Ag", sf)

    draw.SimpleText(UI.Fit(sub, sf, maxW), sf, pad, h - pad, C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
    draw.SimpleText(UI.Fit(title, tf, maxW), tf, pad, h - pad - sh, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
end

function PANEL:SetBusy(text)
    self.Busy = text
    self.Stage:SetBusy(text)
    self.LoadButton:SetLabel("Loading...")
    if self.LoadButton.Kind ~= "disabled" then self.LoadButton:SetKind("disabled") end

    self:BuildPills()
end

function PANEL:Idle()
    self.Busy = nil
    self.LoadButton:SetLabel("Load")
    if self.LoadButton.Kind ~= "confirm" then self.LoadButton:SetKind("confirm") end

    self:ShowCurrent()
end

function PANEL:Fail(message)
    self.Error = message
    self:Idle()
end

function PANEL:Load()
    if self.Busy then return end
    self.PackQuote = nil

    local id = UI.ParseWorkshopID(self.Entry:GetText())
    if not id then
        self:Fail("Enter a workshop ID or link")
        return
    end

    self.Error = nil
    self:SetBusy("Checking the workshop")

    local callback
    callback = function(isDuplicate)
        timer.Remove("JobCreator:ModelCheckTimeout")
        if not IsValid(self) then return end

        if isDuplicate then
            self:Fail("Another custom job already uses this model")
            return
        end

        self:FetchInfo(id)
    end

    self.Callback = callback
    JobCreator._modelCheckCallback = callback

    timer.Create("JobCreator:ModelCheckTimeout", 6, 1, function()
        if JobCreator._modelCheckCallback ~= callback then return end
        JobCreator._modelCheckCallback = nil

        if IsValid(self) then
            self:Fail("No reply from the server, try again")
        end
    end)

    net.Start("JobCreator:CheckDuplicateModel")
    net.WriteString(id)
    net.WriteString(self.EditID or "")
    net.SendToServer()
end

function PANEL:FetchInfo(id)
    steamworks.FileInfo(id, function(result)
        if not IsValid(self) then return end

        if not result then
            self:Fail("Steam did not answer, try again")
            return
        end

        if result.error then
            self:Fail("No workshop item with that ID")
            return
        end

        if result.banned then
            self:Fail("Steam has banned this workshop item")
            return
        end

        if result.disabled then
            self:Fail("The creator has disabled this workshop item")
            return
        end

        local size = tonumber(result.size)
        if not size or size <= 0 then
            self:Fail("Steam did not return a file size for this item. Try loading it again.")
            return
        end
        local mb = math.Round(size / 1024 / 1024, 3)
        local maxMB = JobCreator.MaxModelMB or 100

        if size > maxMB * 1048576 then
            self:Fail("This pack is " .. MB(mb) .. " MB, the limit is " .. maxMB .. " MB")
            return
        end

        local price = JobCreator:CalculateModelPrice(mb)
        local cost = price > 0 and JobCreator:FormatCurrency(price) or "Free"
        self.PackQuote = { id = id, text = "Model cost  " .. cost .. "   /   " .. MB(mb) .. " MB" }
        self:SetBusy("Downloading " .. MB(mb) .. " MB")
        self:Download(id, mb, tostring(result.title or ""))
    end)
end

function PANEL:Download(id, mb, title)
    steamworks.DownloadUGC(id, function(path)
        if not IsValid(self) then return end

        if not path then
            self:Fail("The download failed. The item may have been removed")
            return
        end

        self:SetBusy("Mounting")

        timer.Simple(0.05, function()
            if not IsValid(self) then return end

            self:Mount(id, mb, title, path)
        end)
    end)
end

function PANEL:Mount(id, mb, title, path)
    local ok, files = game.MountGMA(path)

    if not ok or not istable(files) then
        self:Fail("The pack could not be mounted, try again")
        return
    end

    local list, seen = {}, {}

    for _, name in ipairs(files) do
        if isstring(name) and string.find(name, ".lua", 1, true) then
            local contents = file.Read(name, "GAME")

            if contents then
                for _, mdl in string.gmatch(contents, MODEL_PATTERN) do
                    local key = string.lower(mdl)

                    if not seen[key] then
                        seen[key] = true
                        list[#list + 1] = mdl
                    end
                end
            end
        end
    end

    if #list == 0 then
        self:Fail("No playermodels in this pack. Use a playermodel addon, not a ragdoll or prop pack")
        return
    end

    self:ServerCheck(id, mb, title, list)
end

local function ModelKey(path)
    local key = string.lower(string.Replace(tostring(path or ""), "\\", "/"))
    if string.sub(key, 1, 7) ~= "models/" then key = "models/" .. key end
    return key
end

function PANEL:ServerCheck(id, mb, title, list)
    self:SetBusy("Checking the model on the server")

    local token = {}
    self.CheckToken = token

    local function Done(res)
        if not IsValid(self) or self.CheckToken ~= token then return end
        self.CheckToken = nil
        timer.Remove("JobCreator:WorkshopCheckTimeout")

        if not istable(res) or not res.ok then
            self:Fail(istable(res) and res.message or "The server could not check this model, try again")
            return
        end

        local keep, bad, firstBad = {}, 0, nil
        for _, mdl in ipairs(list) do
            local v = istable(res.models) and res.models[ModelKey(mdl)]
            if istable(v) and v.ok then
                keep[#keep + 1] = mdl
            else
                bad = bad + 1
                firstBad = firstBad or (istable(v) and v.message) or "The pack doesn't contain this model file."
            end
        end

        if #keep == 0 then
            self:Fail(firstBad)
            return
        end

        self:Accept(id, mb, title, keep)

        if bad > 0 then
            self.Error = bad .. (bad == 1 and " model was" or " models were") .. " left out: " .. firstBad
        end
    end

    JobCreator._workshopCheck = Done

    timer.Create("JobCreator:WorkshopCheckTimeout", 420, 1, function()
        if JobCreator._workshopCheck == Done then JobCreator._workshopCheck = nil end
        if IsValid(self) and self.CheckToken == token then
            self.CheckToken = nil
            self:Fail("The server took too long to check this model, try again")
        end
    end)

    net.Start("JobCreator:CheckWorkshop")
    net.WriteString(id)
    net.SendToServer()
end

function PANEL:Accept(id, mb, title, list)
    local job = JobCreator.CurrentJob
    job.Model = id
    job.ModelMB = mb
    job.ModelTitle = title
    job.ActualModels = list
    job.ModelsView = table.Copy(list)

    self.PackQuote = nil
    self.Error = nil
    self.Index = 1
    self:Idle()
end

function PANEL:OnRemove()
    if self.Callback and JobCreator._modelCheckCallback == self.Callback then
        JobCreator._modelCheckCallback = nil
        timer.Remove("JobCreator:ModelCheckTimeout")
    end
end

vgui.Register("JobCreator:PageFour", PANEL, "EditablePanel")

local wizard = JobCreator.ActiveWizard
if IsValid(wizard) and IsValid(wizard.Content) then
    local step = wizard.Steps and wizard.Steps[wizard.Current]
    if step and step.panel == "JobCreator:PageFour" then
        local page = wizard.Content
        page.Load, page.FetchInfo, page.Accept = PANEL.Load, PANEL.FetchInfo, PANEL.Accept
        local top = page.TopCard or page:GetChildren()[1]
        local status = IsValid(top) and (page.ErrorStatus or top:GetChildren()[3])
        if IsValid(status) then ConfigureError(page, top, status) end
    end
end

net.Receive("JobCreator:CheckWorkshop", function()
    local len = net.ReadUInt(20)
    local res = util.JSONToTable(util.Decompress(net.ReadData(len)) or "")
    local cb = JobCreator._workshopCheck
    JobCreator._workshopCheck = nil

    if cb then cb(res) end
end)

net.Receive("JobCreator:CheckDuplicateModel", function()
    local isDuplicate = net.ReadBool()
    local callback = JobCreator._modelCheckCallback
    JobCreator._modelCheckCallback = nil

    if callback then callback(isDuplicate) end
end)

