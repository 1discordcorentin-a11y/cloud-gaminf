-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_casino/webgate/cl_gate.lua
UnifiedGambling = UnifiedGambling or {}
local Gate = UnifiedGambling.Gate or {}
UnifiedGambling.Gate = Gate
Gate.Version, Gate.Sequence = 4, Gate.Sequence or 0
Gate.Opened = Gate.Opened or setmetatable({}, {__mode = "k"})
Gate.Requests = Gate.Requests or {}
Gate.Primed = Gate.Primed or {}
local meta = FindMetaTable("Panel")
Gate.RawOpen = Gate.RawOpen or meta.OpenURL
local PREFIX = "https://planes.mty.gg"
local TICKET = "^t2%.[a-z0-9_-]+%.%d+%.%d+%.%d+%.%x+%.%x+%.[A-Za-z0-9_-]+%.%x+$"
local PRIMED_SECONDS = 45
local function planes(url) return isstring(url) and url:sub(1, #PREFIX + 1) == PREFIX .. "/" end
local function jsString(value) return util.TableToJSON({value}):sub(2, -2) end
local function ticketValid(ticket) return isstring(ticket) and #ticket <= 512 and ticket:match(TICKET) ~= nil end
local function ack(warm)
    net.Start("MutinyWebGateAck") net.WriteUInt(4, 8) net.WriteBool(warm == true) net.SendToServer()
end
local function pathOf(url)
    if not planes(url) then return end
    local path = url:sub(#PREFIX + 1):gsub("^/_g/[^/]+", ""):match("^[^#]*")
    if not path or #path > 4096 or path:find("[\r\n\\]") then return end
    local root = path:match("^/([A-Za-z0-9_-]+)/")
    if not root or root == "_wg" then return end
    return path, root
end
local function launch(html, request, ticket)
    local payload = util.TableToJSON({ticket = ticket, path = request.warm and "/robots.txt" or request.path})
    if request.warm then
        html:RunJavascript("if(location.host==='planes.mty.gg'&&window.fetch)fetch('/_wg/launch',{method:'POST',credentials:'same-origin',headers:{'Content-Type':'application/json'},body:" .. jsString(payload) .. ",cache:'no-store'}).then(function(r){mtyWebGateV4.warm(r.ok);}).catch(function(){mtyWebGateV4.warm(false);});")
    else Gate.RawOpen(html, PREFIX .. "/_wg/start#" .. util.Base64Encode(payload)) end
end
function Gate.Prime(root, ticket)
    if not isstring(root) or not ticketValid(ticket) then return end
    Gate.Primed[root] = {ticket = ticket, expires = SysTime() + PRIMED_SECONDS}
end
function Gate.Request(html, url, warm)
    local path, root = pathOf(url)
    if not path or not IsValid(html) then return false end
    Gate.Sequence = (Gate.Sequence + 1) % 4294967295
    local id = Gate.Sequence
    local request = {html = html, path = path, root = root, warm = warm, at = SysTime(), retries = 0}
    html.MutinyWebGateRequest = id
    local primed = not warm and Gate.Primed[root]
    if primed then
        Gate.Primed[root] = nil
        if primed.expires > SysTime() then launch(html, request, primed.ticket) return true end
    end
    Gate.Requests[id] = request
    net.Start("MutinyWebGateV2") net.WriteUInt(id, 32) net.WriteString(root) net.SendToServer()
    return true
end
function Gate.Attach(html)
    Gate.Opened[html] = true
    if html.MutinyWebGateBridge == 4 then return end
    html.MutinyWebGateBridge = 4
    html:AddFunction("mtyWebGateV4", "location", function(url)
        if not IsValid(html) then return end
        local path = pathOf(url)
        if path then html.MutinyWebGateURL = PREFIX .. path Gate.Request(html, html.MutinyWebGateURL, true) end
    end)
    html:AddFunction("mtyWebGateV4", "warm", function(ok)
        if not IsValid(html) then return end
        if ok then Gate.Warm = true ack(true)
        elseif html.MutinyWebGateURL and SysTime() > (html.MutinyWebGateRetryAt or 0) then
            html.MutinyWebGateRetryAt = SysTime() + 10 Gate.Request(html, html.MutinyWebGateURL, true)
        end
    end)
end
function Gate.Open(html, url, ...)
    if not planes(url) then return Gate.RawOpen(html, url, ...) end
    Gate.Attach(html) html.MutinyWebGateURL = url
    return Gate.Request(html, url, false)
end
net.Receive("MutinyWebGateV2", function()
    local id, ticket = net.ReadUInt(32), net.ReadString()
    local request = Gate.Requests[id]
    if not request then return end
    local html = request.html
    if not IsValid(html) or html.MutinyWebGateRequest ~= id then Gate.Requests[id] = nil return end
    if not ticketValid(ticket) then return end
    Gate.Requests[id] = nil
    launch(html, request, ticket)
end)
function Gate.Refresh()
    local html
    for panel in pairs(Gate.Opened) do if IsValid(panel) then html = panel break else Gate.Opened[panel] = nil end end
    if not html then return end
    Gate.Attach(html)
    html:RunJavascript("if(location.host==='planes.mty.gg'&&location.pathname.indexOf('/_wg/')!==0&&window.fetch)fetch('/_wg/refresh',{method:'POST',credentials:'same-origin',headers:{'Content-Type':'application/json'},body:'{}',cache:'no-store'}).then(function(r){mtyWebGateV4.warm(r.ok);}).catch(function(){mtyWebGateV4.warm(false);});")
end
meta.OpenURL = Gate.Open
timer.Create("UnifiedGambling.GateV4Retry", 2, 0, function()
    for id, request in pairs(Gate.Requests) do
        if not IsValid(request.html) or request.html.MutinyWebGateRequest ~= id or SysTime() - request.at > 25 then Gate.Requests[id] = nil
        elseif SysTime() - request.at > (request.retries + 1) * 4 and request.retries < 4 then
            request.retries = request.retries + 1
            net.Start("MutinyWebGateV2") net.WriteUInt(id, 32) net.WriteString(request.root) net.SendToServer()
        end
    end
end)
timer.Create("UnifiedGambling.GateV4Refresh", 180, 0, Gate.Refresh)
hook.Add("InitPostEntity", "UnifiedGambling.GateV4", function() ack(Gate.Warm) end)

