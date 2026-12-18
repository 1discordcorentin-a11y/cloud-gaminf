-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/seasonal/cl_christmas_pets.lua
local PETS = {
    {key = "reindeercalf", speed = 1.2, signature = {"prance", "antler_toss", "snow_paw", "ear_radar", "pull_the_sleigh", "reach_for_holly", "fence_leap", "kneel_down"}},
    {key = "gingerhound", speed = 1.15, signature = {"beg", "play_bow", "crumb_trail", "shake_off", "belly_rub", "catch_a_treat", "point_the_way", "scratch_an_ear"}},
    {key = "yulecat", speed = 1.1, signature = {"pounce", "wash_paw", "stalk_tail", "knead_snow", "long_stretch", "tuck_into_a_loaf", "bat_a_snowflake", "sideways_skitter"}},
    {key = "krampusimp", speed = 1.1, signature = {"rattle", "hide_switch", "heel_click", "horn_polish", "conduct_a_carol", "tiptoe", "peekaboo", "take_a_bow"}},
    {key = "frostsprite", speed = 1.2, hover = true, height = 30, signature = {"flurry", "wing_wrap", "spiral_dive", "catch_flake", "barrel_roll", "back_float", "brake_in_the_wind", "warm_its_paws"}},
    {key = "puddingslime", speed = .95, signature = {"flambe", "custard_wave", "holly_twist", "pudding_peek", "jelly_tumble", "pudding_splat", "hiccup", "custard_scoot"}},
    {key = "lanternfox", speed = 1.1, signature = {"light_lantern", "lamp_swing", "fox_listen", "brush_curl", "mouse_dive", "lantern_parade", "dig_a_den", "slink_under"}},
    {key = "postpenguin", speed = 1.05, signature = {"stamp_letter", "check_postbag", "ice_shuffle", "post_salute", "belly_slide", "dry_its_flippers", "march_the_route", "preen_a_wing"}},
    {key = "snowshoehare", speed = 1.2, signature = {"drift_kick", "snow_thump", "wash_ears", "scent_the_air", "binky", "duck_and_freeze", "box_the_air", "side_flop"}},
}

local mounted = {}
local function modelSequences(path)
    if mounted[path] then return mounted[path] end
    local model = ClientsideModel(path, RENDERGROUP_OTHER)
    if not IsValid(model) then return end
    model:SetNoDraw(true)
    local names = {}
    for _, name in pairs(model:GetSequenceList() or {}) do names[name] = true end
    model:Remove()
    if not names.idle then return end
    mounted[path] = names
    return names
end

local function Register(settings)
    local catalog = MUTINY_CHRISTMAS_PETS
    if not catalog or not catalog.ModelFor then return false end
    local model = catalog.ModelFor(settings.key)
    if not file.Exists(model, "GAME") then return false end
    local names = modelSequences(model)
    if not names then return false end
    local idle = {
        {Name = "idle", Rate = 1, Length = 5},
        {Name = "idle_look", Rate = 1, Loop = false},
        {Name = "idle_play", Rate = 1, Loop = false},
        {Name = "happy", Rate = 1, Loop = false},
        {Name = "sleep", Rate = .85, Loop = false},
    }
    for _, clip in ipairs(settings.signature) do
        if names[clip] then idle[#idle + 1] = {Name = clip, Rate = 1, Loop = false} end
    end
    local sequences = {
        Idle = idle,
        Walk = {Name = "walk", Rate = 1},
        Run = {Name = "run", Rate = 1.15},
        Jump = {Name = "jump", Rate = 1, Middle = .5, Grounded = .7},
    }
    local hover = settings.hover or false
    local pet = {
        Model = model,
        Category = "Christmas Pets",
        FollowSpeed = settings.speed or 1,
        Offset = Vector(50, 25, hover and (settings.height or 25) or 0),
        FollowRotation = true,
        GroundCheck = not hover,
        AlwaysFlying = hover,
        IdleDelay = 1.5,
        Sequences = sequences,
        Haunted = true,
    }
    if hover then
        sequences.Fly = {Name = "fly", Rate = 1}
        sequences.FlyIdle = {{Name = "fly_idle", Rate = 1, Length = 5}}
        for i = 2, #idle do sequences.FlyIdle[#sequences.FlyIdle + 1] = table.Copy(idle[i]) end
    end
    DPets.List[settings.key] = pet
    return true
end

local function Install()
    local catalog = MUTINY_CHRISTMAS_PETS
    if not DPets or not DPets.List or not catalog or not catalog.Pets then return false end
    local done = true
    for i = 1, #catalog.Pets do
        if not Register(PETS[i]) then done = false end
    end
    return done
end

local function Queue()
    mounted = {}
    timer.Create("MutinyChristmasPets.Register", .5, 240, function()
        if Install() then timer.Remove("MutinyChristmasPets.Register") end
    end)
end
for _, name in ipairs({"InitPostEntity", "OnReloaded", "GameContentChanged", "MutinyChristmasPets.RosterReady"}) do hook.Add(name, "MutinyChristmasPets.Register", Queue) end
if not Install() then Queue() end

