-- oink.industries
-- lua source: addons/mutiny/lua/mutiny_progression/pets/cl_dpets.lua
DPets = DPets or {}
DPets.PlayerData = DPets.PlayerData or {}

local EntMeta = FindMetaTable("Entity")
local VecMeta = FindMetaTable("Vector")
local EntGetPos = EntMeta.GetPos
local VecDistToSqr = VecMeta.DistToSqr
local IsValid = IsValid
local LocalPlayer = LocalPlayer
local surface_SetFont = surface.SetFont
local surface_GetTextSize = surface.GetTextSize
local draw_RoundedBox = draw.RoundedBox
local draw_SimpleText = draw.SimpleText

local DrawDist = 230^2
local SpawnDist = 1000^2
local Font = "DermaLarge"
local background = Color(0, 0, 0, 175)
local text = Color(255, 255, 255)
local border = 5
local cacheBounds = {}
local cacheTextSize = {}
local cacheTextSizeGrowth = {}
surface.CreateFont("DPets_GrowthName", { font = "Roboto", size = 26, weight = 800, antialias = true, extended = true })
local growthFont = "DPets_GrowthName"
local cText = Color(255, 255, 255)
local cGlow = Color(0, 0, 0, 0)
local cBg = Color(0, 0, 0, 160)
local cShadow = Color(0, 0, 0, 200)
local cGrowBar = Color(90, 230, 120)
local cGrowHalo = Color(90, 230, 120)
local growHalo = {}

hook.Add("PreDrawHalos", "DPets_GrowingHalo", function()
    if not (PetGrowth and PetGrowth.LocalGrowing) then return end

    local lPly = LocalPlayer()
    if not IsValid(lPly) or not IsValid(lPly.DPets_Spawned) then return end

    growHalo[1] = lPly.DPets_Spawned
    halo.Add(growHalo, cGrowHalo, 1, 1, 2, true, false)
end)

local ScaledPets = {
    ["dragon"] = true,
    ["blackcat"] = true,
    ["eyebat"] = true,
    ["blackwidow"] = true,
    ["reaper"] = true,
}

local function ApplyPetScale(ent, petData, key)
    local s = tonumber(petData.DPets_Scale)
    if s and s > 0 then
        if ent.DPets_AppliedScale ~= s then
            ent:SetModelScale(s, 0)
            ent.DPets_AppliedScale = s
        end
    elseif ScaledPets[key] then
        if ent.DPets_AppliedScale ~= 0.75 then
            ent:SetModelScale(0.75, 0)
            ent.DPets_AppliedScale = 0.75
        end
    elseif ent.DPets_AppliedScale and ent.DPets_AppliedScale ~= 1 then
        ent:SetModelScale(1, 0)
        ent.DPets_AppliedScale = 1
    end
end

net.Receive("DPets_InitialData", function()
    local len = net.ReadUInt(32)
    local data = net.ReadData(len)
    local dec = util.Decompress(data)
    DPets.PlayerData = util.JSONToTable(dec) or {}
end)

net.Receive("DPets_UpdatePlayerData", function()
    local idx = net.ReadUInt(16)
    local key = net.ReadString()
    if key == "remove" then
        DPets.PlayerData[idx] = nil
		local ply = Entity(idx)
		if IsValid(ply.DPets_Spawned) then
			ply.DPets_Spawned:Remove()
		end
    else
        local val = net.ReadString()
        DPets.PlayerData[idx] = DPets.PlayerData[idx] or {}
        DPets.PlayerData[idx][key] = val
    end
end)

local nearPets = {}
local nearCount = 0
local NearDist = (math.sqrt(DrawDist) + 160) ^ 2

timer.Create("DPets_UpdatePets", 0.25, 0, function()
    local lPly = LocalPlayer()
    for i = 1, nearCount do nearPets[i] = nil end
    nearCount = 0
    if not IsValid(lPly) then return end
    if MutinyComp and MutinyComp.IsInTeam and MutinyComp.IsInTeam() then return end
    local lPlyPos = EntGetPos(lPly)
    for idx, petData in pairs(DPets.PlayerData) do
        local ply = Entity(idx)
        if not IsValid(ply) then continue end
        local key = petData.DPets_Pet
        if not key or key == "" then continue end
        local definition = DPets.List and DPets.List[key]
        local dist = VecDistToSqr(lPlyPos, EntGetPos(ply))
        if dist > SpawnDist then
            if IsValid(ply.DPets_Spawned) then
                ply.DPets_Spawned:Remove()
            end
            continue
        end
        if dist <= NearDist then
            nearCount = nearCount + 1
            nearPets[nearCount] = idx
        end
        if IsValid(ply.DPets_Spawned) then
            if ply.DPets_Spawned.DPetClass == key and (not definition or ply.DPets_Spawned:GetModel() == definition.Model) then
                ApplyPetScale(ply.DPets_Spawned, petData, key)
                continue
            end
            ply.DPets_Spawned:Remove()
        end
        if not definition then continue end
        local ent = ents.CreateClientside("defcon_pet")
        if not IsValid(ent) then continue end
        ply.DPets_Spawned = ent
        ent:SetModel(definition.Model)
        ent.DPetClass = key
        ent.DPetTable = definition
        ent.Owner = ply
        ent:SetPos(EntGetPos(ply))
        ent:Spawn()

        ApplyPetScale(ent, petData, key)
    end
end)

local losTraceData = { mask = MASK_VISIBLE_AND_NPCS }
local losIgnore

local function LOSFilter(e)
    return e ~= losIgnore and not e:IsPlayer()
end

local function PetSeen(petEnt, t)
    if (petEnt.DPets_LOSNext or 0) > t then return petEnt.DPets_LOSSeen end
    losIgnore = petEnt
    losTraceData.start = EyePos()
    losTraceData.endpos = petEnt:WorldSpaceCenter()
    losTraceData.filter = LOSFilter
    local seen = not util.TraceLine(losTraceData).Hit
    petEnt.DPets_LOSNext = t + 0.1
    petEnt.DPets_LOSSeen = seen
    return seen
end

hook.Add("HUDPaint", "DPets_DrawPetNames", function()
    if nearCount == 0 then return end
    local lPly = LocalPlayer()
    if not IsValid(lPly) then return end
    local ss = ScrH() / 1080
    local lPlyPos = EntGetPos(lPly)
    local t = CurTime()
    local playerData = DPets.PlayerData
    for i = 1, nearCount do
        local idx = nearPets[i]
        local data = playerData[idx]
        if not data then continue end
        local ply = Entity(idx)
        if not IsValid(ply) then continue end
        local petEnt = ply.DPets_Spawned
        if not IsValid(petEnt) then continue end

        local rarity = data.DPets_Rarity
        local isGrowth = PetGrowth and rarity and rarity ~= ""
        local name = data.DPets_Name or ""
        if not isGrowth and name == "" then continue end

        local dist = VecDistToSqr(lPlyPos, EntGetPos(petEnt))
        if dist > DrawDist then continue end

        local className = petEnt.DPetClass
        if not cacheBounds[className] then
            local mins, maxs = petEnt:GetRenderBounds()
            cacheBounds[className] = Vector(0, 0, maxs.z)
        end
        local pos = EntGetPos(petEnt) + cacheBounds[className]
        local scr = pos:ToScreen()
        if not scr.visible then continue end

        local viewFade = petEnt.DPets_ViewFade or 1
        if viewFade <= 0.01 then continue end
        if not PetSeen(petEnt, t) then continue end

        local yPos = scr.y - 25 * ss
        local scaledBorder = border * ss

        if isGrowth then
            local progress = PetGrowth.ScaleToProgress(data.DPets_Pet, tonumber(data.DPets_Scale))
            local stage = PetGrowth.GetStage(progress)
            local baseName = name
            if baseName == "" then
                baseName = PetGrowth.GetDisplayName(data.DPets_Pet)
            end
            local display = (stage ~= "" and (stage .. " ") or "") .. baseName

            local size = cacheTextSizeGrowth[display]
            if not size then
                surface_SetFont(growthFont)
                size = { surface_GetTextSize(display) }
                cacheTextSizeGrowth[display] = size
            end
            local w, h = size[1], size[2]

            local fade = viewFade
            local edge = DrawDist * 0.7
            if dist > edge then fade = fade * math.Clamp(1 - (dist - edge) / (DrawDist - edge), 0, 1) end

            local pulse = 0.5 + 0.5 * math.sin(t * 2 + idx)
            local bob = math.sin(t * 2 + idx) * 2 * ss
            local shimmer = 0.12 + 0.16 * (0.5 + 0.5 * math.sin(t * 3 + idx))

            local rar = PetGrowth.GetRarityColor(rarity)
            local ty = yPos + bob

            local boxX = (scr.x - w / 2) - scaledBorder
            local boxY = (ty - h / 2) - scaledBorder
            local boxW = w + scaledBorder * 2
            local boxH = h + scaledBorder * 2

            cGlow.r, cGlow.g, cGlow.b = rar.r, rar.g, rar.b
            cGlow.a = (35 + 55 * pulse) * fade
            draw_RoundedBox(6 * ss, boxX - 2 * ss, boxY - 2 * ss, boxW + 4 * ss, boxH + 4 * ss, cGlow)

            cBg.a = 165 * fade
            draw_RoundedBox(4 * ss, boxX, boxY, boxW, boxH, cBg)

            cShadow.a = 200 * fade
            draw_SimpleText(display, growthFont, scr.x + 1, ty + 1, cShadow, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            cText.r = Lerp(shimmer, rar.r, 255)
            cText.g = Lerp(shimmer, rar.g, 255)
            cText.b = Lerp(shimmer, rar.b, 255)
            cText.a = 255 * fade
            draw_SimpleText(display, growthFont, scr.x, ty, cText, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)

            if ply == lPly and PetGrowth.LocalProgress then
                local barY = boxY + boxH + 3 * ss
                local barH = math.max(3, math.floor(4 * ss))

                cBg.a = 190 * fade
                draw_RoundedBox(0, boxX, barY, boxW, barH, cBg)

                cGrowBar.a = (PetGrowth.LocalGrowing and (170 + 85 * pulse) or 110) * fade
                draw_RoundedBox(0, boxX, barY, boxW * math.Clamp(PetGrowth.LocalProgress, 0, 1), barH, cGrowBar)
            end
        else
            local size = cacheTextSize[name]
            if not size then
                surface_SetFont(Font)
                size = { surface_GetTextSize(name) }
                cacheTextSize[name] = size
            end
            local w, h = size[1], size[2]
            background.a = 175 * viewFade
            text.a = 255 * viewFade
            draw_RoundedBox(4 * ss, (scr.x - w / 2) - scaledBorder, (yPos - h / 2) - scaledBorder, w + scaledBorder * 2, h + scaledBorder * 2, background)
            draw_SimpleText(name, Font, scr.x, yPos, text, TEXT_ALIGN_CENTER, TEXT_ALIGN_CENTER)
        end
    end
end)

timer.Simple(30, function()
DPets.List["penguin"] = {
	Model = "models/mutiny/penguin.mdl",
	Category = "Arctic Animals",

	FollowSpeed = 1,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,
	RandomGround = {
		Fly = {
			Offset = Vector(50, 25, 50),
			FollowSpeed = 3,
		},
		Grounded = {
			Offset = Vector(50, 25),
			FollowSpeed = 1,
		},
	},

	Funny = {
		DPets.Funny.Jumping,
		DPets.Funny.Spinning,
		DPets.Funny.RunningAround,
	},

	Sequences = {

		Idle = {

			{
				Speed = .2,
				Length = 7,
				Name = "idle",
			},
			{
				Speed = .2,
				Length = 7,
				Name = "idle",
			},
			{
				Speed = .8,
				Length = 5,
				Name = "spin",
			},
			{
				Speed = 1,
				Length = 3,
				Name = "fear",
			}
		},
		Walk = {
			Speed = 2,
			Name = "walk"
		},
		Run = {
			{
				Speed = 2,
				Name = "run"
			},
			{
				Speed = 2,
				Name = "roll"
			}
		},
		Jump = {
			Speed = 2,
			Name = "jump",

			Middle = .5,
			Grounded = .7
		},
		Fly = {
			Speed = 2,
			Name = "fly",
		},
	}
}

DPets.List["bee"] = {
	Model = "models/kaesar/pets/bee/bee.mdl",
	Category = "Pet Animals",

	FollowSpeed = 1,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,
	RandomGround = {
		Fly = {
			Offset = Vector(50, 25, 50),
			FollowSpeed = 3,
		},
		Grounded = {
			Offset = Vector(50, 25),
			FollowSpeed = 1,
		},
	},

	Funny = {
		DPets.Funny.Jumping,
		DPets.Funny.Spinning,
		DPets.Funny.RunningAround,
	},

	Sequences = {

		Idle = {

			{
				Speed = .2,
				Length = 7,
				Name = "idle",
			}
		},
		Walk = {
			Speed = 2,
			Name = "walk"
		},
		Run = {
			{
				Speed = 2,
				Name = "run"
			}
		},
		Jump = {
			Speed = 2,
			Name = "jump",

			Middle = .5,
			Grounded = .7
		},
		Fly = {
			Speed = 2,
			Name = "fly",
		}
	}
}
DPets.List["butterfly"] = {
	Model = "models/kaesar/pets/butterfly/butterfly.mdl",
	Category = "Pet Animals",

	FollowSpeed = 1,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,
	RandomGround = {
		Fly = {
			Offset = Vector(50, 25, 50),
			FollowSpeed = 3,
		},
		Grounded = {
			Offset = Vector(50, 25),
			FollowSpeed = 1,
		},
	},

	Funny = {
		DPets.Funny.Jumping,
		DPets.Funny.Spinning,
		DPets.Funny.RunningAround,
	},

	Sequences = {

		Idle = {

			{
				Speed = .2,
				Length = 7,
				Name = "idle",
			}
		},
		Walk = {
			Speed = 2,
			Name = "walk"
		},
		Run = {
			{
				Speed = 2,
				Name = "run"
			}
		},
		Jump = {
			Speed = 2,
			Name = "jump",

			Middle = .5,
			Grounded = .7
		},
		Fly = {
			Speed = 2,
			Name = "fly",
		}
	}
}
DPets.List["dragonfly"] = {
	Model = "models/kaesar/pets/dragonfly/dragonfly.mdl",
	Category = "Pet Animals",

	FollowSpeed = 1,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,
	RandomGround = {
		Fly = {
			Offset = Vector(50, 25, 50),
			FollowSpeed = 3,
		},
		Grounded = {
			Offset = Vector(50, 25),
			FollowSpeed = 1,
		},
	},

	Funny = {
		DPets.Funny.Jumping,
		DPets.Funny.Spinning,
		DPets.Funny.RunningAround,
	},

	Sequences = {

		Idle = {

			{
				Speed = .2,
				Length = 7,
				Name = "idle",
			}
		},
		Walk = {
			Speed = 2,
			Name = "walk"
		},
		Run = {
			{
				Speed = 2,
				Name = "run"
			}
		},
		Jump = {
			Speed = 2,
			Name = "jump",

			Middle = .5,
			Grounded = .7
		},
		Fly = {
			Speed = 2,
			Name = "fly",
		}
	}
}

DPets.List["fox"] = {
	Model = "models/kaesar/pets/fox/fox.mdl",
	Category = "Pet Animals",

	FollowSpeed = 1,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,

	Funny = {
		DPets.Funny.Jumping,
		DPets.Funny.Spinning,
		DPets.Funny.RunningAround,
	},

	Sequences = {

		Idle = {

			{
				Speed = .2,
				Length = 7,
				Name = "idle",
			}
		},
		Walk = {
			Speed = 2,
			Name = "walk"
		},
		Run = {
			{
				Speed = 2,
				Name = "run"
			}
		},
		Jump = {
			Speed = 2,
			Name = "jump",

			Middle = .5,
			Grounded = .7
		},
	}
}
DPets.List["anteater"] = {
	Model = "models/kaesar/pets/anteater/anteater.mdl",
	Category = "Pet Animals",

	FollowSpeed = 0.8,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,

	Funny = {
		DPets.Funny.RunningAround,
	},

	Sequences = {
		Idle = {
			{
				Speed = 0.4,
				Length = 5,
				Name = "idle",
			},
			{
				Speed = 0.35,
				Length = 7,
				Name = "idle_breathe",
			},
			{
				Speed = 0.5,
				Length = 6,
				Name = "idle_sniff",
			},
			{
				Speed = 0.5,
				Length = 5,
				Name = "sniff_air",
			},
			{
				Speed = 0.7,
				Length = 4,
				Name = "tongue_flick",
			},
			{
				Speed = 0.6,
				Length = 5,
				Name = "dig",
			},
			{
				Speed = 0.35,
				Length = 7,
				Name = "idle_tail_amble",
			},
			{
				Speed = 0.8,
				Length = 4,
				Name = "hind_scratch",
			},
			{
				Speed = 0.35,
				Length = 7,
				Name = "settle_sit",
			},
			{
				Speed = 0.6,
				Length = 5,
				Name = "alert_freeze",
			},
			{
				Speed = 0.4,
				Length = 6,
				Name = "snout_yawn",
			},
		},
		Walk = {
			Speed = 0.5,
			Name = "walk"
		},
		Run = {
			{
				Speed = 0.8,
				Name = "run"
			},
		},
		Jump = {
			Speed = 0.7,
			Name = "jump",

			Middle = 0.5,
			Grounded = 0.7
		},
	}
}

DPets.List["capybara"] = {
	Model = "models/kaesar/pets/capybara/capybara.mdl",
	Category = "Pet Animals",

	FollowSpeed = 0.8,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,

	Sequences = {
		Idle = {
			{
				Speed = 0.5,
				Length = 5,
				Name = "idle",
			},
			{
				Speed = 0.35,
				Length = 7,
				Name = "idle_belly_breathe",
			},
			{
				Speed = 0.3,
				Length = 8,
				Name = "idle_doze",
			},
			{
				Speed = 0.25,
				Length = 8,
				Name = "doze",
			},
			{
				Speed = 0.6,
				Length = 4,
				Name = "ear_flick",
			},
			{
				Speed = 0.7,
				Length = 5,
				Name = "chew",
			},
			{
				Speed = 0.5,
				Length = 6,
				Name = "idle_glance",
			},
			{
				Speed = 0.4,
				Length = 6,
				Name = "idle_settle",
			},
			{
				Speed = 0.3,
				Length = 6,
				Name = "yawn",
			},
			{
				Speed = 0.6,
				Length = 4,
				Name = "hind_scratch",
			},
			{
				Speed = 0.35,
				Length = 7,
				Name = "stretch_rise",
			},
			{
				Speed = 0.4,
				Length = 8,
				Name = "wallow_sway",
			},
		},
		Walk = {
			Speed = 0.7,
			Name = "walk"
		},
		Run = {
			{
				Speed = 1,
				Name = "run"
			},
		},
		Jump = {
			Speed = 0.8,
			Name = "jump",

			Middle = 0.5,
			Grounded = 0.7
		},
	}
}

DPets.List["meerkat"] = {
	Model = "models/kaesar/pets/meerkat/meerkat.mdl",
	Category = "Pet Animals",

	FollowSpeed = 1.2,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,

	Funny = {
		DPets.Funny.Jumping,
		DPets.Funny.Spinning,
		DPets.Funny.RunningAround,
	},

	Sequences = {
		Idle = {
			{
				Speed = 1,
				Length = 5,
				Name = "idle",
			},
			{
				Speed = 1.1,
				Length = 5,
				Name = "idle_breathe",
			},
			{
				Speed = 1.2,
				Length = 4,
				Name = "idle_groom",
			},
			{
				Speed = 1.4,
				Length = 3,
				Name = "idle_alert",
			},
			{
				Speed = 1,
				Length = 6,
				Name = "idle_tailbalance",
			},
			{
				Speed = 0.9,
				Length = 7,
				Name = "sentry",
			},
			{
				Speed = 1.3,
				Length = 4,
				Name = "scan",
			},
			{
				Speed = 1.4,
				Length = 4,
				Name = "dig",
			},
			{
				Speed = 0.45,
				Length = 7,
				Name = "sunbask",
			},
			{
				Speed = 1.4,
				Length = 3,
				Name = "doubletake",
			},
			{
				Speed = 1.3,
				Length = 4,
				Name = "groundsniff",
			},
			{
				Speed = 1.5,
				Length = 3,
				Name = "pushupbounce",
			},
		},
		Walk = {
			Speed = 1.2,
			Name = "walk"
		},
		Run = {
			{
				Speed = 1.5,
				Name = "run"
			},
		},
		Jump = {
			Speed = 1.3,
			Name = "jump",

			Middle = 0.5,
			Grounded = 0.7
		},
	}
}

DPets.List["sloth"] = {
	Model = "models/kaesar/pets/sloth/sloth.mdl",
	Category = "Pet Animals",

	FollowSpeed = 0.8,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,

	Funny = {
		DPets.Funny.RunningAround,
	},

	Sequences = {
		Idle = {
			{
				Speed = 0.35,
				Length = 6,
				Name = "idle",
			},
			{
				Speed = 0.3,
				Length = 8,
				Name = "idle_breathe",
			},
			{
				Speed = 0.25,
				Length = 8,
				Name = "idle_sway",
			},
			{
				Speed = 0.3,
				Length = 7,
				Name = "slow_stretch",
			},
			{
				Speed = 0.3,
				Length = 6,
				Name = "slow_yawn",
			},
			{
				Speed = 0.25,
				Length = 8,
				Name = "gentle_sway",
			},
			{
				Speed = 0.4,
				Length = 5,
				Name = "idle_earflick",
			},
			{
				Speed = 0.3,
				Length = 7,
				Name = "slow_nod",
			},
			{
				Speed = 0.3,
				Length = 6,
				Name = "slow_head_dip",
			},
			{
				Speed = 0.35,
				Length = 7,
				Name = "slow_arm_reach",
			},
			{
				Speed = 0.3,
				Length = 7,
				Name = "slow_head_roll",
			},
			{
				Speed = 0.25,
				Length = 8,
				Name = "drowsy_lean",
			},
		},
		Walk = {
			Speed = 0.4,
			Name = "walk"
		},
		Run = {
			{
				Speed = 0.6,
				Name = "run"
			},
		},
		Jump = {
			Speed = 0.5,
			Name = "jump",

			Middle = 0.5,
			Grounded = 0.7
		},
	}
}

DPets.List["swan"] = {
	Model = "models/kaesar/pets/swan/swan.mdl",
	Category = "Pet Animals",

	FollowSpeed = 1,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,
	RandomGround = {
		Fly = {
			Offset = Vector(50, 25, 50),
			FollowSpeed = 3,
		},
		Grounded = {
			Offset = Vector(50, 25),
			FollowSpeed = 1,
		},
	},

	Funny = {
		DPets.Funny.Spinning,
	},

	Sequences = {
		Idle = {
			{
				Speed = 0.7,
				Length = 5,
				Name = "idle",
			},
			{
				Speed = 0.7,
				Length = 6,
				Name = "idle_scurve",
			},
			{
				Speed = 0.6,
				Length = 6,
				Name = "idle_neckbow",
			},
			{
				Speed = 0.6,
				Length = 5,
				Name = "preen",
			},
			{
				Speed = 0.7,
				Length = 4,
				Name = "wing_stretch",
			},
			{
				Speed = 0.9,
				Length = 4,
				Name = "wing_settle",
			},
			{
				Speed = 0.8,
				Length = 5,
				Name = "idle_tailfan",
			},
			{
				Speed = 0.45,
				Length = 6,
				Name = "dabble",
			},
			{
				Speed = 0.9,
				Length = 3.5,
				Name = "headshake",
			},
			{
				Speed = 0.9,
				Length = 4,
				Name = "wingflutter",
			},
			{
				Speed = 0.4,
				Length = 7,
				Name = "neckraise",
			},
		},
		Walk = {
			Speed = 1,
			Name = "walk"
		},
		Run = {
			{
				Speed = 1.3,
				Name = "run"
			},
		},
		Jump = {
			Speed = 1,
			Name = "jump",

			Middle = 0.5,
			Grounded = 0.7
		},
		Fly = {
			Speed = 1.2,
			Name = "fly",
		},
	}
}

DPets.List["tapir"] = {
	Model = "models/kaesar/pets/tapir/tapir.mdl",
	Category = "Pet Animals",

	FollowSpeed = 0.9,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,

	Funny = {
		DPets.Funny.RunningAround,
	},

	Sequences = {
		Idle = {
			{
				Speed = 0.7,
				Length = 5,
				Name = "idle",
			},
			{
				Speed = 0.5,
				Length = 6,
				Name = "idle_breathe",
			},
			{
				Speed = 0.6,
				Length = 6,
				Name = "idle_browse",
			},
			{
				Speed = 0.6,
				Length = 7,
				Name = "graze",
			},
			{
				Speed = 0.7,
				Length = 4,
				Name = "idle_sniff",
			},
			{
				Speed = 1.1,
				Length = 3,
				Name = "idle_snort",
			},
			{
				Speed = 1.2,
				Length = 3,
				Name = "ear_flick",
			},
			{
				Speed = 1.2,
				Length = 3,
				Name = "shake",
			},
			{
				Speed = 0.8,
				Length = 5,
				Name = "snout_reach",
			},
			{
				Speed = 1,
				Length = 4,
				Name = "hind_scratch",
			},
			{
				Speed = 0.5,
				Length = 6,
				Name = "head_rub",
			},
			{
				Speed = 0.7,
				Length = 6,
				Name = "chew_bob",
			},
		},
		Walk = {
			Speed = 0.9,
			Name = "walk"
		},
		Run = {
			{
				Speed = 1.3,
				Name = "run"
			},
		},
		Jump = {
			Speed = 1,
			Name = "jump",

			Middle = 0.5,
			Grounded = 0.7
		},
	}
}

DPets.List["monkey"] = {
	Model = "models/kaesar/pets/monkey/monkey.mdl",
	Category = "Pet Animals",

	FollowSpeed = 1,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,

	Funny = {
		DPets.Funny.Jumping,
		DPets.Funny.Spinning,
		DPets.Funny.RunningAround,
	},

	Sequences = {
		Idle = {
			{
				Speed = 1,
				Length = 5,
				Name = "idle",
			},
			{
				Speed = 0.8,
				Length = 6,
				Name = "idle_breathe",
			},
			{
				Speed = 0.9,
				Length = 6,
				Name = "idle_look",
			},
			{
				Speed = 1.6,
				Length = 3,
				Name = "idle_excited",
			},
			{
				Speed = 1,
				Length = 4,
				Name = "idle_groom",
			},
			{
				Speed = 1.1,
				Length = 4,
				Name = "idle_scratch",
			},
			{
				Speed = 0.8,
				Length = 6,
				Name = "idle_tailswing",
			},
			{
				Speed = 1,
				Length = 5,
				Name = "idle_curious",
			},
			{
				Speed = 1,
				Length = 5,
				Name = "headscratch",
			},
			{
				Speed = 0.9,
				Length = 6,
				Name = "tailcurl",
			},
			{
				Speed = 1.1,
				Length = 4,
				Name = "lookaround",
			},
			{
				Speed = 1.5,
				Length = 3,
				Name = "hopexcite",
			},
		},
		Walk = {
			Speed = 2,
			Name = "walk"
		},
		Run = {
			{
				Speed = 2,
				Name = "run"
			},
		},
		Jump = {
			Speed = 2,
			Name = "jump",

			Middle = 0.5,
			Grounded = 0.7
		},
	}
}

DPets.List["hedgehog"] = {
	Model = "models/kaesar/pets/hedgehog/hedgehog.mdl",
	Category = "Pet Animals",

	FollowSpeed = 1,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,

	Funny = {
		DPets.Funny.Jumping,
		DPets.Funny.Spinning,
		DPets.Funny.RunningAround,
	},

	Sequences = {

		Idle = {

			{
				Speed = .2,
				Length = 7,
				Name = "idle",
			}
		},
		Walk = {
			Speed = 2,
			Name = "walk"
		},
		Run = {
			{
				Speed = 2,
				Name = "run"
			}
		},
		Jump = {
			Speed = 2,
			Name = "jump",

			Middle = .5,
			Grounded = .7
		},
	}
}
DPets.List["octopus"] = {
	Model = "models/kaesar/pets/octopus/octopus.mdl",
	Category = "Pet Animals",

	FollowSpeed = 1,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,

	Funny = {
		DPets.Funny.Jumping,
		DPets.Funny.Spinning,
		DPets.Funny.RunningAround,
	},

	Sequences = {

		Idle = {

			{
				Speed = .2,
				Length = 7,
				Name = "idle",
			}
		},
		Walk = {
			Speed = 2,
			Name = "walk"
		},
		Run = {
			{
				Speed = 2,
				Name = "run"
			}
		},
		Jump = {
			Speed = 2,
			Name = "jump",

			Middle = .5,
			Grounded = .7
		}
	}
}
DPets.List["panda"] = {
	Model = "models/kaesar/pets/panda/panda.mdl",
	Category = "Pet Animals",

	FollowSpeed = 1,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,

	Funny = {
		DPets.Funny.Jumping,
		DPets.Funny.Spinning,
		DPets.Funny.RunningAround,
	},

	Sequences = {

		Idle = {

			{
				Speed = .2,
				Length = 7,
				Name = "idle",
			}
		},
		Walk = {
			Speed = 2,
			Name = "walk"
		},
		Run = {
			{
				Speed = 2,
				Name = "run"
			}
		},
		Jump = {
			Speed = 2,
			Name = "jump",

			Middle = .5,
			Grounded = .7
		},
	}
}
DPets.List["raccoon"] = {
	Model = "models/kaesar/pets/raccoon/raccoon.mdl",
	Category = "Pet Animals",

	FollowSpeed = 1,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,

	Funny = {
		DPets.Funny.Jumping,
		DPets.Funny.Spinning,
		DPets.Funny.RunningAround,
	},

	Sequences = {

		Idle = {

			{
				Speed = .2,
				Length = 7,
				Name = "idle",
			}
		},
		Walk = {
			Speed = 2,
			Name = "walk"
		},
		Run = {
			{
				Speed = 2,
				Name = "run"
			}
		},
		Jump = {
			Speed = 2,
			Name = "jump",

			Middle = .5,
			Grounded = .7
		},
	}
}
DPets.List["squirrel"] = {
	Model = "models/kaesar/pets/squirrel/squirrel.mdl",
	Category = "Pet Animals",

	FollowSpeed = 1,
	Offset = Vector(50, 25),
	FollowRotation = true,
	GroundCheck = true,

	Funny = {
		DPets.Funny.Jumping,
		DPets.Funny.Spinning,
		DPets.Funny.RunningAround,
	},

	Sequences = {

		Idle = {

			{
				Speed = .2,
				Length = 7,
				Name = "idle",
			}
		},
		Walk = {
			Speed = 2,
			Name = "walk"
		},
		Run = {
			{
				Speed = 2,
				Name = "run"
			}
		},
		Jump = {
			Speed = 2,
			Name = "jump",

			Middle = .5,
			Grounded = .7
		},
	}
}

local function RegisterSpookyPet(key, settings)
    local idle = {
        { Name = "idle", Rate = 1, Length = 5 },
        { Name = "idle_look", Rate = 1, Loop = false },
        { Name = "idle_play", Rate = 1, Loop = false },
        { Name = "happy", Rate = 1, Loop = false },
        { Name = "sleep", Rate = 0.85, Loop = false },
    }
    local sequences = {
        Idle = idle,
        Walk = { Name = "walk", Rate = 1 },
        Run = { Name = "run", Rate = 1.15 },
        Jump = { Name = "jump", Rate = 1, Middle = 0.5, Grounded = 0.7 },
    }
    local hover = settings.Hover or false
    local pet = {
        Model = settings.Model or ("models/kaesar/pets/halloween2026/" .. key .. "/" .. key .. ".mdl"),
        Category = "Spooky Pets",
        FollowSpeed = settings.Speed or 1,
        Offset = Vector(50, 25, hover and (settings.Height or 25) or 0),
        FollowRotation = true,
        GroundCheck = not hover,
        AlwaysFlying = hover,
        IdleDelay = 1.5,
        Sequences = sequences,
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

RegisterSpookyPet("bat", { Hover = true, Height = 35, Speed = 1.2 })
RegisterSpookyPet("blackcat", { Hover = true, Height = 15, Speed = 1.1 })
RegisterSpookyPet("blackwidow", { Speed = 1.1 })
RegisterSpookyPet("dragon", { Flight = true })
RegisterSpookyPet("eyebat", { Hover = true, Height = 35, Speed = 1.2 })
RegisterSpookyPet("ghost", { Hover = true, Height = 25 })
RegisterSpookyPet("pumpkin", {})
RegisterSpookyPet("reaper", { Hover = true, Height = 20 })
RegisterSpookyPet("skeleton_raccoon", { Speed = 1.1 })
RegisterSpookyPet("cauldron", { Hover = true, Height = 15, Speed = 0.9 })
RegisterSpookyPet("slime", { Speed = 0.9 })
RegisterSpookyPet("hauntedlantern", {
    Model = "models/kaesar/pets/halloween2026_r2/hauntedlantern/hauntedlantern.mdl",
    Hover = true,
    Height = 35,
    Speed = 1.1,
})
RegisterSpookyPet("mimicchest", {
    Model = "models/kaesar/pets/halloween2026_r2/mimicchest/mimicchest.mdl",
    Speed = 0.9,
})
RegisterSpookyPet("candycornimp", {
    Model = "models/kaesar/pets/halloween2026_r2/candycornimp/candycornimp.mdl",
    Speed = 1.1,
})
RegisterSpookyPet("coffincrawler", {
    Model = "models/kaesar/pets/halloween2026_r2/coffincrawler/coffincrawler.mdl",
    Speed = 0.9,
})
RegisterSpookyPet("voodoodoll", {
    Model = "models/kaesar/pets/halloween2026_r2/voodoodoll/voodoodoll.mdl",
})
RegisterSpookyPet("soulwisp", {
    Model = "models/kaesar/pets/halloween2026_r2/soulwisp/soulwisp.mdl",
    Hover = true,
    Height = 40,
    Speed = 1.3,
})

local hauntedModelPath = "models/mutiny/pets/halloween_v2/%s/%s.mdl"

local function RegisterHauntedPet(key, settings)
    local model = string.format(hauntedModelPath, key, key)
    if not file.Exists(model, "GAME") then return end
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
RegisterHauntedPet("mummycat", { Speed = 1.1, Signature = { "unravel" } })
RegisterHauntedPet("cursedteddy", { Speed = 0.95, Signature = { "head_tilt" } })
RegisterHauntedPet("lanternspider", { Speed = 1.15, Signature = { "flare" } })
RegisterHauntedPet("frankenbunny", { Speed = 1.1, Signature = { "zap" } })
RegisterHauntedPet("candygolem", { Speed = 0.95, Signature = { "spill" } })
RegisterHauntedPet("nightmarepony", { Speed = 1.2, Signature = { "rear" } })
RegisterHauntedPet("gargoyle", { Flight = true, Signature = { "wings_unfurl" } })
RegisterHauntedPet("wispswarm", { Hover = true, Height = 38, Speed = 1.3, Signature = { "scatter" } })
RegisterHauntedPet("plaguecrow", { Flight = true, Speed = 1.2, Signature = { "caw" } })
RegisterHauntedPet("bonebowl", { Hover = true, Height = 30, Speed = 1.05, Signature = { "bubble" } })
RegisterHauntedPet("bansheekitten", { Hover = true, Height = 28, Speed = 1.15, Signature = { "wail" } })
end)

