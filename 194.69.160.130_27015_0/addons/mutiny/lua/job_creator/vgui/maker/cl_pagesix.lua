-- oink.industries
-- lua source: addons/mutiny/lua/job_creator/vgui/maker/cl_pagesix.lua
local UI = JobCreator.UI

local matSheenR = Material("vgui/gradient-r")
local matSheenL = Material("vgui/gradient-l")

local function List(v)
    if istable(v) then return v end
    if isstring(v) and v ~= "" then return util.JSONToTable(v) or {} end

    return {}
end

local function MB(n)
    return tostring(math.Round(tonumber(n) or 0, 1))
end

local function Credits(n)
    return JobCreator:FormatCurrency(n)
end

local function Signed(n)
    return (n < 0 and "-" or "") .. JobCreator:FormatCurrency(math.abs(n))
end

local function ChangeText(n)
    local C = UI.C

    if n > 0 then return "+" .. JobCreator:FormatCurrency(n), C.Credits end
    if n < 0 then return "Refund " .. JobCreator:FormatCurrency(-n), C.Green end

    return "Free", C.Muted
end

local function SameColor(a, b)
    if not istable(a) or not istable(b) then return false end

    return (tonumber(a.r) or 0) == (tonumber(b.r) or 0) and (tonumber(a.g) or 0) == (tonumber(b.g) or 0) and (tonumber(a.b) or 0) == (tonumber(b.b) or 0)
end

local function SameList(a, b)
    a, b = List(a), List(b)
    if #a ~= #b then return false end

    for i = 1, #a do
        if a[i] ~= b[i] then return false end
    end

    return true
end

local function ByName(x, y)
    return tostring(x.Name or "") < tostring(y.Name or "")
end

local function ItemChanges(out, oldList, newSet, lookup)
    newSet = newSet or {}

    local oldSet = {}
    for _, id in pairs(List(oldList)) do
        if id then oldSet[id] = true end
    end

    local added, removed = {}, {}

    for id, on in pairs(newSet) do
        if on and not oldSet[id] then
            local data = lookup(id)
            if data then added[#added + 1] = data end
        end
    end

    for id in pairs(oldSet) do
        if not newSet[id] then
            local data = lookup(id)
            if data then removed[#removed + 1] = data end
        end
    end

    table.sort(added, ByName)
    table.sort(removed, ByName)

    local paired = {}

    for _, data in ipairs(added) do
        local match

        for j, old in ipairs(removed) do
            if not paired[j] and old.Name == data.Name then
                match = j
                break
            end
        end

        if match then
            paired[match] = true

            local diff = (tonumber(data.Price) or 0) - (tonumber(removed[match].Price) or 0)
            if diff ~= 0 then
                out[#out + 1] = { "Updated " .. tostring(data.Name), diff }
            end
        else
            out[#out + 1] = { "Added " .. tostring(data.Name), tonumber(data.Price) or 0 }
        end
    end

    for j, data in ipairs(removed) do
        if not paired[j] then
            out[#out + 1] = { "Removed " .. tostring(data.Name), -(tonumber(data.Price) or 0) }
        end
    end
end

local function Changes(old, new)
    local out = {}

    local oldSalary, newSalary = tonumber(old.salary) or 0, tonumber(new.Salary) or 0
    if oldSalary ~= newSalary then
        out[#out + 1] = { "Salary " .. UI.Money(oldSalary) .. " to " .. UI.Money(newSalary), (newSalary - oldSalary) * (JobCreator.PricePerSalary or 0) }
    end

    local oldHealth, newHealth = tonumber(old.health) or 0, tonumber(new.ExtraHealth) or 0
    if oldHealth ~= newHealth then
        out[#out + 1] = { "Extra health " .. oldHealth .. " to " .. newHealth, (newHealth - oldHealth) * (JobCreator.PricePerHealth or 0) }
    end

    local oldArmor, newArmor = tonumber(old.armor) or 0, tonumber(new.ExtraArmor) or 0
    if oldArmor ~= newArmor then
        out[#out + 1] = { "Extra armour " .. oldArmor .. " to " .. newArmor, (newArmor - oldArmor) * (JobCreator.PricePerArmor or 0) }
    end

    if old.model ~= new.Model then
        local label = new.ModelMB and ("New workshop model (" .. MB(new.ModelMB) .. " MB)") or "New workshop model"
        out[#out + 1] = { label, JobCreator:CalculateModelPrice(new.ModelMB) }
    elseif not SameList(old.actualmodels, new.ActualModels) then
        out[#out + 1] = { "Playermodels updated", 0 }
    end

    ItemChanges(out, old.guns, new.Weapons, function(id)
        return JobCreator:WepIDToData(id)
    end)

    ItemChanges(out, old.extras, new.Extras, function(id)
        return JobCreator:ExtraIDToData(id)
    end)

    if tostring(old.name or "") ~= tostring(new.Name or "") then
        out[#out + 1] = { "Name changed", 0 }
    end

    if tostring(old.description or "") ~= tostring(new.Description or "") then
        out[#out + 1] = { "Description changed", 0 }
    end

    if not SameColor(old.color, new.Color) then
        out[#out + 1] = { "Colour changed", 0 }
    end

    return out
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

local function Note(scroll, text, col)
    local row = vgui.Create("Panel")
    scroll:AddItem(row)
    row:Dock(TOP)
    row:SetTall(UI.S(26))
    row:SetMouseInputEnabled(false)

    row.Paint = function(s, w, h)
        local font = UI.Font(14)
        draw.SimpleText(UI.Fit(text, font, w - UI.S(4)), font, UI.S(2), h / 2, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    return row
end

local function KeyLine(scroll, label, value)
    local row = vgui.Create("Panel")
    scroll:AddItem(row)
    row:Dock(TOP)
    row:SetTall(UI.S(26))
    row:SetMouseInputEnabled(false)

    row.Paint = function(s, w, h)
        local S, C = UI.S, UI.C
        local font = UI.Font(17)
        local v, vc = value()
        v = tostring(v or "")

        local vw = UI.TextW(v, font)
        draw.SimpleText(v, font, w - S(2), h / 2, vc or C.Credits, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        draw.SimpleText(UI.Fit(label, font, math.max(S(20), w - vw - S(16))), font, S(2), h / 2, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    return row
end

local function Cascade(scroll)
    local delay = 0.08

    for _, child in ipairs(scroll:GetCanvas():GetChildren()) do
        child:SetAlpha(0)
        child:AlphaTo(255, 0.2, delay)
        delay = math.min(delay + 0.025, 0.4)
    end
end

local PANEL = {}

PANEL.UIVersion = 2026120301

function PANEL:Init()
    local S = UI.S
    local job = JobCreator.CurrentJob
    job.ActualModels = job.ActualModels or {}
    job.Weapons = job.Weapons or {}
    job.Extras = job.Extras or {}
    job.People = job.People or {}

    local wiz = UI.Wizard(self)
    self.AdminID = wiz and wiz.AdminID or nil
    self.Editing = self.AdminID == nil and istable(JobCreator.Editing)
    self.Price = JobCreator:FindPrice(job, JobCreator.Editing) or 0

    if self.Editing then
        self.ChangeList = Changes(JobCreator.Editing, job)
        self.Changed = #self.ChangeList > 0
    end

    local receipt = UI.Card(self)
    receipt:Dock(RIGHT)
    receipt:SetWide(S(320))
    receipt:DockMargin(S(10), 0, 0, 0)

    local summary = UI.Card(self)
    summary:Dock(FILL)

    self:BuildSummary(summary)

    local scroll = UI.Scroll(receipt)

    if self.AdminID then
        self:BuildAdmin(scroll)
        self:BuildCost(scroll, false)
    elseif self.Editing then
        self:BuildChanges(scroll)
    else
        self:BuildCost(scroll, true)
    end

    Cascade(scroll)
end

function PANEL:BuildSummary(card)
    local S, C, Font = UI.S, UI.C, UI.Font

    local caption = vgui.Create("Panel", card)
    caption:Dock(BOTTOM)
    caption:SetTall(S(78))
    caption:DockMargin(0, S(10), 0, 0)
    caption:SetMouseInputEnabled(false)

    caption.Paint = function(s, w, h)
        local job = JobCreator.CurrentJob
        local x = S(4)
        local name = tostring(job.Name or "")
        local nf = Font(22)

        if name == "" then
            draw.SimpleText("Unnamed job", nf, x, S(8), C.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        else
            draw.SimpleText(UI.Fit(name, nf, w - x * 2), nf, x, S(8), UI.Readable(job.Color), TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end

        local py = S(46)
        local pw = UI.TypePill(x, py, job.JobType)
        local lf = Font(14)
        local lx = x + pw + S(10)
        local line = "Health " .. (JobCreator:BaseHealth(job.JobType) + (tonumber(job.ExtraHealth) or 0)) .. ", armour " .. (tonumber(job.ExtraArmor) or 0) .. ", salary " .. UI.Money(job.Salary)

        draw.SimpleText(UI.Fit(line, lf, math.max(S(40), w - lx - x)), lf, lx, py + S(10), C.Second, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local stage = UI.Stage(card)
    stage:Dock(FILL)
    self.Stage = stage

    local job = JobCreator.CurrentJob
    local mdl = (job.ActualModels or {})[1]

    if tostring(job.Model or "") ~= "" and mdl then
        stage:SetModel(mdl, {
            workshop = string.match(tostring(job.Model or ""), "^%s*(%d+)"),
            ambient = 8,
            fxColor = UI.Readable(job.Color),
        })
    else
        stage:SetEmpty("No model loaded", "Add one on the Model step")
    end
end

function PANEL:BuildAdmin(scroll)
    local S, C = UI.S, UI.C
    local id = tostring(self.AdminID)

    UI.Section(scroll, "Admin", function()
        if JobCreator.CurrentJob.IsDisabled then return "Disabled", C.Red end

        return "Enabled", C.Green
    end, true)

    Paragraph(scroll, function()
        local job = JobCreator.CurrentJob
        if not job.IsDisabled then return "" end

        local reason = tostring(job.DisableReason or "")

        return reason ~= "" and reason or "No reason given"
    end, 14, C.Second)

    local toggle = UI.Button(scroll, function()
        return JobCreator.CurrentJob.IsDisabled and "Enable job" or "Disable job"
    end, JobCreator.CurrentJob.IsDisabled and "secondary" or "danger", function()
        self:ToggleDisabled(id)
    end)
    toggle:Dock(TOP)
    toggle:SetTall(S(36))
    toggle:DockMargin(0, S(8), 0, 0)

    toggle.Think = function(s)
        local want = JobCreator.CurrentJob.IsDisabled and "secondary" or "danger"
        if s.Kind ~= want then s:SetKind(want) end
    end
end

function PANEL:ToggleDisabled(id)
    local job = JobCreator.CurrentJob

    if job.IsDisabled then
        job.IsDisabled = false
        job.DisableReason = ""

        net.Start("JobCreator:Disable")
        net.WriteString(id)
        net.WriteBool(false)
        net.WriteString("")
        net.SendToServer()
        return
    end

    UI.Prompt("Disable job", "The owner and their players see this reason when they try the job. It is logged with your name.", {
        placeholder = "Reason",
        confirm = "Disable",
        kind = "danger",
        maxLen = 200,
        validate = function(v)
            if v == "" then return false, "Type a reason" end
            return true
        end,
    }, function(reason)
        local cur = JobCreator.CurrentJob
        cur.IsDisabled = true
        cur.DisableReason = reason

        net.Start("JobCreator:Disable")
        net.WriteString(id)
        net.WriteBool(true)
        net.WriteString(reason or "")
        net.SendToServer()
    end)
end

function PANEL:BuildCost(scroll, balance)
    local C = UI.C
    local job = JobCreator.CurrentJob
    local isPolice = job.JobType == "police"

    UI.Section(scroll, "Cost", nil, self.AdminID == nil)
    UI.Line(scroll, "Base job", Credits(JobCreator.BaseJobCost or 0))

    if tostring(job.Model or "") ~= "" and #(job.ActualModels or {}) > 0 then
        local price = JobCreator:CalculateModelPrice(job.ModelMB)
        local label = job.ModelMB and ("Workshop model (" .. MB(job.ModelMB) .. " MB)") or "Workshop model"

        if price > 0 then
            UI.Line(scroll, label, Credits(price))
        else
            UI.Line(scroll, label, "Free", C.Muted)
        end
    else
        UI.Line(scroll, "Workshop model", "Not loaded", C.Faint)
    end

    local health = tonumber(job.ExtraHealth) or 0
    if health > 0 then
        UI.Line(scroll, "Extra health (+" .. health .. ")", Credits(health * (JobCreator.PricePerHealth or 0)))
    end

    local armor = tonumber(job.ExtraArmor) or 0
    if armor > 0 then
        UI.Line(scroll, "Extra armour (+" .. armor .. ")", Credits(armor * (JobCreator.PricePerArmor or 0)))
    end

    local salary = tonumber(job.Salary) or 0
    if (JobCreator.PricePerSalary or 0) > 0 and salary > 0 then
        UI.Line(scroll, "Salary", Credits(salary * JobCreator.PricePerSalary))
    end

    local added = #(job.People or {})
    if added > 0 and (JobCreator.PeopleMultiplier or 0) <= 0 then
        UI.Line(scroll, "Players (" .. added .. ")", "Free", C.Muted)
    end

    local weapons = {}
    for id, on in pairs(job.Weapons or {}) do
        if on then
            local data = JobCreator:WepIDToData(id)
            if data then weapons[#weapons + 1] = data end
        end
    end
    table.sort(weapons, ByName)

    if #weapons > 0 then
        UI.Section(scroll, "Weapons", #weapons)

        for _, data in ipairs(weapons) do
            UI.Line(scroll, tostring(data.Name), Credits(tonumber(data.Price) or 0))
        end
    end

    local extras = {}
    for _, extra in ipairs(JobCreator.ExtraButtons or {}) do
        if (job.Extras or {})[extra.ID] then
            local allowed
            if isPolice then
                allowed = extra.PoliceOnly or extra.BothJobs
            else
                allowed = not extra.PoliceOnly
            end

            if allowed then extras[#extras + 1] = extra end
        end
    end

    if #extras > 0 then
        UI.Section(scroll, "Abilities", #extras)

        for _, extra in ipairs(extras) do
            UI.Line(scroll, tostring(extra.Name), Credits(tonumber(extra.Price) or 0))
        end
    end

    local people = #(job.People or {})
    if (JobCreator.PeopleMultiplier or 0) > 0 and people > 0 then
        local solo = table.Copy(job)
        solo.People = {}

        UI.Section(scroll, "Players", people)
        UI.Line(scroll, "Players (" .. people .. ")", Credits(math.max(0, self.Price - (JobCreator:FindPrice(solo) or 0))))
    end

    if not balance then return end

    UI.Section(scroll, "Balance")

    UI.Line(scroll, "Your credits", function()
        return Credits(UI.Credits())
    end)

    KeyLine(scroll, "Total", function()
        return Credits(self.Price), C.Credits
    end)

    UI.Line(scroll, "After this", function()
        local left = UI.Credits() - self.Price

        return Signed(left), left >= 0 and C.Green or C.Red
    end)
end

function PANEL:BuildChanges(scroll)
    local S, C = UI.S, UI.C

    UI.Section(scroll, "Changes", nil, true)

    if #self.ChangeList == 0 then
        Note(scroll, "No changes yet", C.Faint)
    else
        for _, change in ipairs(self.ChangeList) do
            local text, col = ChangeText(change[2])
            UI.Line(scroll, change[1], text, col)
        end
    end

    UI.Section(scroll, "Balance")

    UI.Line(scroll, "Your credits", function()
        return Credits(UI.Credits())
    end)

    KeyLine(scroll, "Change", function()
        return ChangeText(self.Price)
    end)

    UI.Line(scroll, "After this", function()
        local left = UI.Credits() - self.Price

        return Signed(left), left >= 0 and C.Green or C.Red
    end)

    local notes = "Saving moves everyone on this job back to Citizen."
    local ply = LocalPlayer()
    local group = IsValid(ply) and ply:GetUserGroup() or ""

    if not (JobCreator.EditCooldownImmune or {})[group] then
        notes = notes .. " You can edit it again after " .. (JobCreator.EditCooldown or 30) .. " minutes."
    end

    local block = Paragraph(scroll, notes, 13, C.Muted)
    block:DockMargin(0, S(10), 0, 0)
end

function PANEL:GetCTA()
    if self._processing then return "Processing...", "disabled" end

    local job = JobCreator.CurrentJob
    local name = tostring(job.Name or "")
    local len = string.len(name)
    local minLen, maxLen = JobCreator.MinCharacterName, JobCreator.MaxCharacterName

    if len < minLen or len > maxLen then
        return "Name needs " .. minLen .. " to " .. maxLen .. " characters", "disabled"
    end

    if job.NameTaken and job.NameTaken == name then
        return "That name is taken", "disabled"
    end

    if tostring(job.Model or "") == "" or #(job.ActualModels or {}) == 0 then
        return "Load a workshop model first", "disabled"
    end

    if self.AdminID then return "Save job", "confirm" end

    if self.Editing and not self.Changed then
        return "No changes to save", "disabled"
    end

    local price = self.Price or 0
    local credits = UI.Credits()

    if price > 0 and credits < price then
        return Credits(price - credits) .. " short", "disabled"
    end

    return self.Editing and "Save changes" or "Create job", "confirm"
end

function PANEL:PaintCTA(btn, w, h)
    local S, Font = UI.S, UI.Font
    local now = RealTime()
    local r = S(6)
    local flash = self.FlashAt and math.max(0, 1 - (now - self.FlashAt) / 0.35) or 0
    local confirm = UI.Kinds.confirm

    if self._processing then
        draw.RoundedBox(r, 0, 0, w, h, confirm[1])

        if flash > 0 then
            draw.RoundedBox(r, 0, 0, w, h, ColorAlpha(color_white, 80 * flash))
        end

        local pulse = math.sin(now * 4) * 0.5 + 0.5
        local font = h < S(34) and Font(14) or Font(16)
        draw.SimpleText("Processing...", font, w / 2, h / 2, ColorAlpha(confirm[3], 110 + 145 * pulse), TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

        return true
    end

    if btn.Kind == "confirm" then
        local band = math.max(S(60), math.floor(w * 0.16))
        local x = (now * S(140)) % (w + band * 3) - band

        XeninUI:Mask(function()
            XeninUI:DrawRoundedBox(r, 0, 0, w, h, color_white)
        end, function()
            surface.SetDrawColor(255, 255, 255, 22)
            surface.SetMaterial(matSheenR)
            surface.DrawTexturedRect(x - band, 0, band, h)
            surface.SetMaterial(matSheenL)
            surface.DrawTexturedRect(x, 0, band, h)
        end)
    end

    if flash > 0 then
        draw.RoundedBox(r, 0, 0, w, h, ColorAlpha(color_white, 80 * flash))
    end
end

function PANEL:DoCTA()
    self.Price = JobCreator:FindPrice(JobCreator.CurrentJob, JobCreator.Editing) or 0

    local _, kind = self:GetCTA()
    if kind == "disabled" then return end

    local job = JobCreator.CurrentJob
    job.Weapons = job.Weapons or {}
    job.Extras = job.Extras or {}
    job.People = job.People or {}
    job.ActualModels = job.ActualModels or {}

    for k, v in pairs(job.Weapons) do
        if not v then job.Weapons[k] = nil end
    end

    for k, v in pairs(job.Extras) do
        if not v then job.Extras[k] = nil end
    end

    self._processing = true
    self.FlashAt = RealTime()
    JobCreator._activePurchaseButton = self

    timer.Create("JobCreator:ProcessingTimeout", 20, 1, function()
        if IsValid(self) then self._processing = false end
    end)

    local isPolice = JobCreator.CurrentJob.JobType == "police"
    local maxWeps = isPolice and JobCreator.MaxPoliceWeapons or JobCreator.MaxWeapons

    if self.AdminID then
        net.Start("JobCreator:AdminEditJob")
        net.WriteString(tostring(self.AdminID))
        net.WriteString(JobCreator.CurrentJob.ownersteamid)
        net.WriteString(JobCreator.CurrentJob.JobType or "civilian")
    else
        net.Start("JobCreator:PurchaseJob")
        net.WriteString(JobCreator.Editing and (JobCreator.Editing.id or "") or "")
        net.WriteString(JobCreator.CurrentJob.JobType or "civilian")
    end

    net.WriteString(JobCreator.CurrentJob.Name or "")
    net.WriteString(JobCreator.CurrentJob.Description or "")
    net.WriteString(JobCreator.CurrentJob.Model or "")
    net.WriteColor(JobCreator.CurrentJob.Color or color_white)
    net.WriteUInt(JobCreator.CurrentJob.ExtraHealth or 0, 32)
    net.WriteUInt(JobCreator.CurrentJob.ExtraArmor or 0, 32)
    net.WriteUInt(JobCreator.CurrentJob.Salary or 0, 32)
    net.WriteUInt(math.min(maxWeps, table.Count(JobCreator.CurrentJob.Weapons)), 32)
    if table.Count(JobCreator.CurrentJob.Weapons) > 0 then
        local count = 0
        for k, v in pairs(JobCreator.CurrentJob.Weapons) do
            count = count + 1
            net.WriteString(k)
            if count == maxWeps then break end
        end
    end

    net.WriteUInt(math.min(table.Count(JobCreator.CurrentJob.Extras), #JobCreator.ExtraButtons), 32)
    if table.Count(JobCreator.CurrentJob.Extras) > 0 then
        local count = 0
        for k, v in pairs(JobCreator.CurrentJob.Extras) do
            count = count + 1
            net.WriteString(k)
            if count == #JobCreator.ExtraButtons then break end
        end
    end

    net.WriteUInt(math.min(#JobCreator.CurrentJob.People, JobCreator.MaxPeople), 32)
    if #JobCreator.CurrentJob.People > 0 then
        local count = 0
        for k, v in ipairs(JobCreator.CurrentJob.People) do
            count = count + 1
            net.WriteString(v)
            if count == JobCreator.MaxPeople then break end
        end
    end

    net.WriteUInt(#JobCreator.CurrentJob.ActualModels, 32)
    if #JobCreator.CurrentJob.ActualModels > 0 then
        for k, v in ipairs(JobCreator.CurrentJob.ActualModels) do
            net.WriteString(v)
        end
    end
    net.SendToServer()
end

vgui.Register("JobCreator:PageSix", PANEL, "EditablePanel")

