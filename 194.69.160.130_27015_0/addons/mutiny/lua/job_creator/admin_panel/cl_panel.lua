-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/admin_panel/cl_panel.lua
local IsValid = IsValid
local ipairs = ipairs

local function fmtTime(t)
    t = tonumber(t) or 0
    if t == 0 then return "Unknown" end

    return os.date("%Y-%m-%d %H:%M", t)
end

local function IsSteamID64(str)
    return isstring(str) and string.match(str, "^7656119%d%d%d%d%d%d%d%d%d%d$") ~= nil
end

local function FontH(font)
    local _, h = JobCreator.UI.TextW("Ag", font)

    return h
end

local function FaintLine(parent, text)
    local UI = JobCreator.UI

    local row = parent:Add("Panel")
    row:Dock(TOP)
    row:SetTall(UI.S(26))
    row:SetMouseInputEnabled(false)
    row.Paint = function(s, w, h)
        draw.SimpleText(text, UI.Font(14), UI.S(2), h / 2, UI.C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    return row
end

local function StatusCard(parent)
    local UI = JobCreator.UI
    local S, C = UI.S, UI.C

    local status = parent:Add("Panel")
    status:Dock(TOP)
    status:DockMargin(0, 0, 0, S(10))
    status:SetTall(S(56))
    status:SetVisible(false)

    status.PerformLayout = function(s, w, h)
        s.Lines = UI.Wrap(s.Reason or "", UI.Font(14), math.max(S(40), w - S(24)))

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

    return status
end

local function TextBlock(parent, segs)
    local UI = JobCreator.UI
    local S, C = UI.S, UI.C

    local block = parent:Add("Panel")
    block:Dock(TOP)
    block:DockMargin(0, 0, 0, S(6))
    block:SetTall(S(60))

    block.PerformLayout = function(s, w, h)
        if w <= S(60) then return end

        local pad = S(12)
        local inner = w - pad * 2
        local y = S(10)
        local out = {}

        for _, seg in ipairs(segs) do
            y = y + (seg.gap or 0)

            local lh = FontH(seg.font)

            if seg.right then
                local rw = UI.TextW(seg.right, seg.rfont)
                out[#out + 1] = { UI.Fit(seg.text, seg.font, math.max(S(20), inner - rw - S(12))), seg.font, seg.col, pad, y, TEXT_ALIGN_LEFT }
                out[#out + 1] = { seg.right, seg.rfont, seg.rcol, w - pad, y + math.floor((lh - FontH(seg.rfont)) / 2), TEXT_ALIGN_RIGHT }
                y = y + lh
            else
                for _, line in ipairs(UI.Wrap(seg.text, seg.font, inner)) do
                    out[#out + 1] = { line, seg.font, seg.col, pad, y, TEXT_ALIGN_LEFT }
                    y = y + lh
                end
            end
        end

        s.Out = out

        local want = y + S(10)
        if h ~= want then s:SetTall(want) end
    end

    block.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, C.Row)

        for _, o in ipairs(s.Out or {}) do
            draw.SimpleText(o[1], o[2], o[4], o[5], o[3], o[6], TEXT_ALIGN_TOP)
        end
    end

    return block
end

local function PlayerRow(parent, sid)
    local UI = JobCreator.UI
    local S, C = UI.S, UI.C

    sid = tostring(sid or "")

    local valid = IsSteamID64(sid)
    local online = valid and player.GetBySteamID64(sid) or nil

    local row = parent:Add("Panel")
    row:Dock(TOP)
    row:SetTall(S(48))
    row:DockMargin(0, 0, 0, S(6))
    row.Name = IsValid(online) and online:Nick() or nil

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

    row.PerformLayout = function(s, w, h)
        if not IsValid(av) then return end

        local size = S(32)
        av:SetPos(S(8), math.floor((h - size) / 2))
        av:SetSize(size, size)
    end

    row.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, C.Row)

        local x = IsValid(av) and S(52) or S(12)
        local right = w - S(12)
        local nameFont, idFont = UI.Font(15), UI.Font(13)

        if not valid then
            draw.SimpleText("Invalid entry", idFont, right, h / 2, C.Red, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            right = right - UI.TextW("Invalid entry", idFont) - S(12)
        end

        local maxW = math.max(S(40), right - x)

        if s.Name then
            draw.SimpleText(UI.Fit(s.Name, nameFont, maxW), nameFont, x, h / 2 - S(8), C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(UI.Fit(sid, idFont, maxW), idFont, x, h / 2 + S(9), C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        else
            draw.SimpleText(UI.Fit(sid, nameFont, maxW), nameFont, x, h / 2, valid and C.Body or C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end
    end

    if valid and not row.Name then
        steamworks.RequestPlayerInfo(sid, function(name)
            if IsValid(row) and isstring(name) and name ~= "" then
                row.Name = name
            end
        end)
    end

    return row
end

local PANEL = {}

PANEL.UIVersion = 2026093001

function PANEL:Init()
    local UI = JobCreator.UI
    local S, C = UI.S, UI.C

    self.jobIDs = {}
    self.Rows = {}

    self:DockPadding(S(12), S(12), S(12), S(12))

    self.Sidebar = UI.Card(self)
    self.Sidebar:Dock(LEFT)
    self.Sidebar:SetWide(S(300))
    self.Sidebar:DockMargin(0, 0, S(10), 0)

    self.Search = UI.Entry(self.Sidebar, "Search name, job ID or owner SteamID64", function()
        if IsValid(self.Scroll) then self.Scroll.VBar:SetScroll(0) end
        self:SearchJobs()
    end)

    UI.Section(self.Sidebar, "Jobs", function() return self:CountText() end)

    self.RefreshBtn = UI.Button(self.Sidebar, "Refresh", "secondary", function()
        self:RequestJobs()
    end)
    self.RefreshBtn:Dock(BOTTOM)
    self.RefreshBtn:SetTall(S(36))
    self.RefreshBtn:DockMargin(0, S(10), 0, 0)

    self.Scroll = UI.Scroll(self.Sidebar)

    self.Empty = UI.Empty(self.Scroll, function() return self:EmptyText() end, nil, S(120))

    self.Right = self:Add("Panel")
    self.Right:Dock(FILL)
    self.Right.Paint = function(s, w, h)
        if IsValid(self.SelectPanel) then return end

        draw.SimpleText("Pick a job from the list", UI.Font(16), w / 2, h / 2, C.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    hook.Add("JobCreator:AdminReceived", self, function(s, tbl)
        if not IsValid(s) then return end
        s:SetJobs(tbl)
    end)

    hook.Add("JobCreator:AdminJobView", self, function(s, data)
        if not IsValid(s) then return end
        s:ShowJobView(data)
    end)

    hook.Add("JobCreator:AdminRefresh", self, function(s)
        if not IsValid(s) then return end
        if not s.PendingEdit then return end

        local id = s.PendingEdit
        s.PendingEdit = nil
        s.IsAdminEditing = id
        s.Right.IsAdminEditing = id
        s.OpenID = id

        if IsValid(s.SelectPanel) then s.SelectPanel:Remove() end

        s.SelectPanel = s.Right:Add("JobCreator:CreateJob")
        s.SelectPanel:Dock(FILL)
        s.SelectPanel:DockPadding(0, 0, 0, 0)
        s.SelectPanel.OnExit = function()
            if not IsValid(s) then return end

            s.IsAdminEditing = nil
            s.Right.IsAdminEditing = nil
            JobCreator.Editing = false

            if IsValid(s.SelectPanel) then
                s.SelectPanel:Remove()
                s.SelectPanel = nil
            end

            s:RequestJobs()
            s:FetchJobView(id)
        end

        JobCreator.Editing = false
    end)

    self:RequestJobs()
end

function PANEL:RequestJobs()
    net.Start("JobCreator:AdminGetJobs")
    net.SendToServer()
end

function PANEL:SetJobs(tbl)
    local jobs = {}

    for _, v in ipairs(istable(tbl) and tbl or {}) do
        jobs[#jobs + 1] = v
    end

    table.sort(jobs, function(a, b)
        return string.lower(tostring(a.name or "")) < string.lower(tostring(b.name or ""))
    end)

    self.jobIDs = jobs
    self.Loaded = true
    self:BuildList()
end

function PANEL:BuildList()
    local UI = JobCreator.UI
    local S, C = UI.S, UI.C

    for _, row in ipairs(self.Rows) do
        if IsValid(row) then row:Remove() end
    end
    self.Rows = {}

    for _, v in ipairs(self.jobIDs) do
        local id, name = tostring(v.id or ""), tostring(v.name or "")

        local row = vgui.Create("DButton")
        self.Scroll:AddItem(row)
        row:Dock(TOP)
        row:DockMargin(0, 0, 0, S(6))
        row:SetTall(S(48))
        row:SetText("")
        row.Search = string.lower(name .. " " .. id .. " " .. tostring(v.owner or ""))

        row.Paint = function(s, w, h)
            local sel = self.OpenID == id
            UI.PaintRow(s, w, h, sel)

            local maxW = w - S(24)
            local nameFont, stateFont = UI.Font(15), UI.Font(13)

            draw.SimpleText(UI.Fit(name, nameFont, maxW), nameFont, S(12), h / 2 - S(8), sel and C.Text or C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            draw.SimpleText(v.disabled and "Disabled" or "Enabled", stateFont, S(12), h / 2 + S(9), v.disabled and C.Red or C.Green, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        end

        row.DoClick = function()
            self:FetchJobView(id)
        end

        self.Rows[#self.Rows + 1] = row
    end

    self:SearchJobs()
end

function PANEL:SearchJobs()
    local search = string.lower(self.Search:GetText() or "")
    local shown = 0

    for _, row in ipairs(self.Rows) do
        if IsValid(row) then
            local match = search == "" or string.find(row.Search, search, 1, true) ~= nil
            row:SetVisible(match)
            if match then shown = shown + 1 end
        end
    end

    self.Shown = shown
    self.Empty:SetVisible(not self.Loaded or shown == 0)
    self.Scroll:GetCanvas():InvalidateLayout()
    self.Scroll:InvalidateLayout()
end

function PANEL:CountText()
    if not self.Loaded then return end

    local total = #self.jobIDs
    local shown = self.Shown or total

    if shown ~= total then
        return shown .. " of " .. total
    end

    return tostring(total)
end

function PANEL:EmptyText()
    if not self.Loaded then return "Loading jobs" end
    if #self.jobIDs == 0 then return "No custom jobs" end

    return "No jobs match"
end

function PANEL:FetchJobView(id)
    self.PendingEdit = nil
    self.OpenID = id

    net.Start("JobCreator:AdminFetchJobView")
    net.WriteString(id)
    net.SendToServer()
end

function PANEL:ShowJobView(data)
    if not istable(data) then return end
    if IsValid(self.SelectPanel) then self.SelectPanel:Remove() end

    self.IsAdminEditing = nil
    self.Right.IsAdminEditing = nil
    self.OpenID = data.id
    JobCreator.Editing = false

    self.SelectPanel = self.Right:Add("JobCreator:AdminJobView")
    self.SelectPanel:Dock(FILL)
    self.SelectPanel:SetParentPanel(self)
    self.SelectPanel:SetData(data)
end

function PANEL:BeginEdit(id, data)
    self.PendingEdit = id

    local police = (data.jobtype or "civilian") == "police"
    local col = istable(data.color) and data.color or {}
    local health = tonumber(data.health) or 0
    local armor = tonumber(data.armor) or 0

    local people = {}
    for _, sid in ipairs(istable(data.owners) and data.owners or {}) do
        people[#people + 1] = tostring(sid)
    end

    local job = {
        ActualModels = table.Copy(istable(data.actualmodels) and data.actualmodels or {}),
        Weapons = {},
        Extras = {},
        People = people,
        IsDisabled = data.disabled and true or false,
        DisableReason = data.disableReason or "",
        ownersteamid = data.ownersteamid,
        Color = Color(col.r or 255, col.g or 255, col.b or 255),
        Model = data.model,
        Name = data.name,
        Description = data.description or "",
        Salary = tonumber(data.salary) or 0,
        ExtraHealth = health,
        ExtraArmor = armor,
        Health = health,
        Armor = armor,
        JobType = data.jobtype or "civilian",
    }

    for _, v in ipairs(istable(data.extras) and data.extras or {}) do
        job.Extras[v] = true
    end

    for _, v in ipairs(istable(data.guns) and data.guns or {}) do
        job.Weapons[JobCreator:NormalizeWepID(v, police)] = true
    end

    JobCreator.CurrentJob = job

    hook.Run("JobCreator:AdminRefresh")
end

vgui.Register("JobCreator:AdminPanel", PANEL, "EditablePanel")

local VIEW = {}

VIEW.UIVersion = 2026093001

function VIEW:Init()
    local UI = JobCreator.UI

    self.Header = UI.Header(self, {
        title = function() return self.tbl and tostring(self.tbl.name or "") or "" end,
        sub = function() return self:SubText() end,
        dot = function() return self.JobColor end,
    })

    self.EditBtn = self.Header:AddButton("Edit", "confirm", function()
        self:Edit()
    end)

    self.DisableBtn = self.Header:AddButton(function()
        return (self.tbl and self.tbl.disabled) and "Enable" or "Disable"
    end, "secondary", function()
        self:ToggleDisabled()
    end)

    self.DeleteBtn = self.Header:AddButton("Delete", "danger", function()
        self:Delete()
    end)

    self.Status = StatusCard(self)

    self.Card = UI.Card(self)
    self.Card:Dock(FILL)

    self.Scroll = UI.Scroll(self.Card)
end

function VIEW:SetParentPanel(p)
    self.parentPanel = p
end

function VIEW:SubText()
    local tbl = self.tbl
    if not tbl then return end

    return tostring(tbl.id or "") .. ", " .. ((tbl.jobtype or "civilian") == "police" and "Police" or "Civilian")
end

local function RefreshSoon(view, parent, id)
    timer.Simple(0.3, function()
        if not IsValid(parent) then return end

        parent:RequestJobs()

        if IsValid(view) and parent.SelectPanel == view then
            parent:FetchJobView(id)
        end
    end)
end

function VIEW:Edit()
    if not self.tbl or not IsValid(self.parentPanel) then return end

    self.parentPanel:BeginEdit(self.tbl.id, self.tbl)
end

function VIEW:ToggleDisabled()
    local tbl = self.tbl
    if not tbl or not tbl.id then return end

    local id = tbl.id
    local parent = self.parentPanel

    if tbl.disabled then
        net.Start("JobCreator:AdminEnableJob")
        net.WriteString(id)
        net.SendToServer()

        RefreshSoon(self, parent, id)
        return
    end

    JobCreator.UI.Prompt("Disable job", "The owner and their players see this reason when they try the job. It is logged with your name.", {
        placeholder = "Reason",
        confirm = "Disable",
        kind = "danger",
        maxLen = 200,
        validate = function(v)
            if v == "" then return false, "Type a reason" end
            return true
        end,
    }, function(reason)
        net.Start("JobCreator:Disable")
        net.WriteString(id)
        net.WriteBool(true)
        net.WriteString(reason or "")
        net.SendToServer()

        RefreshSoon(self, parent, id)
    end)
end

function VIEW:Delete()
    local tbl = self.tbl
    if not tbl or not tbl.id then return end

    local id = tbl.id
    local parent = self.parentPanel

    JobCreator.UI.Confirm("Delete job", "Delete " .. tostring(tbl.name or id) .. " for good? This cannot be undone.", "Delete", "danger", function()
        net.Start("JobCreator:AdminDeleteJob")
        net.WriteString(id)
        net.SendToServer()

        local view = self

        timer.Simple(0.3, function()
            if not IsValid(parent) then return end

            parent:RequestJobs()

            if IsValid(view) and parent.SelectPanel == view then
                view:Remove()
                parent.SelectPanel = nil
                parent.OpenID = nil
            end
        end)
    end)
end

function VIEW:LogSegments(entry)
    local UI = JobCreator.UI
    local S, C = UI.S, UI.C
    local body, small = UI.Font(14), UI.Font(13)

    local segs = {
        { text = tostring(entry.plyname or "Unknown"), font = UI.Font(15), col = C.Body, right = fmtTime(entry.edittime), rfont = small, rcol = C.Muted },
        { text = tostring(entry.steamid64 or ""), font = small, col = C.Faint },
    }

    for _, ch in ipairs(istable(entry.changes) and entry.changes or {}) do
        segs[#segs + 1] = { text = tostring(ch.field or "Change"), font = body, col = C.Body, gap = S(8) }

        local before, after = tostring(ch.before or ""), tostring(ch.after or "")

        if string.sub(before, 1, 9) == "removed: " and string.sub(after, 1, 7) == "added: " then
            local removed, added = string.sub(before, 10), string.sub(after, 8)

            if removed ~= "(none)" then
                segs[#segs + 1] = { text = "Removed: " .. removed, font = body, col = C.Muted }
            end

            if added ~= "(none)" then
                segs[#segs + 1] = { text = "Added: " .. added, font = body, col = C.Body }
            end
        else
            segs[#segs + 1] = { text = "Before: " .. (before ~= "" and before or "None"), font = body, col = C.Muted }
            segs[#segs + 1] = { text = "After: " .. (after ~= "" and after or "None"), font = body, col = C.Body }
        end
    end

    return segs
end

function VIEW:SetData(tbl)
    local UI = JobCreator.UI
    local C = UI.C

    if not istable(tbl) then return end

    self.tbl = tbl

    local col = istable(tbl.color) and tbl.color or {}
    tbl.color = Color(col.r or 255, col.g or 255, col.b or 255)
    self.JobColor = tbl.color

    local reason = string.Trim(tostring(tbl.disableReason or ""))
    self.Status.Reason = reason ~= "" and reason or "No reason given"
    self.Status:SetVisible(tbl.disabled and true or false)
    self.Status:InvalidateLayout()
    self:InvalidateLayout()

    local scroll = self.Scroll
    scroll:Clear()

    local police = (tbl.jobtype or "civilian") == "police"
    local health = tonumber(tbl.health) or 0
    local armor = tonumber(tbl.armor) or 0
    local desc = string.Trim(tostring(tbl.description or ""))
    local owners = istable(tbl.owners) and tbl.owners or {}

    local ownerSid = tostring(tbl.ownersteamid or "")
    local ownerName

    if IsSteamID64(ownerSid) then
        local ply = player.GetBySteamID64(ownerSid)

        if IsValid(ply) then
            ownerName = ply:Nick()
        else
            steamworks.RequestPlayerInfo(ownerSid, function(name)
                if isstring(name) and name ~= "" then
                    ownerName = name
                end
            end)
        end
    end

    UI.Section(scroll, "Details", nil, true)
    UI.Line(scroll, "ID", tostring(tbl.id or ""))
    UI.Line(scroll, "Name", tostring(tbl.name or ""), UI.Readable(tbl.color))
    UI.Line(scroll, "Description", desc ~= "" and desc or "None", desc ~= "" and C.Body or C.Faint)
    UI.Line(scroll, "Job type", police and "Police" or "Civilian", police and C.Police or C.Civilian)
    UI.Line(scroll, "Owner", function()
        if ownerSid == "" then return "Unknown", C.Faint end

        return ownerName and (ownerName .. " (" .. ownerSid .. ")") or ownerSid
    end)
    UI.Line(scroll, "Extra health", health > 0 and ("+" .. health) or "None", health > 0 and C.Body or C.Faint)
    UI.Line(scroll, "Extra armour", armor > 0 and ("+" .. armor) or "None", armor > 0 and C.Body or C.Faint)
    UI.Line(scroll, "Salary", UI.Money(tbl.salary), C.Green)
    UI.Line(scroll, "Last used", fmtTime(tbl.lastuse))
    UI.Line(scroll, "Players", #owners .. " of " .. JobCreator.MaxPeople)

    UI.Section(scroll, "Players", #owners > 0 and tostring(#owners) or nil)

    if #owners == 0 then
        FaintLine(scroll, "None")
    end

    for _, sid in ipairs(owners) do
        PlayerRow(scroll, sid)
    end

    local logs = istable(tbl.editlog) and tbl.editlog or {}

    UI.Section(scroll, "Edit history", #logs > 0 and tostring(#logs) or nil)

    if #logs == 0 then
        FaintLine(scroll, "No edits recorded")
    end

    for _, entry in ipairs(logs) do
        TextBlock(scroll, self:LogSegments(entry))
    end
end

vgui.Register("JobCreator:AdminJobView", VIEW, "EditablePanel")

