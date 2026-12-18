-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_admin/reports/cl_reports.lua
local R = MutinyReports
local N = R.Net

local net = net
local IsValid = IsValid
local os_time = os.time

local CL = R.Client or { mine = {}, staff = false, stats = false, waiting = 0, handling = 0, offset = 0 }
R.Client = CL

local CHIP_STAFF = "mutiny_reports_queue"
local CHIP_MINE = "mutiny_reports_mine"
local AMBER = Color(240, 180, 60)
local GREEN = Color(46, 204, 113)
local SOUND = "buttons/button16.wav"
local KINDS = { [R.NOTIFY_INFO] = "info", [R.NOTIFY_GOOD] = "success", [R.NOTIFY_BAD] = "error" }

R.C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Row = Color(49, 49, 49),
    RowSel = Color(64, 64, 64),
    Well = Color(30, 30, 30),
    Accent = Color(158, 53, 210),
    Green = GREEN,
    Amber = AMBER,
    Red = Color(230, 58, 64),
    Star = Color(241, 196, 15),
    StarOff = Color(70, 70, 70),
    Hover = Color(255, 255, 255, 9),
}

local STAR = {}
for i = 0, 9 do
    local a = -math.pi / 2 + i * math.pi / 5
    local k = i % 2 == 0 and 1 or 0.45
    STAR[i + 1] = { math.cos(a) * k, math.sin(a) * k }
end
local TRI = { { x = 0, y = 0 }, { x = 0, y = 0 }, { x = 0, y = 0 } }

function R.Star(cx, cy, r, col)
    draw.NoTexture()
    surface.SetDrawColor(col.r, col.g, col.b, col.a)
    local p1, p2, p3 = TRI[1], TRI[2], TRI[3]
    p1.x, p1.y = cx, cy
    for i = 1, 10 do
        local a, b = STAR[i], STAR[i % 10 + 1]
        p2.x, p2.y = cx + a[1] * r, cy + a[2] * r
        p3.x, p3.y = cx + b[1] * r, cy + b[2] * r
        surface.DrawPoly(TRI)
    end
end

function R.Stars(x, cy, r, value, on, off)
    local step = r * 2.3
    for i = 1, 5 do
        R.Star(x + r + (i - 1) * step, cy, r, i <= value and on or off)
    end
    return step * 5 - (step - r * 2)
end

local names = R.Names or {}
R.Names = names

function R.Name(sid, cb)
    if sid == "" or sid == R.OTHER then return cb("Someone not listed") end
    local ply = player.GetBySteamID64(sid)
    if IsValid(ply) then
        names[sid] = ply:Nick()
        return cb(names[sid])
    end
    if names[sid] then return cb(names[sid]) end
    steamworks.RequestPlayerInfo(sid, function(name)
        names[sid] = name ~= "" and name or util.SteamIDFrom64(sid)
        cb(names[sid])
    end)
end

function R.Now()
    return os_time() + CL.offset
end

function R.Toast(kind, text)
    XeninUI:PushNotify(text, KINDS[kind] or "info", 5)
end

local function chip(id, text, col)
    if not MutinyEvent or not MutinyEvent.SetChip then return end
    if not text then
        MutinyEvent.RemoveChip(id)
        return
    end
    MutinyEvent.SetChip(id, { text = text, color = col, icon = "icon16/flag_red.png" })
end

local function refreshChips()
    if CL.staff and CL.waiting > 0 then
        chip(CHIP_STAFF, CL.waiting == 1 and "1 report waiting" or CL.waiting .. " reports waiting", AMBER)
    else
        chip(CHIP_STAFF)
    end

    local mine = CL.mine[1]
    if not mine then
        chip(CHIP_MINE)
    elseif mine.claimer ~= "" then
        chip(CHIP_MINE, mine.claimer .. " is handling your report", GREEN)
    else
        chip(CHIP_MINE, #CL.mine == 1 and "Your report is waiting for staff" or #CL.mine .. " reports waiting for staff", AMBER)
    end
end

local function module(id, fn)
    MutinyDelivery.Require(id, fn)
end

function R.OpenForm(prefill)
    module("reports.player", function(M) M.Form(prefill or {}) end)
end

function R.OpenMine()
    module("reports.player", function(M) M.Mine() end)
end

function R.OpenStaff(tab)
    module("reports.staff", function(M) M.Open(tab) end)
end

local function role(staff, stats)
    CL.staff, CL.stats = staff, stats
    if staff then module("reports.staff") end
    refreshChips()
end

net.Receive(N.Role, function()
    CL.offset = net.ReadUInt(32) - os_time()
    role(net.ReadBool(), net.ReadBool())
    module("reports.player")
end)

net.Receive(N.Mine, function()
    local list = {}
    for i = 1, net.ReadUInt(4) do
        list[i] = {
            id = net.ReadUInt(32),
            reported = net.ReadString(),
            reason = net.ReadUInt(8),
            created = net.ReadUInt(32),
            claimer = net.ReadString(),
            sit = net.ReadBool(),
        }
    end
    CL.mine = list
    refreshChips()
    local M = MutinyDelivery.Get("reports.player")
    if istable(M) then M.Refresh() end
end)

net.Receive(N.Notify, function()
    local kind = net.ReadUInt(2)
    R.Toast(kind, net.ReadString())
end)

net.Receive(N.Form, function()
    R.OpenForm({ comment = net.ReadString(), killer = net.ReadString(), arrester = net.ReadString() })
end)

net.Receive(N.Open, function()
    role(net.ReadBool(), net.ReadBool())
    if CL.staff then R.OpenStaff() else R.OpenMine() end
end)

net.Receive(N.Prompt, function()
    local id = net.ReadUInt(32)
    local name = net.ReadString()
    module("reports.player", function(M) M.Rate(id, name) end)
end)

net.Receive(N.Count, function()
    CL.waiting = net.ReadUInt(8)
    CL.handling = net.ReadUInt(8)
    refreshChips()
end)

net.Receive(N.Alert, function()
    local reporter = net.ReadString()
    local reported = net.ReadString()
    local reason = R.Reasons[net.ReadUInt(8)] or "Other"
    CL.waiting = net.ReadUInt(8)
    CL.handling = net.ReadUInt(8)
    MutinyChat.AddText("Reports", reporter .. " reported " .. reported .. " for " .. reason .. ". Press F11 to open the queue.")
    surface.PlaySound(SOUND)
    refreshChips()
end)

local function ready()
    net.Start(N.Ready)
    net.SendToServer()
end

if IsValid(LocalPlayer()) then ready() else hook.Add("InitPostEntity", "MutinyReports.Ready", ready) end

