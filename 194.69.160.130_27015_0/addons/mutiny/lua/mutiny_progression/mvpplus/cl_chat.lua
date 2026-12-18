-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/mvpplus/cl_chat.lua
local setupDone = false
local SHADOW_HIDE = Color(0, 0, 0, 0)

local NEXT_TAG_PLAYER = nil

local function hasMvpStyle(mvpData)
    local effect = mvpData.chatEffect or "none"
    local colorMode = mvpData.chatColorMode or "solid"
    local hasEffect = effect ~= "" and effect ~= "none"
    local hasColor = colorMode ~= "solid"
    return hasEffect or hasColor or mvpData.chatFont ~= nil
end

local function Grow(label)
    if label._mvpGrown then return end
    label._mvpGrown = true
    local x, y = label:GetPos()
    label:SetPos(x, y - 5)
    label:SetTall(label:GetTall() + 10)
end

local function Widen(line, label, fw)
    if not fw or label._mvpWide then return end
    label._mvpWide = true
    local w = label:GetWide()
    local extra = math.Clamp(math.ceil(fw), math.floor(w * 0.6), math.floor(w * 1.15)) - w
    if extra == 0 then return end
    label:SetWide(w + extra)
    local after = false
    for _, c in ipairs(line:GetChildren()) do
        if after and IsValid(c) and c.line == label.line then c:SetX(c:GetX() + extra) end
        if c == label then after = true end
    end
    if line.AddW then line:AddW(extra) end
end

local function applyEffect(line, pending)
    local mvpData = MVPPlus.PlayerData[pending.sid64]
    if not mvpData then return false end
    if not hasMvpStyle(mvpData) then return false end

    local colorMode = mvpData.chatColorMode or "solid"
    local effect = mvpData.chatEffect or "none"
    local c1 = MVPPlus.ToColor(mvpData.chatColor1)
    local c2 = MVPPlus.ToColor(mvpData.chatColor2)
    local face = mvpData.chatFont or MVPPlus.FontEffectAlias[effect]
    local nameText = pending.text

    local children = line:GetChildren()
    local preCount = #children
    pending.flush(line, pending.text, pending.color)

    for i = preCount + 1, #children do
        local label = children[i]
        if IsValid(label) then
            local font = MVPPlus.EffectFont(label._mvpPx or label:GetTall())
            label._mvpPx = label._mvpPx or label:GetTall()
            if label.SetExpensiveShadow then label:SetExpensiveShadow(1, SHADOW_HIDE) end
            if label.SetTextColor then label:SetTextColor(SHADOW_HIDE) end
            label:SetFGColor(0, 0, 0, 0)
            if face then
                Grow(label)
                Widen(line, label, MVPPlus.FaceWidth(nameText, font, face))
            end
            label.Paint = function(s, w, h)
                MVPPlus.DrawText(nameText, 0, h / 2, colorMode, effect, c1, c2, 0, 1, font, face, w, true)
            end
            label.PaintOver = function() end
        end
    end

    return true
end

local function paintLabel(line, label, text, mvpData)
    local colorMode = mvpData.chatColorMode or "solid"
    local effect = mvpData.chatEffect or "none"
    local c1 = MVPPlus.ToColor(mvpData.chatColor1)
    local c2 = MVPPlus.ToColor(mvpData.chatColor2)
    local face = mvpData.chatFont or MVPPlus.FontEffectAlias[effect]

    label._mvpPx = label._mvpPx or label:GetTall()
    local font = MVPPlus.EffectFont(label._mvpPx)
    if label.SetExpensiveShadow then label:SetExpensiveShadow(1, SHADOW_HIDE) end
    if label.SetTextColor then label:SetTextColor(SHADOW_HIDE) end
    label:SetFGColor(0, 0, 0, 0)
    if face then
        Grow(label)
        Widen(line, label, MVPPlus.FaceWidth(text, font, face))
    end
    label.Paint = function(s, w, h)
        MVPPlus.DrawText(text, 0, h / 2, colorMode, effect, c1, c2, 0, 1, font, face, w, true)
    end
    label.PaintOver = function() end
end

local function countLabels(txt)
    if type(txt) ~= "string" or txt == "" then return 0 end
    if not txt:find("\n", 1, true) then return 1 end
    local n = 0
    for _ in txt:gmatch("([^\n]+)") do n = n + 1 end
    return math.max(1, n)
end

local function childrenOffsetFor(added, entryIdx)
    local off = 0
    for i = 1, entryIdx - 1 do
        local v = added[i]
        if v[1] == 1 then
            off = off + countLabels(v[2])
        else
            off = off + 1
        end
    end
    return off
end

local function applyRankToEntry(self, entryIdx, info, mvpData)
    if not hasMvpStyle(mvpData) then return end
    local added = self.added or {}
    local entry = added[entryIdx]
    if not entry or entry[1] ~= 1 then return end

    local children = self:GetChildren()
    local startIdx = childrenOffsetFor(added, entryIdx) + 1
    local count = countLabels(entry[2])
    for i = startIdx, startIdx + count - 1 do
        local label = children[i]
        if IsValid(label) then
            paintLabel(self, label, entry[2], mvpData)
        end
    end
end

local function Unwrap(fn, name)
    for i = 1, 64 do
        local n, v = debug.getupvalue(fn, i)
        if not n then break end
        if n == name and isfunction(v) then return v end
    end
    return fn
end

local function SetupChat()
    if setupDone then return true end

    local meta = vgui.GetControlTable("SCB.ChatLine")
    if not meta then return false end

    local orig = MVPPlus._ChatOrig
    if not orig then
        orig = {
            NewLabel = Unwrap(meta.NewLabel, "origNewLabel"),
            Parse = Unwrap(meta.Parse, "origParse"),
            ScaleChanged = Unwrap(meta.ScaleChanged, "origScaleChanged"),
            SizeToChildren = Unwrap(meta.SizeToChildren, "origSizeToChildren"),
        }
        MVPPlus._ChatOrig = orig
    end

    local origNewLabel = orig.NewLabel
    local origParse = orig.Parse
    local origScaleChanged = orig.ScaleChanged

    function meta:NewLabel(text, color, ...)
        local pending = self._mvpPending

        if pending then
            self._mvpPending = nil
            if text == ": " then
                if applyEffect(self, pending) then
                    return origNewLabel(self, text, color, ...)
                end
            end
            origNewLabel(self, pending.text, pending.color)
        end

        if type(text) == "string" and text ~= "" and color then
            local ply = self.GetPlayer and self:GetPlayer() or nil
            if IsValid(ply) then
                self._mvpPending = {
                    text = text,
                    color = color,
                    sid64 = ply:SteamID64(),
                    flush = origNewLabel,
                }
                return
            end
        end

        return origNewLabel(self, text, color, ...)
    end

    local origSizeToChildren = orig.SizeToChildren
    function meta:SizeToChildren(w, h)
        local pending = self._mvpPending
        if pending then
            self._mvpPending = nil
            origNewLabel(self, pending.text, pending.color)
        end
        return origSizeToChildren(self, w, h)
    end

    function meta:Parse(text, color)
        local tagPly = NEXT_TAG_PLAYER
        NEXT_TAG_PLAYER = nil

        local hadFlag = self._mvpInTagParse ~= nil
        if tagPly and not hadFlag then
            self._mvpInTagParse = tagPly
        end

        local ply = self._mvpInTagParse
        local sid64, mvpData
        if ply then
            sid64 = ply:SteamID64()
            mvpData = MVPPlus and MVPPlus.PlayerData and MVPPlus.PlayerData[sid64]
        end

        local preAdded = (self.added and #self.added) or 0

        local ret = origParse(self, text, color)

        if mvpData and hasMvpStyle(mvpData) then
            local newAdded = self.added or {}
            for entryIdx = preAdded + 1, #newAdded do
                local v = newAdded[entryIdx]
                if v[1] == 1 and v[3] ~= nil then
                    v.mvpRank = {sid = sid64, text = v[2]}
                    applyRankToEntry(self, entryIdx, v.mvpRank, mvpData)
                end
            end
        end

        if not hadFlag then
            self._mvpInTagParse = nil
        end
        return ret
    end

    function meta:ScaleChanged()
        local snapshot
        if self.added then
            for i, v in ipairs(self.added) do
                if v.mvpRank then
                    snapshot = snapshot or {}
                    snapshot[i] = v.mvpRank
                end
            end
        end

        local ret = origScaleChanged(self)

        if snapshot then
            local newAdded = self.added or {}
            for i, info in pairs(snapshot) do
                local entry = newAdded[i]
                if entry then
                    entry.mvpRank = info
                    local mvpData = MVPPlus and MVPPlus.PlayerData and MVPPlus.PlayerData[info.sid]
                    if mvpData then
                        applyRankToEntry(self, i, info, mvpData)
                    end
                end
            end
        end

        return ret
    end

    setupDone = true
    return true
end

local tagOverrideDone = false
local function SetupTagOverride()
    if tagOverrideDone then return true end

    local PLAYER = FindMetaTable("Player")
    if not PLAYER then return false end

    local orig = PLAYER._mvpOrigSCBGetTag or PLAYER.SCB_GetTag
    if not orig then return false end

    PLAYER._mvpOrigSCBGetTag = orig
    function PLAYER:SCB_GetTag()
        local tag = orig(self)
        if not tag then return tag end
        if not MVPPlus or not MVPPlus.PlayerData then return tag end
        local sid64 = self:SteamID64()
        local data = MVPPlus.PlayerData[sid64]
        if not data then return tag end

        tag = tag:gsub("(%b[])", function(bracketed)
            local inner = bracketed:sub(2, -2)
            if inner == "" then return bracketed end
            if inner:find("[{}]", 1) then return bracketed end
            local stripped = inner:match("^%s*(.-)%s*$") or ""
            if stripped == "" then return bracketed end
            return "[{*" .. stripped .. "}]"
        end)

        if data.rankEmoji and data.rankEmoji ~= "" then
            local replaced = false
            tag = tag:gsub(":([%w_]+):", function()
                if replaced then return nil end
                replaced = true
                return ":" .. data.rankEmoji .. ":"
            end)
        end

        NEXT_TAG_PLAYER = self
        return tag
    end

    tagOverrideDone = true
    return true
end

MVPPlus.ChatVersion = 2026101508

if not (SetupChat() and SetupTagOverride()) then
    timer.Create("MVPPlus.SetupChatHooks", 1, 30, function()
        if SetupChat() and SetupTagOverride() then
            timer.Remove("MVPPlus.SetupChatHooks")
        end
    end)
end

timer.Simple(3, function()
    local meta = vgui.GetControlTable("onyx.Scoreboard.PlayerLine")
    if not meta then return end

    local origSetupPlayer = MVPPlus._SBOrigSetup or Unwrap(meta.SetupPlayer, "origSetupPlayer")
    MVPPlus._SBOrigSetup = origSetupPlayer

    function meta:SetupPlayer(ply)
        origSetupPlayer(self, ply)

        local sid64 = ply:SteamID64()
        local mvpData = MVPPlus.PlayerData[sid64]
        if not mvpData then return end

        local colorMode = mvpData.scoreboardColorMode or "solid"
        local effect = mvpData.scoreboardEffect or "none"
        local face = mvpData.scoreboardFont
        if colorMode == "solid" and effect == "none" and not face then return end
        MVPPlus.WarmFace(face or MVPPlus.FontEffectAlias[effect])

        local c1 = MVPPlus.ToColor(mvpData.scoreboardColor1)
        local c2 = MVPPlus.ToColor(mvpData.scoreboardColor2)

        self.lblName.Paint = function(panel, w, h)
            MVPPlus.DrawText(panel.Text, 0, h * 0.5, colorMode, effect, c1, c2, 0, 1, "MVPPlus.SBFont", face, w)
        end
    end
end)

