-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_core/player/cl_dynabase.lua
MUTINY_DynaBaseContent = MUTINY_DynaBaseContent or {}
local C = MUTINY_DynaBaseContent
C.Version = 1

local expected = {
    ["models/m_anm.mdl"] = "aa052c10b541eb9e1e9f19a4d72bb60f833749c465c1d1671a6d82963812bb39",
    ["models/f_anm.mdl"] = "3ac46aec5101fb5ce8a64e99f11dc774df7834aaa66c08689c9849f939c5cd10",
    ["models/z_anm.mdl"] = "2c3d6b4a00bd285b341238c222d0b8c02cdc15c4f20970929b127406ffdc9297",
    ["models/player/wiltos/anim_dynamic_maleptr.mdl"] = "aa29b6ca6dd44a59efc692223c773293e8ae0a725f7a658b37fed971b2a449d2",
    ["models/player/wiltos/anim_dynamic_femaler.mdl"] = "12488832a47743c84231ef71e9fcfcad5a0761912a2ca58c01c1857b7620a519",
    ["models/player/wiltos/anim_dynamic_zombier.mdl"] = "8c43506f97d383f25017583dbb5add476bd3e36be7772abfc16978bd1fb1447a",
    ["models/player/wiltos/anim_dynamic_pointer.mdl"] = "3d70342fa40dbb1ebadb96cbc10ce3ca41f1c1947cb6ad5291669225c79833f9"
}

local function Matches()
    for path, hash in pairs(expected) do
        local raw = file.Read(path, "GAME")
        if not raw or util.SHA256(raw) ~= hash then return false end
    end
    return true
end

function C.Ensure()
    if Matches() then
        C.Status = "verified"
        return true
    end
    local addons = engine.GetAddons()
    for _, id in ipairs({"2916561591", "3749463649"}) do
        for _, addon in ipairs(addons) do
            if tostring(addon.wsid) == id and addon.mounted and isstring(addon.file) and addon.file ~= "" then
                local ok, mounted = pcall(game.MountGMA, addon.file)
                if ok and mounted and Matches() then
                    C.Status = "restored"
                    C.Source = id
                    return true
                end
            end
        end
    end
    C.Status = "conflict_unresolved"
    return false
end

local PROBE_SEQUENCES = {"idle_all_01", "_dynamic_wiltos_enabled_", "wOS_UAP_Fortnite_advanced_math"}

local function AnimationsApplied()
    local m = ClientsideModel("models/player/kleiner.mdl")
    if not IsValid(m) then return false end
    local ok = true
    for _, seq in ipairs(PROBE_SEQUENCES) do
        if m:LookupSequence(seq) < 0 then ok = false break end
    end
    m:Remove()
    return ok
end

function C.GateFirstFlush()
    local D = wOS and wOS.DynaBase
    local hooks = hook.GetTable().PostRender
    local original = hooks and hooks["wOS.DynaBase.PreventDataAccess"]
    if not D or not original or original == C.FlushGate then return end

    C.FlushGate = function()
        if D.ReloadModelBool and not D.FIRST_TIME_LOADED and (D.DataCachePass or 0) >= WOS_DYNABASE.MAXCACHE and AnimationsApplied() then
            D.ReloadModelBool = false
            D.DataCachePass = 0
            D.FIRST_TIME_LOADED = true
            C.FirstFlush = "skipped"
            hook.Call("PostLoadAnimations")
            return
        end
        if D.ReloadModelBool and not D.FIRST_TIME_LOADED then C.FirstFlush = "flushed" end
        return original()
    end
    hook.Add("PostRender", "wOS.DynaBase.PreventDataAccess", C.FlushGate)
end

hook.Add("InitLoadAnimations", "Mutiny.DynaBaseContent", function()
    C.Ensure()
    C.GateFirstFlush()
end)

