-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_npcs/tutorial/cl_tutorial.lua
MutinyTutorial = MutinyTutorial or {}

local T = MutinyTutorial
local C = T.Config

local IsValid = IsValid
local LocalPlayer = LocalPlayer
local ipairs = ipairs
local pairs = pairs
local math = math
local string = string
local surface = surface
local draw = draw
local net = net
local RealTime = RealTime
local FrameTime = FrameTime
local Lerp = Lerp

local OP_OFFER, OP_STATE, OP_REWARD, OP_RESULT, OP_STOP = 1, 2, 3, 4, 5
local IN_READY, IN_SIGNAL, IN_ARRIVE, IN_PASS, IN_QUIT, IN_CLAIM = 1, 2, 3, 4, 5, 6

local CARD_W = 340
local ARRIVE_NEAR = 150
local SND_OBJ = "garrysmod/ui_click.wav"
local SND_STEP = "garrysmod/content_downloaded.wav"
local SND_REWARD = "ui/achievement_earned.wav"

local Col = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Red = Color(230, 58, 64),
    Money = Color(46, 204, 113),
}

local KINDS = {
    confirm = { Color(46, 204, 113), Color(60, 220, 128), Color(21, 21, 21) },
    secondary = { Color(49, 49, 49), Color(56, 56, 56), Color(220, 220, 220) },
    danger = { Color(230, 58, 64), Color(240, 74, 80), Color(21, 21, 21) },
    disabled = { Color(36, 36, 36), Color(36, 36, 36), Color(105, 105, 105) },
}

local pulseCol = Color(0, 0, 0, 0)

T.Live = T.Live or {}
local live = T.Live

local MUI = MutinyUI
local S, jf, Fit, Wrap, Num = MUI.S, MUI.Font, MUI.Fit, MUI.Wrap, MUI.Num
local BUTTON = { kinds = KINDS }

local function Warm(list)
    for _, n in ipairs(list) do jf(n) end
end

local Ease = MUI.Ease

local function Accent()
    return XeninUI.Theme.Accent
end

local function Cash(n)
    if DarkRP and DarkRP.formatMoney then return DarkRP.formatMoney(n) end
    return "$" .. string.Comma(n)
end

local function Dur(mins)
    local h = math.floor(mins / 60)
    local m = mins % 60
    if h > 0 then
        return m > 0 and (h .. "h " .. m .. "m") or (h .. "h")
    end
    return math.max(m, 1) .. "m"
end

local function Leg(x1, y1, x2, y2, t)
    local dx, dy = x2 - x1, y2 - y1
    local len = math.sqrt(dx * dx + dy * dy)
    surface.DrawTexturedRectRotated((x1 + x2) / 2, (y1 + y2) / 2, len + t * 0.5, t, -math.deg(math.atan2(dy, dx)))
end

local function Tick(cx, cy, size)
    draw.NoTexture()
    surface.SetDrawColor(255, 255, 255, 255)
    local t = math.max(2, math.Round(size * 0.13))
    local ax, ay = cx - size * 0.24, cy + size * 0.01
    local bx, by = cx - size * 0.07, cy + size * 0.18
    local ex, ey = cx + size * 0.25, cy - size * 0.17
    Leg(ax, ay, bx, by, t)
    Leg(bx, by, ex, ey, t)
end

local function SendOp(op, step, extra)
    net.Start("MutinyTutorial")
    net.WriteUInt(op, 3)
    if step then net.WriteUInt(step, 6) end
    if extra then net.WriteUInt(extra, 3) end
    net.SendToServer()
end

local function RewardText()
    local r = C.Reward
    local n = 0
    for _, c in ipairs(r.Cases or {}) do
        n = n + (c.amount or 0)
    end

    local text = "up to " .. Cash(r.Money or 0)
    if n > 0 then
        text = text .. " and, if eligible, " .. n .. (n == 1 and " case" or " cases")
    end

    return text
end

local function StepBody(step)
    local body = string.gsub(step.body or "", "{reward}", function() return RewardText() end)
    return body
end

local function Distance(units)
    if MutinyMap and MutinyMap.FormatDistance then return MutinyMap.FormatDistance(units) end
    return math.Round(units * 0.01905) .. "m"
end

local function FindPanel(spec)
    if not isstring(spec) then return end

    local class = string.match(spec, "^class:(.+)$")
    if class then
        for _, p in ipairs(vgui.GetWorldPanel():GetChildren()) do
            if IsValid(p) and (p.ClassName == class or p:GetName() == class) then return p end
        end
        return
    end

    local cur = _G
    for part in string.gmatch(spec, "[^%.]+") do
        if not istable(cur) and not ispanel(cur) then return end
        cur = cur[part]
        if cur == nil then return end
    end

    return cur
end

local function MenuOpen(spec)
    local ok, p = pcall(FindPanel, spec)
    if not ok then return false end
    if isfunction(p) then
        local ok2, res = pcall(p)
        return ok2 and res == true
    end
    return ispanel(p) and IsValid(p) and p:IsVisible()
end

local function IntroPanel()
    local intro = MutinyIntro
    local p = intro and intro.Panel
    if IsValid(p) then return p end
end

local function ClearRoute()
    local pos = live.waypoint
    live.waypoint = nil
    if not pos or not MutinyMap or not MutinyMap.GetWaypoint then return end

    local wp = MutinyMap.GetWaypoint()
    if wp and wp.pos and wp.pos:DistToSqr(pos) < 4 then
        MutinyMap.ClearWaypoint()
    end
end

local function SetRoute(pos, def)
    if not pos or not MutinyMap or not MutinyMap.SetWaypoint then return end
    MutinyMap.SetWaypoint(pos, def and def.label or "Tutorial", def and def.icon or nil)
    local wp = MutinyMap.GetWaypoint and MutinyMap.GetWaypoint()
    live.waypoint = wp and wp.pos or pos
end

local function ShouldHide()
    local ply = LocalPlayer()
    if not IsValid(ply) or not ply:Alive() then return true end
    if IntroPanel() then return true end
    if IsValid(T.RewardFrame) or IsValid(T.OfferFrame) then return true end
    if live.contextOpen or live.chatOpen then return false end
    return vgui.CursorVisible()
end

local function ObjPanel(o)
    if o.panel then return o.panel end
    local g = o.ui or o.guide
    if not g then return end
    if string.StartWith(g, "unbox_") then return "BRICKS_SERVER_UNBOXINGMENU" end
    if string.StartWith(g, "f4_") then return "F4Menu.Frame" end
    if string.StartWith(g, "dm_") then return "DupeMarket.Frame" end
end

local function CloseButton(p)
    for _, k in ipairs({ "closeBtn", "CloseButton", "CloseBtn", "btnClose" }) do
        local b = p[k]
        if ispanel(b) and IsValid(b) and b:IsVisible() then return b end
    end
end

local function PanelRect(p)
    if not IsValid(p) or not p:IsVisible() then return end

    local x, y = p:LocalToScreen(0, 0)
    local w, h = p:GetSize()
    local x2, y2 = x + w, y + h

    local par = p:GetParent()
    while IsValid(par) do
        if not par:IsVisible() then return end
        local px, py = par:LocalToScreen(0, 0)
        local pw, ph = par:GetSize()
        x, y = math.max(x, px), math.max(y, py)
        x2, y2 = math.min(x2, px + pw), math.min(y2, py + ph)
        par = par:GetParent()
    end

    if x2 - x < 8 or y2 - y < 8 then return end
    return x, y, x2 - x, y2 - y
end

local function UnboxMenu()
    local m = BRICKS_SERVER_UNBOXINGMENU
    if not IsValid(m) or not m:IsVisible() or not m.Xenin then return end
    local sb = m.Sidebar
    if not IsValid(sb) or not istable(sb.Sidebar) then return end
    return m, sb
end

local function F4Open()
    local f = F4Menu and F4Menu.Frame
    if not IsValid(f) or not f:IsVisible() then return end
    local sb = f.Sidebar
    if not IsValid(sb) or not istable(sb.Sidebar) then return end
    return f, sb
end

local function SideTab(sb, name)
    for i, b in ipairs(sb.Sidebar) do
        if IsValid(b) and b.Name == name then
            local p = istable(sb.Panels) and sb.Panels[i] or nil
            if istable(p) and not ispanel(p) then p = p.instance end
            return b, IsValid(p) and p or nil
        end
    end
end

local function SideActive(sb)
    local b = sb.Sidebar[sb.Active]
    return IsValid(b) and b.Name or nil
end

local function Descendants(p, class, out)
    for _, c in ipairs(p:GetChildren()) do
        if c.ClassName == class then
            out[#out + 1] = c
        elseif c:IsVisible() then
            Descendants(c, class, out)
        end
    end
    return out
end

local function AllOf(p, class, out)
    for _, c in ipairs(p:GetChildren()) do
        if c.ClassName == class then
            out[#out + 1] = c
        else
            AllOf(c, class, out)
        end
    end
    return out
end

local function Ancestor(p, test)
    local cur = p:GetParent()
    while IsValid(cur) do
        if test(cur) then return cur end
        cur = cur:GetParent()
    end
end

local function CanTakeJob(job, ply)
    if not istable(job) or not job.team or job.team == ply:Team() then return false end
    if job.team == ((GAMEMODE and GAMEMODE.DefaultTeam) or TEAM_CITIZEN) then return false end
    if job.vote or job.RequiresVote or job.NeedToChangeFrom then return false end
    if (job.max or 0) > 0 and team.NumPlayers(job.team) >= job.max then return false end
    if job.ranks and not job.ranks[ply:GetUserGroup()] then return false end
    if isfunction(job.customCheck) then
        local ok, res = pcall(job.customCheck, ply)
        if not ok or not res then return false end
    end
    local lvl = F4Menu.Levels and F4Menu.Levels:getActive()
    if job.level and lvl and lvl:isInstalled() and lvl:getLevel() < job.level then return false end
    return true
end

local function PickRow(rows, prefer, ok)
    local shown, hidden = {}, {}
    for _, r in ipairs(rows) do
        if r.Data and ok(r.Data) then
            local list = PanelRect(r) and shown or hidden
            list[#list + 1] = r
        end
    end
    for _, want in ipairs(prefer or {}) do
        for _, list in ipairs({ shown, hidden }) do
            for _, r in ipairs(list) do
                if string.find(string.lower(r.Data.name or ""), string.lower(want), 1, true) then return r end
            end
        end
    end
    return shown[1] or hidden[1]
end

local function CaseOpen(page)
    local pop = IsValid(page) and page.popoutPanel
    if IsValid(pop) and pop.ClassName == "bricks_server_unboxingmenu_caseview_popup_x" and IsValid(pop.popoutPanel) then return pop end
end

local function FirstCase(page)
    if not IsValid(page) or not istable(page.Sections) then return end
    local any
    for _, sec in ipairs(page.Sections) do
        for _, slot in ipairs(sec.Contents or {}) do
            if IsValid(slot) and slot.ClassName == "bricks_server_unboxingmenu_itemslot_x" then
                if PanelRect(slot) then return slot end
                any = any or slot
            end
        end
    end
    return any
end

local function Bind(cmd, fallback)
    local b = input.LookupBinding(cmd)
    return b and string.upper(b) or fallback
end

local function Phrase(s)
    s = tostring(s or "")
    if string.sub(s, 1, 1) == "#" then s = language.GetPhrase(string.sub(s, 2)) end
    return string.Trim(s)
end

local function MapKey()
    local cv = GetConVar("mutiny_map_key")
    local name = cv and input.GetKeyName(cv:GetInt())
    return name and string.upper(name) or "M"
end

local function ToolMode()
    local cv = GetConVar("gmod_toolmode")
    return cv and cv:GetString() or ""
end

local function InSpawn()
    return LocalPlayer():GetNWInt("SH_SZ.Safe", 0) ~= 0
end

local function TopPanel(class)
    for _, p in ipairs(vgui.GetWorldPanel():GetChildren()) do
        if IsValid(p) and p.ClassName == class and p:IsVisible() and not p.Closing then return p end
    end
end

local function SpawnMenu()
    local sm = g_SpawnMenu
    if IsValid(sm) and sm:IsVisible() then return sm end
end

local function FindTool(mode)
    local sm = SpawnMenu()
    local tm = sm and sm.ToolMenu
    if not IsValid(tm) or not istable(tm.ToolPanels) then return end
    for _, tp in pairs(tm.ToolPanels) do
        local canvas = IsValid(tp) and IsValid(tp.List) and tp.List.pnlCanvas
        if IsValid(canvas) then
            for _, cat in ipairs(canvas:GetChildren()) do
                for _, item in ipairs(cat:GetChildren()) do
                    if item ~= cat.Header and item.Name == mode then return tm, tp, cat, item end
                end
            end
        end
    end
end

local function ToolPointer(mode)
    if not SpawnMenu() then
        return true, "Hold " .. Bind("+menu", "Q") .. " to open the spawn menu."
    end

    local tm, tp, cat, item = FindTool(mode)
    if not tm then return end

    local tab = tp.PropertySheetTab
    if IsValid(tab) and tm:GetActiveTab() ~= tab then
        return tab, "Click the " .. Phrase(tab:GetText()) .. " tab."
    end
    if isfunction(cat.GetExpanded) and not cat:GetExpanded() and IsValid(cat.Header) then
        return cat.Header, "Click " .. Phrase(cat.Header:GetText()) .. " to open it."
    end

    local name = Phrase(item.Text or item:GetText())
    if PanelRect(item) then return item, "Click " .. name .. "." end
    if IsValid(tp.SearchBar) then return tp.SearchBar, "Type " .. string.lower(name) .. " here to find it." end
end

local function Owns(e, ply)
    if isfunction(e.CPPIGetOwner) and e:CPPIGetOwner() == ply then return true end
    return isfunction(e.Getowning_ent) and e:Getowning_ent() == ply
end

local function Mine(class, base, any)
    local ply = LocalPlayer()
    local pos = ply:GetPos()
    local own, ownD, near, nearD
    for _, e in ipairs(ents.FindByClass(class)) do
        if IsValid(e) and (not base or e.Base == base) then
            local d = e:GetPos():DistToSqr(pos)
            if not any and Owns(e, ply) and (not ownD or d < ownD) then own, ownD = e, d end
            if not nearD or d < nearD then near, nearD = e, d end
        end
    end
    if own then return own end
    if near and nearD < (any or 800) ^ 2 then return near end
end

local function Holding()
    local w = LocalPlayer():GetActiveWeapon()
    return IsValid(w) and w:GetClass() == "weapon_physgun" and input.IsMouseDown(MOUSE_LEFT)
end

local function ShowRow(row, card, tip)
    if PanelRect(row) then return row, tip end

    local cat = Ancestor(row, function(p) return isfunction(p.GetExpanded) and IsValid(p.Top) end)
    if cat and not cat:GetExpanded() then
        return cat.Top, "Click " .. Phrase(cat:GetName()) .. " to open it."
    end

    local scroll = Ancestor(row, function(p) return isfunction(p.ScrollToChild) end)
    if scroll and card.Scrolled ~= row then
        card.Scrolled = row
        scroll:ScrollToChild(row)
        return row, tip
    end

    return scroll or true, "Scroll down to " .. row.Data.name .. "."
end

local MENUS = { "F4Menu.Frame", "BRICKS_SERVER_UNBOXINGMENU", "UnifiedGambling.Frame", "Challenges.Frame", "DupeMarket.Frame", "BRICKS_SERVER_GANGMENU" }

local function MenuBlock()
    for _, spec in ipairs(MENUS) do
        if MenuOpen(spec) then
            local ok, p = pcall(FindPanel, spec)
            if ok and ispanel(p) and IsValid(p) then return p end
        end
    end
end

local function World(target, tip)
    local m = MenuBlock()
    if m then return false, CloseButton(m) or m, "Close the menu first." end
    if MenuOpen("MutinyMap.BigMapOpen") then return false, true, "Press " .. MapKey() .. " to close the map first." end
    if SpawnMenu() then return false, true, "Let go of " .. Bind("+menu", "Q") .. " first." end
    if isvector(target) or (IsEntity(target) and IsValid(target)) then return false, target, tip end
    return false
end

local function Chute(m)
    return m:GetPos() - m:GetRight() * 60
end

local function CfLoad(class, what)
    local m = Mine("cf_cigarette_machine")
    if m and Holding() then return World(m, "Touch the " .. what .. " to the machine to load it.") end
    local item = Mine(class)
    if item then return World(item, "Hold left click on the " .. what .. " with your physgun and carry it into the machine.") end
    return World(m, "Touch the " .. what .. " to the machine to load it.")
end

local function DMOpen()
    local f = DupeMarket and DupeMarket.Frame
    if not IsValid(f) or not f:IsVisible() then return end
    local sb = f.Sidebar
    if not IsValid(sb) or not istable(sb.Sidebar) then return end
    return f, sb
end

local DM_OPEN = "Type !dm in chat to open the Dupe Market."

local function ActiveTip(ui)
    local step = live.state and C.Steps[live.state.step]
    for _, o in ipairs(step and step.objectives or {}) do
        if o.ui == ui then return o.tip end
    end
end

local function DMCard(sb)
    local active = SideActive(sb)
    if active ~= "Shop" and active ~= "Browse All" then
        return (SideTab(sb, "Shop")), "Click Shop to see the dupes for sale."
    end
    local _, page = SideTab(sb, active)
    if not page then return end
    for _, c in ipairs(Descendants(page, "DupeMarket.ShopCard", {})) do
        if PanelRect(c) then return c, ActiveTip("dm_pick") end
    end
end

local function DMAction(d)
    local box = d.ActionBox
    if d.Loading or not IsValid(box) then return end
    local cta, rent
    for _, c in ipairs(box:GetChildren()) do
        if c.ClassName == "DButton" and not cta then cta = c end
        for _, b in ipairs(c:GetChildren()) do
            if b.Label == "Rent it" then rent = b end
        end
    end
    return cta, rent
end

local BACK_TO_STORE = "Go back to the Store."

local UI = {
    unbox_store = function(o)
        local m, sb = UnboxMenu()
        if not m then return false end
        if SideActive(sb) == "Store" then return true end
        return false, (SideTab(sb, "Store")), o.tip
    end,
    unbox_case = function(o)
        local m, sb = UnboxMenu()
        if not m then return false end
        local btn, page = SideTab(sb, "Store")
        if SideActive(sb) ~= "Store" then return false, btn, BACK_TO_STORE end
        if CaseOpen(page) then return true end
        return false, FirstCase(page), o.tip
    end,
    unbox_drops = function(o, card)
        local m, sb = UnboxMenu()
        local btn, page
        if m then btn, page = SideTab(sb, "Store") end
        local pop = m and SideActive(sb) == "Store" and CaseOpen(page)
        if pop then
            card.DropsSeen = true
            return true, pop.containsPanel, o.tip
        end
        if card.DropsSeen then return true, nil, nil, true end
        if not m then return false end
        if SideActive(sb) ~= "Store" then return false, btn, BACK_TO_STORE end
        return false, FirstCase(page), ActiveTip("unbox_case")
    end,
    unbox_inventory = function(o)
        local m, sb = UnboxMenu()
        if not m then return false end
        if SideActive(sb) == "Inventory" then return true end
        return false, (SideTab(sb, "Inventory")), o.tip
    end,
    f4_job = function(o, card)
        local f, sb = F4Open()
        if not f then return false end
        local btn, page = SideTab(sb, "Jobs")
        if SideActive(sb) ~= "Jobs" or not page then return false, btn, "Click Jobs to see every job." end

        local over = page.Overlay
        if IsValid(over) and not over.Closing and IsValid(over.Body) then
            local act = over.Body.Bottom and over.Body.Bottom.Action
            if IsValid(act) and act.CanChange then
                return false, act, "Click Become to take this job."
            end
            return false, act, "You can't take this one. Click the dark side to go back and pick another job."
        end

        local ply = LocalPlayer()
        local row = PickRow(AllOf(page, "F4Menu.Jobs.Row", {}), o.prefer, function(job) return CanTakeJob(job, ply) end)
        if not row then return false, nil end
        local p, tip = ShowRow(row, card, "Click " .. row.Data.name .. ". It's an easy way to start making money.")
        return false, p, tip
    end,
    f4_shop = function(o, card)
        if InSpawn() then return false, true, "You can't buy gear in spawn. Go to your building first." end
        local f, sb = F4Open()
        if not f then return false end
        local btn, page = SideTab(sb, "Shop")
        if SideActive(sb) ~= "Shop" or not page then return false, btn, "Click Shop. Printers and your job's gear are sold here." end

        local ply = LocalPlayer()
        local row = PickRow(AllOf(page, "F4Menu.Items.Row", {}), o.prefer, function(item)
            local price = tonumber(item.price or item.pricesep) or 0
            return not ply.canAfford or ply:canAfford(price)
        end)
        if not row then return false, nil end
        local p, tip = ShowRow(row, card, "Click " .. row.Data.name .. " to buy it.")
        return false, p, tip
    end,
    cf_paper = function(o)
        return CfLoad("cf_roll_paper", "paper")
    end,
    cf_tobacco = function(o)
        return CfLoad("cf_tobacco_pack", "tobacco")
    end,
    cf_place = function(o)
        local m, box = Mine("cf_cigarette_machine"), Mine("cf_delievery_box")
        if not m or not box then return false end
        local c, bp = Chute(m), box:GetPos()
        local dx, dy = c.x - bp.x, c.y - bp.y
        if dx * dx + dy * dy <= 4900 then return true end
        if Holding() then return World(c, o.tip) end
        return World(box, "Hold left click on the box with your physgun and drag it to the side of the machine where packs drop out.")
    end,
    cf_on = function(o)
        local m = Mine("cf_cigarette_machine")
        if not m then return false end
        if m:GetNW2Bool("cf_on", false) then return true end
        return World(m, o.tip)
    end,
    cf_box = function(o)
        if LocalPlayer():GetNW2Int("cf_cigarettes", 0) > 0 then return true end
        local box = Mine("cf_delievery_box")
        if IsValid(box) and box:GetNW2Int("cf_cigs", 0) > 0 then return true end
        local m = Mine("cf_cigarette_machine")
        if IsValid(m) and not m:GetNW2Bool("cf_on", false) then
            return World(m, "The machine is off. Look at it and press E to start it again.")
        end
        return World(IsValid(m) and Chute(m) or box, o.tip)
    end,
    cf_carry = function(o)
        if LocalPlayer():GetNW2Int("cf_cigarettes", 0) > 0 then return true end
        return World(Mine("cf_delievery_box"), o.tip)
    end,
    cf_van = function(o)
        if LocalPlayer():GetNW2Int("cf_cigarettes", 0) <= 0 then
            return World(Mine("cf_delievery_box"), "Press E on the box to carry the packs first.")
        end
        return World(Mine("cf_export_van", nil, 1000), "Look at the van and press E to sell the packs.")
    end,
    sp_upgrade = function(o)
        return World(Mine("sprinter_*", "sprinter_base"), "Look at the screen on top of the printer. Press E on Upgrades, then E on Overclocking.")
    end,
    sp_rack = function(o)
        local rack = Mine("sprinter_rack")
        if rack and Holding() then return World(rack, "Push the printer into the rack.") end
        local p = Mine("sprinter_*", "sprinter_base")
        if p then return World(p, "Hold left click on the printer with your physgun and push it into the rack.") end
        return World(rack, "Push your printer into the rack.")
    end,
    kp_tool = function(o)
        if ToolMode() == o.tool then return true end
        local p, tip = ToolPointer(o.tool)
        return false, p, tip
    end,
    kp_faceid = function(o)
        local mode = bKeypads and bKeypads.AUTH_MODE and bKeypads.AUTH_MODE.FACEID
        local cv = GetConVar("bkeypads_auth_mode")
        if not mode or not cv or cv:GetInt() == mode then return true end
        local sm = SpawnMenu()
        if not sm then
            return false, true, "Hold " .. Bind("+menu", "Q") .. " to open the spawn menu. Face ID is in the Keypad tool settings."
        end
        if ToolMode() ~= "bkeypads" then
            local p, tip = ToolPointer("bkeypads")
            return false, p, tip
        end
        local tm = sm.ToolMenu
        if IsValid(tm) then
            for _, b in ipairs(Descendants(tm, "DImageButton", {})) do
                if b.AuthMode == mode then
                    if PanelRect(b) then return false, b, o.tip end
                    break
                end
            end
        end
        return false, true, "Scroll the Keypad tool settings down to Keypad Method and click Face ID."
    end,
    kp_place = function(o)
        if SpawnMenu() then return false, true, "Let go of " .. Bind("+menu", "Q") .. ", then aim at a prop and left click." end
        if ToolMode() ~= "bkeypads" then
            local p, tip = ToolPointer("bkeypads")
            return false, p, "Pick the Keypad tool again. " .. (tip or "")
        end
        return false, true, "Aim at the prop you want as your door and left click. It turns into a fading door and links to the keypad."
    end,
    kp_link = function(o)
        local mode = ToolMode()
        if LocalPlayer():GetCount("_bkeypads_fading_doors") <= 0 then
            if mode ~= "bkeypads_fading_door" then
                local p, tip = ToolPointer("bkeypads_fading_door")
                return false, p, "Pick the Fading Doors tool. " .. (tip or "")
            end
            if SpawnMenu() then return false, true, "Let go of " .. Bind("+menu", "Q") .. ", then left click the prop you want as your door." end
            return false, true, "Left click the prop you want as your door."
        end
        if mode ~= "bkeypads_linker" then
            local p, tip = ToolPointer("bkeypads_linker")
            return false, p, "Pick the Linker tool. " .. (tip or "")
        end
        if SpawnMenu() then return false, true, "Let go of " .. Bind("+menu", "Q") .. ", then left click your keypad." end
        return false, true, "Left click your keypad, then left click the fading door."
    end,
    dm_pick = function(o)
        if TopPanel("DupeMarket.ShopDetail") then return true end
        local f, sb = DMOpen()
        if not f then return false, true, DM_OPEN end
        local p, tip = DMCard(sb)
        return false, p, tip
    end,
    dm_buy = function(o, card)
        local d = TopPanel("DupeMarket.ShopDetail")
        if d then
            local cta, rent = DMAction(d)
            if not IsValid(cta) then return false end
            card.BuySeen = true
            local tip = "Buy it to keep it for good. You pay once."
            if IsValid(rent) then
                tip = d.Mode == "rent" and "Renting is cheaper. Pick the hours and you can place it as often as you like until it runs out." or "Buy it to keep it for good, or click Rent it to rent it cheaper by the hour."
            end
            return true, cta, tip
        end
        if card.BuySeen then return true, nil, nil, true end
        local f, sb = DMOpen()
        if not f then return false, true, DM_OPEN end
        local p, tip = DMCard(sb)
        return false, p, tip
    end,
    dm_owned = function(o, card)
        local d = TopPanel("DupeMarket.ShopDetail")
        if d then
            local bg = d.background
            return false, CloseButton(d) or (IsValid(bg) and CloseButton(bg)) or true, "You don't have to buy anything now. Close this to go back."
        end
        local f, sb = DMOpen()
        if f and SideActive(sb) == "My Purchases" then
            card.OwnedSeen = true
            local _, page = SideTab(sb, "My Purchases")
            return true, page, "Dupes you buy or rent land here. Click Load to tool, then left click inside your building to place it."
        end
        if card.OwnedSeen then return true, nil, nil, true end
        if not f then return false, true, DM_OPEN end
        return false, (SideTab(sb, "My Purchases")), "Click My Purchases."
    end,
    map_close = function(o)
        if not MenuOpen("MutinyMap.BigMapOpen") then return true end
        return false, true, "Press " .. MapKey() .. " to close the map."
    end,
    discord_link = function(o)
        return false, true, "Join discord.gg/MUTINY. Type !auth here to get a code, then enter it with the verify button in our Discord."
    end,
}

local function ArrowPoly(tx, ty, ux, uy, hl, hw, sl, sw)
    local vx, vy = -uy, ux
    local function P(a, b)
        return { x = tx + ux * a + vx * b, y = ty + uy * a + vy * b }
    end
    return { P(0, 0), P(hl, -hw / 2), P(hl, hw / 2) }, { P(hl - 1, -sw / 2), P(hl + sl, -sw / 2), P(hl + sl, sw / 2), P(hl - 1, sw / 2) }
end

local POINTER = {}

local function WorldPos(t)
    if isvector(t) then return t end
    if IsEntity(t) and IsValid(t) then
        local mins, maxs = t:WorldSpaceAABB()
        return Vector((mins.x + maxs.x) / 2, (mins.y + maxs.y) / 2, maxs.z)
    end
end

function POINTER:Init()
    self:SetDrawOnTop(true)
    self:SetMouseInputEnabled(false)
    self:SetKeyboardInputEnabled(false)
    self:SetSize(ScrW(), ScrH())
    self.Alpha = 0
    Warm({ 15, 17 })

    hook.Add("HUDPaint", self, function(s)
        local pos = s.WorldTarget and WorldPos(s.WorldTarget)
        if not pos then
            s.WVis = false
            return
        end
        local sc = pos:ToScreen()
        s.WX, s.WY = sc.x, sc.y
        s.WVis = sc.visible and sc.x > 0 and sc.x < ScrW() and sc.y > 0 and sc.y < ScrH()
    end)
end

function POINTER:Think()
    if self:GetWide() ~= ScrW() or self:GetTall() ~= ScrH() then
        self:SetSize(ScrW(), ScrH())
    end

    local card = T.Card
    local tgt
    if IsValid(card) and not card.ExitAt then tgt = card.PointTarget end

    self.WorldTarget = (isvector(tgt) or (IsEntity(tgt) and IsValid(tgt))) and tgt or nil

    local mode
    if ispanel(tgt) then
        local x, y, w, h = PanelRect(tgt)
        if x then
            mode = "panel"
            local r = self.R
            if not r or self.Alpha < 0.05 or self.Mode ~= "panel" then
                self.R = { x, y, w, h }
            else
                local f = math.min(FrameTime() * 12, 1)
                r[1], r[2], r[3], r[4] = Lerp(f, r[1], x), Lerp(f, r[2], y), Lerp(f, r[3], w), Lerp(f, r[4], h)
            end
        end
    elseif self.WorldTarget then
        mode = self.WVis and "world" or "hint"
    elseif tgt == true then
        mode = "hint"
    end

    if mode then
        self.Mode = mode
        if self.Tip ~= card.PointTip or self.Title ~= card.PointTitle then
            self.Tip, self.Title = card.PointTip, card.PointTitle
            self.Lines = nil
        end
    end

    self.Alpha = math.Approach(self.Alpha, mode and 1 or 0, FrameTime() * (mode and 5 or 8))
end

function POINTER:Bubble(bx, by, bw, bh, inner)
    draw.RoundedBox(S(8), bx, by, bw, bh, XeninUI.Theme.Background)
    draw.SimpleText(Fit(self.Title or "", jf(17), inner), jf(17), bx + S(14), by + S(12), Col.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    for i, line in ipairs(self.Lines) do
        draw.SimpleText(line, jf(15), bx + S(14), by + S(12) + S(24) + (i - 1) * S(20), Col.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end
end

function POINTER:Paint(sw, sh)
    if self.Alpha <= 0.01 or not self.Mode then return end

    local now = RealTime()
    local ac = Accent()
    local bw = S(320)
    local inner = bw - S(28)
    if not self.Lines or self.LinesW ~= inner then
        self.Lines = Wrap(self.Tip or "", jf(15), inner)
        self.LinesW = inner
    end

    local bh = S(12) + S(24) + #self.Lines * S(20) + S(12)
    local hl, hw, sl, sw2 = S(22), S(28), S(20), S(10)
    local margin = S(10)

    surface.SetAlphaMultiplier(self.Alpha)
    draw.NoTexture()

    if self.Mode ~= "panel" then
        local bx, by
        if self.Mode == "world" and self.WX then
            local tx, ty = self.WX, self.WY - S(10)
            local bounce = math.abs(math.sin(now * 5)) * S(8)
            local head, shaft = ArrowPoly(tx, ty - bounce, 0, -1, hl, hw, sl, sw2)
            surface.SetDrawColor(ac.r, ac.g, ac.b, 255)
            surface.DrawPoly(shaft)
            surface.DrawPoly(head)
            bx, by = tx - bw / 2, ty - S(16) - hl - sl - S(8) - bh
        else
            bx, by = sw / 2 - bw / 2, sh * 0.7
        end

        bx = math.Round(math.Clamp(bx, margin, sw - bw - margin))
        by = math.Round(math.Clamp(by, margin, sh - bh - margin))
        self:Bubble(bx, by, bw, bh, inner)
        surface.SetAlphaMultiplier(1)
        return
    end

    local r = self.R
    if not r then
        surface.SetAlphaMultiplier(1)
        return
    end

    local pad = S(6)
    local x, y = math.Round(r[1] - pad), math.Round(r[2] - pad)
    local w, h = math.Round(r[3] + pad * 2), math.Round(r[4] + pad * 2)

    surface.SetDrawColor(0, 0, 0, 140)
    surface.DrawRect(0, 0, sw, math.max(y, 0))
    surface.DrawRect(0, y + h, sw, math.max(sh - y - h, 0))
    surface.DrawRect(0, y, math.max(x, 0), h)
    surface.DrawRect(x + w, y, math.max(sw - x - w, 0), h)

    local p = math.sin(now * 4) * 0.5 + 0.5
    surface.SetDrawColor(ac.r, ac.g, ac.b, 150 + 105 * p)
    surface.DrawOutlinedRect(x, y, w, h, S(3))

    local gap = S(8)
    local reach = gap + S(8) + hl + sl + S(8)
    local cx, cy = x + w / 2, y + h / 2

    local side
    if sw - (x + w) >= reach + bw + margin then
        side = "right"
    elseif x >= reach + bw + margin then
        side = "left"
    elseif sh - (y + h) >= reach + bh + margin then
        side = "below"
    elseif y >= reach + bh + margin then
        side = "above"
    end

    local bx, by
    if side then
        local ux, uy, tx, ty
        if side == "right" then
            ux, uy, tx, ty = 1, 0, x + w + gap, cy
            bx, by = x + w + reach, cy - bh / 2
        elseif side == "left" then
            ux, uy, tx, ty = -1, 0, x - gap, cy
            bx, by = x - reach - bw, cy - bh / 2
        elseif side == "below" then
            ux, uy, tx, ty = 0, 1, cx, y + h + gap
            bx, by = cx - bw / 2, y + h + reach
        else
            ux, uy, tx, ty = 0, -1, cx, y - gap
            bx, by = cx - bw / 2, y - reach - bh
        end

        local bounce = math.abs(math.sin(now * 5)) * S(8)
        local head, shaft = ArrowPoly(tx + ux * bounce, ty + uy * bounce, ux, uy, hl, hw, sl, sw2)
        surface.SetDrawColor(ac.r, ac.g, ac.b, 255)
        surface.DrawPoly(shaft)
        surface.DrawPoly(head)
    else
        bx, by = cx - bw / 2, y + S(12)
    end

    bx = math.Round(math.Clamp(bx, margin, sw - bw - margin))
    by = math.Round(math.Clamp(by, margin, sh - bh - margin))
    self:Bubble(bx, by, bw, bh, inner)

    surface.SetAlphaMultiplier(1)
end

vgui.Register("MutinyTutorial.Pointer", POINTER, "Panel")

local OpenReward

local CARD = {}

function CARD:Init()
    self:SetMouseInputEnabled(false)
    self:SetKeyboardInputEnabled(false)

    Warm({ 13, 14, 15, 16, 22 })

    self.EnterAt = RealTime()
    self.Alpha = 0
    self.Prog = 0
    self.Done = {}
    self.Sent = {}
    self.OpenSince = {}
    self.Seen = {}

    self.EndBtn = MUI.Button(self, "End tutorial", "secondary", function()
        self:EndClicked()
    end, BUTTON)
    self.EndBtn:SetVisible(false)

    self.SkipBtn = MUI.Button(self, "Skip step", "secondary", function()
        self:SkipClicked()
    end, BUTTON)
    self.SkipBtn:SetVisible(false)

    self.Pointer = vgui.Create("MutinyTutorial.Pointer")
end

function CARD:Point(target, title, tip)
    self.PointTarget = target
    self.PointTitle = title
    self.PointTip = tip
end

function CARD:Latest()
    return self.Next or self.Shown
end

function CARD:Measure(st)
    local step = C.Steps[st.step]
    local w = S(CARD_W)
    local pad = S(16)
    local m = { step = step, rows = {} }

    m.lines = Wrap(StepBody(step), jf(15), w - pad * 2)
    m.dwell = #(step.objectives or {}) == 0

    for i = 1, #(step.objectives or {}) do
        local os = st.objs[i]
        if not os or os.state ~= 2 then
            m.rows[#m.rows + 1] = i
        end
    end

    m.bodyY = S(66)
    m.blockY = m.bodyY + math.min(#m.lines, 3) * S(20) + S(10)
    m.blockH = (m.dwell and 1 or math.max(#m.rows, 1)) * S(34) + S(8)
    m.contentH = m.blockY + m.blockH

    return m
end

function CARD:TargetHeight()
    local m = self.M
    if not m then return S(160) end
    return m.contentH + S(12) + S(30) + S(10) + S(4) + S(14)
end

function CARD:Route()
    local st = self.Shown
    if not st then return end

    local step = C.Steps[st.step]
    local pending = false
    for i, o in ipairs(step.objectives or {}) do
        local os = st.objs[i]
        local open = os and os.state == 0
        if o.kind == "arrive" then
            pending = open and true or false
            break
        elseif open and not o.optional then
            break
        end
    end

    if pending and st.target then
        if self.RouteStep ~= st.step then
            self.RouteStep = st.step
            SetRoute(st.target, step.target)
        end
    elseif live.waypoint then
        ClearRoute()
    end
end

function CARD:Push(st)
    local shown = self.Shown
    local now = RealTime()

    if not shown then
        self.Shown = st
        self.M = self:Measure(st)
        self.H = self:TargetHeight()
        for i, os in pairs(st.objs) do
            if os.state == 1 then self.Done[i] = 0 end
        end
        self:Route()
        return
    end

    if self.Next then
        self.Next = st
        return
    end

    if st.step == shown.step then
        for i, os in pairs(st.objs) do
            local was = shown.objs[i]
            if os.state == 1 and (not was or was.state ~= 1) then
                self.Done[i] = now
                surface.PlaySound(SND_OBJ)
            end
        end
        self.Shown = st
        self.M = self:Measure(st)
        self:Route()
        return
    end

    self:Complete(now)
    self.Next = st
end

function CARD:Complete(now)
    local shown = self.Shown
    if not shown or shown.complete then return end

    shown.complete = true

    local skipped = false
    for i, o in ipairs(C.Steps[shown.step].objectives or {}) do
        local os = shown.objs[i]
        if not o.optional and os and os.state == 0 then skipped = true end
    end

    shown.skipped = skipped
    self.DwellDone = now
    self.HoldFrom = nil
    self:Point()
    if not skipped then surface.PlaySound(SND_STEP) end
    ClearRoute()
end

function CARD:Advance(now)
    self.Prev, self.PrevM, self.PrevDone = self.Shown, self.M, self.Done
    self.Shown = self.Next
    self.Next = nil
    self.HoldFrom = nil
    self.TransAt = now
    self.Done = {}
    self.DwellDone = nil
    self.Sent = {}
    self.OpenSince = {}
    self.Seen = {}
    self.ConfirmUntil = nil
    self.Dist = nil
    self.NextPoll = 0
    self.DropsSeen = nil
    self.BuySeen = nil
    self.OwnedSeen = nil
    self.Scrolled = nil
    self:Point()

    for i, os in pairs(self.Shown.objs) do
        if os.state == 1 then self.Done[i] = 0 end
    end

    self.M = self:Measure(self.Shown)
    self:Route()
end

function CARD:Finish(cb)
    self:Complete(RealTime())
    self.FinishCb = cb
end

function CARD:Exit(cb)
    if self.ExitAt then return end
    self.ExitAt = RealTime()
    self.OnExit = cb
    self:SetMouseInputEnabled(false)
    ClearRoute()
end

function CARD:EndClicked()
    local now = RealTime()
    if (self.ConfirmUntil or 0) < now then
        self.ConfirmUntil = now + 3
        return
    end

    self.ConfirmUntil = nil
    SendOp(IN_QUIT)
    self:Exit()
end

function CARD:SkipClicked()
    local st = self:Latest()
    if not st or st.complete or (st.passSent or 0) > RealTime() then return end
    st.passSent = RealTime() + 3
    SendOp(IN_PASS, st.step)
end

function CARD:CanPass(now)
    local st = self:Latest()
    return st and not st.complete and st.passAt ~= nil and now >= st.passAt
end

function CARD:Hold(st, i, o, open, now, force)
    if open then
        self.OpenSince[i] = self.OpenSince[i] or now
        self.Seen[i] = true
        if (force or now - self.OpenSince[i] >= (o.hold or 0)) and (self.Sent[i] or 0) < now then
            self.Sent[i] = now + 3
            SendOp(IN_SIGNAL, st.step, i)
        end
    else
        self.OpenSince[i] = nil
        if o.kind == "menu" and self.Seen[i] and (self.Sent[i] or 0) < now then
            self.Sent[i] = now + 3
            SendOp(IN_SIGNAL, st.step, i)
        end
    end
end

function CARD:Poll(now)
    local st = self:Latest()
    if not st or st.complete or self.FinishCb then
        self:Point()
        return
    end

    local step = C.Steps[st.step]
    if not step then return end

    local ply = LocalPlayer()
    local blocked = false
    local target, title, tip
    self.HasUI = false

    for i, o in ipairs(step.objectives or {}) do
        local os = st.objs[i]
        local pending = os and os.state == 0

        if pending and o.kind == "ui" then
            self.HasUI = true
            if not blocked then
                local fn = UI[o.ui]
                local ok, met, p, t, force = false, false, nil, nil, nil
                if fn then ok, met, p, t, force = pcall(fn, o, self) end
                if not ok then met, p, t, force = false, nil, nil, nil end
                self:Hold(st, i, o, met, now, force)
                if p and not target then
                    target, title, tip = p, o.text, t or o.tip
                end
            end
        elseif pending then
            if o.kind == "menu" then
                self:Hold(st, i, o, MenuOpen(o.panel), now)
            elseif o.kind == "arrive" and st.target and IsValid(ply) then
                local d = T.Dist2D(ply:GetPos(), st.target)
                self.Dist = d
                if d <= ARRIVE_NEAR and (self.Sent[i] or 0) < now then
                    self.Sent[i] = now + 1.5
                    SendOp(IN_ARRIVE, st.step)
                end
            end
        end

        if pending and o.guide and not blocked then
            self.HasUI = true
            local fn = UI[o.guide]
            if fn and not target then
                local ok, _, p, t = pcall(fn, o, self)
                if ok and p then target, title, tip = p, o.text, t or o.tip end
            end
        end

        if pending and not o.optional and not self.Sent[i] then
            blocked = true
        end
    end

    if not target then
        target, title, tip = self:StaleMenu(step)
    end

    self:Point(target, title, tip)
end

local CLOSE_HINT = {
    ["MutinyMap.BigMapOpen"] = function() return "Close the map", "Press " .. MapKey() .. " to close it and carry on with the tour." end,
}

function CARD:StaleMenu(step)
    local keep = {}
    for _, o in ipairs(step.objectives or {}) do
        local spec = ObjPanel(o)
        if spec then keep[spec] = true end
    end

    for _, s in ipairs(C.Steps) do
        for _, o in ipairs(s.objectives or {}) do
            local spec = ObjPanel(o)
            if spec and not keep[spec] then
                keep[spec] = true
                if MenuOpen(spec) then
                    if CLOSE_HINT[spec] then
                        local title, tip = CLOSE_HINT[spec]()
                        return true, title, tip
                    end
                    local ok, p = pcall(FindPanel, spec)
                    if ok and ispanel(p) and IsValid(p) then
                        return CloseButton(p) or p, "Close this menu", "Close it to carry on with the tour."
                    end
                end
            end
        end
    end
end

function CARD:Think()
    local now = RealTime()
    local w = S(CARD_W)

    local target = (ShouldHide() or self.ExitAt) and 0 or 1
    local rate = target > self.Alpha and 6 or 9
    self.Alpha = math.Approach(self.Alpha, target, FrameTime() * rate)

    local th = self:TargetHeight()
    self.H = self.H or th
    self.H = Lerp(math.min(FrameTime() * 14, 1), self.H, th)
    if math.abs(self.H - th) < 0.5 then self.H = th end

    local x = S(20) - (w + S(40)) * (1 - Ease((now - self.EnterAt) / 0.45))

    if self.ExitAt then
        local f = Ease((now - self.ExitAt) / 0.35)
        x = S(20) - (w + S(40)) * f
        if f >= 1 then
            local cb = self.OnExit
            self:Remove()
            if cb then cb() end
            return
        end
    end

    local h = math.Round(self.H)
    local y = math.max(S(290), math.Round(ScrH() * 0.5 - h * 0.5))

    if live.contextOpen then
        local inv = XeninInventory and XeninInventory.ContextFrame
        if IsValid(inv) and inv:IsVisible() then
            local ix, iy = inv:LocalToScreen(0, 0)
            if S(20) + w > ix - S(8) and y + h > iy - S(8) then
                y = math.max(S(10), iy - h - S(10))
            end
        end
    end

    self.PosY = self.PosY and Lerp(math.min(FrameTime() * 14, 1), self.PosY, y) or y
    if math.abs(self.PosY - y) < 0.5 then self.PosY = y end
    y = math.Round(self.PosY)

    if self:GetWide() ~= w or self:GetTall() ~= h then self:SetSize(w, h) end
    local px, py = self:GetPos()
    x = math.Round(x)
    if px ~= x or py ~= y then self:SetPos(x, y) end

    local shown = self.Shown
    if shown then
        local total = #C.Steps
        local frac = 0
        if shown.complete then
            frac = 1
        else
            local need, got = 0, 0
            for _, i in ipairs(self.M.rows) do
                local o = self.M.step.objectives[i]
                if not o.optional then
                    need = need + 1
                    if shown.objs[i] and shown.objs[i].state == 1 then got = got + 1 end
                end
            end
            frac = need > 0 and got / need or 0
        end
        local goal = math.Clamp((shown.step - 1 + frac) / total, 0, 1)
        self.Prog = Lerp(math.min(FrameTime() * 8, 1), self.Prog, goal)
    end

    if self.Alpha > 0.9 and not self.ExitAt then
        if self.Next then
            self.HoldFrom = self.HoldFrom or now
            if now - self.HoldFrom >= ((shown and shown.skipped) and 0.2 or 0.9) then
                self:Advance(now)
            end
        elseif self.FinishCb then
            self.HoldFrom = self.HoldFrom or now
            if now - self.HoldFrom >= 0.9 then
                self:Exit(self.FinishCb)
                self.FinishCb = nil
            end
        end
    end

    self:Buttons(now, w, h)

    if (self.NextPoll or 0) <= now then
        self.NextPoll = now + (self.HasUI and 0.1 or 0.25)
        self:Poll(now)
    end
end

function CARD:Buttons(now, w, h)
    local pad = S(16)
    local on = live.contextOpen and self.Alpha > 0.5 and not self.ExitAt and not self.FinishCb
    local fy = h - S(14) - S(4) - S(10) - S(30)

    local endBtn, skipBtn = self.EndBtn, self.SkipBtn
    if endBtn:IsVisible() ~= on then endBtn:SetVisible(on) end

    local pass = on and self:CanPass(now)
    if skipBtn:IsVisible() ~= pass then skipBtn:SetVisible(pass) end

    if on then
        local confirm = (self.ConfirmUntil or 0) > now
        local label = confirm and "End, no reward" or "End tutorial"
        if endBtn.Label ~= label then endBtn.Label = label end
        local kind = confirm and "danger" or "secondary"
        if endBtn.Kind ~= kind then endBtn:SetKind(kind) end

        local bw = S(132)
        endBtn:SetSize(bw, S(30))
        endBtn:SetPos(pad, fy)
        endBtn:SetAlpha(255 * self.Alpha)

        if pass then
            skipBtn:SetSize(S(110), S(30))
            skipBtn:SetPos(w - pad - S(110), fy)
            skipBtn:SetAlpha(255 * self.Alpha)
        end
    end
end

function CARD:DrawRow(st, m, i, x, y, w, now, active)
    local o = m.step.objectives[i]
    local os = st.objs[i] or { state = 0, count = 0 }
    local done = os.state == 1
    local rowH = S(34)
    local cs = S(18)
    local cx = x + S(10)
    local cy = y + rowH / 2

    draw.RoundedBox(S(4), cx, cy - cs / 2, cs, cs, XeninUI.Theme.Background)

    if done then
        local t = Ease((now - (self.Done[i] or 0)) / 0.2)
        local sz = math.Round(cs * (0.55 + 0.45 * t))
        draw.RoundedBox(S(4), cx + (cs - sz) / 2, cy - sz / 2, sz, sz, Accent())
        if t > 0.4 then Tick(cx + cs / 2, cy, cs) end
    elseif active then
        local ac = Accent()
        local p = math.sin(now * 3) * 0.5 + 0.5
        pulseCol.r, pulseCol.g, pulseCol.b, pulseCol.a = ac.r, ac.g, ac.b, 50 + 90 * p
        draw.RoundedBox(S(4), cx, cy - cs / 2, cs, cs, pulseCol)
        draw.RoundedBox(S(3), cx + S(3), cy - cs / 2 + S(3), cs - S(6), cs - S(6), XeninUI.Theme.Background)
    end

    local tx = cx + cs + S(10)
    local right = x + w - S(10)
    local text, key = o.text, o.key

    if not done and o.chat ~= false and isstring(key) and string.sub(key, 1, 1) == "!" then
        if live.chatOpen then
            text = "Type " .. key .. " and press Enter"
        else
            local bind = input.LookupBinding("messagemode")
            text = "Press " .. (bind and string.upper(bind) or "Y") .. " to open chat"
        end
        key = nil
    end

    if not done then
        if key then
            local h = S(22)
            right = right - MUI.Pill(right - MUI.PillWidth(key), cy - h / 2, key, Col.Muted, false, h) - S(8)
        end

        if o.kind == "arrive" and st.target and self.Dist then
            local d = Distance(self.Dist)
            draw.SimpleText(d, jf(14), right, cy, Col.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            surface.SetFont(jf(14))
            right = right - surface.GetTextSize(d) - S(8)
        end

        if o.count then
            local c = math.min(os.count or 0, o.count) .. "/" .. o.count
            draw.SimpleText(c, jf(14), right, cy, Col.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
            surface.SetFont(jf(14))
            right = right - surface.GetTextSize(c) - S(8)
        end
    end

    draw.SimpleText(Fit(text, jf(15), right - tx), jf(15), tx, cy, done and Col.Muted or Col.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function CARD:DrawDwell(st, m, x, y, w, now)
    local rowH = S(34)
    local cs = S(18)
    local cx = x + S(10)
    local cy = y + rowH / 2
    local dwell = m.step.dwell or 1
    local f = math.Clamp((now - st.at) / dwell, 0, 1)
    local done = st.complete

    draw.RoundedBox(S(4), cx, cy - cs / 2, cs, cs, XeninUI.Theme.Background)

    if done then
        local t = Ease((now - (self.DwellDone or 0)) / 0.2)
        local sz = math.Round(cs * (0.55 + 0.45 * t))
        draw.RoundedBox(S(4), cx + (cs - sz) / 2, cy - sz / 2, sz, sz, Accent())
        if t > 0.4 then Tick(cx + cs / 2, cy, cs) end
    else
        local fh = math.Round((cs - S(4)) * f)
        if fh > 0 then
            draw.RoundedBox(S(2), cx + S(2), cy + cs / 2 - S(2) - fh, cs - S(4), fh, Accent())
        end
    end

    local last = st.step == #C.Steps
    local text
    if done then
        text = last and "Done" or "Next step"
    else
        local left = math.max(1, math.ceil(dwell - (now - st.at)))
        text = (last and "Finishing in " or "Next step in ") .. left .. "s"
    end

    draw.SimpleText(text, jf(15), cx + cs + S(10), cy, done and Col.Muted or Col.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
end

function CARD:DrawContent(st, m, ox, w, now)
    local pad = S(16)
    local x = pad + ox
    local iw = w - pad * 2

    draw.SimpleText(Fit(m.step.title, jf(22), iw), jf(22), x, S(34), Col.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

    for i = 1, math.min(#m.lines, 3) do
        draw.SimpleText(m.lines[i], jf(15), x, m.bodyY + (i - 1) * S(20), Col.Second, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    draw.RoundedBox(S(6), x, m.blockY, iw, m.blockH, XeninUI.Theme.Navbar)

    local y = m.blockY + S(4)

    if m.dwell then
        self:DrawDwell(st, m, x, y, iw, now)
        return
    end

    local active
    for _, i in ipairs(m.rows) do
        local o = m.step.objectives[i]
        local os = st.objs[i]
        if not active and not st.complete and os and os.state == 0 and not o.optional then
            active = i
        end
    end

    for _, i in ipairs(m.rows) do
        self:DrawRow(st, m, i, x, y, iw, now, i == active)
        y = y + S(34)
    end
end

function CARD:Paint(w, h)
    local a = self.Alpha
    local st = self.Shown
    if a <= 0.01 or not st or not self.M then return end

    local now = RealTime()
    local pad = S(16)

    surface.SetAlphaMultiplier(a)

    draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Background)

    draw.SimpleText(st.test and "Tutorial test" or "Tutorial", jf(13), pad, S(14), Col.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    draw.SimpleText(st.step .. " of " .. #C.Steps, jf(13), w - pad, S(14), Col.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

    local trans = self.TransAt and self.Prev and now - self.TransAt < 0.4

    if trans then
        local f = Ease((now - self.TransAt) / 0.4)
        local d = S(48)
        local keep = self.Done
        self.Done = self.PrevDone or {}
        surface.SetAlphaMultiplier(a * (1 - f))
        self:DrawContent(self.Prev, self.PrevM, -d * f, w, now)
        self.Done = keep
        surface.SetAlphaMultiplier(a * f)
        self:DrawContent(st, self.M, d * (1 - f), w, now)
        surface.SetAlphaMultiplier(a)
    else
        self.Prev, self.PrevM, self.PrevDone = nil, nil, nil
        self:DrawContent(st, self.M, 0, w, now)
    end

    local fy = h - S(14) - S(4) - S(10) - S(30)

    if not live.contextOpen or self.ExitAt then
        local hint = self:CanPass(now) and "Hold C to skip this step" or "Hold C for options"
        draw.SimpleText(hint, jf(13), pad, fy + S(15), Col.Faint, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    end

    local ty = h - S(14) - S(4)
    local tw = w - pad * 2
    draw.RoundedBox(S(2), pad, ty, tw, S(4), XeninUI.Theme.Navbar)

    local fw = math.Round(tw * self.Prog)
    if fw >= S(4) then
        draw.RoundedBox(S(2), pad, ty, fw, S(4), Accent())
    end

    surface.SetAlphaMultiplier(1)
end

function CARD:OnRemove()
    if IsValid(self.Pointer) then self.Pointer:Remove() end

    if T.Card == self then
        T.Card = nil
        hook.Remove("OnContextMenuOpen", "MutinyTutorial")
        hook.Remove("OnContextMenuClose", "MutinyTutorial")
        hook.Remove("StartChat", "MutinyTutorial")
        hook.Remove("FinishChat", "MutinyTutorial")
        live.contextOpen = false
        live.chatOpen = false
    end
end

vgui.Register("MutinyTutorial.Card", CARD, "EditablePanel")

function T.BuildCard()
    if IsValid(T.Card) then T.Card:Remove() end

    local card = vgui.Create("MutinyTutorial.Card")
    T.Card = card
    card:SetSize(S(CARD_W), S(160))
    card:SetPos(-S(CARD_W) - S(40), math.Round(ScrH() * 0.5 - S(80)))

    hook.Add("OnContextMenuOpen", "MutinyTutorial", function()
        live.contextOpen = true
        timer.Simple(0, function()
            local c = T.Card
            if not IsValid(c) or not live.contextOpen or c.ExitAt then return end
            c:MakePopup()
            c:SetKeyboardInputEnabled(false)
            c:SetMouseInputEnabled(true)
            c:MoveToFront()
        end)
    end)

    hook.Add("OnContextMenuClose", "MutinyTutorial", function()
        live.contextOpen = false
        local c = T.Card
        if IsValid(c) then
            c:SetMouseInputEnabled(false)
            c.ConfirmUntil = nil
        end
    end)

    hook.Add("StartChat", "MutinyTutorial", function()
        live.chatOpen = true
    end)

    hook.Add("FinishChat", "MutinyTutorial", function()
        live.chatOpen = false
    end)

    return card
end

local function Reset()
    ClearRoute()
    if IsValid(T.Card) then T.Card:Remove() end
    if IsValid(T.RewardFrame) then T.RewardFrame:Remove() end
    if IsValid(T.OfferFrame) then T.OfferFrame:Remove() end
    hook.Remove("_lplualoader.finished", "MutinyTutorial")
    T.Card = nil
    T.RewardFrame = nil
    T.OfferFrame = nil
    for k in pairs(live) do live[k] = nil end
end

function T.Clear()
    ClearRoute()

    if IsValid(T.Card) then
        T.Card:Exit()
    end

    if IsValid(T.RewardFrame) then
        T.RewardFrame:Remove()
    end

    if IsValid(T.OfferFrame) then
        T.OfferFrame:Remove()
    end

    hook.Remove("_lplualoader.finished", "MutinyTutorial")

    for k in pairs(live) do
        if k ~= "contextOpen" and k ~= "chatOpen" then live[k] = nil end
    end
end

local function CaseInfo(key)
    local u = BRICKS_SERVER and BRICKS_SERVER.UNBOXING and BRICKS_SERVER.UNBOXING.Func
    if u and isfunction(u.GetItemFromGlobalKey) then
        local ok, item = pcall(u.GetItemFromGlobalKey, key)
        if ok and istable(item) then return item end
    end

    local id = tonumber(string.match(key or "", "^CASE_(%d+)$"))
    local cases = BRICKS_SERVER and BRICKS_SERVER.CONFIG and BRICKS_SERVER.CONFIG.UNBOXING and BRICKS_SERVER.CONFIG.UNBOXING.Cases
    return id and cases and cases[id] or nil
end

local function RarityColor(rarity)
    local f = BRICKS_SERVER and BRICKS_SERVER.Func
    if not rarity or not f or not f.GetRarityInfo or not f.GetRarityColor then return Col.Muted end
    local ok, c = pcall(function() return f.GetRarityColor(f.GetRarityInfo(rarity)) end)
    return (ok and istable(c) and c.r) and c or Col.Muted
end

local function OpenUnboxing()
    local f = BRICKS_SERVER and BRICKS_SERVER.UNBOXING and BRICKS_SERVER.UNBOXING.Func
    if f and isfunction(f.OpenXeninMenu) then
        f.OpenXeninMenu()
    else
        RunConsoleCommand("unboxing")
    end
end

local function CaseTile(parent, frame, entry, index)
    local info = CaseInfo(entry.key)
    local tile = vgui.Create("Panel", parent)
    tile.Index = index
    tile.Name = info and info.Name or entry.key
    tile.Rarity = info and info.Rarity
    tile.RarityCol = RarityColor(tile.Rarity)
    tile.Amount = entry.amount

    if info and vgui.GetControlTable("bricks_server_unboxing_itemdisplay_x") then
        local display = vgui.Create("bricks_server_unboxing_itemdisplay_x", tile)
        display:Dock(FILL)
        display:DockMargin(S(12), S(10), S(12), S(54))
        display:SetItemData("CASE", info)
        display:SetIconSizeAdjust(0.8)
        display:SetMouseInputEnabled(false)
        tile.Display = display
    end

    tile.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Background)
        draw.SimpleText(Fit(s.Name, jf(16), w - S(24)), jf(16), S(12), h - S(46), Col.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local amount = s.Amount .. "x"
        draw.SimpleText(amount, jf(14), w - S(12), h - S(24), Col.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)

        if s.Rarity then
            surface.SetFont(jf(14))
            draw.SimpleText(Fit(s.Rarity, jf(14), w - S(36) - surface.GetTextSize(amount)), jf(14), S(12), h - S(24), s.RarityCol, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    tile.Think = function(s)
        local t = Ease((RealTime() - frame.OpenedAt - 0.9 - (s.Index - 1) * 0.14) / 0.35)
        if s.T ~= t then
            s.T = t
            s:SetAlpha(255 * t)
            s:SetPos(s.BaseX or 0, math.Round(S(16) * (1 - t)))
        end
    end

    return tile
end

OpenReward = function()
    if IsValid(T.RewardFrame) then T.RewardFrame:Remove() end

    Warm({ 13, 14, 15, 16, 24, 34 })

    local rw = live.reward
    local hasCases = rw and #rw.cases > 0
    local w = S(560)

    local frame = vgui.Create("XeninUI.Frame")
    T.RewardFrame = frame

    local h = 40 + S(94) + S(58)
    if rw then h = h + S(102) end
    if hasCases then h = h + S(222) end

    frame:SetSize(w, math.min(h, ScrH() - S(40)))
    frame:Center()
    frame:SetTitle("Tutorial complete")
    frame:MakePopup()
    frame:SetKeyboardInputEnabled(false)
    frame:SetAlpha(0)
    frame:AlphaTo(255, 0.18, 0)
    frame.OpenedAt = RealTime()
    frame.Reward = rw
    frame.State = rw and "reveal" or "ready"
    frame.ReadyAt = (rw and (rw.readyIn or 0) > 0) and (RealTime() + rw.readyIn + 1) or nil

    if IsValid(frame.closeBtn) then
        frame.closeBtn:SetVisible(false)
        frame.closeBtn.DoClick = function()
            frame:Close(true)
        end
    end

    local baseNote = (rw and rw.note ~= nil and rw.note ~= "") and rw.note or ((rw and rw.test) and "Test run" or "For finishing the tutorial")

    local header = frame:Add("Panel")
    header:Dock(TOP)
    header:DockMargin(S(16), S(14), S(16), S(10))
    header:SetTall(S(70))
    header.Paint = function(s, pw, ph)
        draw.RoundedBox(S(8), 0, 0, pw, ph, XeninUI.Theme.Navbar)
        draw.SimpleText("Starter pack", jf(24), S(16), S(12), Col.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)

        local note = frame.Note or baseNote
        draw.SimpleText(Fit(note, jf(14), pw - S(32)), jf(14), S(16), S(44), frame.NoteCol or Col.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    local bar = frame:Add("Panel")
    bar:Dock(BOTTOM)
    bar:DockMargin(S(16), 0, S(16), S(16))
    bar:SetTall(S(42))

    local btn = MUI.Button(bar, rw and "Collect" or "Try again", rw and "disabled" or "confirm", function()
        frame:Act()
    end, BUTTON)
    btn:Dock(FILL)
    frame.Btn = btn

    if rw then
        local money = frame:Add("Panel")
        money:Dock(TOP)
        money:DockMargin(S(16), 0, S(16), S(10))
        money:SetTall(S(92))
        money.Paint = function(s, pw, ph)
            draw.RoundedBox(S(8), 0, 0, pw, ph, XeninUI.Theme.Navbar)
            draw.SimpleText("Money", jf(14), S(16), S(14), Col.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            local t = Ease((RealTime() - frame.OpenedAt - 0.3) / 1.3)
            Num(Cash(math.floor(rw.money * t)), jf(34), S(16), S(38), Col.Money, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end

        if hasCases then
            local cases = frame:Add("Panel")
            cases:Dock(FILL)
            cases:DockMargin(S(16), 0, S(16), S(10))
            cases:DockPadding(S(12), S(40), S(12), S(12))

            local count = 0
            for _, c in ipairs(rw.cases) do count = count + c.amount end

            local side = count .. (count == 1 and " case" or " cases")
            if (rw.unlock or 0) > 0 then
                side = "Unlock after " .. Dur(rw.unlock) .. " of play"
            end

            cases.Paint = function(s, pw, ph)
                draw.RoundedBox(S(8), 0, 0, pw, ph, XeninUI.Theme.Navbar)
                draw.SimpleText("Cases", jf(14), S(16), S(14), Col.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
                draw.SimpleText(side, jf(14), pw - S(16), S(14), Col.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
            end

            local row = vgui.Create("Panel", cases)
            row:Dock(FILL)

            local tiles = {}
            for i, entry in ipairs(rw.cases) do
                tiles[i] = CaseTile(row, frame, entry, i)
            end

            row.PerformLayout = function(s, pw, ph)
                local n = #tiles
                local gap = S(10)
                local tw = math.floor((pw - gap * (n - 1)) / n)
                for i, tile in ipairs(tiles) do
                    tile.BaseX = (i - 1) * (tw + gap)
                    tile:SetSize(tw, ph - S(16))
                    tile:SetPos(tile.BaseX, math.Round(S(16) * (1 - (tile.T or 0))))
                end
            end
        end
    end

    local revealEnd = rw and (0.9 + (hasCases and #rw.cases or 0) * 0.14 + 0.45) or 0

    timer.Simple(0.3, function()
        if IsValid(frame) and rw then surface.PlaySound(SND_REWARD) end
    end)

    local function ShowClose(s)
        if IsValid(s.closeBtn) and not s.closeBtn:IsVisible() then
            s.closeBtn:SetVisible(true)
        end
    end

    local function Idle(s, now)
        local left = s.ReadyAt and math.ceil(s.ReadyAt - now) or 0
        if left > 0 then
            s.State = "locked"
            if s.LockLeft ~= left then
                s.LockLeft = left
                s.Btn.Label = "Ready in " .. left .. "s"
            end
            if s.Btn.Kind ~= "disabled" then s.Btn:SetKind("disabled") end
            return
        end

        s.ReadyAt = nil
        s.LockLeft = nil
        s.State = "ready"
        s.Btn.Label = s.Reward and "Collect" or "Try again"
        s.Btn:SetKind("confirm")
    end

    frame.Think = function(s)
        if s.BaseThink then s:BaseThink() end
        local now = RealTime()

        if s.State == "reveal" and now - s.OpenedAt >= revealEnd then
            Idle(s, now)
            if s.State == "locked" then ShowClose(s) end
        end

        if s.State == "locked" then
            Idle(s, now)
        end

        if s.RestoreAt and now >= s.RestoreAt then
            s.RestoreAt = nil
            Idle(s, now)
        end

        if s.State == "waiting" and now >= (s.WaitUntil or 0) then
            Idle(s, now)
            ShowClose(s)
        end
    end

    frame.Act = function(s)
        if s.State == "done" then
            local open = s.OpenCases
            s:Close()
            if open then OpenUnboxing() end
            return
        end

        if s.State ~= "ready" then return end

        s.State = "waiting"
        s.WaitUntil = RealTime() + 12
        s.Btn.Label = "Collecting"
        s.Btn:SetKind("disabled")
        SendOp(IN_CLAIM)
    end

    frame.SetResult = function(s, ok, test, final, msg)
        s.RestoreAt = nil

        if ok then
            s.State = "done"
            s.Note = msg
            s.NoteCol = test and Col.Muted or Col.Money
            s.OpenCases = not test and s.Reward and #s.Reward.cases > 0 and (s.Reward.unlock or 0) == 0
            s.Btn.Label = s.OpenCases and "Open my cases" or "Close"
            s.Btn:SetKind(s.OpenCases and "confirm" or "secondary")
            if IsValid(s.closeBtn) then s.closeBtn:SetVisible(true) end
            return
        end

        if final then
            s.State = "done"
            s.Note = msg
            s.NoteCol = Col.Red
            s.Btn.Label = "Close"
            s.Btn:SetKind("secondary")
            if IsValid(s.closeBtn) then s.closeBtn:SetVisible(true) end
            return
        end

        s.State = "notice"
        s.Btn.Label = msg
        s.Btn:SetKind("disabled")
        s.RestoreAt = RealTime() + 2.5
        ShowClose(s)
    end

    frame.Close = function(s, byUser)
        if s.Closing then return end
        s.Closing = true

        if byUser and s.State ~= "done" then
            chat.AddText(Accent(), "[MUTINY] ", Col.Body, "Your starter pack is waiting. Type !tutorial to open it.")
        end

        s:AlphaTo(0, 0.15, 0, function()
            if IsValid(s) then s:Remove() end
        end)
    end

    frame.OnRemove = function(s)
        if T.RewardFrame == s then
            T.RewardFrame = nil
            if s.State == "done" then
                for k in pairs(live) do
                    if k ~= "contextOpen" and k ~= "chatOpen" then live[k] = nil end
                end
            end
        end
    end

    if live.pendingResult then
        local r = live.pendingResult
        live.pendingResult = nil
        frame:SetResult(r.ok, r.test, r.final, r.msg)
    end

    return frame
end

local function ShowReward()
    local card = T.Card
    if IsValid(card) and not card.ExitAt and card.Shown then
        card:Finish(OpenReward)
        return
    end

    if IsValid(card) then card:Remove() end
    OpenReward()
end

local function Begin()
    if not live.offered or live.begun then return end
    live.begun = true
    T.BuildCard()
    SendOp(IN_READY)
end

local function OpenOffer()
    if not live.offered or live.begun then return end
    if IsValid(T.OfferFrame) then T.OfferFrame:Remove() end

    Warm({ 13, 14, 15, 16, 24, 34 })

    local o = C.Offer
    local info = live.offer or {}
    local reward = C.Reward
    local cases = reward.Cases or {}
    local hasCases = #cases > 0
    local secs = o.DeclineSeconds or 5
    local w = S(560)

    local bodyLines = Wrap(o.Body, jf(15), w - S(64))
    local hh = S(50) + #bodyLines * S(20) + S(12)

    local h = 40 + S(14) + hh + S(10) + S(102) + S(50) + S(32)
    if hasCases then h = h + S(222) end

    local frame = vgui.Create("XeninUI.Frame")
    T.OfferFrame = frame

    frame:SetSize(w, math.min(h, ScrH() - S(40)))
    frame:Center()
    frame:SetTitle(live.test and (o.Title .. " (test)") or o.Title)
    frame:MakePopup()
    frame:SetKeyboardInputEnabled(false)
    frame:SetAlpha(0)
    frame:AlphaTo(255, 0.18, 0)
    frame.OpenedAt = RealTime()
    frame.DeclineAt = frame.OpenedAt + secs
    frame.DeclineLeft = secs

    if IsValid(frame.closeBtn) then
        frame.closeBtn:SetVisible(false)
    end

    local note = frame:Add("Panel")
    note:Dock(BOTTOM)
    note:DockMargin(S(16), 0, S(16), S(12))
    note:SetTall(S(20))
    note.Paint = function(s, pw, ph)
        draw.SimpleText(Fit(o.DeclineNote, jf(13), pw), jf(13), pw / 2, ph / 2, Col.Faint, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    local bar = frame:Add("Panel")
    bar:Dock(BOTTOM)
    bar:DockMargin(S(16), 0, S(16), S(8))
    bar:SetTall(S(42))

    local decline = MUI.Button(bar, o.Decline .. " (" .. secs .. ")", "disabled", function()
        SendOp(IN_QUIT)
        T.Clear()
        chat.AddText(Accent(), "[MUTINY] ", Col.Body, "Type ", Accent(), "!tutorial", Col.Body, " any time to take the tour.")
    end, BUTTON)
    decline:Dock(LEFT)
    decline:DockMargin(0, 0, S(10), 0)
    decline:SetWide(S(170))

    local accept = MUI.Button(bar, o.Accept, "confirm", function()
        if not IsValid(frame) or frame.Accepted then return end
        frame.Accepted = true
        surface.PlaySound(SND_OBJ)
        frame:Remove()
        Begin()
    end, BUTTON)
    accept:Dock(FILL)

    local header = frame:Add("Panel")
    header:Dock(TOP)
    header:DockMargin(S(16), S(14), S(16), S(10))
    header:SetTall(hh)
    header.Paint = function(s, pw, ph)
        draw.RoundedBox(S(8), 0, 0, pw, ph, XeninUI.Theme.Navbar)
        draw.SimpleText("Free starter pack", jf(24), S(16), S(12), Col.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        for i, l in ipairs(bodyLines) do
            draw.SimpleText(l, jf(15), S(16), S(46) + (i - 1) * S(20), Col.Second, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        end
    end

    local money = frame:Add("Panel")
    money:Dock(TOP)
    money:DockMargin(S(16), 0, S(16), S(10))
    money:SetTall(S(92))
    money.Paint = function(s, pw, ph)
        draw.RoundedBox(S(8), 0, 0, pw, ph, XeninUI.Theme.Navbar)
        draw.SimpleText("Maximum cash reward", jf(14), S(16), S(14), Col.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
        local t = Ease((RealTime() - frame.OpenedAt - 0.3) / 1.3)
        Num(Cash(math.floor((reward.Money or 0) * t)), jf(34), S(16), S(38), Col.Money, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
    end

    if hasCases then
        local box = frame:Add("Panel")
        box:Dock(FILL)
        box:DockMargin(S(16), 0, S(16), S(10))
        box:DockPadding(S(12), S(40), S(12), S(12))

        local count = 0
        for _, c in ipairs(cases) do count = count + c.amount end

        local side = count .. (count == 1 and " case" or " cases")
        if (info.unlock or 0) > 0 then
            side = "Unlock after " .. Dur(info.unlock) .. " of play"
        end

        box.Paint = function(s, pw, ph)
            draw.RoundedBox(S(8), 0, 0, pw, ph, XeninUI.Theme.Navbar)
            draw.SimpleText("Full reward cases", jf(14), S(16), S(14), Col.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
            draw.SimpleText(side, jf(14), pw - S(16), S(14), Col.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_TOP)
        end

        local row = vgui.Create("Panel", box)
        row:Dock(FILL)

        local tiles = {}
        for i, entry in ipairs(cases) do
            tiles[i] = CaseTile(row, frame, entry, i)
        end

        row.PerformLayout = function(s, pw, ph)
            local n = #tiles
            local gap = S(10)
            local tw = math.floor((pw - gap * (n - 1)) / n)
            for i, tile in ipairs(tiles) do
                tile.BaseX = (i - 1) * (tw + gap)
                tile:SetSize(tw, ph - S(16))
                tile:SetPos(tile.BaseX, math.Round(S(16) * (1 - (tile.T or 0))))
            end
        end
    end

    frame.Think = function(s)
        if s.BaseThink then s:BaseThink() end
        if not s.DeclineLeft then return end

        local left = math.ceil(s.DeclineAt - RealTime())
        if left > 0 then
            if s.DeclineLeft ~= left then
                s.DeclineLeft = left
                decline.Label = o.Decline .. " (" .. left .. ")"
            end
            return
        end

        s.DeclineLeft = nil
        decline.Label = o.Decline
        decline:SetKind("secondary")
    end

    frame.OnRemove = function(s)
        if T.OfferFrame == s then T.OfferFrame = nil end
    end

    return frame
end

local function WaitIntro()
    if not live.offered or live.begun then return end

    if _lplualoader and _lplualoader.status == "waiting" then
        hook.Add("_lplualoader.finished", "MutinyTutorial", function()
            hook.Remove("_lplualoader.finished", "MutinyTutorial")
            timer.Simple(0.5, WaitIntro)
        end)
        return
    end

    local p = IntroPanel()
    if p then
        if p.MutinyTutorialHooked then return end
        p.MutinyTutorialHooked = true
        local old = p.OnRemove
        p.OnRemove = function(s, ...)
            if old then old(s, ...) end
            timer.Simple(0.8, WaitIntro)
        end
        return
    end

    OpenOffer()
end

net.Receive("MutinyTutorial", function()
    local op = net.ReadUInt(3)

    if op == OP_OFFER then
        local test = net.ReadBool()
        local offer = { unlock = net.ReadUInt(16) }
        Reset()
        live.offered = true
        live.test = test
        live.offer = offer
        WaitIntro()
        return
    end

    if op == OP_STATE then
        local st = { step = net.ReadUInt(6), objs = {}, at = RealTime() }
        local n = net.ReadUInt(3)
        for i = 1, n do
            st.objs[i] = { state = net.ReadUInt(2), count = net.ReadUInt(8) }
        end
        if net.ReadBool() then
            st.target = net.ReadVector()
        end
        local passIn = net.ReadFloat()
        if passIn >= 0 then
            st.passAt = st.at + passIn
        end
        st.test = net.ReadBool()
        local body = net.ReadString()
        local tips = {}
        for i = 1, n do tips[i] = net.ReadString() end

        local step = C.Steps[st.step]
        if not step then return end
        step.body = body
        for i, o in ipairs(step.objectives or {}) do
            local tip = tips[i]
            o.tip = tip ~= nil and tip ~= "" and tip or nil
        end
        live.state = st

        local card = T.Card
        if not IsValid(card) or card.ExitAt then
            card = T.BuildCard()
        end
        card:Push(st)
        return
    end

    if op == OP_REWARD then
        local rw = { money = net.ReadUInt(32), cases = {} }
        local n = net.ReadUInt(4)
        for i = 1, n do
            rw.cases[i] = { key = net.ReadString(), amount = net.ReadUInt(8) }
        end
        rw.test = net.ReadBool()
        rw.readyIn = net.ReadUInt(16)
        rw.unlock = net.ReadUInt(16)
        rw.note = net.ReadString()
        live.reward = rw
        live.pendingResult = nil
        ShowReward()
        return
    end

    if op == OP_RESULT then
        local r = { ok = net.ReadBool(), test = net.ReadBool(), final = net.ReadBool(), msg = net.ReadString() }

        if IsValid(T.RewardFrame) then
            T.RewardFrame:SetResult(r.ok, r.test, r.final, r.msg)
            return
        end

        live.pendingResult = r
        ShowReward()
        return
    end

    if op == OP_STOP then
        T.Clear()
    end
end)

if IsValid(T.Card) or IsValid(T.RewardFrame) or IsValid(T.OfferFrame) then
    Reset()
end

