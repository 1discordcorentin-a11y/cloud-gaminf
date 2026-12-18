-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/seasonal/cl_halloween_giveaway_pets.lua
local function Install()
    if not DPets or not DPets.List then return false end
    local hauntedModelPath = "models/mutiny/pets/halloween_v2/%s/%s.mdl"

local function RegisterHauntedPet(key, settings)
    local model = string.format(hauntedModelPath, key, key)
    local idle = {
        { Name = "idle", Rate = 1, Length = 5 },
        { Name = "idle_look", Rate = 1, Loop = false },
        { Name = "idle_play", Rate = 1, Loop = false },
        { Name = "happy", Rate = 1, Loop = false },
        { Name = "sleep", Rate = 0.85, Loop = false },
    }
    for _, clip in ipairs(settings.Signature or {}) do
        idle[#idle + 1] = { Name = clip, Rate = 1, Loop = false }
    end
    local sequences = {
        Idle = idle,
        Walk = { Name = "walk", Rate = 1 },
        Run = { Name = "run", Rate = 1.15 },
        Jump = { Name = "jump", Rate = 1, Middle = 0.5, Grounded = 0.7 },
    }
    local hover = settings.Hover or false
    local pet = {
        Model = model,
        Category = "Haunted Pets",
        FollowSpeed = settings.Speed or 1,
        Offset = Vector(50, 25, hover and (settings.Height or 25) or 0),
        FollowRotation = true,
        GroundCheck = not hover,
        AlwaysFlying = hover,
        IdleDelay = 1.5,
        Sequences = sequences,
        Haunted = true,
    }
    if hover or settings.Flight then
        sequences.Fly = { Name = "fly", Rate = 1 }
        sequences.FlyIdle = { { Name = "fly_idle", Rate = 1, Length = 5 } }
        if hover then
            for i = 2, #idle do
                sequences.FlyIdle[#sequences.FlyIdle + 1] = table.Copy(idle[i])
            end
        else
            pet.RandomGround = {
                Fly = { Offset = Vector(50, 25, 55), FollowSpeed = 1.5 },
                Grounded = { Offset = Vector(50, 25), FollowSpeed = pet.FollowSpeed },
            }
        end
    end
    DPets.List[key] = pet
end

    RegisterHauntedPet("werewolfpup", { Speed = 1.15, Signature = { "howl" } })
RegisterHauntedPet("candygolem", { Speed = 0.95, Signature = { "spill" } })
RegisterHauntedPet("nightmarepony", { Speed = 1.2, Signature = { "rear" } })
RegisterHauntedPet("gargoyle", { Flight = true, Signature = { "wings_unfurl" } })
RegisterHauntedPet("bonebowl", { Hover = true, Height = 30, Speed = 1.05, Signature = { "bubble" } })
RegisterHauntedPet("bansheekitten", { Hover = true, Height = 28, Speed = 1.15, Signature = { "wail" } })
    return true
end
local function Queue()
    timer.Create("MutinyHalloweenGiveaway.Pets", .5, 90, function()
        if Install() then timer.Remove("MutinyHalloweenGiveaway.Pets") end
    end)
end
for _, name in ipairs({"InitPostEntity", "OnReloaded"}) do hook.Add(name, "MutinyHalloweenGiveaway.Pets", Queue) end
if not Install() then Queue() end

