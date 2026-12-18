-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/seasonal/cl_halloween_pet_finish.lua
MUTINY_HALLOWEEN_PET_FINISH = MUTINY_HALLOWEEN_PET_FINISH or {}
local F = MUTINY_HALLOWEEN_PET_FINISH
F.Version = 3
if F.Enabled == nil then F.Enabled = true end
F.Materials = F.Materials or {}
local managed = {werewolfpup = true, candygolem = true, nightmarepony = true,
    gargoyle = true, bonebowl = true, bansheekitten = true}

local function MaterialFor(path, species)
    local key = F.Version .. ':' .. path
    if F.Materials[key] then return F.Materials[key] end
    local original = Material(path)
    if original:IsError() then return end
    local texture = original:GetTexture('$basetexture')
    if not texture or texture:IsError() then return end
    local glass = species == 'bonebowl' and string.find(path, 'pet_glass', 1, true)
    local spectral = species == 'bansheekitten' and string.find(path, 'pet_spectral', 1, true)
    local settings = {
        ['$basetexture'] = texture:GetName(), ['$model'] = '1', ['$halflambert'] = '1',
        ['$phong'] = '1', ['$phongexponent'] = '18', ['$phongboost'] = '.18',
        ['$phongfresnelranges'] = '[.1 .2 .35]',
        ['$selfillum'] = '1', ['$selfillumtint'] = '[.22 .22 .22]',
        ['$translucent'] = '0', ['$alpha'] = '1',
    }
    if glass then
        settings['$basetexture'] = 'models/debug/debugwhite'
        settings['$color2'] = '[.60 .84 .92]'
        settings['$selfillum'] = '0'
        settings['$translucent'] = '1'
        settings['$alpha'] = '.18'
        settings['$vertexalpha'] = '1'
        settings['$phongexponent'] = '45'
        settings['$phongboost'] = '.25'
        settings['$detailblendfactor'] = '.18'
        settings.Proxies = {Equals = {srcVar = '$detailblendfactor', resultVar = '$alpha'}}
    elseif spectral then
        settings['$selfillum'] = '0'
        settings['$phongboost'] = '.08'
    elseif species == 'gargoyle' then
        settings['$phongboost'] = '.08'
    end
    local name = 'mutiny/halloween_pet_finish_' .. F.Version .. '_' .. util.CRC(path)
    local material = CreateMaterial(name, 'VertexLitGeneric', settings)
    if material:IsError() then return end
    F.Materials[key] = {name = name, material = material, original = path, glass = glass and true or false}
    return F.Materials[key]
end

function F.Apply(ent)
    if not IsValid(ent) then return false end
    local model = ent:GetModel() or ''
    if ent.HalloweenFinishVersion == F.Version and ent.HalloweenFinishModel == model then return true end
    local species = string.match(model, '^models/mutiny/pets/halloween_v2/([^/]+)/')
    if not managed[species] then return false end
    local count, hasGlass = 0, false
    for index, path in ipairs(ent:GetMaterials()) do
        local finish = MaterialFor(path, species)
        if finish then
            ent:SetSubMaterial(index - 1, '!' .. finish.name)
            count = count + 1
            hasGlass = hasGlass or finish.glass
        end
    end
    if count == 0 then return false end
    ent.HalloweenFinishVersion = F.Version
    ent.HalloweenFinishModel = model
    ent.HalloweenHasGlass = hasGlass
    return true
end

function F.Draw(ent, fade)
    if not F.Apply(ent) or not ent.HalloweenHasGlass then return false end
    fade = math.Clamp(fade or 1, 0, 1)
    render.SetBlend(fade)
    ent:DrawModel(bit.bor(STUDIO_RENDER, STUDIO_TWOPASS))
    render.SetBlend(fade * .18)
    ent:DrawModel(STUDIO_RENDER)
    render.SetBlend(fade)
    return true
end

local nextCheck = 0
hook.Add('Think', 'HalloweenPetFinish.Apply', function()
    if not F.Enabled or CurTime() < nextCheck then return end
    nextCheck = CurTime() + .25
    if not DPets or not DPets.PlayerData then return end
    for index in pairs(DPets.PlayerData) do
        local owner = Entity(index)
        if IsValid(owner) and IsValid(owner.DPets_Spawned) then F.Apply(owner.DPets_Spawned) end
    end
end)

