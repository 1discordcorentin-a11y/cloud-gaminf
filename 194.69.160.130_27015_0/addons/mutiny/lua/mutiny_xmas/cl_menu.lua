-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_xmas/cl_menu.lua
local X = MutinyXmas
local A = X.Advent
local T = X.Tree

X.Menu = X.Menu or {}
X.AdventState = X.AdventState or { status = {}, community = {}, feed = {}, today = 0, ribbons = 0 }
X.BoardState = X.BoardState or { weeks = {}, current = 0 }

local M = X.Menu
M.Build = "menu-20261201"
local Adv = X.AdventState
local Board = X.BoardState

local function RewardSound()
    return file.Exists("sound/ui/achievement_earned.wav", "GAME") and "ui/achievement_earned.wav" or "garrysmod/save_load1.wav"
end

local C = {
    Text = Color(255, 255, 255),
    Body = Color(220, 220, 220),
    Second = Color(180, 180, 180),
    Muted = Color(150, 150, 150),
    Faint = Color(105, 105, 105),
    Row = Color(49, 49, 49),
    RowSel = Color(56, 56, 56),
    Stage = Color(24, 24, 24),
    Floor = Color(36, 36, 36),
    Contact = Color(0, 0, 0, 70),
    Well = Color(30, 30, 30),
    Shade = Color(38, 38, 38),
    Holly = Color(201, 55, 76),
    HollyText = Color(232, 92, 110),
    Pine = Color(62, 158, 106),
    PineDeep = Color(47, 108, 77),
    Frost = Color(191, 227, 255),
    Gold = Color(230, 194, 122),
    GoldDeep = Color(176, 140, 76),
    Silver = Color(210, 218, 228),
    Snow = Color(238, 243, 247),
    Dark = Color(21, 21, 21),
    Veil = Color(30, 30, 30, 250),
    Tag = Color(240, 232, 214),
    TagLate = Color(190, 184, 170),
    TagText = Color(48, 40, 34),
    TagDim = Color(74, 74, 74),
    TagDimText = Color(170, 170, 170),
}

local KINDS = {
    holly = { Color(201, 55, 76), Color(216, 70, 92), Color(255, 255, 255) },
    pine = { Color(62, 158, 106), Color(74, 176, 120), Color(255, 255, 255) },
    secondary = { Color(49, 49, 49), Color(56, 56, 56), Color(220, 220, 220) },
    disabled = { Color(30, 30, 30), Color(30, 30, 30), Color(105, 105, 105) },
}

local GREY = Color(47, 47, 47)
local HOV = Color(255, 255, 255, 0)

local function Mix(a, b, f)
    return Color(math.Round(a.r + (b.r - a.r) * f), math.Round(a.g + (b.g - a.g) * f), math.Round(a.b + (b.b - a.b) * f))
end

local function Look(box, ribbon, toGrey)
    local b = Mix(box, GREY, toGrey)
    local r = Mix(ribbon, GREY, toGrey)

    return { box = b, ribbon = r, mark = Mix(b, color_black, 0.13), edge = Mix(r, color_black, 0.22), lid = Mix(b, color_white, 0.12) }
end

local function Paper(box, ribbon, kind)
    return { box = box, ribbon = ribbon, kind = kind, full = Look(box, ribbon, 0), late = Look(box, ribbon, 0.2), dim = Look(box, ribbon, 0.62) }
end

local SCHEMES = {
    Paper(Color(201, 55, 76), Color(230, 194, 122), 1),
    Paper(Color(62, 158, 106), Color(238, 243, 247), 2),
    Paper(Color(150, 194, 228), Color(201, 55, 76), 3),
    Paper(Color(232, 236, 240), Color(62, 158, 106), 1),
}
local GOLD_PAPER = Paper(Color(230, 194, 122), Color(201, 55, 76), 2)
local SANTA_PAPER = Paper(Color(201, 55, 76), Color(238, 243, 247), 3)

local TIER = { common = 0.2, rare = 0.4, epic = 0.6, legendary = 0.8, mythical = 1 }
local RARITY = { common = "Common", rare = "Rare", epic = "Epic", legendary = "Legendary", mythical = "Mythical" }

local white = Material("vgui/white")
local artwork = {
    gift=Material("bricks_server/unboxing_rewards.png","smooth"),
    tree=Material("scb/emojis/evergreen_tree.png","smooth"),
    clock=Material("bricks_server/time.png","smooth"),
    lock=Material("bricks_server/unboxing_lock.png","smooth"),
    tick=Material("bricks_server/unboxing_tick_64.png","smooth"),
    credits=Material("scb/emojis/ticket.png","smooth"),
    scrap=Material("xenin/gear.png","smooth"),
    snow=Material("scb/emojis/snowflake.png","smooth"),
    stamp=Material("scb/emojis/ticket.png","smooth"),
    bell=Material("scb/emojis/bell.png","smooth"),
    boost=Material("bricks_server/time.png","smooth"),
    toy=Material("scb/emojis/snowman.png","smooth"),
}
local function Picture(mat,x,y,w,h,col)
    surface.SetMaterial(mat)
    surface.SetDrawColor(col or color_white)
    surface.DrawTexturedRect(x,y,w,h)
end

local treeIcon=artwork.tree
local cupLevels={}
for _,size in ipairs({256,128,64,32}) do
    local texture=GetRenderTargetEx("MtyNiceListCup"..size,size,size,RT_SIZE_NO_CHANGE,MATERIAL_RT_DEPTH_NONE,bit.bor(4,8),0,IMAGE_FORMAT_RGBA8888)
    local material=CreateMaterial("MtyNiceListCupMat"..size,"UnlitGeneric",{["$basetexture"]=texture:GetName(),["$translucent"]="1",["$vertexalpha"]="1",["$vertexcolor"]="1"})
    cupLevels[#cupLevels+1]={texture=texture,material=material,size=size}
end
artwork.trophy=cupLevels[#cupLevels].material
hook.Add("PostRender","MutinyXmas.NiceListCup",function()
    render.PushRenderTarget(cupLevels[1].texture)
    render.Clear(255,255,255,0)
    cam.Start2D()
    draw.NoTexture()
    surface.SetDrawColor(255,255,255)
    render.OverrideBlend(true,BLEND_ONE,BLEND_ZERO,BLENDFUNC_ADD,BLEND_ONE,BLEND_ZERO,BLENDFUNC_ADD)
    for _, side in ipairs({-1,1}) do
        local function handle(t, inset)
            local u=1-t
            local x=u*u*u*60+3*u*u*t*(120-inset)+3*u*t*t*(110-inset)+t*t*t*36
            local y=u*u*u*(58+inset)+3*u*u*t*(51+inset)+3*u*t*t*(112-inset)+t*t*t*(131-inset)
            return {x=128+side*x,y=y}
        end
        for n=0,19 do
            local a,b=n/20,(n+1)/20
            local p,q,r,s=handle(a,0),handle(b,0),handle(b,12),handle(a,12)
            surface.DrawPoly(side==1 and {p,q,r,s} or {s,r,q,p})
        end
    end
    surface.DrawPoly({{x=63,y=49},{x=193,y=49},{x=188,y=80},{x=180,y=103},{x=167,y=123},
        {x=152,y=138},{x=137,y=147},{x=119,y=147},{x=104,y=138},{x=89,y=123},{x=76,y=103},{x=68,y=80}})
    draw.RoundedBox(5,59,39,138,13,color_white)
    draw.RoundedBox(3,115,143,26,8,color_white)
    surface.SetDrawColor(255,255,255)
    surface.DrawRect(122,149,12,25)
    draw.NoTexture()
    surface.DrawPoly({{x=122,y=170},{x=134,y=170},{x=141,y=181},{x=161,y=188},{x=95,y=188},{x=115,y=181}})
    draw.RoundedBox(3,91,186,74,10,color_white)
    draw.RoundedBox(3,82,196,92,13,color_white)
    cam.End2D()
    render.PopRenderTarget()
    render.PushFilterMin(TEXFILTER.LINEAR)
    for i=2,#cupLevels do
        local level=cupLevels[i]
        render.PushRenderTarget(level.texture)
        cam.Start2D()
        Picture(cupLevels[i-1].material,0,0,level.size,level.size,color_white)
        cam.End2D()
        render.PopRenderTarget()
    end
    render.PopFilterMin()
    render.OverrideBlend(false)
    hook.Remove("PostRender","MutinyXmas.NiceListCup")
end)
local treeMask=GetRenderTarget("MtyAdventNavTree",64,64)
artwork.tree=CreateMaterial("MtyAdventNavTreeMat","UnlitGeneric",{["$basetexture"]=treeMask:GetName(),["$translucent"]="1",["$vertexalpha"]="1",["$vertexcolor"]="1"})
hook.Add("PostRender","MutinyXmas.AdventTreeIcon",function()
    render.PushRenderTarget(treeMask)
    render.Clear(255,255,255,0,true,true)
    cam.Start2D()
    render.OverrideColorWriteEnable(true,false)
    render.OverrideAlphaWriteEnable(true,true)
    render.OverrideBlend(true,BLEND_ONE,BLEND_ZERO,BLENDFUNC_ADD,BLEND_ONE,BLEND_ZERO,BLENDFUNC_ADD)
    Picture(treeIcon,0,0,64,64)
    render.OverrideBlend(false)
    render.OverrideAlphaWriteEnable(false)
    render.OverrideColorWriteEnable(false)
    cam.End2D()
    render.PopRenderTarget()
    hook.Remove("PostRender","MutinyXmas.AdventTreeIcon")
end)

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

local function Fit(text, font, maxWidth)
    text = tostring(text or "")
    surface.SetFont(font)
    if surface.GetTextSize(text) <= maxWidth then return text end

    if surface.GetTextSize("...") > maxWidth then return "" end
    text = utf8.force(text)
    local low, high = 0, utf8.len(text)
    while low < high do
        local mid = math.ceil((low + high) / 2)
        if surface.GetTextSize(utf8.sub(text, 1, mid) .. "...") <= maxWidth then
            low = mid
        else
            high = mid - 1
        end
    end
    return low == 0 and "..." or utf8.sub(text, 1, low) .. "..."
end

local function Wrap(text, font, maxWidth)
    surface.SetFont(font)
    text = string.gsub(tostring(text or ""), "\n", " ")

    local lines, cur = {}, ""

    for _, word in ipairs(string.Explode(" ", text)) do
        local try = cur == "" and word or (cur .. " " .. word)

        if cur ~= "" and surface.GetTextSize(try) > maxWidth then
            lines[#lines + 1] = cur
            cur = word
        else
            cur = try
        end
    end

    if cur ~= "" then lines[#lines + 1] = cur end

    return lines
end

local function Hover(pnl, on)
    pnl.HoverAmt = Lerp(FrameTime() * 12, pnl.HoverAmt or 0, on and 1 or 0)
    return pnl.HoverAmt
end

local function ClippedHint(panel, value)
    if panel.AdventHint == value then return end
    panel.AdventHint = value
    if value then
        if MutinyHUD and MutinyHUD.Tooltip then MutinyHUD.Tooltip(panel, value) end
    else
        panel:SetTooltip(nil)
        panel:SetTooltipPanelOverride(nil)
    end
end

local function Press(pnl)
    local target = (pnl:IsHovered() and input.IsMouseDown(MOUSE_LEFT)) and 1 or 0
    pnl.PressAmt = target == 1 and 1 or Lerp(FrameTime() * 12, pnl.PressAmt or 0, 0)
    return math.Round(pnl.PressAmt)
end

local function Button(parent, label, kind, onClick)
    local btn = vgui.Create("XeninUI.ButtonV2", parent)
    btn:SetText("")
    btn.Label = label

    btn.SetKind = function(s, k)
        local def = KINDS[k] or KINDS.secondary
        s.Kind = k
        if s.EndAnimations then s:EndAnimations() end
        s:SetSolidColor(def[1])
        s:SetHoverColor(def[2])
        s:SetTextColor(def[3])
        s.TextCol = def[3]
        s:SetCursor(k == "disabled" and "arrow" or "hand")
    end

    btn:SetKind(kind or "secondary")

    if btn.SetRoundness then btn:SetRoundness(S(6)) end

    btn.PaintOver = function(s, w, h)
        draw.SimpleText(s.Label or "", h < S(34) and jf(14) or jf(16), w / 2, h / 2, s.TextCol or color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
    end

    btn.DoClick = function(s)
        if s.Kind == "disabled" then return end
        if onClick then onClick(s) end
    end

    return btn
end

local function Alpha(col, a)
    return Color(col.r, col.g, col.b, (col.a or 255) * a)
end

local function Shade(col, f)
    return Color(col.r * f, col.g * f, col.b * f, col.a or 255)
end

local function Flake(cx, cy, r, col)
    local width = math.max(1.5, r * 0.16)

    surface.SetMaterial(white)
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)

    for i = 0, 5 do
        local a = i * 60 + 90
        local rad = math.rad(a)
        local c, s = math.cos(rad), -math.sin(rad)

        surface.DrawTexturedRectRotated(cx + c * r * 0.5, cy + s * r * 0.5, r, width, a)

        local bx, by = cx + c * r * 0.6, cy + s * r * 0.6
        local twig = r * 0.34
        local ra, rb = math.rad(a + 45), math.rad(a - 45)
        surface.DrawTexturedRectRotated(bx + math.cos(ra) * twig * 0.5, by - math.sin(ra) * twig * 0.5, twig, width, a + 45)
        surface.DrawTexturedRectRotated(bx + math.cos(rb) * twig * 0.5, by - math.sin(rb) * twig * 0.5, twig, width, a - 45)
    end
end


local function Seg(x1, y1, x2, y2, t)
    local dx, dy = x2 - x1, y2 - y1

    surface.DrawTexturedRectRotated((x1 + x2) / 2, (y1 + y2) / 2, math.sqrt(dx * dx + dy * dy) + t * 0.7, t, math.deg(math.atan2(-dy, dx)))
end

local function Bow(cx, cy, u, col, knot)
    local t = math.max(2, u * 0.22)

    surface.SetMaterial(white)
    surface.SetDrawColor(col.r, col.g, col.b, 255)

    for side = -1, 1, 2 do
        local ax, ay = cx + side * u * 1.22, cy - u * 0.56
        local bx, by = cx + side * u * 1.28, cy + u * 0.34

        Seg(cx, cy, ax, ay, t)
        Seg(ax, ay, bx, by, t)
        Seg(bx, by, cx, cy, t)
        Seg(cx, cy, cx + side * u * 0.72, cy + u * 0.92, t)
    end

    local k = math.max(3, math.Round(u * 0.42))
    draw.RoundedBox(math.max(1, math.floor(k * 0.3)), math.Round(cx - k / 2), math.Round(cy - k / 2), k, k, knot or col)
end

local function Pattern(kind, x, y, w, h, col, s)
    surface.SetDrawColor(col.r, col.g, col.b, 255)

    local step = math.max(S(12), math.Round(s * 0.24))

    if kind == 1 then
        local lh = math.max(2, math.Round(step * 0.34))

        for py = y + step * 0.5, y + h - step * 0.5, step do
            surface.DrawRect(x, math.Round(py), w, lh)
        end

        return
    end

    surface.SetMaterial(white)

    local d = kind == 2 and math.Round(step * 0.27) or math.Round(step * 0.42)
    local thin = math.max(2, math.Round(step * 0.08))
    local row = 0

    for py = y + step * 0.55, y + h - step * 0.4, step * 0.72 do
        local off = (row % 2) * step * 0.5

        for px = x + step * 0.55 + off, x + w - step * 0.45, step do
            if kind == 2 then
                surface.DrawTexturedRectRotated(px, py, d, d, 45)
            else
                surface.DrawTexturedRectRotated(px, py, d, thin, row % 2 == 0 and 45 or -45)
            end
        end

        row = row + 1
    end
end

local function Box(cx, base, s, look, kind, bowMul, bare)
    local bw, bh = math.Round(s), math.Round(s * 0.74)
    local lidH = math.Round(s * 0.2)
    local over = math.Round(s * 0.06)
    local x, y = math.Round(cx - bw / 2), math.Round(base - bh)
    local r = math.max(2, math.Round(s * 0.05))
    local rw = math.max(4, math.Round(s * 0.13))
    local e = math.max(1, S(1))
    local rx = math.Round(cx - rw / 2)
    local rib, edge, mark = look.ribbon, look.edge, look.mark

    draw.RoundedBoxEx(r, x, y + lidH - r, bw, bh - lidH + r, look.box, false, false, true, true)
    Pattern(kind, x, y + lidH, bw, bh - lidH, mark, s)

    surface.SetDrawColor(mark.r, mark.g, mark.b, 255)
    surface.DrawRect(x, y + lidH, bw, math.max(2, math.Round(s * 0.035)))

    if not bare then
        surface.SetDrawColor(rib.r, rib.g, rib.b, 255)
        surface.DrawRect(rx, y + lidH, rw, bh - lidH)
        surface.SetDrawColor(edge.r, edge.g, edge.b, 255)
        surface.DrawRect(rx, y + lidH, e, bh - lidH)
        surface.DrawRect(rx + rw - e, y + lidH, e, bh - lidH)
    end

    draw.RoundedBox(r, x - over, y, bw + over * 2, lidH, look.lid)

    if bare then return end

    surface.SetDrawColor(rib.r, rib.g, rib.b, 255)
    surface.DrawRect(rx, y, rw, lidH)
    surface.SetDrawColor(edge.r, edge.g, edge.b, 255)
    surface.DrawRect(rx, y, e, lidH)
    surface.DrawRect(rx + rw - e, y, e, lidH)

    local u = s * 0.2 * (bowMul or 1)
    Bow(cx, y - u * 0.3, u, rib, edge)
end

local function Tag(x, y, text, bg, fg, font)
    surface.SetFont(font)

    local tw, th = surface.GetTextSize(text)
    local w, h = math.max(tw + S(12), S(26)), th + S(4)

    draw.RoundedBox(S(4), math.Round(x - w / 2), y, w, h, bg)
    draw.SimpleText(text, font, x, y + h / 2, fg, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

    return w, h
end

 local function CaseConfig(id)
    local cases = BRICKS_SERVER and BRICKS_SERVER.CONFIG and BRICKS_SERVER.CONFIG.UNBOXING and BRICKS_SERVER.CONFIG.UNBOXING.Cases

    return cases and cases[tonumber(id) or id]
end

local function RarityColor(rarity, fallback)
    if not rarity or not BRICKS_SERVER or not BRICKS_SERVER.Func or not BRICKS_SERVER.Func.GetRarityInfo then return fallback or C.Body end

    local ok, col = pcall(function()
        return BRICKS_SERVER.Func.GetRarityColor(BRICKS_SERVER.Func.GetRarityInfo(rarity))
    end)

    if ok and col and col.r and col.g and col.b then return Color(col.r,col.g,col.b) end
    return fallback or C.Body
end

local function RewardColor(reward)
    if reward.kind == "currency" or reward.kind == "title" then return C.Frost end
    if reward.kind == "wrapped" then return C.HollyText end

    if reward.kind == "item" then
        local _,item=X.ItemName(reward.key or reward.id)
        if item and item.Rarity then return RarityColor(item.Rarity) end
    end
    if reward.kind == "case" then
        local case = CaseConfig(reward.id)
        if case and case.Rarity then return RarityColor(case.Rarity) end
    end

    return RarityColor(RARITY[reward.tier or "common"], C.Body)
end

local function Score(reward)
    if reward.tier == "mythical" then return 9 end
    if reward.id == "courierbell" then return 8 end
    if reward.kind == "case" and tonumber(reward.id) == 69881 then return 6 end
    if reward.kind == "toy" or reward.kind == "snowday" or reward.kind == "item" then return 5 end
    if reward.kind == "case" then return 4 end
    if reward.kind == "scrap" or reward.kind == "boost" then return 3 end
    if reward.kind == "wrapped" then return 2 end

    return 1
end

local function Headline(rewards)
    local best, bestScore = nil, -1

    for _, r in ipairs(rewards or {}) do
        local v = Score(r)
        if v > bestScore then best, bestScore = r, v end
    end

    return best
end

local function RewardsText(rewards, skip)
    local parts = {}

    for _, r in ipairs(rewards or {}) do
        if r ~= skip then parts[#parts + 1] = r.text or X.RewardText(r) end
    end

    return table.concat(parts, ", ")
end

local function Played()
    local elapsed = math.max(0, CurTime() - (Adv.at or CurTime()))
    if Adv.reset and elapsed >= Adv.reset then return (elapsed - Adv.reset) % 86400 end
    return math.min((Adv.played or 0) + elapsed, 131071)
end

local function GateText()
    if not X.Active() then
        local left = X.SeasonStart() - X.Now()
        if left > 0 then return "Opens in " .. X.Clock(left) end

        return "Calendar closed"
    end

    if not Adv.loaded then return "Loading calendar" end
    if not Adv.open then return "Calendar closed" end
    if not Adv.hoursOk then return "Requires " .. A.Cfg().MinTotalHours .. " hours on MUTINY" end

    local need = (Adv.minPlay or A.Cfg().MinPlaySeconds) - Played()
    if need > 0 then
        local minutes = math.ceil(need / 60)
        local hours = math.floor(minutes / 60)
        local rest = minutes % 60
        local time = hours > 0 and (hours .. "h" .. (rest > 0 and " " .. rest .. "m" or "")) or (minutes .. " min")
        return "Play " .. time .. " more today"
    end
end

local function Today()
    return Adv.today or 0
end

local function DoorReward(day)
    local door = A.Door(day)
    if not door then return nil, {} end

    local st = Adv.status[day]
    if st ~= A.OPENED and st ~= A.RIBBON then return nil, {} end
    local draw = Adv.draws and Adv.draws[day] or 0
    local list = A.DoorGift(day, draw, st == A.RIBBON)
    local find = Adv.finds and A.Cfg().RareFinds[Adv.finds[day]]
    if find then list[#list + 1] = find.reward end
    if (draw == 0 and Adv.community[day]) or (Adv.bonuses and Adv.bonuses[day]) then
        for _, r in ipairs(door.community or {}) do list[#list + 1] = r end
    end

    return Headline(list), list
end

local function FinaleRewards()
    local tiers = A.Cfg().Finale.Tiers
    local tierIndex = tiers[Adv.claimedTier or 0] and Adv.claimedTier or A.Tier(Adv.ribbons or 0, Adv.minutes or 0)
    local sack = tiers[tierIndex].sacks[Adv.finaleChoice or 0]
    local rewards = sack and sack.rewards or {}
    return Headline(rewards), rewards, tierIndex, tiers[tierIndex]
end

local function SendOpen(day, choice)
    net.Start(X.Net.AdventOpen)
    net.WriteUInt(day, 6)
    net.WriteUInt(choice or 0, 2)
    net.SendToServer()
end

local function RequestAdvent()
    net.Start(X.Net.Advent)
    net.SendToServer()
end

local function Bar(x, y, w, h, frac, col)
    draw.RoundedBox(h / 2, x, y, w, h, C.Well)
    if frac > 0 then
        draw.RoundedBox(h / 2, x, y, math.max(h, w * math.Clamp(frac, 0, 1)), h, col)
    end
end

local function DrawFlakes(x, y, text, font, col, alignRight)
    surface.SetFont(font)
    local tw, th = surface.GetTextSize(text)
    local icon = math.Round(th * 0.8)
    local total = icon + S(6) + tw
    local ix = alignRight and (x - total) or x

    Flake(ix + icon / 2, y, icon / 2, col)
    draw.SimpleText(text, font, ix + icon + S(6), y, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)

    return total
end

local numAdv = {}

local function Num(text, font, x, y, col, ax, ay)
    text = tostring(text)
    surface.SetFont(font)

    local adv = numAdv[font]
    if not adv then
        adv = surface.GetTextSize("0")
        numAdv[font] = adv
    end

    local total = 0
    for i = 1, #text do
        local ch = string.sub(text, i, i)
        total = total + ((ch >= "0" and ch <= "9") and adv or surface.GetTextSize(ch))
    end

    local sx = x
    if ax == TEXT_ALIGN_RIGHT then sx = x - total elseif ax == TEXT_ALIGN_CENTER then sx = x - total / 2 end
    ay = ay or TEXT_ALIGN_TOP

    for i = 1, #text do
        local ch = string.sub(text, i, i)
        if ch >= "0" and ch <= "9" then
            draw.SimpleText(ch, font, sx + adv / 2, y, col, TEXT_ALIGN_CENTER, ay)
            sx = sx + adv
        else
            draw.SimpleText(ch, font, sx, y, col, TEXT_ALIGN_LEFT, ay)
            sx = sx + surface.GetTextSize(ch)
        end
    end

    return total
end

local function TextW(text, font)
    surface.SetFont(font)
    return (surface.GetTextSize(text))
end

local unitCircles, scratchVerts = {}, {}

local function Ellipse(cx, cy, rx, ry, verts, col)
    local unit = unitCircles[verts]
    if not unit then
        unit = {}
        for i = 0, verts - 1 do
            local a = (i / verts) * math.pi * 2
            unit[i + 1] = { math.cos(a), math.sin(a) }
        end
        unitCircles[verts] = unit
    end

    local pts = scratchVerts[verts]
    if not pts then
        pts = {}
        for i = 1, verts do pts[i] = { x = 0, y = 0, u = 0, v = 0 } end
        scratchVerts[verts] = pts
    end

    for i = 1, verts do
        pts[i].x = cx + unit[i][1] * rx
        pts[i].y = cy + unit[i][2] * ry
    end

    draw.NoTexture()
    surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
    surface.DrawPoly(pts)
end

local wraps = {
    { 1, Color(181, 48, 58), Color(57, 34, 38) },
    { 2, Color(54, 145, 118), Color(27, 49, 46) },
    { 3, Color(110, 159, 191), Color(32, 48, 59) },
    { 2, Color(199, 146, 72), Color(58, 47, 32) },
    { 1, Color(157, 102, 155), Color(48, 38, 52) },
    { 3, Color(226, 191, 115), Color(61, 48, 30) },
}

local function WrapIndex(day)
    return day == A.FINALE and 6 or (day - 1 + math.floor((day - 1) / 5) * 2) % 5 + 1
end

local function GiftPath(index)
    local cfg = X.Config.Presents
    return cfg and cfg.Models[wraps[index][1]]
end

local function GiftCamera(ent)
    local lo, hi = ent:GetModelBounds()
    local centre = (lo + hi) * 0.5
    local radius = math.max(hi.z - lo.z, (hi.x - lo.x) * 1.15, (hi.y - lo.y) * 1.15)
    return centre, centre + Vector(1.65, -2.15, 1.4):GetNormalized() * radius * 2.75
end

local thumbs, pending = {}, {}
local function PaintGift(index, x, y, size, dim)
    dim = dim or 0
    local mat = thumbs[index]
    if mat then
        local v = math.Round(255 * (1 - dim))
        surface.SetMaterial(mat)
        surface.SetDrawColor(v, v, v, 255)
        surface.DrawTexturedRect(x - size / 2, y - size / 2, size, size)
        return
    end
    if (pending[index] or 0) <= RealTime() then pending[index] = 0 end
    local paper = index == 6 and GOLD_PAPER or SCHEMES[(index - 1) % #SCHEMES + 1]
    Box(x, y + size * 0.27, size * 0.62, dim >= .4 and paper.dim or dim > 0 and paper.late or paper.full, paper.kind, 1)
end

local function thumbnail(name, ent, centre, eye, colour, size)
    local rt=GetRenderTarget(name,size,size)
    render.PushRenderTarget(rt)
    render.Clear(0,0,0,0,true,true)
    cam.Start3D(eye,(centre-eye):Angle(),30,0,0,size,size,1,1024)
    render.SuppressEngineLighting(true)
    render.ResetModelLighting(.42,.44,.5)
    render.SetModelLighting(BOX_TOP,1.15,1.12,1.05)
    render.SetModelLighting(BOX_RIGHT,.74,.85,1)
    render.SetModelLighting(BOX_FRONT,1.05,.90,.80)
    local r,g,b=render.GetColorModulation()
    render.SetColorModulation(colour.r/255,colour.g/255,colour.b/255)
    render.OverrideAlphaWriteEnable(true,true)
    ent:DrawModel()
    render.OverrideAlphaWriteEnable(false)
    render.SetColorModulation(r,g,b)
    render.SuppressEngineLighting(false)
    cam.End3D()
    render.PopRenderTarget()
    return CreateMaterial(name.."_mat","UnlitGeneric",{
        ["$basetexture"]=rt:GetName(),["$translucent"]="1",["$vertexalpha"]="1",["$vertexcolor"]="1"
    })
end

hook.Add("PostRender", "MutinyXmas.AdventModels", function()
    for index,retry in pairs(pending) do
        if RealTime()<retry then continue end
        local path=GiftPath(index)
        if not path or not file.Exists(path,"GAME") then pending[index]=RealTime()+10 return end
        local ent=ClientsideModel(path,RENDERGROUP_OTHER)
        if not IsValid(ent) then pending[index]=RealTime()+10 return end
        ent:SetNoDraw(true)
        local colour=wraps[index][2]
        ent:SetColor(colour)
        local centre,eye=GiftCamera(ent)
        thumbs[index]=thumbnail("mty_advent_gift26_"..index,ent,centre,eye,colour,256)
        ent:Remove()
        pending[index]=nil
        return
    end
end)

local bagArt, bagCheck = nil, 0

local function BagArt()
    local accessories = MUTINY_CHRISTMAS_ACCESSORIES
    local slot = accessories and BRICKS_SERVER and BRICKS_SERVER.DEVCONFIG and BRICKS_SERVER.DEVCONFIG.UnboxingCaseModels
    slot = slot and slot[accessories.CaseSlot]
    if slot and slot.Model == accessories.BagModel then return end
    if bagArt then return bagArt end
    if RealTime() < bagCheck then return end
    bagCheck = RealTime() + 10

    if file.Exists("materials/mutiny/advent/bag.png", "GAME") then
        local mat = Material("mutiny/advent/bag.png", "smooth noclamp")
        local w, h = mat:GetInt("$realwidth") or 0, mat:GetInt("$realheight") or 0
        if w <= 0 then w = mat:Width() end
        if h <= 0 then h = mat:Height() end
        if w > 0 and h > 0 then bagArt = { mat = mat, w = w, h = h } end
    end

    return bagArt
end

local rewardIcons={currency=artwork.snow,snowday=artwork.stamp,jobcredits=artwork.credits,wrapped=artwork.gift,case=artwork.gift,
    item=artwork.gift,title=artwork.snow,scrap=artwork.scrap,boost=artwork.boost,toy=artwork.toy}
local function RewardArt(r)
    return r.id=="courierbell" and artwork.bell or rewardIcons[r.kind] or artwork.gift
end

local function RewardIcon(r,x,y,size)
    local bag=r.kind=="case" and tonumber(r.id)==805000 and BagArt()
    if bag then
        local scale=math.min(size/bag.w,size/bag.h)
        local w,h=bag.w*scale,bag.h*scale
        Picture(bag.mat,x+(size-w)/2,y+(size-h)/2,w,h)
    else
        Picture(RewardArt(r),x,y,size,size)
    end
end

local function ItemData(r)
    if r.kind=="case" then return CaseConfig(tonumber(r.id)) end
    if r.kind=="item" then return select(2,X.ItemName(r.key or r.id)) end
end

local function CreditPrint(panel,r)
    local amount=tostring(r.amount or (r.text or ""):match("%d+") or "")
    panel.Paint=function(_,w,h)
        local width=math.min(w*.87,h*1.38)
        local height=width*.52
        local x,y=(w-width)/2,(h-height)/2
        local stub=x+width*.73
        local compact=width<105
        local edge=math.max(1,width*.012)
        local ink=Color(55,34,48)
        local gold=Color(231,197,130)
        draw.RoundedBox(width*.04,x,y+edge*2,width,height,Color(29,22,31,220))
        draw.RoundedBox(width*.04,x,y,width,height,gold)
        draw.RoundedBox(width*.032,x+edge,y+edge,width-edge*2,height-edge*2,ink)
        surface.SetDrawColor(188,134,100,70)
        for ring=1,3 do
            local px,py
            for i=0,80 do
                local a=i*math.pi/40
                local wave=1+math.cos(a*11)*.15
                local nx=x+width*.19+math.cos(a)*height*(.20+ring*.033)*wave
                local ny=y+height*.52+math.sin(a)*height*(.20+ring*.033)*wave
                if px then surface.DrawLine(px,py,nx,ny) end
                px,py=nx,ny
            end
        end
        surface.SetDrawColor(gold)
        for i=1,7 do surface.DrawRect(stub,y+height*i/9,edge,height*.043) end
        if compact then
            Picture(artwork.gift,x+width*.34,y+height*.25,height*.48,height*.48,gold)
            return
        end
        local function face(size)
            return jf(size*width/math.max(1,S(310)))
        end
        draw.SimpleText("MUTINY",face(15),x+width*.35,y+height*.30,gold,TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER)
        draw.SimpleText("Custom Job",face(23),x+width*.35,y+height*.50,color_white,TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER)
        draw.SimpleText("Credits",face(14),x+width*.35,y+height*.69,gold,TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER)
        if amount~="" then draw.SimpleText(amount,face(40),stub+width*.135,y+height*.5,gold,TEXT_ALIGN_CENTER,TEXT_ALIGN_CENTER) end
    end
end

local function FrameReward(model)
    local ent=model:GetEntity()
    if not IsValid(ent) then return end
    local lo,hi=ent:GetModelBounds()
    local focus=(lo+hi)*.5
    local dir=(model:GetCamPos()-model:GetLookAt()):GetNormalized()
    local view=(-dir):Angle()
    local right,up=view:Right(),view:Up()
    local angle=math.tan(math.rad(model:GetFOV()*.5))*.84
    local distance=1
    for _,x in ipairs({lo.x,hi.x}) do
        for _,y in ipairs({lo.y,hi.y}) do
            for _,z in ipairs({lo.z,hi.z}) do
                local point=Vector(x,y,z)-focus
                distance=math.max(distance,point:Dot(dir)+math.max(math.abs(point:Dot(right)),math.abs(point:Dot(up)))/angle)
            end
        end
    end
    model:SetLookAt(focus)
    model:SetCamPos(focus+dir*distance)
end

local function RewardDisplay(parent,r)
    local def=ItemData(r)
    if def and not (r.kind=="case" and tonumber(r.id)==805000 and BagArt()) then
        local display=parent:Add("bricks_server_unboxing_itemdisplay_x")
        display:SetItemData(string.upper(r.kind),def)
        display:SetMouseInputEnabled(false)
        display:SetKeyboardInputEnabled(false)
        if IsValid(display.itemModel) then
            display.itemModel:SetAmbientLight(Color(156,151,149))
            display.itemModel:SetDirectionalLight(BOX_LEFT,Color(210,197,183))
            display.itemModel:SetDirectionalLight(BOX_TOP,Color(239,220,200))
            if X.GearPreview then X.GearPreview(display.itemModel,r.key or r.id) end
            FrameReward(display.itemModel)
        end
        return display
    end
    local panel=parent:Add("Panel")
    panel:SetMouseInputEnabled(false)
    if r.kind=="jobcredits" then CreditPrint(panel,r) return panel end
    panel.Paint=function(_,w,h)
        local size=math.min(w,h)*.70
        RewardIcon(r,(w-size)/2,(h-size)/2,size)
    end
    return panel
end

local function Ease(t)
    t=math.Clamp(t,0,1)
    return t*t*(3-2*t)
end

local parcelParts={
    {"bow","lid","base"},
    {"lid","base"},
    {"base","lid"},
}

local function ParcelScene(parent,index)
    local model=parent:Add("DModelPanel")
    local path=GiftPath(index)
    model:SetMouseInputEnabled(false)
    model:SetKeyboardInputEnabled(false)
    if not path or not file.Exists(path,"GAME") then return model end
    model:SetModel(path)
    local ent=model:GetEntity()
    if not IsValid(ent) then return model end
    local lo,hi=ent:GetModelBounds()
    local centre=(lo+hi)*.5
    local size=math.max(hi.x-lo.x,hi.y-lo.y,hi.z-lo.z)
    model:SetLookAt(centre+Vector(0,0,size*.08))
    model:SetCamPos(centre+Vector(1.6,-2,1.1):GetNormalized()*size*2.82)
    model:SetFOV(32)
    model:SetColor(wraps[index][2])
    model:SetAmbientLight(Color(150,148,152))
    model:SetDirectionalLight(BOX_TOP,Color(250,237,216))
    model:SetDirectionalLight(BOX_RIGHT,Color(170,196,230))
    local parts={}
    local bowHeight=0
    for i,role in ipairs(parcelParts[wraps[index][1]]) do
        local fragment=string.StripExtension(path).."_break0"..i..".mdl"
        if not file.Exists(fragment,"GAME") then continue end
        local piece=ClientsideModel(fragment,RENDERGROUP_OTHER)
        if not IsValid(piece) then continue end
        piece:SetNoDraw(true)
        local low,high=piece:GetModelBounds()
        if role=="bow" then bowHeight=high.z-low.z end
        parts[#parts+1]={model=piece,role=role,lo=low,hi=high}
    end
    model.LayoutEntity=function(s,m)
        local shake=Ease(((s.Elapsed or 0)-.1)/.5)
        m:SetAngles(Angle(0,-12+math.sin(shake*math.pi*6)*shake*5,math.sin(shake*math.pi*4)*shake*3))
    end
    model.PreDrawModel=function(s,m)
        local t=math.Clamp(((s.Elapsed or 0)-.61)/.78,0,1)
        if t<=0 or #parts<2 then return end
        local fly=1-(1-t)^3
        for _,v in ipairs(parts) do
            local pos=Vector(0,0,-v.lo.z)
            local ang=Angle(0,-12,0)
            if v.role~="base" then
                pos.z=hi.z-v.hi.z-(v.role=="lid" and bowHeight*.78 or 0)+size*(v.role=="bow" and .78 or .44)*fly
                pos.x=size*fly*(v.role=="bow" and -.62 or .60)
                pos.y=size*fly*(v.role=="bow" and -.25 or .08)
                ang=Angle(-28*fly,ang.y+50*fly,fly*(v.role=="bow" and -35 or 22))
            else
                pos.z=pos.z-size*.18*Ease(t)
            end
            v.model:SetPos(pos)
            v.model:SetAngles(ang)
            v.model:SetupBones()
            v.model:DrawModel()
        end
        return false
    end
    local remove=model.OnRemove
    model.OnRemove=function(s)
        for _,v in ipairs(parts) do if IsValid(v.model) then v.model:Remove() end end
        if remove then remove(s) end
    end
    return model
end

local function PanelUnits(parent,baseW,baseH)
    local function factor()
        return math.Clamp(math.min(parent:GetWide()/S(baseW),parent:GetTall()/S(baseH)),.55,1)
    end
    return function(n) return math.Round(S(n)*factor()) end,function(n) return jf(n*factor()) end
end

local function ShowReveal(view,data)
    if not data.rewards or not data.rewards[1] then return end
    if IsValid(view.Reveal) then view.Reveal:Remove() end
    if IsValid(view.Picker) then view.Picker:Remove() end
    local S,jf=PanelUnits(view,762,480)
    local underneath={}
    for _,child in ipairs(view:GetChildren()) do
        if child:IsVisible() then underneath[#underneath+1]=child child:SetVisible(false) end
    end
    local pnl=view:Add("DPanel")
    pnl.OnRemove=function()
        for _,child in ipairs(underneath) do if IsValid(child) then child:SetVisible(true) end end
    end
    view.Reveal=pnl
    pnl:SetZPos(100)
    pnl:SetMouseInputEnabled(true)
    pnl:SetPos(0,0)
    pnl:SetSize(view:GetWide(),view:GetTall())
    pnl:DockPadding(S(14),S(12),S(14),S(12))
    pnl.Paint=function(_,w,h) draw.RoundedBox(6,0,0,w,h,XeninUI.Theme.Background) end
    local top=pnl:Add("Panel")
    top:Dock(TOP)
    top:SetTall(S(44))
    top:DockMargin(0,0,0,S(10))
    local leave=Button(top,"Back","secondary",function() pnl:Remove() end)
    leave:Dock(RIGHT)
    leave:SetWide(math.max(58,S(80)))
    local notes={}
    if not data.preview and not data.history and data.day>0 and data.day<=A.DOORS then
        if data.snow then notes[#notes+1]="Snow day used"
        elseif data.ontime then notes[#notes+1]="Ribbon earned" end
    end
    if data.community then notes[#notes+1]="Sunday bonus" end
    local note=table.concat(notes,"  /  ")
    local opened=false
    local title=data.day==A.FINALE and "Christmas Day" or (data.day>0 and "December "..data.day or "Secret Santa")
    top.Paint=function(_,w,h)
        Picture(artwork.gift,0,(h-S(23))/2,S(23),S(23),C.Body)
        local noteVisible=opened and note~=""
        local lineHeight=draw.GetFontHeight(jf(14))
        local y=(h-(noteVisible and lineHeight or 0))*.5
        draw.SimpleText(title,jf(23),S(34),y,C.Text,TEXT_ALIGN_LEFT,TEXT_ALIGN_CENTER)
        if noteVisible then
            draw.SimpleText(Fit(note,jf(14),w-leave:GetWide()-S(44)),jf(14),S(34),y+draw.GetFontHeight(jf(23))*.5,C.Gold)
        end
    end
    local inventory=pnl:Add("Panel")
    inventory:Dock(RIGHT)
    inventory:DockPadding(S(10),S(10),S(10),S(10))
    inventory:DockMargin(S(12),0,0,0)
    inventory.Paint=function(_,w,h) draw.RoundedBox(6,0,0,w,h,XeninUI.Theme.Navbar) end
    local multiple=#data.rewards>1
    inventory:SetVisible(multiple)
    local list=inventory:Add("XeninUI.ScrollPanel")
    list:Dock(FILL)
    local stage=pnl:Add("Panel")
    stage:Dock(FILL)
    local selected=Headline(data.rewards)
    local accent=RewardColor(selected)
    local label,rarity,subtext
    local function select(r)
        selected=r
        local def=ItemData(r)
        rarity=def and def.Rarity or (r.tier~="common" and RARITY[r.tier])
        accent=RewardColor(r)
        label=r.text or X.RewardText(r)
        subtext=(r.from and r.from~="" and r.from) or (r.id=="courierbell" and "!sleighbell finds a present") or ""
        if IsValid(stage.Display) then stage.Display:Remove() end
        stage.Display=RewardDisplay(stage,r)
        stage:InvalidateLayout()
    end
    local born=RealTime()
    local peek,slide=0,0
    local openedAt
    select(selected)
    stage.Display:SetVisible(false)
    local parcel=ParcelScene(stage,WrapIndex(math.max(1,data.day)))
    local footer=stage:Add("Panel")
    footer:SetMouseInputEnabled(false)
    footer.Paint=function(_,w,h)
        if not opened then return end
        local nameFont,detailFont=jf(25),jf(14)
        local name=Wrap(label,nameFont,w-S(20))
        local lineH=draw.GetFontHeight(nameFont)
        local detailH=draw.GetFontHeight(detailFont)+S(2)
        local y=math.max(0,(h-(#name*lineH+(rarity and detailH or 0)+(subtext~="" and detailH or 0)))*.5)
        if rarity then
            draw.SimpleText(rarity,detailFont,w/2,y,Color(100+accent.r*.61,100+accent.g*.61,100+accent.b*.61),TEXT_ALIGN_CENTER)
            y=y+detailH
        end
        for _,line in ipairs(name) do draw.SimpleText(line,nameFont,w/2,y,C.Text,TEXT_ALIGN_CENTER) y=y+lineH end
        if subtext~="" then draw.SimpleText(Fit(subtext,detailFont,w-S(12)),detailFont,w/2,y+S(2),C.Second,TEXT_ALIGN_CENTER) end
    end
    stage.PerformLayout=function(_,w,h)
        local foot=math.min(S(152),math.floor(h*.34))
        footer:SetPos(0,h-foot)
        footer:SetSize(w,foot)
        local s=math.min(w-S(8),h-foot)
        if IsValid(parcel) then
            parcel:SetSize(s,s)
            parcel:SetPos((w-s)*.5,(h-foot-s)*.5+peek*s*.23)
        end
        if IsValid(stage.Display) then
            local final=math.min(h-foot,w)
            local size=math.max(1,math.floor(final*(.40+.60*peek)))
            stage.Display:SetSize(size,size)
            stage.Display:SetPos((w-size)*.5,(h-foot-size)*.5+(1-peek)*s*.13)
        end
    end
    stage.Paint=function(_,w,h)
        local t=RealTime()-born
        local lit=Ease((t-.58)/.42)
        local ink=peek>0 and accent or C.Gold
        local floorY=h* .69
        draw.RoundedBox(S(6),0,0,w,h,C.Stage)
        for i=3,1,-1 do
            Ellipse(w*.5,floorY,math.min(w*.19,h*.23)*(1+i*.14),h*(.010+i*.0035),48,Color(9,8,12,24+i*5))
        end
        local sz=math.min(w,h)*(.58+.22*lit)
        if lit>0 then
            local particleCount=6+math.floor(10*(TIER[selected.tier] or 0))
            for i=1,particleCount do
                local lifetime=(t*.26+i*.137)%1
                local a=i*2.39996
                local x=w*.50+math.cos(a)*sz*(.24+.36*lifetime)
                local y=floorY-h*(.09+.67*lifetime)+math.sin(a)*sz*.06
                local fade=math.sin(lifetime*math.pi)*lit
                local r=math.max(1,S(1.7+(i%3)*.65)*fade)
                if x<r or x>w-r or y<r or y>h-r then continue end
                surface.SetDrawColor(ink.r,ink.g,ink.b,85*fade)
                surface.DrawLine(x-r*1.8,y,x+r*1.8,y)
                surface.DrawLine(x,y-r*2.4,x,y+r*2.4)
                surface.SetDrawColor(255,244,227,155*fade)
                surface.DrawRect(x,y,1,1)
            end
        end
    end
    for _,r in ipairs(multiple and data.rewards or {}) do
        local row=list:Add("DButton")
        row:Dock(TOP)
        row:SetTall(S(62))
        row:DockMargin(0,0,S(3),S(5))
        row:SetText("")
        row:SetCursor("hand")
        local icon=row:Add("Panel")
        icon:SetMouseInputEnabled(false)
        row.Art=icon
        row.Paint=function(s,w,h)
            local rim=selected==r and C.HollyText or s:IsHovered() and C.Muted or nil
            local i=math.max(1,S(2))
            if rim then
                draw.RoundedBox(S(6),0,0,w,h,rim)
                draw.RoundedBox(S(6),i,i,w-i*2,h-i*2,C.Row)
            else
                draw.RoundedBox(S(6),0,0,w,h,C.Row)
            end
        end
        row.PaintOver=function(s,w,h)
            local x=icon:GetWide()+S(12)
            local lines=Wrap(r.text or X.RewardText(r),jf(16),math.max(S(30),w-x-S(8)))
            local lineH=draw.GetFontHeight(jf(16))
            local lineCount=math.min(math.max(1,math.floor(h/lineH)),2,#lines)
            local y=(h-lineCount*lineH)*.5
            for i=1,lineCount do draw.SimpleText(Fit(lines[i],jf(16),w-x-S(8)),jf(16),x,y,C.Text) y=y+lineH end
        end
        row.PerformLayout=function(s,w,h)
            local sz=math.min(h-S(8),w*.24)
            icon:SetSize(sz,sz)
            icon:SetPos(S(6),(h-sz)*.5)
            if IsValid(icon.Display) then icon.Display:SetSize(sz,sz) end
        end
        row.DoClick=function() if opened then select(r) end end
        row:SetVisible(false)
        row.Prize=r
    end
    local function finish()
        if opened then return end
        opened=true
        openedAt=RealTime()
        peek=1
        if IsValid(parcel) then parcel:Remove() end
        stage.Display:SetVisible(true)
        stage.Display:SetAlpha(255)
        stage:InvalidateLayout()
        for _,row in ipairs(list:GetCanvas():GetChildren()) do
            if row.Prize then
                row.Art.Display=RewardDisplay(row.Art,row.Prize)
                row:SetVisible(true)
                row:InvalidateLayout()
            end
        end
        inventory:AlphaTo(255,.24)
        if not data.silent then surface.PlaySound((TIER[selected.tier] or 0)>=.6 and RewardSound() or "items/gift_pickup.wav") end
    end
    inventory:SetAlpha(0)
    local skip=stage:Add("DButton")
    skip:Dock(FILL)
    skip:SetZPos(10)
    skip:SetText("")
    skip.Paint=function(s,w,h)
        if s:IsHovered() then draw.SimpleText("Skip",jf(14),w-S(10),h-S(9),C.Second,TEXT_ALIGN_RIGHT,TEXT_ALIGN_BOTTOM) end
    end
    skip.DoClick=function(s) finish() s:Remove() end
    local prevWidth,prevHeight
    pnl.PerformLayout=function(s,w,h)
        if w~=prevWidth or h~=prevHeight then
            prevWidth,prevHeight=w,h
            s:DockPadding(S(14),S(12),S(14),S(12))
            top:SetTall(math.max(S(44),draw.GetFontHeight(jf(23))+draw.GetFontHeight(jf(14))+S(4)))
            top:DockMargin(0,0,0,S(10))
            leave:SetWide(math.max(58,S(80)))
            inventory:DockPadding(S(10),S(10),S(10),S(10))
            for _,row in ipairs(list:GetCanvas():GetChildren()) do
                if row.Prize then row:SetTall(math.max(S(61),2*draw.GetFontHeight(jf(16))+S(6))) end
            end
        end
        inventory:SetWide(math.Round(math.min(S(315),w*.34)*slide))
        inventory:DockMargin(math.Round(S(12)*slide),0,0,0)
    end
    pnl.Think=function()
        if opened then
            if slide<1 then
                slide=Ease((RealTime()-openedAt)/.30)
                pnl:InvalidateLayout()
            end
            return
        end
        local t=RealTime()-born
        parcel.Elapsed=t
        local rising=Ease((t-.78)/.66)
        if rising~=peek then
            peek=rising
            stage.Display:SetVisible(true)
            stage.Display:SetAlpha(255*Ease(rising*2))
            parcel:SetAlpha(255*(1-Ease((rising-.32)/.68)))
            stage:InvalidateLayout()
        end
        if t>=.58 and not parcel.Unsealed then
            parcel.Unsealed=true
            if not data.silent then surface.PlaySound("items/gift_drop.wav") end
        end
        if t>=1.45 then finish() if IsValid(skip) then skip:Remove() end end
    end
    if data.history then finish() skip:Remove() slide=1 end
    pnl:InvalidateLayout(true)
end

local function ShowPicker(view)
    if IsValid(view.Picker) then view.Picker:Remove() end

    local tierIndex, tier = A.Tier(Adv.ribbons or 0, Adv.minutes)
    local tierColor = tierIndex == 3 and C.Gold or tierIndex == 2 and C.Silver or C.Body
    local pnl = vgui.Create("DPanel", view)
    view.Picker = pnl
    pnl:SetPos(0, 0)
    pnl:SetSize(view:GetWide(), view:GetTall())
    pnl:SetZPos(90)
    pnl:DockPadding(S(24), S(70), S(24), S(24))
    pnl.Paint = function(s, w, h)
        draw.RoundedBox(S(8), 0, 0, w, h, C.Veil)
        draw.SimpleText("Christmas Day", jf(26), w / 2, S(16), C.Text, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
        draw.SimpleText(tier.name .. ", pick one", jf(15), w / 2, S(16) + draw.GetFontHeight(jf(26)) + S(2), tierColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
    end

    local back = Button(pnl, "Back", "secondary", function()
        if IsValid(pnl) then pnl:Remove() end
    end)
    back:Dock(BOTTOM)
    back:SetTall(S(36))
    back:DockMargin(pnl:GetWide() / 2 - S(80), S(12), pnl:GetWide() / 2 - S(80), 0)

    local row = vgui.Create("Panel", pnl)
    row:Dock(FILL)

    local cards = {}
    for i, sack in ipairs(tier.sacks) do
        local card = vgui.Create("Panel", row)
        cards[i] = card

        local take
        card.Paint = function(s, w, h)
            local hot = s:IsHovered() or s:IsChildHovered()
            local ring = math.max(1, S(2))
            if hot then
                draw.RoundedBox(S(6), 0, 0, w, h, C.Muted)
                draw.RoundedBox(S(6), ring, ring, w - ring * 2, h - ring * 2, XeninUI.Theme.Navbar)
            else
                draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Navbar)
            end
            local pad = S(12)
            local wellH = (IsValid(take) and take:GetY() or h) - pad * 2
            draw.RoundedBox(S(6), pad, pad, w - pad * 2, wellH, C.Stage)
            local size = math.min(w - pad * 2, wellH) * .82
            local cy = pad + wellH * .48
            Ellipse(w / 2, cy + size * .30, size * .26, size * .045, 40, Color(0, 0, 0, 110))
            PaintGift(i, w / 2, cy, size, hot and 0 or .12)
        end

        take = Button(card, "Unwrap", "holly", function()
            SendOpen(A.FINALE, i)
            if IsValid(pnl) then pnl:Remove() end
        end)
        take:Dock(BOTTOM)
        take:SetTall(math.max(S(40), draw.GetFontHeight(jf(16)) + S(14)))
        take:DockMargin(S(12), 0, S(12), S(12))
    end

    row.PerformLayout = function(s, w, h)
        local gap = S(12)
        local cw = (w - gap * (#cards - 1)) / #cards
        for i, card in ipairs(cards) do
            card:SetPos((i - 1) * (cw + gap), math.floor((h - math.min(h, S(430))) / 2))
            card:SetSize(cw, math.min(h, S(430)))
        end
    end
end

local function Opened(st)
    return st == A.RIBBON or st == A.OPENED
end

local function FH(font)
    return draw.GetFontHeight(font)
end

local MEDAL = { C.Gold, C.Silver, Color(209, 159, 122) }

local function Ordinal(n)
    local tens = n % 100
    local suffix = (tens >= 11 and tens <= 13) and "th" or ({ "st", "nd", "rd" })[n % 10] or "th"
    return n .. suffix
end

local function Short(n)
    if n >= 1000000 then
        local v = math.floor(n / 100000) / 10
        return (v == math.floor(v) and tostring(math.floor(v)) or tostring(v)) .. "M"
    end
    if n >= 1000 then return math.floor(n / 1000) .. "k" end
    return tostring(n)
end

local function Span(sec)
    local minutes = math.max(0, math.ceil(sec / 60))
    local hours = math.floor(minutes / 60)
    local rest = minutes % 60
    if hours < 1 then return minutes .. "m" end
    return hours .. "h" .. (rest > 0 and " " .. rest .. "m" or "")
end

local function Rim(w, h, rim, fill)
    if rim then
        local i = math.max(1, S(2))
        draw.RoundedBox(S(6), 0, 0, w, h, rim)
        draw.RoundedBox(S(6), i, i, w - i * 2, h - i * 2, fill)
        return
    end
    draw.RoundedBox(S(6), 0, 0, w, h, fill)
end

local function Card(w, h)
    draw.RoundedBox(S(6), 0, 0, w, h, XeninUI.Theme.Navbar)
end

local function HeadHeight()
    return math.max(S(52), FH(jf(24)) + S(22))
end

local function PanelHeading(w, title, meta, metaColor)
    draw.SimpleText(title, jf(24), S(16), S(14), C.Text)
    if meta and meta ~= "" then
        local room = w - S(32) - TextW(title, jf(24)) - S(16)
        draw.SimpleText(Fit(meta, jf(15), room), jf(15), w - S(16), S(19), metaColor or C.Second, TEXT_ALIGN_RIGHT)
    end
end

local function BandHeight()
    return S(36) + S(18) + S(5) + FH(jf(14)) + S(1) + FH(jf(13)) + S(12)
end

local function StatWidth(value, unit, sub)
    return S(20) + math.max(TextW(value, jf(34)) + S(8) + TextW(unit, jf(16)), sub and TextW(sub, jf(14)) or 0)
end

local function Stat(h, value, unit, sub, col)
    local pad, big = S(20), jf(34)
    local bigH = FH(big)
    local top = math.floor((h - bigH - FH(jf(14))) / 2) - S(1)
    local numW = TextW(value, big)
    draw.SimpleText(value, big, pad, top, col)
    draw.SimpleText(unit, jf(16), pad + numW + S(8), top + bigH * .62, C.Body, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
    if sub and sub ~= "" then draw.SimpleText(sub, jf(14), pad, top + bigH - S(1), C.Second) end
    return StatWidth(value, unit, sub)
end

local function Track(w, x0, x1, frac, nodes)
    local y = S(36)
    local span = x1 - x0
    local thick = math.max(4, S(6))
    draw.RoundedBox(thick / 2, x0, y - thick / 2, span, thick, C.Well)
    if frac > 0 then draw.RoundedBox(thick / 2, x0, y - thick / 2, math.max(thick, math.Round(span * math.min(frac, 1))), thick, C.Gold) end
    local r, ring = S(18), math.max(1, S(2))
    local numFont, nameFont = jf(14), jf(13)
    local function put(text, font, x, yy, col)
        local tw = TextW(text, font)
        draw.SimpleText(text, font, math.Clamp(x, x0 - S(10) + tw / 2, w - S(10) - tw / 2), yy, col, TEXT_ALIGN_CENTER)
    end
    for _, n in ipairs(nodes) do
        local nx = math.Round(x0 + span * n.at)
        Ellipse(nx, y, r, r, 36, n.earned and C.Gold or C.Floor)
        Ellipse(nx, y, r - ring, r - ring, 36, C.Shade)
        if n.reward then
            RewardIcon(n.reward, nx - r * .62, y - r * .62, r * 1.24)
        elseif n.art then
            Picture(n.art, nx - r * .56, y - r * .56, r * 1.12, r * 1.12, n.earned and C.Text or C.Second)
        end
        local ty = y + r + S(5)
        put(n.label, numFont, nx, ty, n.ink)
        if n.name then put(n.name, nameFont, nx, ty + FH(numFont) + S(1), n.nameInk or n.ink) end
    end
end

local function TitleHeight()
    return FH(jf(26)) + FH(jf(15)) + S(30)
end

local function CardTitle(w, title, status, col, lock)
    local y = S(17)
    draw.SimpleText(Fit(title, jf(26), w), jf(26), 0, y, C.Text)
    if not status or status == "" then return end
    local sy = y + FH(jf(26)) + S(1)
    local x = 0
    if lock then
        local size = math.max(9, S(12))
        Picture(artwork.lock, 0, sy + FH(jf(15)) * .5 - size * .5, size, size, col or C.Second)
        x = size + S(5)
    end
    draw.SimpleText(Fit(status, jf(15), w - x), jf(15), x, sy, col or C.Second)
end

local function SubTitle(w, title, status, col)
    draw.SimpleText(Fit(title, jf(20), w), jf(20), 0, 0, C.Text)
    if status and status ~= "" then draw.SimpleText(Fit(status, jf(15), w), jf(15), 0, FH(jf(20)) + S(1), col or C.Second) end
end

local function SubTitleHeight()
    return FH(jf(20)) + S(1) + FH(jf(15)) + S(10)
end

local function TwoLines(text, font, first, rest)
    local lines = Wrap(text, font, math.max(S(30), first))
    if #lines <= 1 then return lines end
    local tail = table.concat(lines, " ", 2)
    return { lines[1], Fit(tail, font, math.max(S(30), rest)) }
end

local function IconSize(rh)
    return math.max(S(20), math.floor(math.min(rh, FH(jf(15)) + S(10)) * .74))
end

local function RowLines(item, w)
    local font = jf(15)
    if item.reward then
        local size = IconSize(S(30))
        local room = w - size - S(9)
        return TwoLines(item.text or X.RewardText(item.reward), font, room, room)
    end
    local valW = item.value and TextW(item.value, jf(14)) or 0
    return TwoLines(item.label or "", font, w - valW - S(12), w)
end

local function RowHeight(item, w)
    local lines = #RowLines(item, w)
    if item.reward then return math.max(S(30), lines * FH(jf(15)) + S(10)) end
    if not item.frac then return math.max(S(26), lines * FH(jf(15)) + S(8)) end
    return math.max(S(44), lines * FH(jf(15)) + FH(jf(14)) + S(14))
end

local function RowsHeight(items, w)
    local total = 0
    for _, item in ipairs(items) do total = total + RowHeight(item, w) + S(4) end
    return total
end

local function PaintRows(items, w, h)
    local rowFont, valFont = jf(15), jf(14)
    local lh = FH(rowFont)
    local y = 0
    for _, item in ipairs(items) do
        local rh = RowHeight(item, w)
        if y + rh > h + S(2) then break end
        local lines = RowLines(item, w)
        if item.reward then
            local size = IconSize(rh)
            RewardIcon(item.reward, 0, y + (rh - size) / 2, size)
            local ty = y + (rh - #lines * lh) / 2
            for i, line in ipairs(lines) do draw.SimpleText(line, rowFont, size + S(9), ty + (i - 1) * lh, item.color or C.Text) end
        else
            local ty = item.frac and y or y + (rh - #lines * lh) / 2
            for i, line in ipairs(lines) do draw.SimpleText(line, rowFont, 0, ty + (i - 1) * lh, C.Body) end
            if item.value then draw.SimpleText(item.value, valFont, w, ty + (lh - FH(valFont)) / 2 + S(1), item.done and C.Pine or item.valueColor or C.Frost, TEXT_ALIGN_RIGHT) end
            if item.frac then Bar(0, y + rh - S(9), w, math.max(2, S(4)), item.frac, C.Pine) end
        end
        y = y + rh + S(4)
    end
end

local function ButtonHeight()
    return math.max(S(40), FH(jf(16)) + S(14))
end

local function StackButtons(bar, buttons)
    bar.PerformLayout = function(_, w)
        local one, y = ButtonHeight(), 0
        for _, b in ipairs(buttons) do
            if b:IsVisible() then
                b:SetPos(0, y)
                b:SetSize(w, one)
                y = y + one + S(8)
            end
        end
    end
end

local function CardLayout(side, heading, studio, info, bar, infoH, buttons)
    local pad, inner = S(18), side:GetWide() - S(36)
    local titleH = TitleHeight()
    heading:SetPos(pad, 0)
    heading:SetSize(inner, titleH)
    local shown = 0
    for _, b in ipairs(buttons) do if b:IsVisible() then shown = shown + 1 end end
    local aH = shown * ButtonHeight() + math.max(0, shown - 1) * S(8)
    local bottom = side:GetTall() - S(16)
    local actTop = bottom - aH
    bar:SetPos(pad, actTop)
    bar:SetSize(inner, math.max(1, aH))
    bar:SetVisible(aH > 0)
    bar:InvalidateLayout()
    local infoBottom = actTop - (aH > 0 and S(12) or 0)
    local stageTop = titleH + S(8)
    local stageH = math.max(S(80), math.min(inner, infoBottom - infoH - stageTop - (infoH > 0 and S(12) or 0)))
    studio:SetPos(pad, stageTop)
    studio:SetSize(inner, stageH)
    local y = stageTop + stageH + (infoH > 0 and S(12) or 0)
    info:SetPos(pad, y)
    info:SetSize(inner, math.max(0, infoBottom - y))
end

local function PageLayout(w, h, band, main, side)
    local gap = S(12)
    local bandH = BandHeight()
    local sideW = math.min(S(330), math.floor(w * .33))
    band:SetPos(0, 0)
    band:SetSize(w, bandH)
    side:SetPos(w - sideW, bandH + gap)
    side:SetSize(sideW, h - bandH - gap)
    main:SetPos(0, bandH + gap)
    main:SetSize(w - sideW - gap, h - bandH - gap)
end

local function RewardModel(r)
    if not r then return nil end
    local item
    if r.kind == "case" then item = CaseConfig(r.id) end
    if r.kind == "item" then item = select(2, X.ItemName(r.key)) end
    if not item then return nil end
    local path = item.Model
    if r.kind == "case" then
        local models = BRICKS_SERVER and BRICKS_SERVER.DEVCONFIG and BRICKS_SERVER.DEVCONFIG.UnboxingCaseModels
        path = models and (models[item.Model] or {}).Model
    end
    return isstring(path) and path or nil
end

local function Studio(parent)
    local studio = parent:Add("Panel")
    studio:SetMouseInputEnabled(false)
    local model = studio:Add("DModelPanel")
    model:SetMouseInputEnabled(false)
    model:SetKeyboardInputEnabled(false)
    model:SetFOV(30)
    model:SetAmbientLight(Color(112, 117, 131))
    model:SetDirectionalLight(BOX_TOP, Color(248, 232, 203))
    model:SetDirectionalLight(BOX_FRONT, Color(220, 211, 198))
    model:SetDirectionalLight(BOX_RIGHT, Color(144, 183, 218))
    model.LayoutEntity = function(_, ent)
        ent:SetAngles(Angle(0, math.sin(RealTime() * 0.42) * 16, 0))
    end
    model:SetVisible(false)
    studio.Model = model
    studio.PerformLayout = function(_, w, h)
        local sz = math.min(w, h)
        model:SetSize(sz, sz)
        model:SetPos((w - sz) / 2, (h - sz) / 2)
        if model.Key and X.GearPreview and IsValid(model:GetEntity()) then X.GearPreview(model, model.Key) end
    end
    studio.Show = function(_, path, key, colour, gift)
        if path and (model.Path ~= path or not IsValid(model:GetEntity())) and (model.NextTry or 0) <= RealTime() then
            if file.Exists(path, "GAME") then
                model:SetModel(path)
                local ent = model:GetEntity()
                if IsValid(ent) then
                    local centre, eye = GiftCamera(ent)
                    if gift then
                        local lo, hi = ent:GetModelBounds()
                        local drop = Vector(0, 0, math.max(hi.z - lo.z, (hi.x - lo.x) * 1.15, (hi.y - lo.y) * 1.15) * .17)
                        eye = centre - drop + (eye - centre) * 1.25
                        centre = centre - drop
                    end
                    model:SetFOV(30)
                    model:SetLookAt(centre)
                    model:SetCamPos(eye)
                    model.Path = path
                    model.Key = key
                    if key and X.GearPreview then X.GearPreview(model, key) end
                end
            else
                model.NextTry = RealTime() + 5
            end
        end
        model:SetColor(colour or color_white)
        model:SetVisible(path ~= nil and model.Path == path and IsValid(model:GetEntity()))
    end
    studio.Paint = function(s, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, C.Stage)
        local size = math.min(w, h)
        Ellipse(w / 2, h / 2 + size * .30, size * .26, size * .045, 40, Color(0, 0, 0, 110))
        if not model:IsVisible() and s.Fallback then s.Fallback(w, h, size) end
    end
    return studio
end

local VIEW = {}

function VIEW:Init()
    self.Built = false
end

function VIEW:Paint()
end

function VIEW:FillPanel()
    local countdown = MutinyAdventCountdown
    if countdown and countdown.Fill and (self.CountdownCollection or not self.PreviewSeason and countdown.Visible()) then
        return countdown.Fill(self, {
            scale=S, colors=C, font=jf, fit=Fit, wrap=Wrap, tag=Tag, bar=Bar,
            box=Box, papers=SCHEMES, gold=GOLD_PAPER, hover=Hover, rarity=RarityColor, button=Button
        })
    end
    if self.Built then return end
    self.Built = true

    M.ActiveAdvent = self
    for i = 1, #wraps do if not thumbs[i] then pending[i] = 0 end end
    RequestAdvent()

    local cfg = A.Cfg()
    local function status(day) return Adv.status[day] or A.LOCKED end
    local selected = math.Clamp(Today(), 1, A.FINALE)
    if Opened(status(selected)) then
        for day = 1, A.FINALE do
            if not Opened(status(day)) then selected = day break end
        end
    end

    local cells, headlines, items = {}, {}, {}
    local band = self:Add("Panel")
    local calendar = self:Add("Panel")
    local side = self:Add("Panel")
    local heading = side:Add("Panel")
    local studio = Studio(side)
    local info = side:Add("Panel")
    local actionBar = side:Add("Panel")
    self.CalendarPanel = calendar
    local gift, rewards, dateStatus, dateColor, dateLock, blocked
    local opened = 0

    local function open()
        local st = status(selected)
        if Opened(st) and rewards and #rewards > 0 then
            ShowReveal(self, { day = selected, rewards = rewards, history = true, silent = true })
            return
        end
        if not X.Active() or (st ~= A.READY and st ~= A.LATE) or blocked then return end
        if selected == A.FINALE then ShowPicker(self) return end
        if self.OpeningAt and RealTime() < self.OpeningAt + 1 then return end
        self.OpeningAt = RealTime()
        SendOpen(selected, 0)
    end

    side.Paint = function(_, w, h) Card(w, h) end
    heading.Paint = function(_, w)
        CardTitle(w, selected == A.FINALE and "Christmas Day" or ("December " .. selected), dateStatus, dateColor, dateLock)
    end
    studio.Fallback = function(w, h, size)
        size = size * .78
        if gift then
            RewardIcon(gift, (w - size) / 2, (h - size) / 2, size)
        else
            PaintGift(WrapIndex(selected), w / 2, h / 2, size)
        end
    end
    info.Paint = function(_, w, h) PaintRows(items, w, h) end

    local santa = Button(actionBar, "", "secondary", function() net.Start(X.Net.Gift) net.SendToServer() end)
    local action = Button(actionBar, "", "holly", open)
    StackButtons(actionBar, { action, santa })

    band.Paint = function(_, w, h)
        Card(w, h)
        local ribbons = Adv.ribbons or 0
        local nextGift = A.NextGift(ribbons)
        local used = Stat(h, tostring(ribbons), ribbons == 1 and "ribbon" or "ribbons", not Adv.loaded and "Loading" or nextGift and ("Next gift at " .. nextGift.need) or "Every gift earned", C.Gold)
        local hours = math.floor((Adv.minutes or 0) / 60)
        local nodes = {}
        for _, gifts in ipairs(cfg.RibbonGifts) do
            local earned = ribbons >= gifts.need
            local tier
            for i = 2, #cfg.Finale.Tiers do
                if cfg.Finale.Tiers[i].min == gifts.need then tier = cfg.Finale.Tiers[i] end
            end
            local name
            if tier then name = tier.hours and hours < tier.hours and (tier.name .. ", " .. hours .. " / " .. tier.hours .. "h") or tier.name end
            nodes[#nodes + 1] = { at = math.min(gifts.need, A.DOORS) / A.DOORS, earned = earned, reward = Headline(gifts.rewards), label = tostring(gifts.need), name = name, ink = earned and C.Gold or tier and C.Silver or C.Muted }
        end
        Track(w, math.max(S(190), used + S(36)), w - S(46), ribbons / A.DOORS, nodes)
    end

    local weekdays = { "Mon", "Tue", "Wed", "Thu", "Fri", "Sat", "Sun" }
    local offset = (os.date("!*t", X.SeasonStart()).wday + 5) % 7
    local rows = math.ceil((A.FINALE + offset) / 7)
    local headH = HeadHeight()
    local weekdayY = headH + FH(jf(13)) * .5
    local gridTop = math.ceil(weekdayY + FH(jf(13)) * .5 + S(6))
    calendar.Paint = function(_, w, h)
        Card(w, h)
        PanelHeading(w, "December " .. X.Config.Season.Year, opened .. " of " .. A.FINALE .. " opened")
        local width = (w - S(20)) / 7
        for i, name in ipairs(weekdays) do
            draw.SimpleText(name, jf(13), S(10) + (i - .5) * width, weekdayY, C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end

    local function refresh()
        if not IsValid(self) or self.CalendarPanel ~= calendar or not IsValid(calendar) or not IsValid(action) or not IsValid(santa) then return end
        local st = status(selected)
        local claimed = Opened(st)
        local gate = GateText()
        local index = WrapIndex(selected)
        gift, rewards, items = nil, nil, {}
        if claimed then
            if selected == A.FINALE then
                gift, rewards = FinaleRewards()
            else
                gift, rewards = DoorReward(selected)
            end
        end
        if claimed then
            studio:Show(RewardModel(gift), gift and gift.key, color_white)
        else
            studio:Show(GiftPath(index), nil, wraps[index][2], true)
        end
        local live = X.Active()
        local ready = live and (st == A.READY or st == A.LATE)
        local late = st == A.LATE
        dateStatus, dateColor, dateLock, blocked = nil, nil, nil, nil
        local snowLeft = math.max(0, cfg.SnowDays + (Adv.stamped and 1 or 0) - (Adv.snow or 0))
        local label, kind, show = "", "disabled", false
        if claimed then
            dateStatus, dateColor = "Opened", C.Pine
            for i, r in ipairs(rewards or {}) do
                if i > 6 then break end
                items[#items + 1] = { reward = r }
            end
        elseif ready then
            local tierIndex, tier = A.Tier(Adv.ribbons or 0, Adv.minutes or 0)
            if selected == A.FINALE then
                dateStatus, dateColor = tier.name, tierIndex == 3 and C.Gold or tierIndex == 2 and C.Silver or C.Second
            elseif selected == Today() then
                dateStatus, dateColor = "Today", C.HollyText
            elseif late then
                dateStatus, dateColor = snowLeft > 0 and "Late, keeps its ribbon" or "Late, no ribbon", snowLeft > 0 and C.Gold or C.Second
            end
            local need = Adv.minPlay or cfg.MinPlaySeconds
            local played = Played()
            items[#items + 1] = { label = "Play today", value = played >= need and "Done" or (Span(played) .. " / " .. Span(need)), done = played >= need, frac = math.Clamp(played / math.max(need, 1), 0, 1) }
            if selected == Today() and Adv.jobExists and selected <= A.DOORS then
                local job = A.Job(selected)
                if job then
                    local progress = Adv.jobDone and job.goal or math.min(job.goal, Adv.jobProgress or 0)
                    items[#items + 1] = { label = A.JobText(job), value = Adv.jobDone and "Done" or (progress .. " / " .. job.goal), done = Adv.jobDone, frac = progress / math.max(job.goal, 1) }
                end
            end
            blocked = gate
            if not blocked and late and selected ~= A.FINALE and (Adv.late or 0) >= cfg.LatePerDay then blocked = "More late doors tomorrow" end
            if not blocked and selected == A.FINALE then
                local missed = 0
                for day = 1, A.DOORS do
                    if not Opened(status(day)) then missed = missed + 1 end
                end
                local spare = math.min(snowLeft, missed)
                if spare > 0 and A.Tier((Adv.ribbons or 0) + spare, Adv.minutes or 0) > tierIndex then blocked = "Open your late doors first" end
            end
            label = blocked or (selected == A.FINALE and "Choose a gift" or "Unwrap")
            kind, show = blocked and "disabled" or "holly", true
        else
            local days = selected - Today()
            dateStatus = not Adv.loaded and "Loading" or not live and gate or days == 1 and "Tomorrow" or ("In " .. math.max(0, days) .. " days")
            dateLock = Adv.loaded and live
        end
        action.Label = label
        if action.Kind ~= kind then action:SetKind(kind) end
        local wrapped = Adv.wrapped or 0
        santa.Label = "Send a wrapped gift (" .. wrapped .. ")"
        action:SetVisible(show)
        santa:SetVisible(wrapped > 0 and live)
        opened = 0
        if self.SeenAt ~= Adv.at then self.SeenAt, headlines = Adv.at, {} end
        for day = 1, A.FINALE do
            if Opened(status(day)) then
                opened = opened + 1
                if headlines[day] == nil then
                    local head = day == A.FINALE and FinaleRewards() or (DoorReward(day))
                    headlines[day] = head or false
                end
            end
        end
        self:InvalidateLayout()
    end

    for day = 1, A.FINALE do
        local btn = calendar:Add("DButton")
        cells[day] = btn
        btn.Day = day
        btn:SetText("")
        btn:SetCursor("hand")
        btn.DoClick = function()
            if selected == day then open() return end
            selected = day
            refresh()
        end
        btn.Paint = function(s, w, h)
            local st = status(day)
            local sel, claimed = day == selected, Opened(st)
            local index = WrapIndex(day)
            local live = X.Active()
            local today = live and day == Today() and not claimed
            local late = live and st == A.LATE
            local hot = (today and st == A.READY) or late
            local rim = sel and C.HollyText or (s:IsHovered() and C.Muted) or (today and C.Holly) or (late and C.GoldDeep) or nil
            Rim(w, h, rim, claimed and C.Well or hot and C.RowSel or C.Row)
            if day == A.FINALE then
                local size = math.min(h * .92, w * .34)
                local cx = S(10) + size * .5
                local tierIndex, tier = A.Tier(Adv.ribbons or 0, Adv.minutes or 0)
                if claimed then
                    local head = headlines[day]
                    if head then
                        local is = math.max(S(24), size * .52)
                        RewardIcon(head, cx - is / 2, h * .5 - is / 2, is)
                    end
                    local ts = math.max(10, S(14))
                    Picture(artwork.tick, w - ts - S(7), S(7), ts, ts, C.Pine)
                    tierIndex, tier = select(3, FinaleRewards())
                else
                    Ellipse(cx, h * .5 + size * .34, size * .30, size * .06, 24, Color(0, 0, 0, 90))
                    PaintGift(index, cx, h * .5, size, (sel or hot) and 0 or .3)
                end
                local tx = S(22) + size
                draw.SimpleText(Fit("Christmas Day", jf(20), w - tx - S(8)), jf(20), tx, h / 2 - S(1), claimed and C.Body or C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_BOTTOM)
                draw.SimpleText(Fit(tier.name, jf(15), w - tx - S(8)), jf(15), tx, h / 2 + S(3), tierIndex == 3 and C.Gold or tierIndex == 2 and C.Silver or C.Second)
                return
            end
            local size = math.min(h * .74, w * .92)
            if claimed then
                local head = headlines[day]
                if head then
                    local is = math.max(S(24), size * .52)
                    RewardIcon(head, (w - is) / 2, h * .56 - is / 2, is)
                end
                local ts = math.max(10, S(14))
                Picture(artwork.tick, w - ts - S(7), S(7), ts, ts, C.Pine)
            else
                Ellipse(w * .5, h * .58 + size * .25, size * .27, size * .06, 24, Color(0, 0, 0, 90))
                PaintGift(index, w * .5, h * .52, size, (hot or sel) and 0 or st == A.LOCKED and .42 or .2)
            end
            draw.SimpleText(tostring(day), jf(18), S(9), S(6), (sel or hot) and C.Text or claimed and C.Muted or C.Body)
            if today then
                Tag(w / 2, h - FH(jf(13)) - S(11), "Today", C.Holly, color_white, jf(13))
            elseif late then
                Tag(w / 2, h - FH(jf(13)) - S(11), "Late", C.GoldDeep, C.TagText, jf(13))
            end
        end
    end
    calendar.PerformLayout = function(_, w, h)
        local pad, gap = S(10), S(5)
        local cw, ch = (w - pad * 2 + gap) / 7, (h - gridTop - pad + gap) / rows
        for day, btn in ipairs(cells) do
            local slot = day - 1 + offset
            local col, row = slot % 7, math.floor(slot / 7)
            local last = day == A.FINALE and 7 or col + 1
            btn:SetPos(pad + math.floor(col * cw), gridTop + math.floor(row * ch))
            btn:SetSize(math.floor(last * cw) - math.floor(col * cw) - gap, math.floor((row + 1) * ch) - math.floor(row * ch) - gap)
        end
    end

    self.Refresh = refresh
    self.Think = function(s)
        if s.CalendarPanel ~= calendar or not IsValid(calendar) or not s:IsVisible() or (s.NextStatus or 0) > RealTime() then return end
        s.NextStatus = RealTime() + 1
        refresh()
    end
    self.PerformLayout = function(s, w, h)
        if s.CalendarPanel ~= calendar or not IsValid(side) or not IsValid(band) then return end
        PageLayout(w, h, band, calendar, side)
        CardLayout(side, heading, studio, info, actionBar, RowsHeight(items, side:GetWide() - S(36)), { action, santa })
        VIEW.PerformLayout(s, w, h)
    end
    calendar.OnRemove = function()
        hook.Remove("MutinyXmas.AdventState", calendar)
        if IsValid(self) and self.CalendarPanel == calendar then
            self.CalendarPanel, self.Refresh = nil, nil
            if M.ActiveAdvent == self then M.ActiveAdvent = nil end
        end
    end
    refresh()
    hook.Add("MutinyXmas.AdventState", calendar, refresh)
end

function VIEW:PerformLayout(w, h)
    if IsValid(self.Reveal) then self.Reveal:SetSize(w, h) end
    if IsValid(self.Picker) then self.Picker:SetSize(w, h) end
end

function VIEW:OnRemove()
    if M.ActiveAdvent == self then M.ActiveAdvent = nil end
end

vgui.Register("MutinyXmas.AdventView", VIEW, "DPanel")
if MutinyAdventCountdown then MutinyAdventCountdown.MenuInstalled=true end

local ALIAS = table.Copy(VIEW)
vgui.Register("bricks_server_unboxingmenu_advent_x", ALIAS, "DPanel")

ADVENTCALENDAR = ADVENTCALENDAR or {}
ADVENTCALENDAR.IsActive = function()
    return X.Active()
end

local function WeekClose(i)
    local week = X.Config.Board.Weeks[i]
    if not week then return 0 end

    if X.Override()~=0 then return (week.to-X.Day())*86400+X.SecondsToReset() end
    return X.SeasonStart() + week.to * 86400 - X.Now()
end

local BULB = { C.Holly, C.Gold, C.Frost, C.Snow }

local function TreeLights(ent, reached)
    if reached < 1 then return end
    local mins, maxs = ent:OBBMins(), ent:OBBMaxs()
    local height = maxs.z - mins.z
    local radius = math.min(maxs.x - mins.x, maxs.y - mins.y) * .5
    local now = RealTime()
    render.SetColorMaterial()
    for i = 1, math.min(reached, 5) * 10 do
        local f = (i * .618034) % 1
        local a = math.rad(i * 137.508)
        local r = radius * (.9 - f * .8) * .92 + 2
        local pos = ent:LocalToWorld(Vector(math.cos(a) * r, math.sin(a) * r, mins.z + height * (.12 + f * .78)))
        local color = BULB[(i - 1) % #BULB + 1]
        render.DrawSphere(pos, 1.8, 6, 6, math.sin(now * 1.6 + i * 1.7) > -.35 and color or Shade(color, .4))
    end
end

local function Avatar(parent)
    local avatar = parent:Add(vgui.GetControlTable("XeninUI.Avatar") and "XeninUI.Avatar" or "AvatarImage")
    if avatar.SetVertices then avatar:SetVertices(90) end
    avatar:SetMouseInputEnabled(false)
    if IsValid(avatar.avatar) then avatar.avatar:SetMouseInputEnabled(false) end
    return avatar
end

local function SetAvatar(avatar, sid)
    if avatar.Sid == sid then return end
    avatar.Sid = sid
    local inner = IsValid(avatar.avatar) and avatar.avatar or avatar
    if not sid or not inner.SetSteamID then return end
    local ply = player.GetBySteamID64(sid)
    if IsValid(ply) and avatar.SetPlayer then avatar:SetPlayer(ply, 64) else inner:SetSteamID(sid, 64) end
end

local BOARD = {}
function BOARD:Paint() end

function BOARD:FillPanel()
    if self.Built then return end
    self.Built = true
    local cfg = X.Config.Board
    local weeks = cfg.Weeks
    local groups = { { 1, 1 }, { 2, 2 }, { 3, 3 }, { 4, 5 }, { 6, cfg.Size } }
    local function current()
        if (Board.current or 0) > 0 then return Board.current end
        local day = X.Day()
        for i, week in ipairs(weeks) do
            if day <= week.to then return i end
        end
        return #weeks
    end
    local chosen = math.Clamp(current(), 1, #weeks)
    local picked, group, groupPicked = false, 1, false
    local state = { items = {}, rank = 0, mine = 0, score = "0", sub = "" }
    local band = self:Add("Panel")
    local main = self:Add("Panel")
    local side = self:Add("Panel")
    local heading = side:Add("Panel")
    local studio = Studio(side)
    local info = side:Add("Panel")
    local bar = side:Add("Panel")
    local tabs, rows, pills = {}, {}, {}
    local refreshWeek, refreshCard

    local function weekState(i)
        local data, dates, day = Board.weeks[i], weeks[i], X.Day()
        if data and data.paid then return "paid" end
        if day < dates.from then return "soon" end
        if day > dates.to then return "closing" end
        return "live"
    end

    local function dates(i)
        return "Dec " .. weeks[i].from .. " to " .. weeks[i].to
    end

    local function tabNote(i)
        if not Board.received then return dates(i) end
        local st = weekState(i)
        if st == "paid" then return "Paid" end
        if st == "live" then return "Ends in " .. X.Clock(math.max(0, WeekClose(i))) end
        if st == "closing" then return "Closing" end
        return dates(i)
    end

    local SUBS = { "Playtime and printers do not count" }
    local function statWidth()
        local wide = StatWidth(state.score, "Snowflakes", state.sub)
        for _, s in ipairs(SUBS) do wide = math.max(wide, StatWidth("0", "Snowflakes", s)) end
        return math.max(S(280), wide + S(30))
    end

    side.Paint = function(_, w, h) Card(w, h) end
    band.Paint = function(_, w, h)
        Card(w, h)
        Stat(h, state.score, "Snowflakes", state.sub, C.Frost)
    end
    band.PerformLayout = function(_, w, h)
        local x0, gap = statWidth(), S(8)
        local th = math.min(h - S(24), FH(jf(16)) + FH(jf(13)) + S(20))
        local tw = (w - S(12) - x0 + gap) / #tabs
        for i, tab in ipairs(tabs) do
            local x = math.floor(x0 + (i - 1) * tw)
            tab:SetPos(x, math.floor((h - th) / 2))
            tab:SetSize(math.floor(x0 + i * tw) - gap - x, th)
        end
    end
    for i = 1, #weeks do
        local tab = band:Add("DButton")
        tab.Week = i
        tab:SetText("")
        tab:SetCursor("hand")
        tab.DoClick = function()
            if chosen == i then return end
            chosen, picked, groupPicked = i, true, false
            refreshWeek()
        end
        tab.Paint = function(s, w, h)
            local on = chosen == i
            draw.RoundedBox(S(6), 0, 0, w, h, on and C.Holly or C.Row)
            if not on and s:IsHovered() then draw.RoundedBox(S(6), 0, 0, w, h, Color(255, 255, 255, 8)) end
            local top = math.floor((h - FH(jf(16)) - FH(jf(13))) / 2)
            draw.SimpleText("Week " .. i, jf(16), w / 2, top, on and C.Text or C.Body, TEXT_ALIGN_CENTER)
            draw.SimpleText(Fit(tabNote(i), jf(13), w - S(10)), jf(13), w / 2, top + FH(jf(16)), on and C.Tag or C.Muted, TEXT_ALIGN_CENTER)
        end
        tabs[i] = tab
    end

    local headH = HeadHeight()
    main.Paint = function(_, w, h)
        Card(w, h)
        PanelHeading(w, "Week " .. chosen, dates(chosen))
        if state.empty then draw.SimpleText(state.empty, jf(16), w / 2, headH + (h - headH) / 2 - S(10), C.Second, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER) end
    end

    local function standing(s, w, h, rank, name, value, me)
        Rim(w, h, nil, me and C.RowSel or C.Row)
        if s:IsHovered() and s.Clickable then draw.RoundedBox(S(6), 0, 0, w, h, Color(255, 255, 255, 6)) end
        Num(rank, jf(18), S(24), h / 2, MEDAL[rank] or C.Muted, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        local x = s.Avatar:GetX() + s.Avatar:GetWide() + S(10)
        local valueW = DrawFlakes(w - S(14), h / 2, value, jf(16), C.Frost, true)
        local shown = Fit(name, jf(17), w - x - valueW - S(26))
        draw.SimpleText(shown, jf(17), x, h / 2, me and C.Gold or C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
        ClippedHint(s, shown ~= name and name or nil)
    end

    local function row(parent)
        local r = parent:Add("DButton")
        r:SetText("")
        r.Avatar = Avatar(r)
        r.PerformLayout = function(s, w, h)
            local size = h - S(12)
            s.Avatar:SetPos(S(46), (h - size) / 2)
            s.Avatar:SetSize(size, size)
        end
        return r
    end

    for rank = 1, cfg.Size do
        local r = row(main)
        r:SetCursor("hand")
        r.Clickable = true
        r.DoClick = function()
            local g
            for i, range in ipairs(groups) do
                if rank >= range[1] and rank <= range[2] then g = i end
            end
            if g and g ~= group then group, groupPicked = g, true refreshCard() end
        end
        r.Paint = function(s, w, h)
            local e = s.entry
            if e then standing(s, w, h, rank, e.name, X.Comma(e.value), e.me) end
        end
        rows[rank] = r
    end
    local mine = row(main)
    mine:SetCursor("arrow")
    mine.Paint = function(s, w, h)
        standing(s, w, h, state.rank, IsValid(LocalPlayer()) and LocalPlayer():Nick() or "", X.Comma(state.mine), true)
    end
    main.PerformLayout = function(_, w, h)
        local pad, gap = S(10), S(4)
        local slots = cfg.Size + 1
        local rowH = math.floor(math.min(S(50), (h - headH - pad - S(8) - gap * (slots - 1)) / slots))
        for rank, r in ipairs(rows) do
            r:SetPos(pad, headH + (rank - 1) * (rowH + gap))
            r:SetSize(w - pad * 2, rowH)
        end
        mine:SetPos(pad, h - pad - rowH)
        mine:SetSize(w - pad * 2, rowH)
    end

    heading.Paint = function(_, w)
        local g = groups[group]
        local inside = state.rank > 0 and state.rank >= g[1] and state.rank <= g[2] and weekState(chosen) ~= "soon"
        local title = g[1] == g[2] and (Ordinal(g[1]) .. " place") or (Ordinal(g[1]) .. " to " .. Ordinal(g[2]))
        CardTitle(w, title, inside and "Your place" or ("Week " .. chosen .. " prize"), inside and C.Gold or C.Second)
    end
    studio.Fallback = function(w, h, size)
        if state.head then
            size = size * .7
            RewardIcon(state.head, (w - size) / 2, (h - size) / 2, size)
        end
    end
    info.Paint = function(_, w, h) PaintRows(state.items, w, h) end
    for i, g in ipairs(groups) do
        pills[i] = Button(bar, g[1] == g[2] and Ordinal(g[1]) or (g[1] .. "-" .. g[2]), "secondary", function()
            if group == i then return end
            group, groupPicked = i, true
            refreshCard()
        end)
        pills[i].Group = i
    end
    bar.PerformLayout = function(_, w, h)
        local gap = S(6)
        local pw = (w + gap) / #pills
        for i, p in ipairs(pills) do
            local x = math.floor((i - 1) * pw)
            p:SetPos(x, 0)
            p:SetSize(math.floor(i * pw) - gap - x, h)
        end
    end

    refreshCard = function()
        if not IsValid(side) then return end
        local list = X.NiceListRewards(chosen, groups[group][1])
        state.items = {}
        for _, r in ipairs(list) do state.items[#state.items + 1] = { reward = r } end
        state.head = list[1]
        studio:Show(RewardModel(state.head), state.head and state.head.key, color_white)
        for i, p in ipairs(pills) do
            local kind = i == group and "holly" or "secondary"
            if p.Kind ~= kind then p:SetKind(kind) end
        end
        self:InvalidateLayout()
    end

    refreshWeek = function()
        if not IsValid(band) then return end
        local data = Board.weeks[chosen]
        local top = data and data.top or {}
        local st = weekState(chosen)
        state.rank = data and data.rank or 0
        state.mine = data and data.mine or 0
        state.score = X.Comma(state.mine)
        local rank = state.rank
        if not Board.received then
            state.sub = "Loading"
        elseif st == "soon" then
            state.sub = "Starts December " .. weeks[chosen].from
        elseif rank == 0 then
            state.sub = st == "live" and SUBS[1] or "Not placed"
        elseif st ~= "live" then
            state.sub = "Finished " .. Ordinal(rank)
        elseif rank == 1 then
            state.sub = top[2] and ("1st, " .. X.Comma(top[1].value - top[2].value) .. " ahead") or "1st place"
        else
            local ahead = rank <= #top and rank - 1 or #top
            local gap = top[ahead] and (top[ahead].value - state.mine) or 0
            state.sub = Ordinal(rank) .. ", " .. (gap > 0 and (X.Comma(gap) .. " behind " .. Ordinal(ahead)) or ("level with " .. Ordinal(ahead)))
        end
        if not Board.received then
            state.empty = "Loading"
        elseif top[1] then
            state.empty = nil
        elseif st == "soon" or st == "live" then
            state.empty = "No one on the list yet"
        else
            state.empty = "No one placed"
        end
        for rank, r in ipairs(rows) do
            local entry = top[rank]
            r.entry = entry
            r:SetVisible(entry ~= nil)
            if entry then SetAvatar(r.Avatar, entry.sid) end
        end
        local outside = rank > 0 and rank > #top and state.mine > 0 and st ~= "soon"
        mine:SetVisible(outside)
        if outside and IsValid(LocalPlayer()) then SetAvatar(mine.Avatar, LocalPlayer():SteamID64()) end
        if not groupPicked then
            local g = 1
            for i, range in ipairs(groups) do
                if rank >= range[1] and rank <= range[2] then g = i end
            end
            group = g
        end
        refreshCard()
        band:InvalidateLayout()
    end

    self.PerformLayout = function(s, w, h)
        if not IsValid(band) or not IsValid(side) then return end
        PageLayout(w, h, band, main, side)
        CardLayout(side, heading, studio, info, bar, RowsHeight(state.items, side:GetWide() - S(36)), { pills[1] })
    end
    self.Think = function(s)
        if not s:IsVisible() or (s.NextRequest or 0) > RealTime() then return end
        s.NextRequest = RealTime() + 30
        net.Start(X.Net.Board)
        net.SendToServer()
    end
    hook.Add("MutinyXmas.BoardState", band, function()
        if not picked then chosen = math.Clamp(current(), 1, #weeks) end
        refreshWeek()
    end)
    refreshWeek()
end

vgui.Register("MutinyXmas.BoardView", BOARD, "DPanel")

local TREE = {}
function TREE:Paint() end

function TREE:FillPanel()
    if self.Built then return end
    self.Built = true
    local cfg = T.Cfg()
    local tiers = cfg.Tiers
    local last = tiers[#tiers].goal
    local state = { items = {}, weekItems = {}, doorItems = {}, total = "0", totalN = 0, reached = 0 }
    if not Adv.loaded then RequestAdvent() end
    local band = self:Add("Panel")
    local main = self:Add("Panel")
    local stage = main:Add("Panel")
    local side = self:Add("Panel")
    local heading = side:Add("Panel")
    local info = side:Add("Panel")
    local weekHead = side:Add("Panel")
    local studio = Studio(side)
    local weekInfo = side:Add("Panel")
    local doors = side:Add("Panel")
    local model

    band.Paint = function(_, w, h)
        Card(w, h)
        local used = Stat(h, state.total, "Snowflakes", "Earned by everyone", C.Frost)
        local nodes = {}
        for i, tier in ipairs(tiers) do
            local lit = i <= state.reached
            nodes[i] = { at = tier.goal / last, earned = lit, art = tier.rain and artwork.gift or artwork.boost, label = Short(tier.goal), name = tier.name, ink = lit and C.Gold or i == state.reached + 1 and C.Text or C.Muted, nameInk = lit and C.Gold or i == state.reached + 1 and C.Body or C.Muted }
        end
        Track(w, math.max(S(190), used + S(36)), w - S(46), state.totalN / last, nodes)
    end

    local headH = HeadHeight()
    main.Paint = function(_, w, h)
        Card(w, h)
        PanelHeading(w, "Town Tree", state.reached .. " of " .. #tiers .. " lit", state.reached >= #tiers and C.Pine or C.Second)
    end
    stage.Paint = function(_, w, h)
        draw.RoundedBox(S(6), 0, 0, w, h, C.Stage)
        local size = math.min(w, h)
        local y = (h - size) / 2
        Ellipse(w / 2, y + size * .94, size * .30, size * .035, 40, Color(0, 0, 0, 120))
        if not IsValid(model) then Picture(artwork.tree, (w - size * .7) / 2, y + size * .12, size * .7, size * .7, C.PineDeep) end
    end
    local path = file.Exists(cfg.Model or "", "GAME") and cfg.Model or cfg.FallbackModel
    if path and file.Exists(path, "GAME") then
        model = stage:Add("DModelPanel")
        model:SetModel(path)
        model:SetMouseInputEnabled(false)
        model:SetKeyboardInputEnabled(false)
        local ent = model:GetEntity()
        if IsValid(ent) then
            local lo, hi = ent:GetModelBounds()
            local mid = (lo + hi) * .5
            local height = hi.z - lo.z
            model:SetFOV(30)
            model:SetLookAt(mid)
            model:SetCamPos(mid + Vector(height * .54 / math.tan(math.rad(15)), 0, height * .08))
        end
        model:SetAmbientLight(Color(143, 158, 149))
        model:SetDirectionalLight(BOX_FRONT, Color(238, 219, 182))
        model:SetDirectionalLight(BOX_TOP, Color(218, 237, 251))
        model:SetDirectionalLight(BOX_RIGHT, Color(112, 159, 182))
        model.LayoutEntity = function(_, e) e:SetAngles(Angle(0, RealTime() * 6 % 360, 0)) end
        model.PostDrawModel = function(_, e) TreeLights(e, state.reached) end
    end
    stage.PerformLayout = function(_, w, h)
        if not IsValid(model) then return end
        local size = math.min(w, h)
        model:SetPos((w - size) / 2, (h - size) / 2)
        model:SetSize(size, size)
    end
    main.PerformLayout = function(_, w, h)
        stage:SetPos(S(10), headH)
        stage:SetSize(w - S(20), h - headH - S(10))
    end

    side.Paint = function(_, w, h) Card(w, h) end
    heading.Paint = function(_, w) CardTitle(w, state.title, state.status, state.statusColor) end
    info.Paint = function(_, w, h) PaintRows(state.items, w, h) end
    weekHead.Paint = function(_, w)
        if state.week then SubTitle(w, "Door " .. state.week.sunday .. " bonus", state.weekStatus, state.weekColor) end
    end
    studio.Fallback = function(w, h, size)
        if state.week then PaintGift(WrapIndex(state.week.sunday), w / 2, h / 2, size * .78) end
    end
    weekInfo.Paint = function(_, w, h) PaintRows(state.weekItems, w, h) end
    doors.Paint = function(_, w, h) PaintRows(state.doorItems, w, h) end
    side.PerformLayout = function(_, w, h)
        local pad, inner = S(18), w - S(36)
        local titleH = TitleHeight()
        heading:SetPos(pad, 0)
        heading:SetSize(inner, titleH)
        local iH = RowsHeight(state.items, inner)
        info:SetPos(pad, titleH)
        info:SetSize(inner, math.max(1, iH))
        local has = state.week ~= nil
        local bottom = h - S(16)
        weekHead:SetVisible(has)
        studio:SetVisible(has)
        weekInfo:SetVisible(has)
        doors:SetVisible(not has)
        if not has then
            local dH = RowsHeight(state.doorItems, inner)
            doors:SetPos(pad, titleH + iH + (iH > 0 and S(14) or 0))
            doors:SetSize(inner, math.max(1, dH))
            return
        end
        local wH = RowsHeight(state.weekItems, inner)
        local subH = SubTitleHeight()
        local top = titleH + iH + S(18)
        local stageH = math.max(S(60), math.min(inner, bottom - wH - S(8) - subH - top))
        local y = bottom - wH - S(8) - stageH - subH
        weekHead:SetPos(pad, y)
        weekHead:SetSize(inner, subH)
        studio:SetPos(pad, y + subH)
        studio:SetSize(inner, stageH)
        weekInfo:SetPos(pad, y + subH + stageH + S(12))
        weekInfo:SetSize(inner, math.max(1, bottom - (y + subH + stageH + S(12))))
    end

    local function Refresh()
        if not IsValid(band) then return end
        local total = math.floor(math.max(T.Total(), GetGlobal2Int("MutinyXmas.TreeTotal", 0)))
        local reached = math.floor(math.max(T.Reached(), GetGlobal2Int("MutinyXmas.TreeTier", 0)))
        for i, tier in ipairs(tiers) do
            if total >= tier.goal then reached = math.max(reached, i) end
        end
        reached = math.Clamp(reached, 0, #tiers)
        local day = X.Day()
        local _, week = T.WeekIndex(day)
        local changed = state.reached ~= reached or state.week ~= week or state.totalN ~= total or state.loaded ~= Adv.loaded
        state.loaded = Adv.loaded
        state.total, state.totalN, state.reached, state.week = X.Comma(total), total, reached, week
        local nextTier = tiers[reached + 1]
        state.items = {}
        if nextTier then
            state.title = reached + 1 == #tiers and "Light the tree" or nextTier.name
            if X.Active() then
                state.status, state.statusColor = X.Comma(math.max(0, nextTier.goal - total)) .. " to go", C.Gold
            else
                state.status, state.statusColor = X.Before() and "Starts December 1" or "Closed", C.Second
            end
            local boost = nextTier.boost
            if boost then state.items[#state.items + 1] = { reward = { kind = "boost" }, text = string.format("%gx Snowflakes for %s", boost.mul, Span(boost.seconds)) } end
            for _, r in ipairs(nextTier.rain or {}) do state.items[#state.items + 1] = { reward = r, text = X.RewardText(r) .. " for everyone online" } end
        else
            state.title, state.status, state.statusColor = tiers[#tiers].name, "Every milestone reached", C.Pine
        end
        state.weekItems, state.doorItems = {}, {}
        if not week then
            for _, wk in ipairs(cfg.Weeks) do
                local value, col = "Dec " .. wk.from .. " to " .. wk.to, C.Second
                if Adv.community[wk.sunday] then
                    value, col = "Unlocked", C.Pine
                elseif Adv.loaded and day > wk.sunday then
                    value, col = "Missed", C.Muted
                end
                state.doorItems[#state.doorItems + 1] = { label = "Door " .. wk.sunday .. " bonus", value = value, valueColor = col }
            end
        end
        if week then
            local score = math.floor(math.max(T.WeekTotal(), GetGlobal2Int("MutinyXmas.TreeWeek", 0)))
            local met = score >= week.goal or Adv.community[week.sunday] == true
            if met then
                state.weekStatus, state.weekColor = "Unlocked", C.Pine
            elseif day >= week.sunday then
                state.weekStatus, state.weekColor = Adv.loaded and "Missed" or "", C.Muted
            else
                local left = (week.to - day) * 86400 + X.SecondsToReset()
                state.weekStatus, state.weekColor = "Ends in " .. X.Clock(left), C.Second
            end
            state.weekItems[1] = { label = "Dec " .. week.from .. " to " .. week.to, value = X.Comma(met and week.goal or math.min(score, week.goal)) .. " / " .. X.Comma(week.goal), done = met, frac = met and 1 or math.Clamp(score / week.goal, 0, 1) }
            local door = A.Door(week.sunday)
            for _, r in ipairs(door and door.community or {}) do state.weekItems[#state.weekItems + 1] = { reward = r } end
            local index = WrapIndex(week.sunday)
            studio:Show(GiftPath(index), nil, wraps[index][2], true)
        end
        if changed then
            side:InvalidateLayout()
            self:InvalidateLayout()
        end
    end
    self.Think = function(s)
        if not s:IsVisible() or (s.NextUpdate or 0) > RealTime() then return end
        s.NextUpdate = RealTime() + 1
        Refresh()
    end
    self.PerformLayout = function(_, w, h)
        if not IsValid(band) then return end
        PageLayout(w, h, band, main, side)
    end
    Refresh()
end

vgui.Register("MutinyXmas.TreeView", TREE, "DPanel")


local PAGES = {
    {id="advent", label="Advent", class="MutinyXmas.AdventView", art="gift"},
    {id="board", label="Nice List", class="MutinyXmas.BoardView", art="trophy"},
    {id="tree", label="Town Tree", class="MutinyXmas.TreeView", art="tree"},
}

local function MenuFrame(parent, previewSeason)
    local frame=vgui.Create("XeninUI.Frame",parent)
    frame.ChristmasBuild=MenuFrame
    frame.PreviewSeason=previewSeason
    frame:SetSize(math.min(S(1250),ScrW()-S(36)),math.min(S(765),ScrH()-S(36)))
    frame:Center()
    frame:SetTitle("Christmas")

    local countdown=MutinyAdventCountdown
    local preseason=not previewSeason and countdown and countdown.Visible and countdown.Visible()
    local nav=frame:Add("XeninUI.SidebarV2F4")
    frame.ChristmasSidebar=nav
    nav:Dock(LEFT)
    local body=frame:Add("Panel")
    body:Dock(FILL)
    body:DockMargin(S(14),S(14),S(14),S(14))
    nav:SetBody(body)

    local account=nav:Add("XeninUI.Sidebar.Player")
    account:Dock(TOP)
    account:SetZPos(-1)
    account:SetTall(72)
    account:SetColors({startColor=Color(57,57,62),endColor=XeninUI.Theme.Primary},{startColor=C.Holly,endColor=C.Gold})
    local rows={{text="",font="XeninUI.Sidebar.Player.Name",color=color_white},{text="",font="XeninUI.Sidebar.Player.Job",color=C.Frost}}
    account:SetRows(rows)
    account.Think=function(s)
        if (s.NextUpdate or 0)>RealTime() then return end
        s.NextUpdate=RealTime()+.5
        local nick=LocalPlayer():Nick()
        rows[1].text=Fit(nick,rows[1].font,math.max(40,s:GetWide()-80))
        local balance=X.Comma(X.Client and X.Client.balance or 0)
        local full=balance.." Snowflakes"
        rows[2].text=TextW(full,rows[2].font)<=s:GetWide()-76 and full or Fit(balance.." flakes",rows[2].font,s:GetWide()-71)
        local extra=rows[1].text~=nick and nick or nil
        if rows[2].text~=full then extra=extra and (extra.."\n"..full) or full end
        ClippedHint(s,extra)
    end
    local tabs={}
    local function add(id,label,art,class)
        local key="mutiny_xmas_"..art
        XeninUI.CachedIcons[key]=artwork[art]
        nav:CreatePanel(label,nil,class,key,{colors={Color(141,42,57),Color(79,44,59)},Height=52,recreateOnSwitch=true})
        local index=#nav.Sidebar
        tabs[id]=index
        local tab=nav.Sidebar[index]
        tab.DoClick=function() frame:Show(id) end
    end
    if preseason then
        add("advent","Countdown","clock","MutinyXmas.AdventView")
    else
        for _,page in ipairs(PAGES) do add(page.id,page.label,page.art,page.class) end
        if countdown and countdown.Enabled and (countdown.paid or 0)>=3 then
            add("countdown","Countdown","clock","MutinyXmas.AdventView")
        end
    end
    frame.Show=function(s,id)
        if not previewSeason and GetGlobalBool("MutinyAdvent26.Suspended",false) and (id=="countdown" or id=="advent" and X.Before()) then return end
        id=tabs[id] and id or "advent"
        local index=tabs[id]
        nav:SetActive(index)
        local view=nav.Panels[index].instance
        s.Page,s.View=id,view
        view.PreviewSeason=previewSeason
        view.CountdownCollection=id=="countdown"
        view:InvalidateParent(true)
        view:FillPanel()
        if id=="advent" and not preseason then M.ActiveAdvent=view end
    end
    local layout=frame.PerformLayout
    frame.PerformLayout=function(s,w,h)
        layout(s,w,h)
        nav:SetWide(math.Clamp(math.floor(w*.17),158,230))
    end
    return frame
end

function M.Open(page, previewSeason)
    if page == "home" or not page then page = "advent" end
    previewSeason = previewSeason == true and game.GetIPAddress() == "172.237.100.140:27015" and IsValid(LocalPlayer()) and LocalPlayer():IsSuperAdmin()
    if not previewSeason and GetGlobalBool("MutinyAdvent26.Suspended", false) and (page == "countdown" or page == "advent" and X.Before()) then return end
    if IsValid(M.Frame) and (M.Frame.ChristmasBuild~=MenuFrame or (M.Frame.PreviewSeason == true) ~= previewSeason) then M.Frame:Remove() end
    if not IsValid(M.Frame) then
        M.Frame = MenuFrame(nil, previewSeason)
        M.Frame:MakePopup()
        M.Frame:SetAlpha(0)
        M.Frame:AlphaTo(255, 0.18, 0)
    end
    M.Frame:Show(page)
end

if IsValid(M.Frame) and M.Frame.ChristmasBuild ~= MenuFrame then
    local old = M.Frame
    local view = old.View
    if not (IsValid(view) and (IsValid(view.Reveal) or IsValid(view.Picker))) then
        local page, preview = old.Page or "advent", old.PreviewSeason == true
        timer.Simple(0, function()
            if not IsValid(old) or M.Frame ~= old then return end
            old:Remove()
            M.Open(page, preview)
            if IsValid(M.Frame) then
                M.Frame:Stop()
                M.Frame:SetAlpha(255)
            end
        end)
    end
end

function M.Reveal(data)
    local view = M.ActiveAdvent

    if IsValid(view) and view:IsVisible() then
        ShowReveal(view, data)
        return
    end

    local head = Headline(data.rewards)
    local title = data.heading ~= "" and data.heading or ("Door " .. data.day)

    X.Events.advent_reveal = {
        id = "advent_reveal",
        start = CurTime(),
        finish = CurTime() + 7,
        title = title,
        line = RewardsText(data.rewards),
        right = "",
        value = 0,
        goal = 0,
        accent = "Gold",
        banner = true,
        priority = 65,
        shown = 0,
    }

    timer.Create("MutinyXmas.RevealBanner", 7.5, 1, function()
        X.Events.advent_reveal = nil
    end)

    surface.PlaySound(head and (TIER[head.tier] or 0) >= 0.75 and RewardSound() or "garrysmod/balloon_pop_cute.wav")
end

net.Receive(X.Net.Advent, function()
    Adv.today = net.ReadUInt(7)
    Adv.open = net.ReadBool()
    Adv.played = net.ReadUInt(17)
    Adv.minPlay = net.ReadUInt(16)
    Adv.reset = net.ReadUInt(17)
    Adv.hoursOk = net.ReadBool()

    for day = 1, A.FINALE do
        Adv.status[day] = net.ReadUInt(3)
        Adv.community[day] = net.ReadBool()
    end

    Adv.ribbons = net.ReadUInt(5)
    Adv.snow = net.ReadUInt(3)
    Adv.late = net.ReadUInt(5)
    Adv.jobProgress = net.ReadUInt(16)
    Adv.jobDone = net.ReadBool()
    Adv.jobExists = net.ReadBool()
    Adv.wrapped = net.ReadUInt(5)
    Adv.finaleChoice = net.ReadUInt(2)
    Adv.minutes = net.ReadUInt(17)

    Adv.feed = {}
    for i = 1, net.ReadUInt(5) do
        Adv.feed[i] = net.ReadString()
    end

    Adv.draws, Adv.bonuses, Adv.finds = {}, {}, {}
    local version = net.BytesLeft() >= 2 and net.ReadUInt(8)
    if version == 173 or version == 174 then
        for day = 1, A.DOORS do
            Adv.draws[day] = net.ReadInt(6)
            Adv.bonuses[day] = net.ReadBool()
            Adv.finds[day] = net.ReadUInt(version == 174 and 3 or 2)
        end
        Adv.claimedTier = net.ReadUInt(3)
        Adv.stamped = net.ReadBool()
    end
    Adv.at = CurTime()
    Adv.loaded = true

    hook.Run("MutinyXmas.AdventState")
end)

net.Receive(X.Net.AdventReveal, function()
    local data = {
        day = net.ReadUInt(6),
        ontime = net.ReadBool(),
        snow = net.ReadBool(),
        community = net.ReadBool(),
        heading = net.ReadString(),
        rewards = {},
    }

    for i = 1, net.ReadUInt(5) do
        data.rewards[i] = {
            text = net.ReadString(),
            kind = net.ReadString(),
            id = net.ReadString(),
            tier = net.ReadString(),
            from = net.ReadString(),
        }
    end

    M.Reveal(data)
end)

net.Receive(X.Net.GiftReceived, function()
    local from = net.ReadString()
    local contents = RewardsText(A.Cfg().Santa.ReceiverRewards)
    local message = from .. " sent you " .. contents .. " through Secret Santa."
    if X.ChatNotice then X.ChatNotice(message,true) else chat.AddText(C.HollyText,"[Christmas] ",C.Text,message) end
end)

net.Receive(X.Net.Board, function()
    Board.current = net.ReadUInt(3)

    local n = net.ReadUInt(3)
    Board.weeks = {}

    for i = 1, n do
        local week = { paid = net.ReadBool(), mine = net.ReadUInt(32), rank = net.ReadUInt(16), top = {} }

        for j = 1, net.ReadUInt(4) do
            week.top[j] = { name = net.ReadString(), value = net.ReadUInt(32), me = net.ReadBool() }
        end

        Board.weeks[i] = week
    end

    if net.BytesLeft() >= 2 then
        for _,week in ipairs(Board.weeks) do
            for _,entry in ipairs(week.top) do entry.sid=net.ReadString() end
        end
    end
    Board.received = RealTime()
    hook.Run("MutinyXmas.BoardState")
end)

net.Receive(X.Net.Menu, function()
    M.Open(net.ReadString())
end)

concommand.Add("mutiny_xmas_menu", function(_, _, args)
    M.Open(args[1],args[2]=="preview")
end)

local readyChip = { text = "", color = Color(232, 92, 110) }

timer.Create("MutinyXmas.AdventChip", 1, 0, function()
    if not MutinyEvent or not MutinyEvent.SetChip or not MutinyEvent.CustomChips then return end

    local today = Today()
    local hidden = MutinyBackrooms ~= nil and MutinyBackrooms.Client ~= nil and MutinyBackrooms.Client.inside == true
    local show = X.Active() and Adv.loaded and Adv.open and Adv.hoursOk and not hidden
        and today >= 1 and today <= A.FINALE and Adv.status[today] == A.READY and not GateText()

    if not show then
        if MutinyEvent.CustomChips.xmas_advent then MutinyEvent.RemoveChip("xmas_advent") end
        return
    end

    if MutinyEvent.CustomChips.xmas_advent ~= readyChip or not readyChip.hq then
        readyChip.icon, readyChip.hq = "bricks_server/unboxing_rewards.png", true
        MutinyEvent.SetChip("xmas_advent", readyChip)
    end

    readyChip.text = (today == A.FINALE and "Your Christmas sack is ready" or ("Door " .. today .. " is ready")) .. " (!advent)"
end)

local NAME_FONT, SMALL_FONT = "MutinyXmas.World60", "MutinyXmas.World34"
local worldFonts = false

local TREE_ENT = scripted_ents.GetStored("mutiny_xmas_tree")
TREE_ENT = TREE_ENT and TREE_ENT.t

if TREE_ENT then
    function TREE_ENT:Draw()
        self:DrawModel()

        local ply = LocalPlayer()
        if not IsValid(ply) then return end

        local dist = ply:GetPos():DistToSqr(self:GetPos())
        if dist > 2000 * 2000 then return end

        local reached = T.Reached()
        local maxs = self:OBBMaxs()
        TreeLights(self, reached)

        if dist > 700 * 700 then return end

        if not worldFonts then
            if not XeninUI or not XeninUI.CreateFont then return end
            XeninUI:CreateFont(NAME_FONT, 60)
            XeninUI:CreateFont(SMALL_FONT, 34)
            worldFonts = true
        end

        local top = self:LocalToWorld(Vector(0, 0, maxs.z + 16))
        local face = Angle(0, (ply:EyePos() - top):Angle().y + 90, 90)
        local tiers = T.Cfg().Tiers
        local nextTier = tiers[reached + 1]
        local total = T.Total()

        cam.Start3D2D(top, face, 0.1)
            draw.SimpleTextOutlined("Town Tree", NAME_FONT, 0, -40, color_white, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 2, Color(0, 0, 0, 200))

            local line = nextTier and (X.Comma(total) .. " / " .. X.Comma(nextTier.goal) .. (reached + 1 == #tiers and " to light the tree" or (" for " .. nextTier.name))) or "The tree is lit"
            draw.SimpleTextOutlined(line, SMALL_FONT, 0, -4, nextTier and C.Body or C.Pine, TEXT_ALIGN_CENTER, TEXT_ALIGN_BOTTOM, 2, Color(0, 0, 0, 200))

            if nextTier then
                local prev = tiers[reached] and tiers[reached].goal or 0
                local frac = math.Clamp((total - prev) / (nextTier.goal - prev), 0, 1)
                draw.RoundedBox(6, -220, 10, 440, 12, Color(13, 13, 13, 220))
                draw.RoundedBox(6, -220, 10, math.max(12, 440 * frac), 12, C.Pine)
            end
        cam.End3D2D()
    end
end

if A.CountdownSetup then A.CountdownSetup() end

local function CountdownUI()
    local Countdown = MutinyAdventCountdown
    local X = MutinyXmas
    local rewards = Countdown.Rewards

    local RARITY = { Rare = Color(52,152,219), Epic = Color(152,68,255), Mythical = Color(238,0,255) }
    local looks = Countdown.Looks or {}
    local LOCKED_TINT = Color(120,120,120)
    local white = Material("vgui/white")

    local function Window()
        return math.max(0, Countdown.Finish - Countdown.Start)
    end

    function Countdown.Sync(seconds, connected, paid, equipped, style)
        Countdown.received = X.Now()
        Countdown.banked = math.Clamp(tonumber(seconds) or 0,0,Window())
        Countdown.connected = connected == true
        Countdown.paid = paid or 0
        Countdown.equipped = equipped == true
        Countdown.style = style or 0
    end

    net.Receive(Countdown.StateNet,function()
        local seconds,paid,equipped,style=net.ReadUInt(20),net.ReadUInt(4),net.ReadBool(),net.ReadUInt(2)
        Countdown.Sync(seconds,true,paid,equipped,style)
    end)

    local function playtime()
        if not Countdown.received then return 0 end
        local since=Countdown.connected and Countdown.Elapsed(Countdown.received,X.Now()) or 0
        return math.min(Window(),Countdown.banked+since)
    end

    local function duration(minutes)
        minutes = math.max(0, math.floor(minutes))
        local hours = math.floor(minutes / 60)
        if hours == 0 then return minutes .. "m" end
        local remainder = minutes % 60
        return hours .. "h" .. (remainder > 0 and " " .. remainder .. "m" or "")
    end

    local petArt={hound="gingerhound",calf="reindeercalf",harness="reindeercalf",first_light="reindeercalf",krampus="krampusimp"}
    local petThumbs,petQueue={},{}
    hook.Add("PostRender","MutinyAdvent26.PetPortraits",function()
        local entry,path=next(petQueue)
        if not entry then return end
        petQueue[entry]=nil
        local style=entry.art
        if not petThumbs[style] then
            local ent=ClientsideModel(path,RENDERGROUP_OTHER)
            if not IsValid(ent) then return end
            ent:SetNoDraw(true)
            if style=="krampus" then
                ent:ResetSequence("rattle")
            else
                ent:SetSubMaterial(0,string.GetPathFromFilename(path)..style)
                ent:ResetSequence("idle")
            end
            ent:SetCycle(.3)
            ent:SetupBones()
            local lo,hi=ent:GetRenderBounds()
            local focus=(lo+hi)*.5
            local span=hi-lo
            local eye=focus+Vector(1.28,-1.08,.53):GetNormalized()*math.max(span.x,span.y,span.z)*2.4
            petThumbs[style]=thumbnail("mty_winter_pet26_"..style,ent,focus,eye,color_white,512)
            ent:Remove()
        end
        entry.material,entry.width,entry.height=petThumbs[style],512,512
    end)

    local function loadArt(entry)
        local species=petArt[entry.art]
        if species then
            local model=X.PetModel(species)
            if string.find(model,"/christmas/winter/",1,true) then
                if not petThumbs[entry.art] then petQueue[entry]=model
                else entry.material,entry.width,entry.height=petThumbs[entry.art],512,512 end
            end
        end
        local path="mutiny/advent/"..entry.art..".png"
        if entry.material or not file.Exists("materials/"..path,"GAME") then return end
        local mat=Material(path,"smooth noclamp")
        entry.material=mat
        entry.width=mat:GetInt("$realwidth") or 0
        entry.height=mat:GetInt("$realheight") or 0
        if entry.width<=0 then entry.width=mat:Width() end
        if entry.height<=0 then entry.height=mat:Height() end
    end

    function Countdown.LoadArt()
        for _,reward in ipairs(rewards) do loadArt(reward) end
        for _,look in ipairs(looks) do loadArt(look) end
    end

    local function drawItem(reward, x, y, w, h, tint, bottom)
        local mat = reward.material
        if not mat or (reward.width or 0) <= 0 or (reward.height or 0) <= 0 then return false end
        local ratio = math.min(w / reward.width, h / reward.height)
        local iw, ih = math.Round(reward.width * ratio), math.Round(reward.height * ratio)
        surface.SetMaterial(mat)
        if tint then surface.SetDrawColor(tint.r,tint.g,tint.b,255) else surface.SetDrawColor(255,255,255,255) end
        surface.DrawTexturedRect(math.Round(x+(w-iw)/2), math.Round(bottom and (y+h-ih) or (y+(h-ih)/2)), iw, ih)
        return true
    end

    local numAdv = {}

    local function Num(text, font, x, y, col, ax, ay)
        text = tostring(text)
        surface.SetFont(font)
        local adv = numAdv[font]
        if not adv then
            adv = surface.GetTextSize("0")
            numAdv[font] = adv
        end
        local total = 0
        for i = 1, #text do
            local ch = string.sub(text, i, i)
            total = total + ((ch >= "0" and ch <= "9") and adv or surface.GetTextSize(ch))
        end
        local sx = x
        if ax == TEXT_ALIGN_RIGHT then sx = x - total elseif ax == TEXT_ALIGN_CENTER then sx = x - total / 2 end
        ay = ay or TEXT_ALIGN_TOP
        for i = 1, #text do
            local ch = string.sub(text, i, i)
            if ch >= "0" and ch <= "9" then
                draw.SimpleText(ch, font, sx + adv / 2, y, col, TEXT_ALIGN_CENTER, ay)
                sx = sx + adv
            else
                draw.SimpleText(ch, font, sx, y, col, TEXT_ALIGN_LEFT, ay)
                sx = sx + surface.GetTextSize(ch)
            end
        end
        return total
    end

    local circles, scratch = {}, {}

    local function Ellipse(cx, cy, rx, ry, verts, col)
        local unit = circles[verts]
        if not unit then
            unit = {}
            for i = 0, verts - 1 do
                local a = (i / verts) * math.pi * 2
                unit[i + 1] = { math.cos(a), math.sin(a) }
            end
            circles[verts] = unit
        end
        local pts = scratch[verts]
        if not pts then
            pts = {}
            for i = 1, verts do pts[i] = { x = 0, y = 0, u = 0, v = 0 } end
            scratch[verts] = pts
        end
        for i = 1, verts do
            pts[i].x = cx + unit[i][1] * rx
            pts[i].y = cy + unit[i][2] * ry
        end
        draw.NoTexture()
        surface.SetDrawColor(col.r, col.g, col.b, col.a or 255)
        surface.DrawPoly(pts)
    end

    local function Tick(x, y, s, col)
        surface.SetMaterial(white)
        surface.SetDrawColor(col.r, col.g, col.b, 255)
        local t = math.max(2, math.Round(s * 0.22))
        local function seg(x1, y1, x2, y2)
            local dx, dy = x2 - x1, y2 - y1
            surface.DrawTexturedRectRotated((x1 + x2) / 2, (y1 + y2) / 2, math.sqrt(dx * dx + dy * dy) + t * 0.5, t, math.deg(math.atan2(-dy, dx)))
        end
        seg(x - s * 0.42, y, x - s * 0.12, y + s * 0.3)
        seg(x - s * 0.12, y + s * 0.3, x + s * 0.44, y - s * 0.3)
    end

    local function TextW(text, font)
        surface.SetFont(font)
        return (surface.GetTextSize(text))
    end

    function Countdown.Fill(view, ui)
        if view.Built then return end
        view.Built = true
        Countdown.LoadArt()
        net.Start(Countdown.StateNet)
        net.SendToServer()
        local collection=view.CountdownCollection == true

        local S,jf=PanelUnits(view,900,580)
        local C=ui.colors
        local state = {}
        local selected
        local nextRefresh = 0
        local last = #rewards

        local function paper(i)
            if i >= last - 1 then return ui.gold end
            return ui.papers[(i - 1) % #ui.papers + 1]
        end

        local function dimmed(i)
            return i > state.earned and i ~= state.nextIndex and i ~= last
        end

        local function art(i)
            if i == last then
                local look = looks[(Countdown.style or 0) + 1]
                if look and look.material then return look end
            end
            return rewards[i]
        end

        local function refresh()
            state.seconds, state.earned = playtime(), 0
            for _, reward in ipairs(rewards) do
                if state.seconds < reward.hours * 3600 then break end
                state.earned = state.earned + 1
            end
            state.nextIndex = math.min(state.earned + 1, #rewards)
            state.played = duration(state.seconds / 60)
            local now = X.Now()
            if collection or now >= Countdown.Finish then
                state.endLabel, state.endValue = "Ended", ""
            elseif now < Countdown.Start then
                state.endLabel, state.endValue = "Starts in", X.Clock(Countdown.Start - now)
            else
                state.endLabel, state.endValue = "Ends in", X.Clock(Countdown.Finish - now)
            end
            if not selected then selected = state.nextIndex end
        end

        refresh()

        local hero = vgui.Create("Panel", view)
        hero:Dock(TOP)
        hero:DockMargin(0, 0, 0, S(10))
        hero:DockPadding(S(12), S(12), S(12), S(12))
        hero.Paint = function(_, w, h) draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar) end

        local stage = vgui.Create("Panel", hero)
        stage:Dock(RIGHT)
        stage:SetMouseInputEnabled(false)
        local portrait=stage:Add("DModelPanel")
        portrait:Dock(FILL)
        portrait:SetMouseInputEnabled(false)
        portrait:SetVisible(false)
        portrait:SetFOV(32)
        portrait:SetAmbientLight(Color(157,153,154))
        portrait:SetDirectionalLight(BOX_TOP,Color(244,225,201))
        portrait:SetDirectionalLight(BOX_FRONT,Color(195,210,224))
        portrait:SetDirectionalLight(BOX_RIGHT,Color(166,185,203))
        portrait.LayoutEntity=function(s,ent)
            ent:SetAngles(Angle(0,math.sin(RealTime()*.32)*11,0))
            if s:GetAnimated() then s:RunAnimation() end
        end
        local accessories={specs=806101,postbag=806102,antlers=806104}
        local viewed
        stage.Think=function()
            if not IsValid(portrait) then return end
            local style=art(selected).art
            if viewed==style then return end
            viewed=style
            local species=petArt[style]
            local _,item
            if accessories[style] then _,item=X.ItemName("ITEM_"..accessories[style]) end
            local path=species and X.PetModel(species) or (item and item.Model)
            portrait:SetVisible(false)
            if not path or not file.Exists(path,"GAME") then return end
            portrait:SetModel(path)
            local ent=portrait:GetEntity()
            if not IsValid(ent) then return end
            if species then
                if style~="krampus" then ent:SetSubMaterial(0,string.GetPathFromFilename(path)..style) end
                local seq=ent:LookupSequence(style=="krampus" and "rattle" or "idle")
                if seq>=0 then ent:ResetSequence(seq) end
                portrait:SetAnimated(seq>=0)
            else
                portrait:SetAnimated(false)
            end
            local lo,hi=ent:GetRenderBounds()
            local centre=(lo+hi)*.5
            local span=hi-lo
            local direction=species and Vector(1.28,-1.08,.48) or Vector(1.22,-1.12,.50)
            local scale=math.max(span.x,span.y,span.z)
            portrait:SetLookAt(centre)
            portrait:SetCamPos(centre+direction:GetNormalized()*scale*2.25)
            portrait:SetVisible(true)
        end
        stage.Paint = function(_, w, h)
            draw.RoundedBox(S(8), 0, 0, w, h, C.Stage)
            local floorY = math.floor(h * 0.82)
            local rx = math.min(w * 0.3, h * 0.62)
            local ry = rx * 0.2
            Ellipse(w / 2, floorY, rx, ry, 48, C.Floor)
            Ellipse(w / 2, floorY, rx * 0.4, ry * 0.4, 32, Color(0, 0, 0, 70))
            if portrait:IsVisible() then return end
            local locked = dimmed(selected)
            local bw, bh = math.floor(w * 0.62), math.floor(h * 0.68)
            if not drawItem(art(selected), (w - bw) / 2, floorY - bh + S(6), bw, bh, locked and LOCKED_TINT or nil, true) then
                local p = paper(selected)
                ui.box(w / 2, floorY + S(4), h * 0.46, locked and p.dim or p.full, p.kind)
            end
        end

        local info = vgui.Create("Panel", hero)
        info:Dock(FILL)
        info:DockMargin(S(12),S(6),S(17),S(6))

        local function send(index)
            net.Start(Countdown.ActionNet) net.WriteUInt(index,8) net.SendToServer()
        end

        local action = vgui.Create("Panel", info)
        action:SetTall(math.max(S(38),draw.GetFontHeight(jf(16))+S(10)))
        action:SetVisible(false)

        local primary = ui.button(action, "", "pine", function()
            if selected > (Countdown.paid or 0) then return end
            if selected == 3 then send(3) elseif selected == last then send(7) end
        end)
        local lookButtons = {}
        for i = 2, #looks do
            local name=looks[i].name:gsub(" Harness$",""):gsub(" Coat$","")
            lookButtons[i] = ui.button(action,name,"secondary",function() send(6+i) end)
        end

        action.PerformLayout = function(_, w, h)
            local list = { primary }
            for i = 2, #looks do
                if lookButtons[i]:IsVisible() then list[#list + 1] = lookButtons[i] end
            end
            local gap = S(6)
            local want, sizes = gap * (#list - 1), {}
            for i, b in ipairs(list) do
                sizes[i] = TextW(b.Label or "",jf(16))+S(20)
                want = want + sizes[i]
            end
            local buttonH=math.max(S(38),draw.GetFontHeight(jf(16))+S(10))
            local stack=#list>1 and want>w
            local total=stack and buttonH*2+gap or buttonH
            if h~=total then action:SetTall(total) info:InvalidateLayout() end
            local half=math.floor((w-gap)/2)
            local x = 0
            for i, b in ipairs(list) do
                local bw=stack and (i==1 and w or i==2 and half or w-gap-half) or math.min(w,sizes[i])
                b:SetPos(stack and (i<=2 and 0 or half+gap) or x,stack and i>1 and buttonH+gap or 0)
                b:SetSize(bw,buttonH)
                x = x + bw + gap
            end
        end

        info.Paint = function(_, w, h)
            local r=rewards[selected]
            local got=selected<=state.earned
            local nameFont,metaFont=jf(25),jf(14)
            local titles=ui.wrap(r.name,nameFont,w)
            local kind=r.rarity and string.Trim((string.gsub(r.kind,"^"..r.rarity,""))) or r.kind
            kind=kind:gsub("^%l",string.upper)
            local traits={}
            if r.rarity then traits[#traits+1]=r.rarity end
            if not string.find(string.lower(r.name),string.lower(kind),1,true) then traits[#traits+1]=kind end
            traits[#traits+1]=r.tradeable and "Tradeable" or "Account-bound"
            local meta=table.concat(traits,"  /  ")
            local lines=ui.wrap(r.text or "",jf(16),w)
            if r.extra then lines[#lines+1]="+ "..r.extra end
            local lineH=draw.GetFontHeight(jf(16))+S(4)
            local need=r.hours*3600
            local remaining=not got and state.endLabel~="Ended" and duration((need-state.seconds)/60).." to go" or nil
            local bottom=h-(action:IsVisible() and action:GetTall()+S(12) or remaining and draw.GetFontHeight(metaFont)+S(18) or 0)
            local nameH=draw.GetFontHeight(nameFont)
            local count=math.min(2,#titles)
            local fixed=count*nameH+draw.GetFontHeight(metaFont)+S(6)
            local available=math.min(#lines,math.max(0,math.floor((bottom-fixed-S(10))/lineH)))
            local y=math.max(0,math.floor((bottom-fixed-(available>0 and S(10)+available*lineH or 0))*.42))
            for i=1,count do
                draw.SimpleText(ui.fit(titles[i],nameFont,w),nameFont,0,y,C.Text)
                y=y+nameH
            end
            y=y+S(5)
            local shownMeta=ui.fit(meta,metaFont,w)
            draw.SimpleText(shownMeta,metaFont,0,y,C.Second)
            y=y+draw.GetFontHeight(metaFont)+S(10)
            for i=1,available do
                local line=lines[i]
                if i==available and i<#lines then line=line.." "..lines[i+1] end
                draw.SimpleText(ui.fit(line,jf(16),w),jf(16),0,y,C.Body)
                y=y+lineH
            end
            local clipped=available<#lines or count<#titles or shownMeta~=meta
            if clipped then
                local full=r.name.."\n"..meta
                if r.text and r.text~="" then full=full.."\n"..r.text end
                if r.extra then full=full.."\n+ "..r.extra end
                ClippedHint(info,full)
            else ClippedHint(info,nil) end
            if remaining then
                draw.SimpleText(ui.fit(remaining,metaFont,w),metaFont,0,h-S(11),C.Body,TEXT_ALIGN_LEFT,TEXT_ALIGN_BOTTOM)
                ui.bar(0,h-S(4),w,math.max(2,S(3)),math.Clamp(state.seconds/need,0,1),C.Pine)
            end
        end

        info.PerformLayout = function(_, w, h)
            action:SetPos(0, h - action:GetTall())
            action:SetWide(w)
        end

        local function syncAction()
            local show = selected <= (Countdown.paid or 0) and (selected == 3 or selected == last)
            if show then
                local calf = selected == last
                local label = calf and (Countdown.equipped and "Unequip calf" or "Equip calf") or "Use toy"
                if primary.Label ~= label then
                    primary.Label = label
                    action:InvalidateLayout()
                end
                local kind = (calf and Countdown.equipped) and "secondary" or "pine"
                if primary.Kind ~= kind then primary:SetKind(kind) end
                for i, b in pairs(lookButtons) do
                    if b:IsVisible() ~= calf then
                        b:SetVisible(calf)
                        action:InvalidateLayout()
                    end
                    local k = (Countdown.equipped and Countdown.style == i - 1) and "pine" or "secondary"
                    if b.Kind ~= k then b:SetKind(k) end
                end
            end
            if action:IsVisible() ~= show then action:SetVisible(show) end
        end

        local track = vgui.Create("Panel", view)
        track:Dock(FILL)
        track:DockPadding(S(12), S(10), S(12), S(12))
        track.Paint = function(_, w, h) draw.RoundedBox(S(8), 0, 0, w, h, XeninUI.Theme.Navbar) end

        local head = vgui.Create("Panel", track)
        head:Dock(TOP)
        head:SetTall(S(30))
        head:DockMargin(S(2), 0, S(2), S(6))
        head.Paint = function(_, w, h)
            draw.SimpleText(state.played, jf(20), 0, h / 2, C.Text, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            local tw = TextW(state.played, jf(20))
            draw.SimpleText("played", jf(15), tw + S(8), h / 2 + S(1), C.Muted, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
            local rw = state.endValue ~= "" and Num(state.endValue, jf(15), w, h / 2, C.Body, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER) or 0
            draw.SimpleText(state.endLabel, jf(15), w - rw - (rw > 0 and S(6) or 0), h / 2, C.Muted, TEXT_ALIGN_RIGHT, TEXT_ALIGN_CENTER)
        end

        local road = vgui.Create("Panel", track)
        road:Dock(FILL)
        local tiles = {}
        local roadH = S(16)
        local dotIdle = Color(64, 64, 64)

        road.Paint = function(_, w, h)
            if #tiles == 0 then return end
            local y = h - roadH / 2
            local function cx(i) local t = tiles[i] return t:GetX() + t:GetWide() / 2 end
            local earned = state.earned
            local px
            if state.seconds <= 0 then
                px = 0
            elseif earned >= #rewards then
                px = w
            else
                local i = earned + 1
                local x0 = earned > 0 and cx(earned) or 0
                local h0 = earned > 0 and rewards[earned].hours * 3600 or 0
                px = x0 + (cx(i) - x0) * math.Clamp((state.seconds - h0) / (rewards[i].hours * 3600 - h0), 0, 1)
            end
            local bh = S(4)
            draw.RoundedBox(bh / 2, 0, y - bh / 2, w, bh, C.Well)
            draw.RoundedBox(bh / 2, 0, y - bh / 2, math.max(bh, px), bh, C.Gold)
            for i = 1, #tiles do
                local got = i <= earned
                Ellipse(cx(i), y, S(5), S(5), 20, got and C.Gold or C.Well)
                if not got then Ellipse(cx(i), y, S(3), S(3), 16, dotIdle) end
            end
        end

        for i, r in ipairs(rewards) do
            local btn = vgui.Create("DButton", road)
            btn:SetText("")
            btn:SetCursor("hand")
            tiles[i] = btn
            btn.DoClick = function()
                selected = i
                syncAction()
            end
            btn.Paint = function(s, w, h)
                local got, isNext, sel = i <= state.earned, i == state.nextIndex and i > state.earned, i == selected
                draw.RoundedBox(S(6), 0, 0, w, h, sel and C.RowSel or C.Row)
                local pad = S(10)
                local dim = dimmed(i)
                if not drawItem(art(i), pad, pad, w - pad * 2, h - S(40) - pad, dim and LOCKED_TINT or nil) then
                    local p = paper(i)
                    ui.box(w / 2, h - S(44), math.min(w * 0.56, (h - S(44)) * 0.9), dim and p.dim or p.full, p.kind)
                end
                local label = r.hours .. "h"
                local col = got and C.Gold or (isNext and C.Text or C.Muted)
                if got then
                    local lw = TextW(label, jf(15))
                    draw.SimpleText(label, jf(15), w / 2 + S(8), h - S(18), col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                    Tick(w / 2 - lw / 2 - S(4), h - S(18), S(10), C.Gold)
                else
                    draw.SimpleText(label, jf(15), w / 2, h - S(18), col, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
                end
                local hov = ui.hover(s, s:IsHovered() and not sel)
                if hov > 0.01 then draw.RoundedBox(S(6), 0, 0, w, h, Color(255, 255, 255, math.floor(8 * hov))) end
            end
        end

        road.PerformLayout = function(_, w, h)
            local gap = S(10)
            local tw = (w - gap * (#tiles - 1)) / #tiles
            for i, t in ipairs(tiles) do
                local x = math.floor((i - 1) * (tw + gap))
                t:SetPos(x, 0)
                t:SetSize(math.floor(i * (tw + gap) - gap) - x, math.max(S(60), h - roadH - S(10)))
            end
        end

        view.PerformLayout = function(_, w, h)
            local heroH = math.floor((h - S(10)) * 0.62)
            if hero:GetTall() ~= heroH then hero:SetTall(heroH) end
            local stageW = math.floor((w - S(24)) * (w<S(720) and .44 or .50))
            if stage:GetWide() ~= stageW then stage:SetWide(stageW) end
        end

        function view:SelectReward(index)
            if rewards[index] then
                selected = index
                syncAction()
            end
        end

        syncAction()

        view.Think = function(self)
            if RealTime() < nextRefresh then return end
            nextRefresh = RealTime() + .25
            if not collection and not Countdown.Visible() then
                local frame = X.Menu.Frame
                if IsValid(frame) and frame.View == self then
                    frame:Remove()
                    X.Menu.Open("advent")
                else
                    self:Clear()
                    self.Built,self.Think,self.PerformLayout,self.SelectReward = false,nil,nil,nil
                    self:FillPanel()
                end
                return
            end
            refresh()
            syncAction()
        end
    end
end

local function CountdownFX()
    local D=MutinyAdventCountdown
    local X=MutinyXmas
    local mountedFile="materials/mutiny/advent/calf.png"
    local characters={ [D.Hound]="gingerhound",[D.Calf]="reindeercalf" }

    local function registerPets()
        if not DPets or not DPets.List then return false end
        for key,base in pairs(characters) do
            local existing=DPets.List[base]
            if not existing then return false end
            if not DPets.List[key] then DPets.List[key]=table.Copy(existing) end
            DPets.List[key].Model=X.PetModel(base)
        end
        return true
    end

    local function mount()
        if file.Exists(mountedFile,"GAME") then
            D.ContentReady=true
            if D.LoadArt then D.LoadArt() end
            return
        end
        if D.Downloading or not steamworks or not steamworks.DownloadUGC then return end
        D.Downloading=true
        steamworks.DownloadUGC(D.Workshop,function(path)
            D.Downloading=false
            if not D.Enabled then return end
            if path and game.MountGMA(path) and file.Exists(mountedFile,"GAME") then
                D.ContentReady=true
                if D.LoadArt then D.LoadArt() end
                D.Install()
                registerPets()
            end
        end)
    end
    local function ready()
        mount()
        if registerPets() and D.ContentReady then timer.Remove("MutinyAdvent26.Content") end
    end
    timer.Create("MutinyAdvent26.Content",20,0,ready)
    timer.Simple(1,ready)
    hook.Add("InitPostEntity","MutinyAdvent26.Content",ready)

    local lastReport
    timer.Create("MutinyAdvent26.Ready",3,0,function()
        local chip=MutinyEvent and MutinyEvent.CustomChips and MutinyEvent.CustomChips.xmas_countdown
        local hasChip=chip and string.find(chip.text or "","!advent",1,true)
        local flags=(D.MenuInstalled and D.Fill and 1 or 0)+(hasChip and 2 or 0)+(D.ContentReady and 4 or 0)+(D.Installed and 8 or 0)+(D.received and 16 or 0)
        if flags~=lastReport then
            lastReport=flags
            net.Start(D.StateNet) net.WriteUInt(flags,8) net.SendToServer()
        end
        if flags==31 or (not D.Visible() and bit.band(flags,29)==29) then timer.Remove("MutinyAdvent26.Ready") end
    end)

    local glow=Material("sprites/light_glow02_add")
    local beam=Material("cable/blue_elec")
    local paper=Material("models/debug/debugwhite")
    local green=Color(126,245,201)
    local purple=Color(190,146,250)
    local gold=Color(255,214,140)
    local cream=Color(246,228,197)
    local red=Color(176,54,67)
    local ink=Color(135,79,67)
    local ice=Color(196,224,246)
    local up=Vector(0,0,1)
    local footmarks={}
    local letters={}
    local toys={}

    local function arc(a,b,now,golden)
        local prev=a
        for i=1,6 do
            local f=i/6
            local pos=LerpVector(f,a,b)+up*math.sin(f*math.pi)*(1.5+.6*math.sin(now*3+f*5))
            render.SetMaterial(beam)
            render.DrawBeam(prev,pos,.28,0,1,golden and gold or i<4 and green or purple)
            prev=pos
        end
        render.SetMaterial(glow)
        render.DrawSprite(a,2.3,2.3,golden and gold or green)
        render.DrawSprite(b,2.3,2.3,golden and gold or purple)
    end

    local function bone(ent,name,offset)
        local idx=ent:LookupBone(name)
        local matrix=idx and ent:GetBoneMatrix(idx)
        if matrix then return LocalToWorld(offset,angle_zero,matrix:GetTranslation(),matrix:GetAngles()) end
        return ent:LocalToWorld(offset*ent:GetModelScale())
    end

    local function petPoint(ent,offset)
        return ent:LocalToWorld(offset*ent:GetModelScale())
    end

    function D.DrawPet(ent)
        local owner=ent.Owner
        if not D.ContentReady or not IsValid(owner) then return end
        local hound=ent.DPetClass==D.Hound
        local style=hound and -1 or owner:GetNW2Int("MutinyAdvent26.Style",0)
        local model=ent:GetModel() or ""
        if ent.Advent26Look~=style or ent.Advent26Model~=model then
            local skins={[-1]="hound",[0]="calf",[1]="harness",[2]="first_light"}
            local skin=skins[style] or "calf"
            local path=string.GetPathFromFilename(model)
            local winter=string.find(path,"/christmas/winter/",1,true)
            ent:SetSubMaterial(0,(winter and path or "models/mutiny/advent26/")..skin)
            ent.Advent26Look,ent.Advent26Model=style,model
        end
        if ent.Advent26Frame==FrameNumber() or ent:GetPos():DistToSqr(EyePos())>1200*1200 then return end
        ent.Advent26Frame=FrameNumber()
        local now=CurTime()
        if not hound then
            arc(petPoint(ent,Vector(8.4,3.6,29)),petPoint(ent,Vector(8.4,-3.6,29)),now,style==2)
            if style==1 then
                local chest=petPoint(ent,Vector(9.2,0,14.7))
                render.SetMaterial(glow)
                render.DrawSprite(chest,2.5,.8,ice)
                render.DrawSprite(chest,.8,3.5,ice)
            end
        end
        local moving=owner:GetVelocity():Length2DSqr()>10000
        if moving and (hound or not owner:OnGround() or style==2) and now>=(ent.Advent26Step or 0) and #footmarks<80 then
            ent.Advent26Step=now+.23
            ent.Advent26Side=not ent.Advent26Side
            local spot=petPoint(ent,Vector(-3,ent.Advent26Side and 2 or -2,2))
            local tr=util.TraceLine({start=spot+up*4,endpos=spot-up*70,mask=MASK_SOLID_BRUSHONLY})
            if tr.Hit then footmarks[#footmarks+1]={p=tr.HitPos+tr.HitNormal*.15,n=tr.HitNormal,t=now,c=hound and (ent.Advent26Side and cream or red) or style==2 and gold or green,side=ent.Advent26Side} end
        end
    end

    hook.Add("SH_ACC.PostDrawAccessory","MutinyAdvent26.Wearables",function(target,ply,id,ent)
        if (id~="advent26_antlers" and id~="advent26_postbag") or not IsValid(ent) or target~=ply then return end
        if ent.Advent26Frame==FrameNumber() or ent:GetPos():DistToSqr(EyePos())>1200*1200 then return end
        ent.Advent26Frame=FrameNumber()
        local now=CurTime()
        if id=="advent26_antlers" then
            arc(bone(ent,"antler_l",Vector(.6,3.9,6.3)),bone(ent,"antler_r",Vector(.6,-3.9,6.3)),now,false)
        elseif IsValid(ply) and ply:GetVelocity():Length2DSqr()>150*150 and now>=(ent.Advent26Letter or 0) and #letters<40 then
            ent.Advent26Letter=now+.75
            letters[#letters+1]={p=ent:LocalToWorld(Vector(0,0,4)),v=-ply:GetForward()*22+VectorRand()*4,t=now,ang=ply:EyeAngles().y}
        end
    end)

    local function makeModel(path,pos,yaw,scale)
        local ent=ClientsideModel(path,RENDERGROUP_OPAQUE)
        if not IsValid(ent) then return end
        ent:SetNoDraw(true)
        ent:SetPos(pos)
        ent:SetAngles(Angle(0,yaw,0))
        ent:SetModelScale(scale,0)
        return ent
    end

    net.Receive(D.ToyNet,function()
        local pos,yaw=net.ReadVector(),net.ReadUInt(9)
        if #toys>=12 then return end
        local boxPath="models/zerochain/props_christmas/zpn_present02.mdl"
        if not file.Exists(boxPath,"GAME") then boxPath="models/props_junk/cardboard_box004a.mdl" end
        local box=makeModel(boxPath,pos,yaw,.55)
        local imp=makeModel(X.PetModel("krampusimp"),pos,yaw,.65)
        if not IsValid(box) or not IsValid(imp) then
            if IsValid(box) then box:Remove() end
            if IsValid(imp) then imp:Remove() end
            return
        end
        imp:ResetSequence(math.max(0,imp:LookupSequence("rattle")))
        toys[#toys+1]={box=box,imp=imp,p=pos,t=CurTime()}
        sound.Play("buttons/lightswitch2.wav",pos,55,115)
    end)

    hook.Add("PostDrawTranslucentRenderables","MutinyAdvent26.World",function(depth,sky,sky3d)
        if depth or sky or sky3d then return end
        local now=CurTime()
        for i=#footmarks,1,-1 do
            local m=footmarks[i]
            local age=now-m.t
            if age>1.5 then table.remove(footmarks,i) else
                render.SetMaterial(glow)
                local c=Color(m.c.r,m.c.g,m.c.b,150*(1-age/1.5))
                render.DrawQuadEasy(m.p,m.n,2.3,3,c,m.side and 14 or -14)
            end
        end
        for i=#letters,1,-1 do
            local m=letters[i]
            local age=now-m.t
            if age>1.3 then table.remove(letters,i) else
                local pos=m.p+m.v*age+Vector(math.sin(age*13)*2,0,4*age-12*age*age)
                cam.Start3D2D(pos,Angle(0,m.ang+math.sin(age*7)*35,75+age*64),.08)
                surface.SetDrawColor(cream) surface.DrawRect(-23,-14,46,28)
                surface.SetDrawColor(ink) surface.DrawLine(-22,-13,0,2) surface.DrawLine(0,2,22,-13)
                surface.SetDrawColor(red) surface.DrawRect(12,-10,6,6)
                cam.End3D2D()
            end
        end
        for i=#toys,1,-1 do
            local v=toys[i]
            local age=now-v.t
            if age>=3.5 or not IsValid(v.box) or not IsValid(v.imp) then
                if IsValid(v.box) then v.box:Remove() end
                if IsValid(v.imp) then v.imp:Remove() end
                table.remove(toys,i)
            else
                v.box:DrawModel()
                if age>.5 and age<2.9 then
                    local spring=math.Clamp((age-.5)*6,0,1)*math.Clamp((2.9-age)*6,0,1)
                    v.imp:SetPos(v.p+up*(5+spring*(13+math.sin(age*12)*1.6)))
                    v.imp:SetCycle((age*.67)%1)
                    v.imp:DrawModel()
                    if not v.popped then
                        v.popped=true
                        sound.Play("buttons/button17.wav",v.p,56,140)
                    end
                    render.SetMaterial(paper)
                    local t=age-.5
                    if t<1.4 then
                        for j=1,18 do
                            local ang=j*2.39996
                            local at=v.p+Vector(math.cos(ang)*t*18,math.sin(ang)*t*18,14+t*(26+j%4)-22*t*t)
                            render.DrawQuadEasy(at,(EyePos()-at):GetNormalized(),1.3,2,cream,j*73+t*240)
                        end
                    end
                elseif v.popped and not v.closed then
                    v.closed=true
                    sound.Play("physics/wood/wood_box_impact_soft1.wav",v.p,52,125)
                end
            end
        end
    end)
end

if MutinyAdventCountdown and MutinyAdventCountdown.Enabled then
    CountdownUI()
    CountdownFX()
    MutinyAdventCountdown.MenuInstalled = true
end

