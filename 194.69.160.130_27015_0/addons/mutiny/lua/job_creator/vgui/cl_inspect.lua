-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/vgui/cl_inspect.lua
local UI = JobCreator.UI

local activePanel
local loginCache = {}
local nameCache = {}

local function IsSteamID64(str)
    return isstring(str) and string.match(str, "^7656119%d%d%d%d%d%d%d%d%d%d$") ~= nil
end

local function LoginNote(sid, lastJoin)
    if IsValid(player.GetBySteamID64(sid)) then return "Online now", UI.C.Green end
    if lastJoin <= 0 then return "No recent login" end

    local day = os.date("%Y%m%d", lastJoin)
    if day == os.date("%Y%m%d") then return "Last seen today" end
    if day == os.date("%Y%m%d", os.time() - 86400) then return "Last seen yesterday" end

    return "Last seen " .. tonumber(os.date("%d", lastJoin)) .. os.date(" %b %Y", lastJoin)
end

local function RemoveTip(sid, showRemove, lastJoin)
    if showRemove then return "Remove this player from your job" end

    local days = JobCreator.InactivityDays or 30
    local tip = "You can remove players after " .. days .. " days away."
    if IsValid(player.GetBySteamID64(sid)) or lastJoin <= 0 then return tip end

    local left = math.max(1, days - math.floor((os.time() - lastJoin) / 86400))

    return tip .. " " .. left .. (left == 1 and " day" or " days") .. " to go."
end

local function ApplyLoginInfo(owner, showRemove, lastJoin)
    local row = owner.row
    if not IsValid(row) then return end

    lastJoin = tonumber(lastJoin) or 0
    row.Note, row.NoteCol = LoginNote(owner.steamID, lastJoin)
    row.Checking = nil

    if IsValid(owner.button) then
        owner.button:SetKind(showRemove and "raised" or "disabled")
        UI.Tooltip(owner.button, RemoveTip(owner.steamID, showRemove, lastJoin))
    end

    row:InvalidateLayout()
end

net.Receive("JobCreator:SendLastLoginInfo", function()
    local steamID = net.ReadString()
    local showRemove = net.ReadBool()
    local lastJoin = net.ReadUInt(32)

    loginCache[steamID] = { showRemove = showRemove, lastJoin = lastJoin, expires = RealTime() + 60 }

    if not IsValid(activePanel) then return end

    local owners = activePanel.OwnerUI and activePanel.OwnerUI[steamID]
    if not owners then return end
    activePanel.Requested[steamID] = nil

    for _, owner in ipairs(owners) do
        ApplyLoginInfo(owner, showRemove, lastJoin)
    end
end)

net.Receive("JobCreator:CheckModelExists", function()
    local state = net.ReadUInt(2)
    local reason = net.ReadString()

    if not IsValid(activePanel) then return end

    activePanel.ServerReason = reason
    activePanel:SetServerState(state)
end)

local function OwnedJob(id)
    if id == nil then return end

    for _, job in ipairs(JobCreator.OurJobs or {}) do
        if job.id == id then return job end
    end
end

local function JobExistsByName(jobName)
    for _, job in pairs(RPExtraTeams or {}) do
        if job.name == jobName then
            return true
        end
    end

    return false
end

local function Notify(msg)
    JobCreator:LocalNotify(msg, "error", 4)
end

local function FontH(font)
    local _, h = UI.TextW("Ag", font)

    return h
end

local function Clamp3(lines, font, w)
    if #lines <= 3 then return lines end

    return { lines[1], lines[2], UI.Fit(table.concat(lines, " ", 3), font, w) }
end

local function AutoTall(pnl, pad)
    pnl.PerformLayout = function(s, w, h)
        local want = 0

        for _, child in ipairs(s:GetChildren()) do
            if child:IsVisible() then
                local _, y = child:GetPos()
                want = math.max(want, y + child:GetTall())
            end
        end

        want = want + (pad or 0)
        if h ~= want then s:SetTall(want) end
    end
end

local function Para(parent, text, font, col)
    local p = parent:Add("Panel")
    p:Dock(TOP)
    p:SetTall(FontH(font))
    p:SetMouseInputEnabled(false)

    p.PerformLayout = function(s, w, h)
        if w <= UI.S(24) then return end

        s.LineH = FontH(font)
        s.Lines = UI.Wrap(text, font, w)

        local want = math.max(1, #s.Lines) * s.LineH
        if h ~= want then s:SetTall(want) end
    end

    p.Paint = function(s, w, h)
        local lh = s.LineH or h

        for i, line in ipairs(s.Lines or {}) do
            draw.SimpleText(line, font, 0, (i - 1) * lh, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    return p
end

local function FaintLine(parent, text)
    local row = parent:Add("Panel")
    row:Dock(TOP)
    row:SetTall(UI.S(26))
    row:SetMouseInputEnabled(false)
    row.Paint = function(s, w, h)
        draw.SimpleText(text, UI.Font(14), UI.S(2), h / 2, UI.C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    return row
end

local PANEL = {}

PANEL.UIVersion = 2026101502

function PANEL:Init()
    local S = UI.S

    activePanel = self

    self.HookID = "JobCreator:Inspect" .. tostring(self)
    self.OwnerUI = {}
    self.Requested = {}

    self:DockPadding(S(12), S(12), S(12), S(12))

    self.Header = UI.Header(self, {
        title = function() return self:JobName() end,
        sub = function() return self:SubText() end,
        back = "Back",
        onBack = function() self:GoHome() end,
        dot = function() return self.JobColor end,
        credits = true,
    })
    self.GoBack = self.Header.Back
    self.EditBtn = self.Header:AddButton("Edit job", "confirm", function() self:BeginEdit() end)

    self:BuildStatus()

    self.Body = self:Add("Panel")
    self.Body:Dock(FILL)

    self.Left = UI.Card(self.Body)
    self.Left:Dock(LEFT)
    self.Left:SetWide(S(280))
    self.Left:DockMargin(0, 0, S(10), 0)

    self:BuildInfo()

    self.Stage = UI.Stage(self.Left)
    self.Stage:Dock(FILL)

    self.Right = UI.Card(self.Body)
    self.Right:Dock(FILL)

    self.Scroll = UI.Scroll(self.Right)

    hook.Add("JobCreator:RemovedPlayer", self.HookID, function(id, steamid64)
        if not IsValid(self) or not self.tbl then return end
        if self.tbl.id ~= id then return end

        if steamid64 then
            local keep = {}
            for _, sid in ipairs(self.tbl.owners or {}) do
                if sid ~= steamid64 then
                    keep[#keep + 1] = sid
                end
            end
            self.tbl.owners = keep
        end

        self:BuildPlayers()
    end)

    hook.Add("JobCreator:Added", self.HookID, function()
        if not IsValid(self) or not self.tbl then return end

        self:BuildPlayers()
    end)
end

function PANEL:OnRemove()
    if self.HookID then
        hook.Remove("JobCreator:RemovedPlayer", self.HookID)
        hook.Remove("JobCreator:Added", self.HookID)
    end

    if activePanel == self then
        activePanel = nil
    end
end

function PANEL:BuildStatus()
    local S, C = UI.S, UI.C

    local status = self:Add("Panel")
    status:Dock(TOP)
    status:DockMargin(0, 0, 0, S(10))
    status:SetTall(S(56))
    status:SetVisible(false)
    self.Status = status

    local btn = UI.Button(status, function()
        return self:ReenableBusy() and "Re-enabling..." or "Re-enable"
    end, "confirm", function()
        self:Reenable()
    end)
    btn:SetSize(math.max(UI.TextW("Re-enable", UI.Font(16)), UI.TextW("Re-enabling...", UI.Font(16))) + S(36), S(34))
    btn:SetVisible(false)
    btn.Think = function(s)
        local want = self:ReenableBusy() and "disabled" or "confirm"
        if s.Kind ~= want then s:SetKind(want) end
    end
    self.ReenableBtn = btn

    status.PerformLayout = function(s, w, h)
        local right = S(12)

        if btn:IsVisible() then
            btn:SetPos(w - S(12) - btn:GetWide(), math.floor((h - btn:GetTall()) / 2))
            right = S(12) + btn:GetWide() + S(12)
        end

        local font = UI.Font(14)
        local maxW = math.max(S(40), w - S(12) - right)
        s.Lines = Clamp3(UI.Wrap(s.Reason or "", font, maxW), font, maxW)

        local want = math.max(S(56), S(20) + S(22) + #s.Lines * S(18))
        if h ~= want then s:SetTall(want) end
    end

    status.Paint = function(s, w, h)
        UI.PaintCard(w, h)

        local lines = s.Lines or {}
        local top = math.floor((h - S(22) - #lines * S(18)) / 2)

        draw.SimpleText("Disabled", UI.Font(16), S(12), top + S(11), C.Red, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

        for i, line in ipairs(lines) do
            draw.SimpleText(line, UI.Font(14), S(12), top + S(22) + (i - 1) * S(18) + S(9), C.Second, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end
end

function PANEL:BuildInfo()
    local S, C = UI.S, UI.C

    local info = self.Left:Add("Panel")
    info:Dock(BOTTOM)
    info:SetTall(S(96))
    info:DockMargin(0, S(10), 0, 0)
    info:SetMouseInputEnabled(false)
    self.Info = info

    info.PerformLayout = function(s, w, h)
        local font = UI.Font(14)
        local desc = self.tbl and string.Trim(tostring(self.tbl.description or "")) or ""

        s.LineH = FontH(font)
        s.Lines = nil

        if desc ~= "" and w > S(24) then
            s.Lines = Clamp3(UI.Wrap(desc, font, w), font, w)
        end
    end

    info.Paint = function(s, w, h)
        local tbl = self.tbl
        if not tbl then return end

        UI.TypePill(0, 0, tbl.jobtype or "civilian")

        local font = UI.Font(14)
        local y = S(28)
        local lh = s.LineH or FontH(font)

        if s.Lines then
            for i, line in ipairs(s.Lines) do
                draw.SimpleText(line, font, 0, y + (i - 1) * lh, C.Second, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            end
        else
            draw.SimpleText("No description", font, 0, y, C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end
end

function PANEL:SetData(tbl)
    if not istable(tbl) then return end

    self.tbl = tbl

    local col = istable(tbl.color) and tbl.color or {}
    self.JobColor = Color(col.r or 255, col.g or 255, col.b or 255)

    local disabled = tbl.disabled and true or false
    local reason = string.Trim(tostring(tbl.disableReason or ""))

    self.Status.Reason = reason ~= "" and reason or "No reason given"
    self.ReenableBtn:SetVisible(disabled and string.find(reason, "Inactive", 1, true) ~= nil and not JobExistsByName(tbl.name))
    self.Status:SetVisible(disabled)
    self.Status:InvalidateLayout()
    self:InvalidateLayout()

    self.Info:InvalidateLayout()

    if not self.StageOpts or self.StageOpts.workshop ~= tbl.model then
        self.StageOpts = { workshop = tbl.model }
    end

    local path = istable(tbl.actualmodels) and tbl.actualmodels[1] or nil
    self.Stage:SetModel(path, self.StageOpts)

    if not self.Checked or path ~= self.CheckPath or self.ServerState == -1 then
        self.Checked = true
        self.CheckPath = path
        self.CheckResent = nil

        if isstring(path) and path ~= "" then
            self.ServerState = nil
            self.CheckAt = RealTime()
            self:SendModelCheck()
        else
            self.ServerState = -1
            self.CheckAt = nil
        end
    end

    self:BuildRight()
end

function PANEL:BuildRight()
    local S, C = UI.S, UI.C
    local tbl = self.tbl
    local scroll = self.Scroll

    scroll:Clear()
    self.OwnerUI = {}

    UI.Section(scroll, "Details", nil, true)

    local health = tonumber(tbl.health) or 0
    local armor = tonumber(tbl.armor) or 0

    UI.Line(scroll, "Extra health", health > 0 and ("+" .. health) or "None", health > 0 and C.Body or C.Faint)
    UI.Line(scroll, "Extra armour", armor > 0 and ("+" .. armor) or "None", armor > 0 and C.Body or C.Faint)
    UI.Line(scroll, "Salary", UI.Money(tbl.salary), C.Green)
    UI.Line(scroll, "Serverside model", function() return self:ServerText() end)

    self:BuildUpgrade(scroll)

    UI.Section(scroll, "Players", function() return self:PlayerCount() end)
    self:BuildAddRow(scroll)

    local note = Para(scroll, "Adding someone costs " .. JobCreator:FormatCurrency(JobCreator.PeopleCostAfter or 30) .. ". You can remove a player after " .. (JobCreator.InactivityDays or 30) .. " days away.", UI.Font(13), C.Muted)
    note:DockMargin(0, 0, 0, S(8))

    local box = scroll:Add("Panel")
    box:Dock(TOP)
    AutoTall(box, 0)
    self.PlayersBox = box

    self:BuildPlayers()

    local police = (tbl.jobtype or "civilian") == "police"

    local guns = {}
    for _, id in ipairs(istable(tbl.guns) and tbl.guns or {}) do
        local data = JobCreator:WepIDToData(id)
        if data then guns[#guns + 1] = data end
    end

    UI.Section(scroll, "Weapons", #guns > 0 and tostring(#guns) or nil)

    if police then
        local free = Para(scroll, "Included free: " .. table.concat(UI.IncludedPoliceItems(), ", "), UI.Font(14), C.Second)
        free:DockMargin(0, 0, 0, #guns > 0 and S(8) or 0)
    end

    if #guns > 0 then
        local grid = UI.Grid(scroll, S(200), S(56))
        for _, data in ipairs(guns) do
            UI.Tile(grid, { name = data.Name, price = data.Price, model = data.Model })
        end
    elseif not police then
        FaintLine(scroll, "None")
    end

    local extras = {}
    for _, id in ipairs(istable(tbl.extras) and tbl.extras or {}) do
        local data = JobCreator:ExtraIDToData(id)
        if data then extras[#extras + 1] = data end
    end

    UI.Section(scroll, "Abilities", #extras > 0 and tostring(#extras) or nil)

    if #extras > 0 then
        local grid = UI.Grid(scroll, S(200), S(56))
        for _, data in ipairs(extras) do
            UI.Tile(grid, { name = data.Name, price = data.Price })
        end
    else
        FaintLine(scroll, "None")
    end
end

function PANEL:BuildUpgrade(scroll)
    local S, C = UI.S, UI.C

    local box = scroll:Add("Panel")
    box:Dock(TOP)
    box:DockMargin(0, S(6), 0, 0)
    box:DockPadding(S(12), S(10), S(12), S(10))
    box:SetVisible(self.ServerState == 0 or self.ServerState == 1)
    box.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, C.Row)
    end
    AutoTall(box, S(10))
    self.UpgradeBox = box

    self:FillServerNote()
end

function PANEL:FillServerNote()
    local box = self.UpgradeBox
    if not IsValid(box) then return end

    box:Clear()

    local text
    if self.ServerState == 1 then
        text = "This model is on the server. Its hitboxes switch on after the next restart."
    elseif isstring(self.ServerReason) and self.ServerReason ~= "" then
        text = self.ServerReason
    else
        text = "This model isn't on the server, so hitboxes stay generic."
    end

    Para(box, text, UI.Font(14), UI.C.Second)
    box:InvalidateLayout()
    if IsValid(self.Scroll) then self.Scroll:InvalidateLayout() end
end

function PANEL:BuildAddRow(scroll)
    local S = UI.S
    local font = UI.Font(16)

    local row = scroll:Add("Panel")
    row:Dock(TOP)
    row:SetTall(S(40))
    row:DockMargin(0, 0, 0, S(6))

    local entry

    local pick = UI.Button(row, function()
        return self:IsFull() and "Job is full" or "Add online player"
    end, "secondary", function()
        self:PickOnline()
    end)
    pick:Dock(LEFT)
    pick:SetWide(math.max(UI.TextW("Add online player", font), UI.TextW("Job is full", font)) + S(36))
    pick.Think = function(s)
        local want = self:IsFull() and "disabled" or "secondary"
        if s.Kind ~= want then s:SetKind(want) end
    end

    local add = UI.Button(row, "Add", "secondary", function()
        if IsValid(entry) then self:TryAdd(entry:GetText()) end
    end)
    add:Dock(RIGHT)
    add:SetWide(S(90))
    add.Think = function(s)
        local want = (self:IsFull() or self.AddBusy) and "disabled" or "secondary"
        if s.Kind ~= want then s:SetKind(want) end
    end

    local long = "SteamID64 of an offline player"

    entry = UI.Entry(row, long, nil, function(text)
        self:TryAdd(text)
    end)
    entry:Dock(FILL)
    entry:DockMargin(S(8), 0, S(8), 0)
    entry.PerformLayout = function(s, w, h)
        local want = UI.TextW(long, UI.Font(15)) <= w - S(24) and long or "SteamID64"
        if s:GetPlaceholder() ~= want then s:SetPlaceholder(want) end
    end
    self.AddEntry = entry

    row.Think = function(s)
        local full = self:IsFull()
        if s.Full == full then return end

        s.Full = full
        entry.textentry:SetEnabled(not full)
        entry:SetAlpha(full and 110 or 255)
    end
end

function PANEL:BuildPlayers()
    local box = self.PlayersBox
    if not IsValid(box) or not self.tbl then return end

    box:Clear()
    self.OwnerUI = {}

    local owners = istable(self.tbl.owners) and self.tbl.owners or {}

    if #owners == 0 then
        UI.Empty(box, "Only you can use this job", "Add up to " .. JobCreator.MaxPeople .. " players who can use it too", UI.S(64))
    end

    for i, raw in ipairs(owners) do
        local sid = tostring(raw)
        local owner = self:OwnerRow(box, sid)

        if not self.PlayersShown and IsValid(owner.row) then
            owner.row:SetAlpha(0)
            owner.row:AlphaTo(255, 0.18, 0.03 * (i - 1))
        end

        self.OwnerUI[sid] = self.OwnerUI[sid] or {}
        table.insert(self.OwnerUI[sid], owner)

        if IsSteamID64(sid) then
            local cached = loginCache[sid]
            if cached and cached.expires > RealTime() then
                ApplyLoginInfo(owner, cached.showRemove, cached.lastJoin)
            elseif not self.Requested[sid] then
                self:RequestLoginInfo(sid)
            end
        end
    end

    self.PlayersShown = true
    box:InvalidateLayout()
end

function PANEL:RequestLoginInfo(sid)
    local request = self.Requested[sid] or { attempts = 0 }
    request.attempts = request.attempts + 1
    request.next = RealTime() + 4
    self.Requested[sid] = request
    net.Start("JobCreator:RequestLastLoginInfo")
    net.WriteString(sid)
    net.SendToServer()
end

function PANEL:OwnerRow(parent, sid)
    local S, C = UI.S, UI.C
    local valid = IsSteamID64(sid)
    local online = valid and player.GetBySteamID64(sid) or nil

    local row = parent:Add("Panel")
    row:Dock(TOP)
    row:SetTall(S(48))
    row:DockMargin(0, 0, 0, S(6))
    row:DockPadding(S(8), S(9), S(10), S(9))
    row.Name = IsValid(online) and online:Nick() or nameCache[sid]

    if not valid then
        row.Note, row.NoteCol = "Invalid entry", C.Red
    else
        row.Note, row.Checking = "Checking activity", true
    end

    local av
    if valid then
        av = vgui.Create("XeninUI.Avatar", row)
        av:SetMouseInputEnabled(false)
        av:SetVertices(30)

        if IsValid(av.avatar) then
            av.avatar:SetMouseInputEnabled(false)

            if IsValid(online) then
                av:SetPlayer(online, 64)
            else
                av.avatar:SetSteamID(sid, 64)
            end
        end
    end

    local btn = UI.Button(row, "Remove", valid and "disabled" or "raised", function()
        self:ConfirmRemove(sid, row.Name)
    end)
    btn:Dock(RIGHT)
    btn:FitWidth(S(28))
    UI.Tooltip(btn, valid and ("Checking whether this player has been away for " .. (JobCreator.InactivityDays or 30) .. " days") or "Remove this invalid entry")

    row.PerformLayout = function(s, w, h)
        if not IsValid(av) then return end

        local size = S(32)
        av:SetPos(S(8), math.floor((h - size) / 2))
        av:SetSize(size, size)
    end

    row.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, C.Row)

        local x = IsValid(av) and S(52) or S(12)
        local right = btn:IsVisible() and (btn:GetX() - S(12)) or (w - S(12))
        local nf, nameFont = UI.Font(13), UI.Font(15)

        local note, noteCol = s.Note, s.NoteCol or C.Muted
        if s.Checking then
            noteCol = ColorAlpha(C.Faint, 140 + 115 * math.abs(math.sin(RealTime() * 2.4)))
        end

        local inline = false
        if note then
            if s.NoteKey ~= note then
                s.NoteKey, s.NoteW = note, UI.TextW(note, nf)
            end

            if right - x - s.NoteW - S(12) >= S(150) then
                draw.SimpleText(note, nf, right, h / 2, noteCol, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
                right = right - s.NoteW - S(12)
                inline = true
            end
        end

        local maxW = math.max(S(40), right - x)
        local named = s.Name and s.Name ~= ""
        local top = named and s.Name or sid
        local sub, subCol = named and sid or nil, C.Faint

        if note and not inline then
            sub, subCol = note, noteCol
        end

        if sub then
            draw.SimpleText(UI.Fit(top, nameFont, maxW), nameFont, x, h / 2 - S(8), (named or valid) and C.Body or C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(UI.Fit(sub, nf, maxW), nf, x, h / 2 + S(9), subCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(UI.Fit(top, nameFont, maxW), nameFont, x, h / 2, valid and C.Body or C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    if valid and not row.Name then
        steamworks.RequestPlayerInfo(sid, function(name)
            if isstring(name) and name ~= "" then
                nameCache[sid] = name
            end

            if IsValid(row) and nameCache[sid] then
                row.Name = nameCache[sid]
            end
        end)
    end

    return { row = row, button = btn, steamID = sid }
end

function PANEL:JobName()
    local tbl = self.tbl

    return tbl and tostring(tbl.name or "") or ""
end

function PANEL:SubText()
    local tbl = self.tbl
    if not tbl then return end

    local police = (tbl.jobtype or "civilian") == "police"

    return (police and "Police job" or "Civilian job") .. ", " .. self:PlayerCount() .. " players"
end

function PANEL:PlayerCount()
    local owners = self.tbl and self.tbl.owners

    return #(istable(owners) and owners or {}) .. " of " .. JobCreator.MaxPeople
end

function PANEL:IsFull()
    local owners = self.tbl and self.tbl.owners

    return #(istable(owners) and owners or {}) >= JobCreator.MaxPeople
end

function PANEL:ServerText()
    local C = UI.C
    local state = self.ServerState

    if state == 2 then return "Yes", C.Green end
    if state == 1 then return "After restart", C.Accent end
    if state == 0 then return "No", C.Body end
    if state == -1 then return "Unknown", C.Faint end

    return "Checking", C.Muted
end

function PANEL:SetServerState(state)
    self.ServerState = state

    local box = self.UpgradeBox
    if not IsValid(box) then return end

    self:FillServerNote()

    local show = state == 0 or state == 1
    if box:IsVisible() == show then return end

    box:SetVisible(show)
    if show then
        box:SetAlpha(0)
        box:AlphaTo(255, 0.22, 0)
    end
    self.Scroll:GetCanvas():InvalidateLayout()
    self.Scroll:InvalidateLayout()
end

function PANEL:SendModelCheck()
    local path = self.CheckPath
    if not isstring(path) or path == "" then return end

    net.Start("JobCreator:CheckModelExists")
    net.WriteString(path)
    net.SendToServer()
end

function PANEL:ReenableBusy()
    return RealTime() < (self.ReenableUntil or 0)
end

function PANEL:Reenable()
    local tbl = self.tbl
    if not tbl or not tbl.id or self:ReenableBusy() then return end

    self.ReenableUntil = RealTime() + 5

    net.Start("JobCreator:Re-EnableTimeOut")
    net.WriteString(tbl.id)
    net.SendToServer()
end

function PANEL:PickOnline()
    local tbl = self.tbl
    if not tbl or self:IsFull() then return end

    local taken = {}
    for _, sid in ipairs(istable(tbl.owners) and tbl.owners or {}) do
        taken[tostring(sid)] = true
    end
    taken[tostring(tbl.ownersteamid or "")] = true

    local me = LocalPlayer()
    local list = {}

    for _, ply in ipairs(player.GetHumans()) do
        if ply ~= me and not ply:IsBot() then
            local sid = ply:SteamID64()

            if sid and not taken[sid] then
                list[#list + 1] = { name = ply:Nick(), steam64 = sid }
            end
        end
    end

    UI.PickPlayer("Add a player", nil, list, "Add", function(steam64, entry)
        if IsValid(self) then
            self:TryAdd(steam64, entry and entry.name)
        end
    end)
end

function PANEL:TryAdd(text, knownName)
    local tbl = self.tbl
    if not tbl or not tbl.id or self.AddBusy then return end

    local owners = istable(tbl.owners) and tbl.owners or {}

    if #owners >= JobCreator.MaxPeople then
        Notify("This job already has the maximum of " .. JobCreator.MaxPeople .. " players.")
        return
    end

    local id = string.match(tostring(text or ""), "%f[%d]7656119%d%d%d%d%d%d%d%d%d%d%f[%D]")
    if not id then
        Notify("That SteamID64 is not valid.")
        return
    end

    local me = LocalPlayer()
    if (IsValid(me) and id == me:SteamID64()) or id == tostring(tbl.ownersteamid or "") then
        Notify("You cannot add yourself to your own job.")
        return
    end

    for _, sid in ipairs(owners) do
        if tostring(sid) == id then
            Notify("That player is already on this job.")
            return
        end
    end

    local cost = JobCreator.PeopleCostAfter or 30
    if UI.Credits() < cost then
        Notify("Adding a player costs " .. JobCreator:FormatCurrency(cost) .. ", you have " .. JobCreator:FormatCurrency(UI.Credits()) .. ".")
        return
    end

    if isstring(knownName) and knownName ~= "" then
        self:ConfirmAdd(id, knownName)
        return
    end

    local online = player.GetBySteamID64(id)
    if IsValid(online) then
        self:ConfirmAdd(id, online:Nick())
        return
    end

    local req = {}
    self.AddBusy = req

    local function Done(name)
        if req.done then return end
        req.done = true

        if not IsValid(self) then return end
        if self.AddBusy == req then self.AddBusy = nil end

        self:ConfirmAdd(id, (isstring(name) and name ~= "") and name or id)
    end

    steamworks.RequestPlayerInfo(id, Done)
    timer.Simple(4, function() Done() end)
end

function PANEL:ConfirmAdd(id, name)
    local tbl = self.tbl
    if not tbl or not tbl.id then return end

    local jobId = tbl.id
    local cost = JobCreator:FormatCurrency(JobCreator.PeopleCostAfter or 30)
    local days = JobCreator.InactivityDays or 30

    UI.Confirm("Add player", "Add " .. name .. " to " .. self:JobName() .. " for " .. cost .. "? You can only remove them after " .. days .. " days away.", "Add for " .. cost, "confirm", function()
        net.Start("JobCreator:AddPlayer")
        net.WriteString(id)
        net.WriteString(jobId)
        net.SendToServer()

        if IsValid(self) and IsValid(self.AddEntry) then
            self.AddEntry:SetText("")
        end
    end)
end

function PANEL:ConfirmRemove(sid, name)
    local tbl = self.tbl
    if not tbl or not tbl.id then return end

    local jobId = tbl.id

    UI.Confirm("Remove player", "Remove " .. ((isstring(name) and name ~= "") and name or sid) .. " from " .. self:JobName() .. "? This cannot be undone.", "Remove", "danger", function()
        net.Start("JobCreator:RemoveUser")
        net.WriteString(jobId)
        net.WriteString(sid)
        net.SendToServer()
    end)
end

function PANEL:GoHome()
    local main = UI.Main(self)
    if IsValid(main) then main:SetPanel("JobCreator:MainPanel") end
end

function PANEL:BeginEdit()
    local tbl = self.tbl
    if not tbl or not tbl.id then return end

    local main = UI.Main(self)
    if not IsValid(main) then return end

    local police = (tbl.jobtype or "civilian") == "police"
    local col = istable(tbl.color) and tbl.color or {}
    local health = tonumber(tbl.health) or 0
    local armor = tonumber(tbl.armor) or 0

    local people = {}
    for _, sid in ipairs(istable(tbl.owners) and tbl.owners or {}) do
        people[#people + 1] = tostring(sid)
    end

    local job = {
        ActualModels = table.Copy(istable(tbl.actualmodels) and tbl.actualmodels or {}),
        Weapons = {},
        Extras = {},
        People = people,
        Color = Color(col.r or 255, col.g or 255, col.b or 255),
        Model = tbl.model,
        Name = tbl.name,
        Description = tbl.description or "",
        Salary = tonumber(tbl.salary) or 0,
        ExtraHealth = health,
        ExtraArmor = armor,
        Health = health,
        Armor = armor,
        JobType = tbl.jobtype or "civilian",
    }

    for _, v in ipairs(istable(tbl.extras) and tbl.extras or {}) do
        job.Extras[v] = true
    end

    for _, v in ipairs(istable(tbl.guns) and tbl.guns or {}) do
        job.Weapons[JobCreator:NormalizeWepID(v, police)] = true
    end

    JobCreator.CurrentJob = job
    JobCreator.Editing = tbl

    main:SetPanel("JobCreator:CreateJob")
end

function PANEL:Think()
    local now = RealTime()
    if now < (self.NextPoll or 0) then return end
    self.NextPoll = now + 0.25

    local tbl = self.tbl
    if not tbl then return end

    for sid, owners in pairs(self.OwnerUI or {}) do
        if not IsSteamID64(sid) then continue end
        local cached = loginCache[sid]
        local request = self.Requested[sid]
        if cached and cached.expires > now then continue end
        if not request then
            for _, owner in ipairs(owners) do
                if IsValid(owner.button) then owner.button:SetKind("disabled") end
                if IsValid(owner.row) then
                    owner.row.Note, owner.row.NoteCol, owner.row.Checking = "Checking activity", nil, true
                end
            end
            self:RequestLoginInfo(sid)
        elseif now >= request.next and request.attempts < 3 then
            self:RequestLoginInfo(sid)
        elseif now >= request.next then
            for _, owner in ipairs(owners) do
                if IsValid(owner.row) and owner.row.Checking then
                    owner.row.Note, owner.row.NoteCol, owner.row.Checking = "Could not check activity, reopen to retry", UI.C.Faint, nil
                end
            end
        end
    end

    local fresh = OwnedJob(tbl.id)
    if fresh and fresh ~= tbl then
        self:SetData(fresh)
        return
    end

    if self.ServerState == nil and self.CheckAt then
        local age = now - self.CheckAt

        if age >= 5 then
            self:SetServerState(-1)
        elseif age >= 2 and not self.CheckResent then
            self.CheckResent = true
            self:SendModelCheck()
        end
    end
end

vgui.Register("JobCreator:Inspect", PANEL, "EditablePanel")

