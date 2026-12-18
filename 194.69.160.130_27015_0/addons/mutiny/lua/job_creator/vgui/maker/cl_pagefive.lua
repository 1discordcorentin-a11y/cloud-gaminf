-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/vgui/maker/cl_pagefive.lua
local UI = JobCreator.UI

local names = {}
local requested = {}

local function IsSteamID64(id)
    return isstring(id) and string.match(id, "^7656119%d%d%d%d%d%d%d%d%d%d$") ~= nil
end

local function Notify(msg)
    JobCreator:LocalNotify(msg, "error", 4)
end

local function RequestName(sid)
    if names[sid] ~= nil or requested[sid] then return end

    local ply = player.GetBySteamID64(sid)
    if IsValid(ply) then
        names[sid] = ply:Nick()
        return
    end

    requested[sid] = true

    steamworks.RequestPlayerInfo(sid, function(name)
        requested[sid] = nil
        names[sid] = (isstring(name) and name ~= "") and name or false
    end)
end

local function Mix(a, b, t)
    return Color(Lerp(t, a.r, b.r), Lerp(t, a.g, b.g), Lerp(t, a.b, b.b))
end

local function EaseOut(t)
    t = 1 - math.Clamp(t, 0, 1)

    return 1 - t * t * t
end

local function Settle(state, value)
    local now = RealTime()

    if state.Value ~= value then
        if state.Value ~= nil then state.At = now end
        state.Value = value
    end

    if not state.At then return 1 end

    return EaseOut((now - state.At) / 0.6)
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

local function FillView(scroll, pnl)
    local base = UI.S(140)

    pnl.Think = function(s)
        local want = math.max(base, scroll:GetTall() - s:GetY())
        if s:GetTall() ~= want then s:SetTall(want) end
    end
end

local function Paragraph(parent, text, size, col)
    local block = vgui.Create("Panel")

    if parent.AddItem and parent.GetCanvas then
        parent:AddItem(block)
    else
        block:SetParent(parent)
    end

    block:Dock(TOP)
    block:SetTall(UI.S(18))
    block:SetMouseInputEnabled(false)
    block.Lines = {}

    block.Think = function(s)
        local w = s:GetWide()
        if w <= 0 then return end

        local t = text
        if isfunction(t) then t = t() end
        t = tostring(t or "")

        if t == s.Text and w == s.WrapW then return end
        s.Text, s.WrapW = t, w

        s.Font = UI.Font(size)
        s.Lines = t ~= "" and UI.Wrap(t, s.Font, w - UI.S(4)) or {}

        local _, th = UI.TextW("Ag", s.Font)
        s.LineH = th

        local want = #s.Lines * th
        if s:GetTall() ~= want then s:SetTall(want) end
    end

    block.Paint = function(s, w, h)
        for i, line in ipairs(s.Lines) do
            draw.SimpleText(line, s.Font, UI.S(2), (i - 1) * s.LineH, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    return block
end

local PANEL = {}

PANEL.UIVersion = 2026101101

function PANEL:Init()
    local S, C = UI.S, UI.C
    local job = JobCreator.CurrentJob
    job.People = job.People or {}

    self.Rows = {}

    local count = {}

    local card = UI.Card(self)
    card:Dock(FILL)

    UI.Section(card, "Players", function()
        local n = #JobCreator.CurrentJob.People

        return n .. " of " .. JobCreator.MaxPeople, Mix(C.Text, C.Muted, Settle(count, n))
    end, true)

    local intro = Paragraph(card, "Free to add now. Adding someone after the job is made costs " .. JobCreator:FormatCurrency(JobCreator.PeopleCostAfter or 0) .. ".", 14, C.Second)
    intro:DockMargin(0, S(2), 0, 0)

    local row = vgui.Create("Panel", card)
    row:Dock(TOP)
    row:SetTall(S(40))
    row:DockMargin(0, S(10), 0, S(10))

    self.PickButton = UI.Button(row, "Pick online player", "secondary", function()
        self:OpenPicker()
    end)
    self.PickButton:Dock(LEFT)
    self.PickButton:FitWidth()

    self.AddButton = UI.Button(row, "Add", "secondary", function()
        self:AddFromEntry()
    end)
    self.AddButton:Dock(RIGHT)
    self.AddButton:SetWide(S(90))

    local addPaint = self.AddButton.PaintOver
    self.AddButton.PaintOver = function(s, w, h)
        if self.Validating then
            XeninUI:DrawLoadingCircle(w / 2, h / 2, S(20), C.Muted)
            return
        end

        if addPaint then addPaint(s, w, h) end
    end

    self.Entry = UI.Entry(row, "SteamID64 of an offline player", nil, function()
        self:AddFromEntry()
    end, 17)
    self.Entry:Dock(FILL)
    self.Entry:DockMargin(S(8), 0, S(8), 0)
    self.Entry.textentry:SetNumeric(true)

    EntryRing(self.Entry, function()
        return self.ErrorAt ~= nil and RealTime() - self.ErrorAt < 0.6
    end)

    self.List = UI.Scroll(card)

    self:BuildList()
    self:UpdateState()
end

function PANEL:UpdateState()
    local full = #JobCreator.CurrentJob.People >= JobCreator.MaxPeople
    local pickKind = full and "disabled" or "secondary"
    local addKind = (full or self.Validating) and "disabled" or "secondary"

    self.PickButton:SetLabel(full and "Job is full" or "Pick online player")
    if self.PickButton.Kind ~= pickKind then self.PickButton:SetKind(pickKind) end
    if self.AddButton.Kind ~= addKind then self.AddButton:SetKind(addKind) end

    self.Entry.textentry:SetEditable(not full)

    local alpha = full and 110 or 255
    if self.EntryAlpha ~= alpha then
        if self.EntryAlpha == nil then
            self.Entry:SetAlpha(alpha)
        else
            self.Entry:AlphaTo(alpha, 0.15, 0)
        end

        self.EntryAlpha = alpha
    end
end

function PANEL:ShowEmpty(animate)
    if IsValid(self.EmptyPanel) then return end

    local empty = UI.Empty(self.List, "Only you can use this job", "Add up to " .. JobCreator.MaxPeople .. " players who can use it too")
    FillView(self.List, empty)

    if animate then
        empty:SetAlpha(0)
        empty:AlphaTo(255, 0.2, 0)
    end

    self.EmptyPanel = empty
end

function PANEL:BuildList()
    self.List:Clear()
    self.Rows = {}
    self.EmptyPanel = nil

    local people = JobCreator.CurrentJob.People

    if #people == 0 then
        self:ShowEmpty(false)
        return
    end

    for _, sid in ipairs(people) do
        self:AddRow(tostring(sid), false)
    end
end

function PANEL:AnimateRow(row, to, dur, done)
    row.Anim = { from = row:GetTall(), to = to, at = RealTime(), dur = dur, done = done }
end

function PANEL:AddRow(sid, animate)
    local S, C, Font = UI.S, UI.C, UI.Font
    local full, gap = S(48), S(6)

    local row = vgui.Create("Panel")
    self.List:AddItem(row)
    row:Dock(TOP)
    row:SetTall(full)
    row:DockMargin(0, 0, 0, gap)
    self.Rows[sid] = row

    local avatar = vgui.Create("XeninUI.Avatar", row)
    avatar:SetVertices(30)
    avatar:SetMouseInputEnabled(false)

    if IsValid(avatar.avatar) then
        avatar.avatar:SetMouseInputEnabled(false)

        local ply = player.GetBySteamID64(sid)
        if IsValid(ply) then
            avatar.avatar:SetPlayer(ply, 64)
        else
            avatar.avatar:SetSteamID(sid, 64)
        end
    end

    local remove = UI.Button(row, "Remove", "raised", function()
        self:RemovePerson(sid)
    end)
    remove:FitWidth(S(28))

    RequestName(sid)

    row.PerformLayout = function(s, w, h)
        local a = S(32)
        avatar:SetPos(S(8), math.floor((full - a) / 2))
        avatar:SetSize(a, a)

        local bh = full - S(18)
        remove:SetSize(remove:GetWide(), bh)
        remove:SetPos(w - S(10) - remove:GetWide(), S(9))
    end

    row.Think = function(s)
        local anim = s.Anim
        if not anim then return end

        local t = anim.dur > 0 and math.Clamp((RealTime() - anim.at) / anim.dur, 0, 1) or 1
        local e = EaseOut(t)
        local h = math.Round(Lerp(e, anim.from, anim.to))
        local grow = anim.to > anim.from

        s:SetTall(h)
        s:DockMargin(0, 0, 0, math.Round(gap * math.Clamp(h / full, 0, 1)))
        s:SetAlpha(math.Round(255 * (grow and math.min(1, t * 1.5) or (1 - e))))

        if IsValid(self.List) then
            self.List:GetCanvas():InvalidateLayout()
            self.List:InvalidateLayout()
        end

        if t >= 1 then
            s.Anim = nil
            if anim.done then anim.done() end
        end
    end

    row.Paint = function(s, w, h)
        UI.PaintRow(s, w, h, false, false)

        local x = S(52)
        local maxW = math.max(S(40), remove:GetX() - S(12) - x)
        local idFont, nameFont = Font(13), Font(15)
        local cy = math.floor(full / 2)

        local name = names[sid]

        if name then
            draw.SimpleText(UI.Fit(name, nameFont, maxW), nameFont, x, cy - S(8), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        elseif name == false then
            draw.SimpleText("Unknown player", nameFont, x, cy - S(8), C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        else
            local pulse = math.sin(RealTime() * 4) * 0.5 + 0.5
            draw.SimpleText("Loading", nameFont, x, cy - S(8), ColorAlpha(C.Faint, 110 + 145 * pulse), TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        draw.SimpleText(UI.Fit(sid, idFont, maxW), idFont, x, cy + S(9), C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    if animate then
        row:SetTall(0)
        row:DockMargin(0, 0, 0, 0)
        row:SetAlpha(0)
        self:AnimateRow(row, full, 0.22)
    end

    return row
end

function PANEL:CanAdd(id)
    local people = JobCreator.CurrentJob.People

    if #people >= JobCreator.MaxPeople then
        Notify("The job already has the maximum of " .. JobCreator.MaxPeople .. " players.")
        return false
    end

    if not IsSteamID64(id) then
        Notify("That SteamID64 is not valid.")
        return false
    end

    local me = LocalPlayer()
    if IsValid(me) and id == me:SteamID64() then
        Notify("You cannot add yourself to your own job.")
        return false
    end

    for _, existing in ipairs(people) do
        if existing == id then
            Notify("That player is already added.")
            return false
        end
    end

    return true
end

function PANEL:AddPerson(id)
    table.insert(JobCreator.CurrentJob.People, id)

    if IsValid(self.EmptyPanel) then
        self.EmptyPanel:Remove()
    end
    self.EmptyPanel = nil

    self:AddRow(id, true)
    self:UpdateState()
end

function PANEL:RemovePerson(sid)
    local people = JobCreator.CurrentJob.People

    for i = #people, 1, -1 do
        if tostring(people[i]) == sid then
            table.remove(people, i)
        end
    end

    local row = self.Rows[sid]
    self.Rows[sid] = nil
    self:UpdateState()

    if not IsValid(row) then
        self:BuildList()
        return
    end

    row:SetMouseInputEnabled(false)

    self:AnimateRow(row, 0, 0.18, function()
        if IsValid(row) then row:Remove() end
        if not IsValid(self) then return end

        if #JobCreator.CurrentJob.People == 0 then
            self:ShowEmpty(true)
        end
    end)
end

function PANEL:AddFromEntry()
    if self.Validating then return end

    local id = string.Trim(self.Entry:GetText() or "")
    if not self:CanAdd(id) then
        self.ErrorAt = RealTime()
        return
    end

    local req = {}
    self.Validating = req
    self:UpdateState()

    local function Finish(steamName, timedOut)
        if req.done then return end
        req.done = true

        if not IsValid(self) or self.Validating ~= req then return end

        self.Validating = nil

        if timedOut then
            Notify("Steam did not answer, try again.")
            self.ErrorAt = RealTime()
            self:UpdateState()
            return
        end

        if not isstring(steamName) or steamName == "" then
            Notify("That SteamID64 is not valid.")
            self.ErrorAt = RealTime()
            self:UpdateState()
            return
        end

        if not self:CanAdd(id) then
            self.ErrorAt = RealTime()
            self:UpdateState()
            return
        end

        names[id] = steamName
        self.Entry:SetText("")
        self:AddPerson(id)
    end

    steamworks.RequestPlayerInfo(id, function(steamName)
        Finish(steamName, false)
    end)

    timer.Simple(6, function()
        Finish(nil, true)
    end)
end

function PANEL:OpenPicker()
    if #JobCreator.CurrentJob.People >= JobCreator.MaxPeople then return end

    local taken = {}
    for _, sid in ipairs(JobCreator.CurrentJob.People) do
        taken[tostring(sid)] = true
    end

    local me = LocalPlayer()
    local list = {}

    for _, ply in ipairs(player.GetHumans()) do
        if IsValid(ply) and ply ~= me and not ply:IsBot() then
            local sid = ply:SteamID64()

            if isstring(sid) and sid ~= "" and not taken[sid] then
                list[#list + 1] = { name = ply:Nick(), steam64 = sid }
            end
        end
    end

    UI.PickPlayer("Add a player", nil, list, "Add", function(steam64, entry)
        if not IsValid(self) then return end

        steam64 = tostring(steam64 or "")
        if not self:CanAdd(steam64) then return end

        if entry and isstring(entry.name) and entry.name ~= "" then
            names[steam64] = entry.name
        end

        self:AddPerson(steam64)
    end)
end

vgui.Register("JobCreator:PageFive", PANEL, "EditablePanel")

