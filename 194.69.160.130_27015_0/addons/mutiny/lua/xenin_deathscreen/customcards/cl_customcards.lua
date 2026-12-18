-- oink.industries
-- lua source: addons/mutiny/lua/xenin_deathscreen/customcards/cl_customcards.lua
local CC = XeninDS.CustomCards

CC.mine = CC.mine or {}
CC.balance = CC.balance or 0
CC.byId = CC.byId or {}

local BASE_DIR = "xenin_deathscreen/cc"

local function staticPath(id) return BASE_DIR .. "/" .. id .. ".png" end
local function framePath(id, i) return BASE_DIR .. "/" .. id .. "/" .. i .. ".png" end

function CC:RegisterClient(info)
    local def = self.byId[info.card_id]
    if not def then
        def = {}
        self.byId[info.card_id] = def
    end
    def.card_id = info.card_id
    def.name = info.name or def.name
    def.src = info.src or def.src
    def.animated = info.animated
    def.frames = info.frames or def.frames or 0
    def.time = info.time or def.time or self.DEFAULT_FRAME_TIME
    if info.shared ~= nil then def.shared = info.shared end
    if info.owner ~= nil then def.owner = info.owner end
    return def
end

function CC:Prepare(def, cb)
    cb = cb or function() end
    if not def or not def.src then return cb(false) end
    if def.ready then return cb(true) end
    if def._loading then
        def._waiters = def._waiters or {}
        def._waiters[#def._waiters + 1] = cb
        return
    end
    def._loading = true
    def._waiters = { cb }

    local function finish(ok)
        def.ready = ok
        def._loading = false
        local waiters = def._waiters or {}
        def._waiters = nil
        for _, w in ipairs(waiters) do w(ok) end
    end

    if def.animated then
        local n = math.max(1, def.frames or 1)
        file.CreateDir(BASE_DIR .. "/" .. def.card_id)
        local got = 0
        local function tryBuild()
            local mats = {}
            for i = 1, n do
                local p = framePath(def.card_id, i)
                if file.Exists(p, "DATA") then
                    mats[#mats + 1] = Material("data/" .. p, "smooth")
                end
            end
            if #mats > 0 then
                def.animatedSrc = mats
                def.times = { normal = def.time, idle = def.time }
                finish(true)
            else
                finish(false)
            end
        end
        local cached = true
        for i = 1, n do if not file.Exists(framePath(def.card_id, i), "DATA") then cached = false break end end
        if cached then return tryBuild() end

        local done = 0
        for i = 1, n do
            local url = def.src .. i .. ".png"
            http.Fetch(url, function(body, _, _, code)
                if code == 200 and body and #body > 0 then
                    file.Write(framePath(def.card_id, i), body)
                end
                done = done + 1
                if done >= n then tryBuild() end
            end, function()
                done = done + 1
                if done >= n then tryBuild() end
            end)
        end
    else
        local p = staticPath(def.card_id)
        if file.Exists(p, "DATA") then
            def.material = Material("data/" .. p, "smooth")
            return finish(true)
        end
        file.CreateDir(BASE_DIR)
        http.Fetch(def.src, function(body, _, _, code)
            if code == 200 and body and #body > 0 then
                file.Write(p, body)
                def.material = Material("data/" .. p, "smooth")
                finish(true)
            else
                finish(false)
            end
        end, function() finish(false) end)
    end
end

function CC:ApplyToPanel(panel, def)
    if not IsValid(panel) or not def then return end
    self:Prepare(def, function(ok)
        if not ok or not IsValid(panel) then return end
        if def.animated and def.animatedSrc then
            if IsValid(panel.Animated) then panel.Animated:Remove() end
            local a = panel:Add("XeninUI.AnimatedTexture")
            a:SetMouseInputEnabled(false)
            a:SetImages(def.animatedSrc)
            a:SetTimes(def.times.normal, def.times.idle)
            a:PostInit()
            local oldPaint = a.Paint
            a.Paint = function(pnl, w, h)
                XeninUI:Mask(function()
                    XeninUI:DrawRoundedBox(6, 0, 0, w, h, color_white)
                end, function()
                    oldPaint(pnl, w, h)
                end)
            end
            panel.Animated = a
            local w, h = panel:GetSize()
            a:SetPos(0, 0)
            a:SetSize(w, h)
        elseif def.material then
            panel.Icon = def.material
        end
    end)
end

net.Receive("XeninDS.CC.Mine", function()
    CC.balance = net.ReadUInt(32)
    local mine = net.ReadTable()
    CC.mine = mine
    for _, info in ipairs(mine) do CC:RegisterClient(info) end
    hook.Run("XeninDS.CC.Updated")
end)

function CC:Request()
    net.Start("XeninDS.CC.Request")
    net.SendToServer()
end

function CC:Equip(id)
    net.Start("XeninDS.CC.Equip")
    net.WriteString(id)
    net.SendToServer()
end

function CC:ShareAction(id, action, sid)
    net.Start("XeninDS.CC.Share")
    net.WriteString(id)
    net.WriteString(action)
    net.WriteString(sid)
    net.SendToServer()
end

function CC:Delete(id)
    net.Start("XeninDS.CC.Delete")
    net.WriteString(id)
    net.SendToServer()
end

function CC:AdminDelete(id)
    net.Start("XeninDS.CC.AdminDelete")
    net.WriteString(id)
    net.SendToServer()
end

function CC:Report(id)
    net.Start("XeninDS.CC.Report")
    net.WriteString(id)
    net.SendToServer()
end

hook.Add("InitPostEntity", "XeninDS.CC.Request", function()
    timer.Simple(6, function() CC:Request() end)
end)

