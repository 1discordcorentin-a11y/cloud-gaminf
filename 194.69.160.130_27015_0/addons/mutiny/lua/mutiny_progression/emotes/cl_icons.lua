-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/emotes/cl_icons.lua
local E = MUTINY_EMOTES
if E.ClearIconQueue then E.ClearIconQueue() end
local cache, pool, pending, queued, failed = {}, {}, {}, {}, {}
local retryAt = 0
local resolution = 256
local white = CreateMaterial("mty_emotes_silhouette", "UnlitGeneric", {['$basetexture'] = "models/debug/debugwhite", ['$model'] = "1"})
white:SetTexture("$basetexture", Material("models/debug/debugwhite"):GetTexture("$basetexture"))
local actor
local prepared
local bones = {"Pelvis", "Head1", "L_Hand", "R_Hand", "L_Forearm", "R_Forearm", "L_UpperArm", "R_UpperArm", "L_Calf", "R_Calf", "L_Foot", "R_Foot"}

function E.DrawIcon(id, x, y, size, color)
    if not E.Catalog[id] then return false end
    local icon = cache[id]
    if icon then
        icon.used = FrameNumber()
        surface.SetMaterial(icon.material)
        surface.SetDrawColor(color)
        surface.DrawTexturedRect(x, y, size, size)
        return true
    end
    if not queued[id] and (not failed[id] or failed[id] <= RealTime()) then
        queued[id] = true
        pending[#pending + 1] = id
    end
    return false
end

local warm = false

function E.WarmIcons(ids)
    if not istable(ids) then return end
    local now = RealTime()
    for _, id in ipairs(ids) do
        if id and E.Catalog[id] and not cache[id] and not queued[id] and (not failed[id] or failed[id] <= now) then
            queued[id] = true
            pending[#pending + 1] = id
            warm = true
        end
    end
end

function E.ClearIconQueue()
    warm = false
    pending, queued = {}, {}
    if IsValid(actor) then actor:Remove() end
    actor = nil
    prepared = nil
end

local function reject(id)
    if id then
        queued[id] = nil
        failed[id] = RealTime() + 30
    end
    prepared = nil
end

local function capture(slot, camera, center)
    local pushed, started, alpha, lighting, depth, override
    local ok, err = xpcall(function()
        render.PushRenderTarget(slot.target)
        pushed = true
        render.SetScissorRect(0, 0, 0, 0, false)
        render.OverrideAlphaWriteEnable(true, true)
        alpha = true
        render.Clear(0, 0, 0, 0, true, true)
        cam.Start3D(camera, (center - camera):Angle(), 32, 0, 0, resolution, resolution, 1, 1024)
        started = true
        render.SuppressEngineLighting(true)
        lighting = true
        render.SetWriteDepthToDestAlpha(false)
        depth = true
        render.MaterialOverride(white)
        override = true
        actor:DrawModel()
    end, debug.traceback)
    if override then pcall(render.MaterialOverride) end
    if depth then pcall(render.SetWriteDepthToDestAlpha, true) end
    if lighting then pcall(render.SuppressEngineLighting, false) end
    if started then pcall(cam.End3D) end
    if alpha then pcall(render.OverrideAlphaWriteEnable, false) end
    if pushed then pcall(render.PopRenderTarget) end
    return ok, err
end

local function buildNext()
    if not prepared and IsValid(actor) then actor:Remove() actor = nil end
    if not IsValid(actor) then
        actor = ClientsideModel("models/player/kleiner.mdl", RENDERGROUP_OTHER)
        if not IsValid(actor) then retryAt = RealTime() + 30 return end
        actor:SetNoDraw(true)
        actor:SetPos(vector_origin)
        actor:SetAngles(angle_zero)
        actor:SetPlaybackRate(0)
    end
    if not prepared then
        local id = table.remove(pending, 1)
        if cache[id] then queued[id] = nil return end
        prepared = {id = id, frame = FrameNumber()}
        local entry = E.Catalog[id]
        if not entry then reject(id) return end
        prepared.cycle = entry.sequence == "wOS_UAP_TF2_heavy_russian" and .125 or .35
        local sequence = actor:LookupSequence(entry.sequence)
        if not sequence or sequence < 0 then reject(id) return end
        actor:ResetSequence(sequence)
        actor:ResetSequenceInfo()
        actor:SetPlaybackRate(0)
        actor:SetCycle(prepared.cycle)
        return
    end
    if prepared.frame >= FrameNumber() then return end
    local slot
    for _, item in ipairs(pool) do
        if not item.id then slot = item break end
        if not slot or item.used < slot.used then slot = item end
    end
    if (not slot or slot.id) and #pool < 64 then
        local index = #pool + 1
        local target = GetRenderTargetEx("mty_emotes_icon_rt_256_" .. index, resolution, resolution, RT_SIZE_LITERAL, MATERIAL_RT_DEPTH_SEPARATE, bit.bor(4, 8, 256), 0, IMAGE_FORMAT_RGBA8888)
        slot = {target = target, used = -math.huge, material = CreateMaterial("mty_emotes_silhouette_icon_256_" .. index, "UnlitGeneric", {['$basetexture'] = target:GetName(), ['$translucent'] = "1", ['$vertexcolor'] = "1", ['$vertexalpha'] = "1", ['$ignorez'] = "1"})}
        slot.material:SetTexture("$basetexture", target)
        pool[index] = slot
    elseif slot.id and slot.used >= FrameNumber() - 2 then
        return
    end
    local id = prepared.id
    actor:FrameAdvance(0)
    actor:SetCycle(prepared.cycle)
    actor:InvalidateBoneCache()
    actor:SetupBones()
    local minimum, maximum = Vector(math.huge, math.huge, math.huge), Vector(-math.huge, -math.huge, -math.huge)
    for _, name in ipairs(bones) do
        local bone = actor:LookupBone("ValveBiped.Bip01_" .. name)
        local matrix = bone and actor:GetBoneMatrix(bone)
        if matrix then
            local p = matrix:GetTranslation()
            minimum.x, minimum.y, minimum.z = math.min(minimum.x, p.x), math.min(minimum.y, p.y), math.min(minimum.z, p.z)
            maximum.x, maximum.y, maximum.z = math.max(maximum.x, p.x), math.max(maximum.y, p.y), math.max(maximum.z, p.z)
        end
    end
    if minimum.x == math.huge then reject(id) return end
    local center = (minimum + maximum) * .5
    local span = math.max(maximum.z - minimum.z + 15, maximum.y - minimum.y + 16, maximum.x - minimum.x + 16, 42)
    local camera = center + Vector(span * 2.05, -span * .15, span * .035)
    if slot.id and cache[slot.id] == slot then cache[slot.id] = nil end
    slot.id = nil
    local ok, err = capture(slot, camera, center)
    if not ok then error(err, 0) end
    slot.id, slot.used = id, FrameNumber()
    cache[id] = slot
    queued[id], failed[id] = nil, nil
    prepared = nil
    actor:Remove()
    actor = nil
end

function E.BuildNextIcon()
    if (#pending == 0 and not prepared) or retryAt > RealTime() then return end
    local ok, err = xpcall(buildNext, debug.traceback)
    if ok then return end
    reject(prepared and prepared.id)
    retryAt = RealTime() + 30
    if IsValid(actor) then actor:Remove() end
    actor = nil
    ErrorNoHalt("[Mutiny Emotes] Icon capture failed: " .. tostring(err) .. "\n")
end

hook.Add("PreRender", "MutinyEmotes.Icons", function()
    if not warm and not IsValid(E.Panel) then return end
    E.BuildNextIcon()
    if warm and #pending == 0 and not prepared then warm = false end
end)
hook.Add("PostLoadAnimations", "MutinyEmotes.Icons", function()
    cache, failed = {}, {}
    retryAt = 0
    for _, slot in ipairs(pool) do slot.id, slot.used = nil, -math.huge end
    E.ClearIconQueue()
end)
hook.Add("ShutDown", "MutinyEmotes.Icons", E.ClearIconQueue)

