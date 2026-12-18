-- oink.industries
-- lua source: addons/mutiny/lua/bricks_server/modules/unboxing/shared/sh_charms.lua
BRS_CHARMS = BRS_CHARMS or {}

BRS_CHARMS.DefaultRoll     = 0
BRS_CHARMS.Scale           = 0.5
BRS_CHARMS.ConnectorModel  = "models/sterling/smodel_c_tinket.mdl"
BRS_CHARMS.ConnectorAttach = 2
BRS_CHARMS.EmbedDepth      = 0.05

BRS_CHARMS.PosMin  = -80
BRS_CHARMS.PosMax  = 80
BRS_CHARMS.RollMin = -180
BRS_CHARMS.RollMax = 180

BRS_CHARMS.Catalogue = {
    [1] = { Name = "Hotair Balloon",   Model = "models/sterling/cosmic_hotairballoon.mdl",   Rarity = "Uncommon" },
    [2] = { Name = "Dice",             Model = "models/sterling/smodel_dice.mdl",            Rarity = "Rare" },
    [3] = { Name = "Gamer Keyboard",   Model = "models/sterling/smodel_gamerkeyboard.mdl",   Rarity = "Glitched" },
    [4] = { Name = "Keytag",           Model = "models/sterling/smodel_keytag.mdl",          Rarity = "Common" },
    [5] = { Name = "Nuke",             Model = "models/sterling/smodel_nukebomb.mdl",        Rarity = "Mythical" },
    [6] = { Name = "Retro Controller", Model = "models/sterling/smodel_retrocontroller.mdl", Rarity = "Epic" },
    [7] = { Name = "Sliced Cheese",    Model = "models/sterling/smodel_slicedcheese.mdl",    Rarity = "Epic" },
    [8] = { Name = "Toxic Barrel",     Model = "models/sterling/smodel_toxicbarrel.mdl",     Rarity = "Legendary" }
}

function BRS_CHARMS.Get(id)
    return BRS_CHARMS.Catalogue[tonumber(id) or 0]
end

function BRS_CHARMS.ClampPos(v)
    v = tonumber(v) or 0
    if v ~= v then return 0 end
    if v < BRS_CHARMS.PosMin then return BRS_CHARMS.PosMin end
    if v > BRS_CHARMS.PosMax then return BRS_CHARMS.PosMax end
    return v
end

function BRS_CHARMS.ClampRoll(v)
    v = tonumber(v) or 0
    if v ~= v then return 0 end
    if v < BRS_CHARMS.RollMin then return BRS_CHARMS.RollMin end
    if v > BRS_CHARMS.RollMax then return BRS_CHARMS.RollMax end
    return v
end

function BRS_CHARMS.ClampNormalComponent(v)
    v = tonumber(v) or 0
    if v ~= v then return 0 end
    if v < -1 then return -1 end
    if v >  1 then return  1 end
    return v
end

function BRS_CHARMS.ReadVec(t, defZ)
    if not istable(t) then return Vector(0, 0, defZ or 0) end
    return Vector(tonumber(t[1]) or 0, tonumber(t[2]) or 0, tonumber(t[3]) or (defZ or 0))
end

local function AxesToAngle(xAxis, yAxis, zAxis)
    local m = Matrix()
    m:SetField(1, 1, xAxis.x) m:SetField(2, 1, xAxis.y) m:SetField(3, 1, xAxis.z)
    m:SetField(1, 2, yAxis.x) m:SetField(2, 2, yAxis.y) m:SetField(3, 2, yAxis.z)
    m:SetField(1, 3, zAxis.x) m:SetField(2, 3, zAxis.y) m:SetField(3, 3, zAxis.z)
    m:SetField(4, 4, 1)
    return m:GetAngles()
end

function BRS_CHARMS.MountAngle(normal, roll)
    local n = Vector(normal.x, normal.y, normal.z)
    if n:LengthSqr() < 1e-6 then n = Vector(0, 0, 1) end
    n:Normalize()

    local zAxis = Vector(0, 0, 1) - n * n.z
    if zAxis:LengthSqr() < 0.04 then
        zAxis = Vector(0, 1, 0) - n * n.y
        if zAxis:LengthSqr() < 0.04 then
            zAxis = Vector(1, 0, 0) - n * n.x
        end
    end
    zAxis:Normalize()
    local xAxis = n
    local yAxis = zAxis:Cross(xAxis)
    yAxis:Normalize()

    local ang = AxesToAngle(xAxis, yAxis, zAxis)
    local extra = roll or 0
    if extra ~= 0 then
        ang:RotateAroundAxis(n, extra)
    end
    return ang
end

function BRS_CHARMS.TrinketAngle(normal)
    local n = Vector(normal.x, normal.y, normal.z)
    if n:LengthSqr() < 1e-6 then n = Vector(0, 0, 1) end
    n:Normalize()

    local xAxis = Vector(n.x, n.y, 0)
    if xAxis:LengthSqr() < 0.0004 then
        xAxis = Vector(0, 1, 0)
    end
    xAxis:Normalize()
    local zAxis = Vector(0, 0, 1)
    local yAxis = zAxis:Cross(xAxis)
    yAxis:Normalize()

    return AxesToAngle(xAxis, yAxis, zAxis)
end

if CLIENT then
    util.PrecacheModel(BRS_CHARMS.ConnectorModel)

    function BRS_CHARMS.CreateRig(charmID)
        local catalogue = BRS_CHARMS.Get(charmID)
        if not catalogue then return nil end

        local base = ClientsideModel(BRS_CHARMS.ConnectorModel, RENDERGROUP_OPAQUE)
        if not IsValid(base) then return nil end
        base:SetNoDraw(true)

        local trinket = ClientsideModel(catalogue.Model, RENDERGROUP_OPAQUE)
        if not IsValid(trinket) then
            base:Remove()
            return nil
        end
        trinket:SetNoDraw(true)
        trinket:SetModelScale(BRS_CHARMS.Scale, 0)

        return { base = base, trinket = trinket, id = charmID }
    end

    function BRS_CHARMS.RemoveRig(rig)
        if not rig then return end
        if IsValid(rig.base) then rig.base:Remove() end
        if IsValid(rig.trinket) then rig.trinket:Remove() end
    end

    function BRS_CHARMS.DrawRigAt(rig, hitPos, normal, roll)
        if not rig or not IsValid(rig.base) or not IsValid(rig.trinket) then return end
        if not hitPos or not normal then return end

        local n = Vector(normal.x, normal.y, normal.z)
        if n:LengthSqr() < 1e-9 then n = Vector(0, 0, 1) end
        n:Normalize()

        local baseAng = BRS_CHARMS.MountAngle(n, roll or 0)
        local basePos = hitPos - n * BRS_CHARMS.EmbedDepth

        rig.base:SetPos(basePos)
        rig.base:SetAngles(baseAng)
        rig.base:SetupBones()
        rig.base:DrawModel()

        local baseAttach = rig.base:GetAttachment(BRS_CHARMS.ConnectorAttach)
        if not baseAttach then return end

        rig.trinket:SetPos(baseAttach.Pos)
        rig.trinket:SetAngles(BRS_CHARMS.TrinketAngle(n))
        rig.trinket:SetupBones()
        rig.trinket:DrawModel()
    end

    function BRS_CHARMS.GetBoneMatrixSafe(ent, boneName)
        if not IsValid(ent) or not boneName or boneName == "" then return nil end
        local cache = ent.brsCharmBoneCache
        if not cache or cache.model ~= ent:GetModel() then
            cache = { model = ent:GetModel() }
            ent.brsCharmBoneCache = cache
        end
        local boneId = cache[boneName]
        if boneId == nil then
            boneId = ent:LookupBone(boneName)
            if boneId ~= nil then cache[boneName] = boneId end
        end
        if boneId == nil then return nil end
        local m = ent:GetBoneMatrix(boneId)
        if not m then
            ent:SetupBones()
            m = ent:GetBoneMatrix(boneId)
        end
        return m
    end

    local function MatrixColumns(m)
        return
            Vector(m:GetField(1, 1), m:GetField(2, 1), m:GetField(3, 1)),
            Vector(m:GetField(1, 2), m:GetField(2, 2), m:GetField(3, 2)),
            Vector(m:GetField(1, 3), m:GetField(2, 3), m:GetField(3, 3))
    end

    local function ReciprocalColumns(c1, c2, c3)
        local r1 = c2:Cross(c3)
        local det = c1:Dot(r1)
        if math.abs(det) < 1e-9 then return nil end
        local inv = 1 / det
        return r1 * inv, c3:Cross(c1) * inv, c1:Cross(c2) * inv, det
    end

    function BRS_CHARMS.ResolveCharmWorld(ent, boneName, lpos, lnormal)
        if boneName == "$entity" then boneName = nil end
        if boneName and boneName ~= "" then
            local m = BRS_CHARMS.GetBoneMatrixSafe(ent, boneName)
            if not m then return nil end
            local c1, c2, c3 = MatrixColumns(m)
            local r1, r2, r3, det = ReciprocalColumns(c1, c2, c3)
            if not r1 then return nil end
            local wpos = Vector(m:GetField(1, 4), m:GetField(2, 4), m:GetField(3, 4))
            wpos:Add(c1 * lpos.x)
            wpos:Add(c2 * lpos.y)
            wpos:Add(c3 * lpos.z)
            local wnrm = r1 * lnormal.x + r2 * lnormal.y + r3 * lnormal.z
            if wnrm:LengthSqr() < 1e-9 then return nil end
            wnrm:Normalize()
            return wpos, wnrm, det
        end
        if not IsValid(ent) then return nil end
        local origin = ent:LocalToWorld(vector_origin)
        local c1 = ent:LocalToWorld(Vector(1, 0, 0)) - origin
        local c2 = ent:LocalToWorld(Vector(0, 1, 0)) - origin
        local c3 = ent:LocalToWorld(Vector(0, 0, 1)) - origin
        local r1, r2, r3, det = ReciprocalColumns(c1, c2, c3)
        if not r1 then return nil end
        local wpos = origin + c1 * lpos.x + c2 * lpos.y + c3 * lpos.z
        local wnrm = r1 * lnormal.x + r2 * lnormal.y + r3 * lnormal.z
        if wnrm:LengthSqr() < 1e-9 then return nil end
        wnrm:Normalize()
        return wpos, wnrm, det
    end

    function BRS_CHARMS.WEGunElement(class)
        if not class or class == "" then return nil end
        local stored = weapons.GetStored(class)
        if not stored or stored.ShowWorldModel ~= false then return nil end
        local elems = stored.WElements
        if not istable(elems) then return nil end
        local keys = {}
        for k, v in pairs(elems) do
            if istable(v) and v.type == "Model" and isstring(v.model) and v.model ~= "" then
                keys[#keys + 1] = k
            end
        end
        if #keys == 0 then return nil end
        table.sort(keys)
        local v = elems[keys[1]]
        return { name = keys[1], model = v.model, size = isvector(v.size) and v.size or Vector(1, 1, 1) }
    end

    function BRS_CHARMS.DrawRigModelSpace(rig, ent, charm)
        if not charm then return end
        local boneName = charm.wb
        local lpos, lnormal, roll
        if boneName and boneName ~= "" then
            lpos = BRS_CHARMS.ReadVec(charm.wp, 0)
            lnormal = BRS_CHARMS.ReadVec(charm.wn, 1)
            roll = tonumber(charm.wr) or 0
        else
            boneName = nil
            if not istable(charm.pos) then return end
            lpos = BRS_CHARMS.ReadVec(charm.pos, 0)
            lnormal = BRS_CHARMS.ReadVec(charm.normal, 1)
            roll = tonumber(charm.roll) or 0
        end
        local wpos, wnrm = BRS_CHARMS.ResolveCharmWorld(ent, boneName, lpos, lnormal)
        if not wpos then return end
        BRS_CHARMS.DrawRigAt(rig, wpos, wnrm, roll)
    end

    local BANNED_BONE_PATTERNS = {
        "hand", "finger", "thumb", "index", "middle", "ring", "pinky",
        "elbow", "wrist", "ulna", "humerus", "clavicle", "shoulder",
        "bicep", "forearm", "upperarm", "lowerarm", "sleeve", "glove", "watch",
        "uparm", "lowarm", "armdummy", "arm base", "bone r mid", "bone l mid",
        "mid1", "mid2", "mid3",
        "_arm", "arm_controller", " arm", "palm", "fvarm"
    }

    local function IsBannedBoneName(name)
        if not name then return false end
        name = string.lower(name)
        for i = 1, #BANNED_BONE_PATTERNS do
            if string.find(name, BANNED_BONE_PATTERNS[i], 1, true) then return true end
        end
        return false
    end

    local BANNED_MAT_PATTERNS = { "arms", "hand", "glove", "sleeve", "flesh", "watch" }

    local function IsBannedMaterialName(name)
        if not name then return false end
        name = string.lower(name)
        for i = 1, #BANNED_MAT_PATTERNS do
            if string.find(name, BANNED_MAT_PATTERNS[i], 1, true) then return true end
        end
        return false
    end

    local IDENTITY_ROW = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0 }

    local function FlattenMatrix(m)
        return {
            m:GetField(1, 1), m:GetField(1, 2), m:GetField(1, 3), m:GetField(1, 4),
            m:GetField(2, 1), m:GetField(2, 2), m:GetField(2, 3), m:GetField(2, 4),
            m:GetField(3, 1), m:GetField(3, 2), m:GetField(3, 3), m:GetField(3, 4)
        }
    end

    local function EntityMatrixRow(ent)
        local origin = ent:LocalToWorld(vector_origin)
        local c1 = ent:LocalToWorld(Vector(1, 0, 0)) - origin
        local c2 = ent:LocalToWorld(Vector(0, 1, 0)) - origin
        local c3 = ent:LocalToWorld(Vector(0, 0, 1)) - origin
        return {
            c1.x, c2.x, c3.x, origin.x,
            c1.y, c2.y, c3.y, origin.y,
            c1.z, c2.z, c3.z, origin.z
        }
    end

    local function SkinPoint(row, x, y, z)
        return
            row[1] * x + row[2] * y + row[3] * z + row[4],
            row[5] * x + row[6] * y + row[7] * z + row[8],
            row[9] * x + row[10] * y + row[11] * z + row[12]
    end

    local function BlendRows(rows, weights, out)
        for i = 1, 12 do out[i] = 0 end
        local total = 0
        for i = 1, #weights do
            local w = weights[i]
            local row = w and w.bone and rows[w.bone]
            local wt = w and tonumber(w.weight) or 0
            if row and wt > 0 then
                total = total + wt
                for j = 1, 12 do out[j] = out[j] + row[j] * wt end
            end
        end
        if total <= 0 then
            local row = rows[0] or IDENTITY_ROW
            for j = 1, 12 do out[j] = row[j] end
        elseif math.abs(total - 1) > 0.01 then
            for j = 1, 12 do out[j] = out[j] / total end
        end
        return out
    end

    local function BuildBoneRows(ent, bind, bindOffset)
        local boneCount = math.max(ent:GetBoneCount() or 1, 1)
        local rows = {}
        local invalid = {}
        local fallback = EntityMatrixRow(ent)
        for b = 0, boneCount - 1 do
            local e = bind and bind[b + bindOffset]
            local bm = e and e.matrix
            local cm = ent:GetBoneMatrix(b)
            if cm and bm then
                rows[b] = FlattenMatrix(cm * bm)
            else
                rows[b] = fallback
                invalid[b] = true
            end
        end
        return rows, invalid
    end

    function BRS_CHARMS.BuildMeshSession(ent)
        if not IsValid(ent) then return nil end
        local model = ent:GetModel()
        if not model or model == "" then return nil end

        ent:SetupBones()

        local bodygroupMask = 0
        local bodygroupCount = ent:GetNumBodyGroups() or 0
        if bodygroupCount > 0 then
            local bodygroups = {}
            for i = 0, bodygroupCount - 1 do
                local value = math.Clamp(ent:GetBodygroup(i) or 0, 0, 35)
                bodygroups[#bodygroups + 1] = value < 10 and tostring(value) or string.char(87 + value)
            end
            bodygroupMask = table.concat(bodygroups)
        end

        local ok, meshes, bind = pcall(util.GetModelMeshes, model, 0, bodygroupMask, ent:GetSkin() or 0)
        if not ok or not istable(meshes) or #meshes == 0 then
            meshes, bind = nil, nil
        end

        local boneCount = math.max(ent:GetBoneCount() or 1, 1)
        local bonesOK = 0
        for b = 0, boneCount - 1 do
            if ent:GetBoneMatrix(b) then bonesOK = bonesOK + 1 end
        end

        local rows = {}
        local invalidRows = {}
        local entityAnchor = false
        if meshes and bind then
            local bindOffset = (bind[0] == nil and bind[1] ~= nil) and 1 or 0
            rows, invalidRows = BuildBoneRows(ent, bind, bindOffset)
        elseif meshes then
            rows[0] = EntityMatrixRow(ent)
            entityAnchor = true
        else
            rows[0] = EntityMatrixRow(ent)
            entityAnchor = true
        end

        local triX, triY, triZ = {}, {}, {}
        local triBone = {}
        local triMatBanned = {}
        local triInvalid = {}
        local nTris = 0
        local tmpRow = {}
        local weightedVerts = 0
        local totalVerts = 0

        local function AppendTriangle(a, b, c, matBanned)
            local accum = {}
            local hasInvalid = false
            local vi = nTris * 3
            local verts = { a, b, c }
            for k = 1, 3 do
                local v = verts[k]
                local row
                local ws = v.weights
                totalVerts = totalVerts + 1
                if ws and #ws > 0 then
                    weightedVerts = weightedVerts + 1
                    for wi = 1, #ws do
                        local w = ws[wi]
                        local weight = w and tonumber(w.weight) or 0
                        if w and w.bone and weight > 0 then
                            accum[w.bone] = (accum[w.bone] or 0) + weight
                            if invalidRows[w.bone] then hasInvalid = true end
                        end
                    end
                    row = BlendRows(rows, ws, tmpRow)
                else
                    accum[0] = (accum[0] or 0) + 1
                    row = rows[0] or IDENTITY_ROW
                end
                local x, y, z = SkinPoint(row, v.pos.x, v.pos.y, v.pos.z)
                triX[vi + k] = x
                triY[vi + k] = y
                triZ[vi + k] = z
            end
            local bestBone, bestW = 0, -1
            for bone, w in pairs(accum) do
                if w > bestW then
                    bestW = w
                    bestBone = bone
                end
            end
            if entityAnchor then bestBone = -1 end
            nTris = nTris + 1
            triBone[nTris] = bestBone
            triMatBanned[nTris] = matBanned or false
            triInvalid[nTris] = hasInvalid
        end

        if meshes then
            for _, m in ipairs(meshes) do
                local tris = m.triangles
                if tris then
                    local matBanned = IsBannedMaterialName(m.material)
                    local n3 = #tris - (#tris % 3)
                    for i = 1, n3, 3 do
                        local a, b, c = tris[i], tris[i + 1], tris[i + 2]
                        if a and b and c and a.pos and b.pos and c.pos then
                            AppendTriangle(a, b, c, matBanned)
                        end
                    end
                end
            end
        end

        if nTris == 0 then
            local pent = ClientsideModel(model, RENDERGROUP_OPAQUE)
            if IsValid(pent) then
                pent:SetNoDraw(true)
                pent:SetPos(vector_origin)
                pent:SetAngles(angle_zero)
                pent:PhysicsInit(SOLID_VPHYSICS)
                local phys = pent:GetPhysicsObject()
                if IsValid(phys) then
                    local pm = phys:GetMesh()
                    if pm then
                        local n3 = #pm - (#pm % 3)
                        for i = 1, n3, 3 do
                            local a, b, c = pm[i], pm[i + 1], pm[i + 2]
                            if a and b and c and a.pos and b.pos and c.pos then
                                AppendTriangle(a, b, c)
                            end
                        end
                    end
                end
                pent:Remove()
            end
        end

        if nTris == 0 then return nil end

        local boneName, bonePos, boneC1, boneC2, boneC3 = {}, {}, {}, {}, {}
        local boneBanned = {}
        for b = 0, boneCount - 1 do
            local nm = ent:GetBoneName(b)
            if nm == "__INVALIDBONE__" or nm == "" then nm = nil end
            boneName[b] = nm
            boneBanned[b] = IsBannedBoneName(nm)
            local m = ent:GetBoneMatrix(b)
            if m then
                bonePos[b] = m:GetTranslation()
                boneC1[b] = Vector(m:GetField(1, 1), m:GetField(2, 1), m:GetField(3, 1))
                boneC2[b] = Vector(m:GetField(1, 2), m:GetField(2, 2), m:GetField(3, 2))
                boneC3[b] = Vector(m:GetField(1, 3), m:GetField(2, 3), m:GetField(3, 3))
            end
        end

        if entityAnchor then
            local row = rows[0]
            boneName[-1] = "$entity"
            bonePos[-1] = Vector(row[4], row[8], row[12])
            boneC1[-1] = Vector(row[1], row[5], row[9])
            boneC2[-1] = Vector(row[2], row[6], row[10])
            boneC3[-1] = Vector(row[3], row[7], row[11])
        end

        for b = 0, boneCount - 1 do
            if not boneBanned[b] then
                local nm = string.lower(boneName[b] or "")
                local generic = string.match(nm, "^bone[%s_%-]*%d+$") ~= nil
                local parent = ent:GetBoneParent(b)
                while parent and parent >= 0 do
                    local parentName = string.lower(boneName[parent] or "")
                    if boneBanned[parent] or (generic and string.find(parentName, "dummy", 1, true)
                        and not string.find(parentName, "gun", 1, true)
                        and not string.find(parentName, "weapon", 1, true)) then
                        boneBanned[b] = true
                        break
                    end
                    parent = ent:GetBoneParent(parent)
                end
            end
        end

        local allowed = {}
        local allowedCount = 0
        for t = 1, nTris do
            local banned = triMatBanned[t] or boneBanned[triBone[t]] or false
            allowed[t] = not banned
            if not banned then allowedCount = allowedCount + 1 end
        end
        if allowedCount == 0 then
            for t = 1, nTris do allowed[t] = true end
            allowedCount = nTris
        end

        if ent:GetClass() == "viewmodel" then
            for t = 1, nTris do
                if allowed[t] and triInvalid[t] then return nil end
            end
        end

        local cenX, cenY, cenZ, cenT = {}, {}, {}, {}
        local nA = 0
        for t = 1, nTris do
            if allowed[t] then
                local i = (t - 1) * 3
                nA = nA + 1
                cenX[nA] = (triX[i + 1] + triX[i + 2] + triX[i + 3]) / 3
                cenY[nA] = (triY[i + 1] + triY[i + 2] + triY[i + 3]) / 3
                cenZ[nA] = (triZ[i + 1] + triZ[i + 2] + triZ[i + 3]) / 3
                cenT[nA] = t
            end
        end
        if nA >= 8 then
            local sx, sy, sz = {}, {}, {}
            for k = 1, nA do
                sx[k] = cenX[k]
                sy[k] = cenY[k]
                sz[k] = cenZ[k]
            end
            table.sort(sx)
            table.sort(sy)
            table.sort(sz)
            local mid = math.max(1, math.floor(nA * 0.5))
            local medX, medY, medZ = sx[mid], sy[mid], sz[mid]
            local dists, sorted = {}, {}
            for k = 1, nA do
                local dx, dy, dz = cenX[k] - medX, cenY[k] - medY, cenZ[k] - medZ
                dists[k] = math.sqrt(dx * dx + dy * dy + dz * dz)
                sorted[k] = dists[k]
            end
            table.sort(sorted)
            local cut = math.max(sorted[math.max(1, math.floor(nA * 0.8))] * 3, 24)
            local trimmed = 0
            for k = 1, nA do
                if dists[k] > cut then trimmed = trimmed + 1 end
            end
            if trimmed > 0 and (nA - trimmed) >= nA * 0.5 then
                for k = 1, nA do
                    if dists[k] > cut then allowed[cenT[k]] = false end
                end
                allowedCount = allowedCount - trimmed
            end
        end

        local gmnx, gmny, gmnz = math.huge, math.huge, math.huge
        local gmxx, gmxy, gmxz = -math.huge, -math.huge, -math.huge
        local amnx, amny, amnz = math.huge, math.huge, math.huge
        local amxx, amxy, amxz = -math.huge, -math.huge, -math.huge
        for t = 1, nTris do
            local ok2 = allowed[t]
            local i = (t - 1) * 3
            for k = 1, 3 do
                local x, y, z = triX[i + k], triY[i + k], triZ[i + k]
                if x < amnx then amnx = x end
                if y < amny then amny = y end
                if z < amnz then amnz = z end
                if x > amxx then amxx = x end
                if y > amxy then amxy = y end
                if z > amxz then amxz = z end
                if ok2 then
                    if x < gmnx then gmnx = x end
                    if y < gmny then gmny = y end
                    if z < gmnz then gmnz = z end
                    if x > gmxx then gmxx = x end
                    if y > gmxy then gmxy = y end
                    if z > gmxz then gmxz = z end
                end
            end
        end

        return {
            model = model,
            nTris = nTris,
            triX = triX,
            triY = triY,
            triZ = triZ,
            triBone = triBone,
            allowed = allowed,
            boneName = boneName,
            bonePos = bonePos,
            boneC1 = boneC1,
            boneC2 = boneC2,
            boneC3 = boneC3,
            aabbMin = Vector(amnx, amny, amnz),
            aabbMax = Vector(amxx, amxy, amxz),
            gunMin = Vector(gmnx, gmny, gmnz),
            gunMax = Vector(gmxx, gmxy, gmxz)
        }
    end

    function BRS_CHARMS.SessionRaycast(session, origin, dir, useFilter)
        if not session then return nil end
        local triX, triY, triZ = session.triX, session.triY, session.triZ
        local allowed = session.allowed
        local ox, oy, oz = origin.x, origin.y, origin.z
        local dx, dy, dz = dir.x, dir.y, dir.z

        local bmn, bmx = session.aabbMin, session.aabbMax
        local tmin, tmax = 0, math.huge
        if dx ~= 0 then
            local inv = 1 / dx
            local t1 = (bmn.x - 1 - ox) * inv
            local t2 = (bmx.x + 1 - ox) * inv
            if t1 > t2 then t1, t2 = t2, t1 end
            if t1 > tmin then tmin = t1 end
            if t2 < tmax then tmax = t2 end
        elseif ox < bmn.x - 1 or ox > bmx.x + 1 then
            return nil
        end
        if dy ~= 0 then
            local inv = 1 / dy
            local t1 = (bmn.y - 1 - oy) * inv
            local t2 = (bmx.y + 1 - oy) * inv
            if t1 > t2 then t1, t2 = t2, t1 end
            if t1 > tmin then tmin = t1 end
            if t2 < tmax then tmax = t2 end
        elseif oy < bmn.y - 1 or oy > bmx.y + 1 then
            return nil
        end
        if dz ~= 0 then
            local inv = 1 / dz
            local t1 = (bmn.z - 1 - oz) * inv
            local t2 = (bmx.z + 1 - oz) * inv
            if t1 > t2 then t1, t2 = t2, t1 end
            if t1 > tmin then tmin = t1 end
            if t2 < tmax then tmax = t2 end
        elseif oz < bmn.z - 1 or oz > bmx.z + 1 then
            return nil
        end
        if tmin > tmax then return nil end

        local bestT = math.huge
        local bestTri

        for t = 1, session.nTris do
            if useFilter and not allowed[t] then continue end

            local i = (t - 1) * 3
            local v0x, v0y, v0z = triX[i + 1], triY[i + 1], triZ[i + 1]
            local e1x = triX[i + 2] - v0x
            local e1y = triY[i + 2] - v0y
            local e1z = triZ[i + 2] - v0z
            local e2x = triX[i + 3] - v0x
            local e2y = triY[i + 3] - v0y
            local e2z = triZ[i + 3] - v0z

            local hx = dy * e2z - dz * e2y
            local hy = dz * e2x - dx * e2z
            local hz = dx * e2y - dy * e2x

            local a = e1x * hx + e1y * hy + e1z * hz
            if a > -1e-8 and a < 1e-8 then continue end

            local f = 1 / a
            local sx = ox - v0x
            local sy = oy - v0y
            local sz = oz - v0z

            local u = f * (sx * hx + sy * hy + sz * hz)
            if u < 0 or u > 1 then continue end

            local qx = sy * e1z - sz * e1y
            local qy = sz * e1x - sx * e1z
            local qz = sx * e1y - sy * e1x

            local vv = f * (dx * qx + dy * qy + dz * qz)
            if vv < 0 or u + vv > 1 then continue end

            local tt = f * (e2x * qx + e2y * qy + e2z * qz)
            if tt > 1e-4 and tt < bestT then
                bestT = tt
                bestTri = t
            end
        end

        if not bestTri then return nil end

        local i = (bestTri - 1) * 3
        local v0x, v0y, v0z = triX[i + 1], triY[i + 1], triZ[i + 1]
        local e1x = triX[i + 2] - v0x
        local e1y = triY[i + 2] - v0y
        local e1z = triZ[i + 2] - v0z
        local e2x = triX[i + 3] - v0x
        local e2y = triY[i + 3] - v0y
        local e2z = triZ[i + 3] - v0z

        local nx = e1y * e2z - e1z * e2y
        local ny = e1z * e2x - e1x * e2z
        local nz = e1x * e2y - e1y * e2x
        local nl = math.sqrt(nx * nx + ny * ny + nz * nz)
        local normal
        if nl > 0 then
            normal = Vector(nx / nl, ny / nl, nz / nl)
        else
            normal = Vector(0, 0, 1)
        end
        if normal:Dot(dir) > 0 then normal = -normal end

        local hit = Vector(ox + dx * bestT, oy + dy * bestT, oz + dz * bestT)
        return hit, normal, session.triBone[bestTri]
    end

    local function ClosestOnTri(px, py, pz, ax, ay, az, bx, by, bz, cx, cy, cz)
        local abx, aby, abz = bx - ax, by - ay, bz - az
        local acx, acy, acz = cx - ax, cy - ay, cz - az
        local apx, apy, apz = px - ax, py - ay, pz - az
        local d1 = abx * apx + aby * apy + abz * apz
        local d2 = acx * apx + acy * apy + acz * apz
        if d1 <= 0 and d2 <= 0 then return ax, ay, az end

        local bpx, bpy, bpz = px - bx, py - by, pz - bz
        local d3 = abx * bpx + aby * bpy + abz * bpz
        local d4 = acx * bpx + acy * bpy + acz * bpz
        if d3 >= 0 and d4 <= d3 then return bx, by, bz end

        local vc = d1 * d4 - d3 * d2
        if vc <= 0 and d1 >= 0 and d3 <= 0 then
            local v = d1 / (d1 - d3)
            return ax + abx * v, ay + aby * v, az + abz * v
        end

        local cpx, cpy, cpz = px - cx, py - cy, pz - cz
        local d5 = abx * cpx + aby * cpy + abz * cpz
        local d6 = acx * cpx + acy * cpy + acz * cpz
        if d6 >= 0 and d5 <= d6 then return cx, cy, cz end

        local vb = d5 * d2 - d1 * d6
        if vb <= 0 and d2 >= 0 and d6 <= 0 then
            local w = d2 / (d2 - d6)
            return ax + acx * w, ay + acy * w, az + acz * w
        end

        local va = d3 * d6 - d5 * d4
        if va <= 0 and (d4 - d3) >= 0 and (d5 - d6) >= 0 then
            local w = (d4 - d3) / ((d4 - d3) + (d5 - d6))
            return bx + (cx - bx) * w, by + (cy - by) * w, bz + (cz - bz) * w
        end

        local denom = 1 / (va + vb + vc)
        local v = vb * denom
        local w = vc * denom
        return ax + abx * v + acx * w, ay + aby * v + acy * w, az + abz * v + acz * w
    end

    function BRS_CHARMS.SessionClosestPoint(session, target, useFilter)
        if not session then return nil end
        local triX, triY, triZ = session.triX, session.triY, session.triZ
        local allowed = session.allowed
        local px, py, pz = target.x, target.y, target.z

        local bestDist = math.huge
        local bestX, bestY, bestZ
        local bestTri

        for t = 1, session.nTris do
            if useFilter and not allowed[t] then continue end

            local i = (t - 1) * 3
            local qx, qy, qz = ClosestOnTri(px, py, pz,
                triX[i + 1], triY[i + 1], triZ[i + 1],
                triX[i + 2], triY[i + 2], triZ[i + 2],
                triX[i + 3], triY[i + 3], triZ[i + 3])
            local ddx, ddy, ddz = qx - px, qy - py, qz - pz
            local d = ddx * ddx + ddy * ddy + ddz * ddz
            if d < bestDist then
                bestDist = d
                bestX, bestY, bestZ = qx, qy, qz
                bestTri = t
            end
        end

        if not bestTri then return nil end

        local i = (bestTri - 1) * 3
        local v0x, v0y, v0z = triX[i + 1], triY[i + 1], triZ[i + 1]
        local e1x = triX[i + 2] - v0x
        local e1y = triY[i + 2] - v0y
        local e1z = triZ[i + 2] - v0z
        local e2x = triX[i + 3] - v0x
        local e2y = triY[i + 3] - v0y
        local e2z = triZ[i + 3] - v0z

        local nx = e1y * e2z - e1z * e2y
        local ny = e1z * e2x - e1x * e2z
        local nz = e1x * e2y - e1y * e2x
        local nl = math.sqrt(nx * nx + ny * ny + nz * nz)
        local normal
        if nl > 0 then
            normal = Vector(nx / nl, ny / nl, nz / nl)
        else
            normal = Vector(0, 0, 1)
        end

        return Vector(bestX, bestY, bestZ), normal, session.triBone[bestTri]
    end

    function BRS_CHARMS.SessionSeatOffset(session, pos, normal)
        if not session then return 0 end
        local triX, triY, triZ = session.triX, session.triY, session.triZ
        local px, py, pz = pos.x, pos.y, pos.z
        local nx, ny, nz = normal.x, normal.y, normal.z
        local best = 0
        local bestBone
        for i = 1, session.nTris * 3 do
            local tri = math.floor((i - 1) / 3) + 1
            if session.allowed and not session.allowed[tri] then continue end
            local dx = triX[i] - px
            local dy = triY[i] - py
            local dz = triZ[i] - pz
            local along = dx * nx + dy * ny + dz * nz
            if along > best and along <= 1 then
                local t2 = dx * dx + dy * dy + dz * dz - along * along
                if t2 <= 0.25 then
                    best = along
                    bestBone = session.triBone[tri]
                end
            end
        end
        return best, bestBone
    end

    function BRS_CHARMS.SessionToLocal(session, boneId, pos, normal)
        if not session then return nil, pos, normal end
        local name = session.boneName[boneId]
        local bpos = session.bonePos[boneId]
        local c1, c2, c3 = session.boneC1[boneId], session.boneC2[boneId], session.boneC3[boneId]
        if not name or not bpos or not c1 then
            return nil, Vector(pos.x, pos.y, pos.z), Vector(normal.x, normal.y, normal.z)
        end
        local d = pos - bpos
        local r1, r2, r3 = ReciprocalColumns(c1, c2, c3)
        if not r1 then
            return nil, Vector(pos.x, pos.y, pos.z), Vector(normal.x, normal.y, normal.z)
        end
        local lpos = Vector(d:Dot(r1), d:Dot(r2), d:Dot(r3))
        local lnrm = Vector(normal:Dot(c1), normal:Dot(c2), normal:Dot(c3))
        if lnrm:LengthSqr() < 1e-9 then lnrm = Vector(0, 0, 1) end
        lnrm:Normalize()
        return name, lpos, lnrm
    end
end

local SEG_CENTERS = { 0.125, 0.375, 0.625, 0.875 }
local SEG_SIGMA = 0.16

local function CalibApplyM(m, p)
    return Vector(
        m[1] * p.x + m[2] * p.y + m[3] * p.z + m[4],
        m[5] * p.x + m[6] * p.y + m[7] * p.z + m[8],
        m[9] * p.x + m[10] * p.y + m[11] * p.z + m[12])
end

local function CalibApplyN(n, v)
    return Vector(
        n[1] * v.x + n[2] * v.y + n[3] * v.z,
        n[4] * v.x + n[5] * v.y + n[6] * v.z,
        n[7] * v.x + n[8] * v.y + n[9] * v.z)
end

function BRS_CHARMS.CalibMap(calib, p, wn)
    local lp, ln
    local segs = calib.segs
    if segs then
        local axv = (calib.ax == 1 and p.x) or (calib.ax == 2 and p.y) or p.z
        local f = (axv - calib.a0) / math.max(calib.a1 - calib.a0, 0.001)
        lp = Vector(0, 0, 0)
        ln = Vector(0, 0, 0)
        local wsum = 0
        for i = 1, #segs do
            local seg = segs[i]
            local sm, sn
            if seg == 0 then
                sm, sn = calib.m, calib.n
            else
                sm, sn = seg.m, seg.n
            end
            local d = (f - SEG_CENTERS[i]) / SEG_SIGMA
            local w = math.exp(-0.5 * d * d) + 1e-6
            lp:Add(CalibApplyM(sm, p) * w)
            ln:Add(CalibApplyN(sn, wn) * w)
            wsum = wsum + w
        end
        lp:Div(wsum)
    else
        lp = CalibApplyM(calib.m, p)
        ln = CalibApplyN(calib.n, wn)
    end
    local rf = calib.rf
    if rf then
        local sig = calib.rs or 1
        local inv = -0.5 / (sig * sig)
        local wsum = 1e-9
        local dx, dy, dz = 0, 0, 0
        for i = 1, #rf, 6 do
            local ex = p.x - rf[i]
            local ey = p.y - rf[i + 1]
            local ez = p.z - rf[i + 2]
            local w = math.exp((ex * ex + ey * ey + ez * ez) * inv)
            dx = dx + rf[i + 3] * w
            dy = dy + rf[i + 4] * w
            dz = dz + rf[i + 5] * w
            wsum = wsum + w
        end
        lp.x = lp.x + dx / wsum
        lp.y = lp.y + dy / wsum
        lp.z = lp.z + dz / wsum
    end
    if ln:LengthSqr() < 1e-9 then ln = Vector(0, 0, 1) end
    ln:Normalize()
    return lp, ln
end

BRS_CHARMS.VMCalib = BRS_CHARMS.VMCalib or {}

