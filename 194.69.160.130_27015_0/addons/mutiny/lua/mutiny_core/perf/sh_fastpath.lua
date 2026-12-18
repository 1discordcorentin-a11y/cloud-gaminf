-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/perf/sh_fastpath.lua
local EntMeta = FindMetaTable("Entity")
local PlyMeta = FindMetaTable("Player")
local VecMeta = FindMetaTable("Vector")

local GetTable = EntMeta.GetTable
local GetMoveType = EntMeta.GetMoveType
local GetParent = EntMeta.GetParent
local IsFlagSet = EntMeta.IsFlagSet
local IsOnGround = EntMeta.IsOnGround
local WaterLevel = EntMeta.WaterLevel
local SetPlaybackRate = EntMeta.SetPlaybackRate
local SetIK = EntMeta.SetIK
local InVehicle = PlyMeta.InVehicle
local IsTyping = PlyMeta.IsTyping
local AnimRestartGesture = PlyMeta.AnimRestartGesture
local AnimResetGestureSlot = PlyMeta.AnimResetGestureSlot
local AnimRestartMainSequence = PlyMeta.AnimRestartMainSequence
local TranslateWeaponActivity = PlyMeta.TranslateWeaponActivity
local VecLength = VecMeta.Length
local VecLengthSqr = VecMeta.LengthSqr
local VecLength2DSqr = VecMeta.Length2DSqr
local math_min, math_max = math.min, math.max
local CurTime = CurTime
local IsValid = IsValid
local IK = CLIENT

local BASE_ANIM = "base/gamemode/animations.lua"
local SELF_SRC = "mutiny_core/perf/sh_fastpath.lua"

local ANIM_HANDLERS = {
    Landing = "HandlePlayerLanding",
    NoClipping = "HandlePlayerNoClipping",
    Driving = "HandlePlayerDriving",
    Vaulting = "HandlePlayerVaulting",
    Jumping = "HandlePlayerJumping",
    Swimming = "HandlePlayerSwimming",
    Ducking = "HandlePlayerDucking",
}

local IdleTranslate = {}
IdleTranslate[ACT_MP_STAND_IDLE] = ACT_HL2MP_IDLE
IdleTranslate[ACT_MP_WALK] = ACT_HL2MP_IDLE + 1
IdleTranslate[ACT_MP_RUN] = ACT_HL2MP_IDLE + 2
IdleTranslate[ACT_MP_CROUCH_IDLE] = ACT_HL2MP_IDLE + 3
IdleTranslate[ACT_MP_CROUCHWALK] = ACT_HL2MP_IDLE + 4
IdleTranslate[ACT_MP_ATTACK_STAND_PRIMARYFIRE] = ACT_HL2MP_IDLE + 5
IdleTranslate[ACT_MP_ATTACK_CROUCH_PRIMARYFIRE] = ACT_HL2MP_IDLE + 5
IdleTranslate[ACT_MP_RELOAD_STAND] = ACT_HL2MP_IDLE + 6
IdleTranslate[ACT_MP_RELOAD_CROUCH] = ACT_HL2MP_IDLE + 6
IdleTranslate[ACT_MP_JUMP] = ACT_HL2MP_JUMP_SLAM
IdleTranslate[ACT_MP_SWIM] = ACT_HL2MP_IDLE + 9
IdleTranslate[ACT_LAND] = ACT_LAND

local baseAnim = {}

local function CalcMainActivity(gm, ply, velocity)
    local b = baseAnim
    if gm.HandlePlayerLanding ~= b.Landing or gm.HandlePlayerNoClipping ~= b.NoClipping or gm.HandlePlayerDriving ~= b.Driving
        or gm.HandlePlayerVaulting ~= b.Vaulting or gm.HandlePlayerJumping ~= b.Jumping or gm.HandlePlayerSwimming ~= b.Swimming
        or gm.HandlePlayerDucking ~= b.Ducking then
        return b.Calc(gm, ply, velocity)
    end

    local t = GetTable(ply)
    t.CalcIdeal = ACT_MP_STAND_IDLE
    t.CalcSeqOverride = -1

    local noclip = GetMoveType(ply) == MOVETYPE_NOCLIP
    local onGround = IsOnGround(ply)

    if not noclip and onGround and not t.m_bWasOnGround then
        AnimRestartGesture(ply, GESTURE_SLOT_JUMP, ACT_LAND, true)
    end

    local inVehicle = InVehicle(ply)
    local handled = false

    if not noclip or inVehicle then
        if t.m_bWasNoclipping then
            t.m_bWasNoclipping = nil
            AnimResetGestureSlot(ply, GESTURE_SLOT_CUSTOM)
            if IK then SetIK(ply, true) end
        end
    else
        if not t.m_bWasNoclipping then
            AnimRestartGesture(ply, GESTURE_SLOT_CUSTOM, ACT_GMOD_NOCLIP_LAYER, false)
            if IK then SetIK(ply, false) end
        end
        handled = true
    end

    if not handled and inVehicle and IsValid(GetParent(ply)) then
        handled = b.Driving(gm, ply, t)
    end

    if not handled and VecLengthSqr(velocity) >= 1000000 and not onGround then
        t.CalcIdeal = ACT_MP_SWIM
        handled = true
    end

    if not handled then
        if noclip then
            t.m_bJumping = false
        else
            local water = WaterLevel(ply)
            if not t.m_bJumping and not onGround and water <= 0 then
                if not t.m_fGroundTime then
                    t.m_fGroundTime = CurTime()
                elseif (CurTime() - t.m_fGroundTime) > 0 and VecLength2DSqr(velocity) < 0.25 then
                    t.m_bJumping = true
                    t.m_bFirstJumpFrame = false
                    t.m_flJumpStartTime = 0
                end
            end
            if t.m_bJumping then
                if t.m_bFirstJumpFrame then
                    t.m_bFirstJumpFrame = false
                    AnimRestartMainSequence(ply)
                end
                if water >= 2 or ((CurTime() - t.m_flJumpStartTime) > 0.2 and onGround) then
                    t.m_bJumping = false
                    t.m_fGroundTime = nil
                    AnimRestartMainSequence(ply)
                end
                if t.m_bJumping then
                    t.CalcIdeal = ACT_MP_JUMP
                    handled = true
                end
            end
        end
    end

    if not handled then
        if WaterLevel(ply) < 2 or onGround then
            t.m_bInSwim = false
        else
            t.CalcIdeal = ACT_MP_SWIM
            t.m_bInSwim = true
            handled = true
        end
    end

    if not handled and IsFlagSet(ply, FL_ANIMDUCKING) then
        if VecLength2DSqr(velocity) > 0.25 then
            t.CalcIdeal = ACT_MP_CROUCHWALK
        else
            t.CalcIdeal = ACT_MP_CROUCH_IDLE
        end
        handled = true
    end

    if not handled then
        local len2d = VecLength2DSqr(velocity)
        if len2d > 22500 then t.CalcIdeal = ACT_MP_RUN elseif len2d > 0.25 then t.CalcIdeal = ACT_MP_WALK end
    end

    t.m_bWasOnGround = IsOnGround(ply)
    t.m_bWasNoclipping = (GetMoveType(ply) == MOVETYPE_NOCLIP and not InVehicle(ply))

    return t.CalcIdeal, t.CalcSeqOverride
end

local function TranslateActivity(gm, ply, act)
    local newact = TranslateWeaponActivity(ply, act)
    if act == newact then
        return IdleTranslate[act]
    end
    return newact
end

local function SourceHas(fn, path)
    if not isfunction(fn) then return false end
    local info = debug.getinfo(fn, "S")
    return info ~= nil and string.find(info.short_src or "", path, 1, true) ~= nil
end

local function TakeOver(gm, key, baseKey, replacement)
    local current = gm[key]
    if current == replacement then return true end
    if SourceHas(current, BASE_ANIM) then
        gm[baseKey] = current
    elseif not (SourceHas(current, SELF_SRC) and SourceHas(gm[baseKey], BASE_ANIM)) then
        return false
    end
    gm[key] = replacement
    return true
end

local function BaseOf(gm, key, baseKey)
    local current = gm[key]
    if SourceHas(current, BASE_ANIM) then return current end
    if SourceHas(current, SELF_SRC) and SourceHas(gm[baseKey], BASE_ANIM) then return gm[baseKey] end
end

local function ActivityReady(gm)
    if not (GetTable and GetMoveType and GetParent and IsFlagSet and IsOnGround and WaterLevel and InVehicle and AnimRestartGesture
        and AnimResetGestureSlot and AnimRestartMainSequence and TranslateWeaponActivity and VecLengthSqr and VecLength2DSqr) then return false end
    if IK and not SetIK then return false end

    TakeOver(gm, "TranslateActivity", "MutinyBaseTranslateActivity", TranslateActivity)

    local handlers = {}
    for key, name in pairs(ANIM_HANDLERS) do
        local fn = gm[name]
        if not SourceHas(fn, BASE_ANIM) then return false end
        handlers[key] = fn
    end
    for key, fn in pairs(handlers) do baseAnim[key] = fn end
    return true
end

local Install

if SERVER then
    local function UpdateAnimation(gm, ply, velocity, maxseqgroundspeed)
        local b = baseAnim
        if InVehicle(ply) or gm.GrabEarAnimation ~= b.GrabEar then
            return b.Update(gm, ply, velocity, maxseqgroundspeed)
        end

        local len = VecLength(velocity)
        local movement = 1.0
        if len > 0.2 then movement = len / maxseqgroundspeed end
        local rate = math_min(movement, 2)
        if WaterLevel(ply) >= 2 then
            rate = math_max(rate, 0.5)
        elseif not IsOnGround(ply) and len >= 1000 then
            rate = 0.1
        end
        SetPlaybackRate(ply, rate)

        local t = GetTable(ply)
        if (t.ChatGestureWeight or 0) == 0 and not IsTyping(ply) then
            t.ChatGestureWeight = 0
            return
        end

        b.GrabEar(gm, ply, t)
    end

    local GetCreationTime = EntMeta.GetCreationTime
    local SANDBOX_CMDS = "sandbox/gamemode/commands.lua"

    local function SpawnWeaponUndoRemoval(wep, ply)
        if GetCreationTime(wep) >= CurTime() then return end
        undo.ReplaceEntity(wep, nil)
        cleanup.ReplaceEntity(wep, nil)
    end

    local function InstallWeaponEquip(gm)
        if not GetCreationTime then return end
        local hooks = hook.GetTable().WeaponEquip
        local current = hooks and hooks.SpawnWeaponUndoRemoval
        if current == SpawnWeaponUndoRemoval then return end
        if SourceHas(current, SANDBOX_CMDS) then
            gm.MutinyBaseSpawnWeaponUndoRemoval = current
        elseif not SourceHas(current, SELF_SRC) then
            return
        end
        hook.Add("WeaponEquip", "SpawnWeaponUndoRemoval", SpawnWeaponUndoRemoval)
    end

    local function InstallAnimation(gm)
        if not (SetPlaybackRate and IsTyping and VecLength) then return end
        local grab = gm.GrabEarAnimation
        local calc = BaseOf(gm, "CalcMainActivity", "MutinyBaseCalcMainActivity")
        local update = BaseOf(gm, "UpdateAnimation", "MutinyBaseUpdateAnimation")
        if not ActivityReady(gm) or not SourceHas(grab, BASE_ANIM) or not calc or not update then return end

        baseAnim.GrabEar = grab
        baseAnim.Calc = calc
        baseAnim.Update = update

        TakeOver(gm, "CalcMainActivity", "MutinyBaseCalcMainActivity", CalcMainActivity)
        TakeOver(gm, "UpdateAnimation", "MutinyBaseUpdateAnimation", UpdateAnimation)
    end

    function Install()
        local gm = rawget(_G, "GAMEMODE")
        if not istable(gm) then return end
        InstallAnimation(gm)
        InstallWeaponEquip(gm)
    end
else
    local FAR_FACE_SQR = 1200 * 1200
    local VecDistToSqr = VecMeta.DistToSqr
    local EntGetPos = EntMeta.GetPos
    local LocalPlayer = LocalPlayer
    local EyePos = EyePos
    local FrameNumber = FrameNumber
    local eyeFrame, eyePos = -1, nil
    local baseGrab

    local function UpdateAnimation(gm, ply, velocity, maxseqgroundspeed)
        local base = gm.MutinyBaseUpdateAnimation
        if InVehicle(ply) then return base(gm, ply, velocity, maxseqgroundspeed) end

        local len = VecLength(velocity)
        local movement = 1.0
        if len > 0.2 then movement = len / maxseqgroundspeed end
        local rate = math_min(movement, 2)
        if WaterLevel(ply) >= 2 then
            rate = math_max(rate, 0.5)
        elseif not IsOnGround(ply) and len >= 1000 then
            rate = 0.1
        end
        SetPlaybackRate(ply, rate)

        if ply ~= LocalPlayer() then
            local frame = FrameNumber()
            if frame ~= eyeFrame then
                eyeFrame = frame
                eyePos = EyePos()
            end
            if VecDistToSqr(EntGetPos(ply), eyePos) > FAR_FACE_SQR then return end
        end

        if gm.GrabEarAnimation == baseGrab then
            local t = GetTable(ply)
            local w = t.ChatGestureWeight
            if (w == nil or w == 0) and not IsTyping(ply) then
                if w == nil then t.ChatGestureWeight = 0 end
            else
                baseGrab(gm, ply, t)
            end
        else
            gm:GrabEarAnimation(ply)
        end
        gm:MouthMoveAnimation(ply)
    end

    local function InstallUpdate(gm)
        if not isfunction(gm.UpdateAnimation) then return end
        local grab = gm.GrabEarAnimation
        if SourceHas(grab, BASE_ANIM) then baseGrab = grab end
        if gm.UpdateAnimation == UpdateAnimation then return end
        local current = gm.UpdateAnimation
        if SourceHas(current, BASE_ANIM) then
            gm.MutinyBaseUpdateAnimation = current
        elseif not (SourceHas(current, SELF_SRC) and isfunction(gm.MutinyBaseUpdateAnimation)) then
            return
        end
        gm.UpdateAnimation = UpdateAnimation
    end

    local function InstallActivity(gm)
        if not ActivityReady(gm) then return end
        local current = gm.CalcMainActivity
        local base = SourceHas(current, BASE_ANIM) and current or gm.MutinyBaseCalcMainActivity
        if not SourceHas(base, BASE_ANIM) then return end
        baseAnim.Calc = base
        TakeOver(gm, "CalcMainActivity", "MutinyBaseCalcMainActivity", CalcMainActivity)
    end

    function Install()
        local gm = rawget(_G, "GAMEMODE")
        if not istable(gm) then return end
        InstallUpdate(gm)
        InstallActivity(gm)
    end
end

Install()
hook.Add("InitPostEntity", "MutinyFastPath.Install", Install)

