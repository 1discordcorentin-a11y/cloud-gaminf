-- oink.industries
-- lua source: lua/autorun/tera_arctic.lua
if SERVER then return end

timer.Simple(.1, function() -- So DPets table would be initialised 100% 
	DPets.List["arcticfox"] = {
			Model = "models/mutiny/arcticfox.mdl",
			Category = "Arctic Animals",

			FollowSpeed = 1, -- How fast it should follow the player? If your pet is flying, you'd need to increase that value since there is no more ground checking and pet would move much slower
			Offset = Vector(50, 25),
			FollowRotation = true, -- if true, then pet would rotate with player
			GroundCheck = true, -- if true, then pet would stay on the ground. In short, set this to false if your pet is flying, if your pet is walking - set to true

			Funny = { -- Idle tasks when player AFK for DPets.AFKtime seconds. They're some sort of a rare
				DPets.Funny.Jumping,
				DPets.Funny.Spinning,
				DPets.Funny.RunningAround,
			},

			Sequences = {
				-- Name = Name of the sequence
				-- Speed = How fast would be played that sequence
				-- NOTE: All these animations and fields MUST be filled (you can't remove Walk or Run or Jump, they must exist)

				Idle = {
					-- Here you can list all idle animations, which would be picked randomly
					-- 'Length' means for how long would be played that sequence, before choosing next random sequence
					-- BUT first animation must be always "idle", it would be played when player stops walking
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
						Name = "munch",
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

					Middle = .5, -- When player jumped, pet's animation would cycle to that value, then stop, before player would fall down 
					Grounded = .7 -- Animation would be played from middle to this, when pet starting to fall
				},
			}
		}

		
		
	DPets.List["walrus"] = {
			Model = "models/mutiny/walrus.mdl",
			Category = "Arctic Animals",

			FollowSpeed = 1, -- How fast it should follow the player? If your pet is flying, you'd need to increase that value since there is no more ground checking and pet would move much slower
			Offset = Vector(50, 25),
			FollowRotation = true, -- if true, then pet would rotate with player
			GroundCheck = true, -- if true, then pet would stay on the ground. In short, set this to false if your pet is flying, if your pet is walking - set to true

			Funny = { -- Idle tasks when player AFK for DPets.AFKtime seconds. They're some sort of a rare
				DPets.Funny.Jumping,
				DPets.Funny.Spinning,
				DPets.Funny.RunningAround,
			},

			Sequences = {
				-- Name = Name of the sequence
				-- Speed = How fast would be played that sequence
				-- NOTE: All these animations and fields MUST be filled (you can't remove Walk or Run or Jump, they must exist)

				Idle = {
					-- Here you can list all idle animations, which would be picked randomly
					-- 'Length' means for how long would be played that sequence, before choosing next random sequence
					-- BUT first animation must be always "idle", it would be played when player stops walking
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
						Name = "munch",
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

					Middle = .5, -- When player jumped, pet's animation would cycle to that value, then stop, before player would fall down 
					Grounded = .7 -- Animation would be played from middle to this, when pet starting to fall
				},
			}
		}

		
		
	DPets.List["lynx"] = {
			Model = "models/mutiny/lynx.mdl",
			Category = "Arctic Animals",

			FollowSpeed = 1, -- How fast it should follow the player? If your pet is flying, you'd need to increase that value since there is no more ground checking and pet would move much slower
			Offset = Vector(50, 25),
			FollowRotation = true, -- if true, then pet would rotate with player
			GroundCheck = true, -- if true, then pet would stay on the ground. In short, set this to false if your pet is flying, if your pet is walking - set to true

			Funny = { -- Idle tasks when player AFK for DPets.AFKtime seconds. They're some sort of a rare
				DPets.Funny.Jumping,
				DPets.Funny.Spinning,
				DPets.Funny.RunningAround,
			},

			Sequences = {
				-- Name = Name of the sequence
				-- Speed = How fast would be played that sequence
				-- NOTE: All these animations and fields MUST be filled (you can't remove Walk or Run or Jump, they must exist)

				Idle = {
					-- Here you can list all idle animations, which would be picked randomly
					-- 'Length' means for how long would be played that sequence, before choosing next random sequence
					-- BUT first animation must be always "idle", it would be played when player stops walking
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
						Name = "munch",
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

					Middle = .5, -- When player jumped, pet's animation would cycle to that value, then stop, before player would fall down 
					Grounded = .7 -- Animation would be played from middle to this, when pet starting to fall
				},
			}
		}

		
		
	DPets.List["moose"] = {
			Model = "models/mutiny/moose.mdl",
			Category = "Arctic Animals",

			FollowSpeed = 1, -- How fast it should follow the player? If your pet is flying, you'd need to increase that value since there is no more ground checking and pet would move much slower
			Offset = Vector(50, 25),
			FollowRotation = true, -- if true, then pet would rotate with player
			GroundCheck = true, -- if true, then pet would stay on the ground. In short, set this to false if your pet is flying, if your pet is walking - set to true

			Funny = { -- Idle tasks when player AFK for DPets.AFKtime seconds. They're some sort of a rare
				DPets.Funny.Jumping,
				DPets.Funny.Spinning,
				DPets.Funny.RunningAround,
			},

			Sequences = {
				-- Name = Name of the sequence
				-- Speed = How fast would be played that sequence
				-- NOTE: All these animations and fields MUST be filled (you can't remove Walk or Run or Jump, they must exist)

				Idle = {
					-- Here you can list all idle animations, which would be picked randomly
					-- 'Length' means for how long would be played that sequence, before choosing next random sequence
					-- BUT first animation must be always "idle", it would be played when player stops walking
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
						Name = "munch",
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

					Middle = .5, -- When player jumped, pet's animation would cycle to that value, then stop, before player would fall down 
					Grounded = .7 -- Animation would be played from middle to this, when pet starting to fall
				},
			}
		}

		
		
		
		
	DPets.List["polarbear"] = {
			Model = "models/mutiny/polarbear.mdl",
			Category = "Arctic Animals",

			FollowSpeed = 1, -- How fast it should follow the player? If your pet is flying, you'd need to increase that value since there is no more ground checking and pet would move much slower
			Offset = Vector(50, 25),
			FollowRotation = true, -- if true, then pet would rotate with player
			GroundCheck = true, -- if true, then pet would stay on the ground. In short, set this to false if your pet is flying, if your pet is walking - set to true

			Funny = { -- Idle tasks when player AFK for DPets.AFKtime seconds. They're some sort of a rare
				DPets.Funny.Jumping,
				DPets.Funny.Spinning,
				DPets.Funny.RunningAround,
			},

			Sequences = {
				-- Name = Name of the sequence
				-- Speed = How fast would be played that sequence
				-- NOTE: All these animations and fields MUST be filled (you can't remove Walk or Run or Jump, they must exist)

				Idle = {
					-- Here you can list all idle animations, which would be picked randomly
					-- 'Length' means for how long would be played that sequence, before choosing next random sequence
					-- BUT first animation must be always "idle", it would be played when player stops walking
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
						Name = "munch",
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

					Middle = .5, -- When player jumped, pet's animation would cycle to that value, then stop, before player would fall down 
					Grounded = .7 -- Animation would be played from middle to this, when pet starting to fall
				},
			}
		}
		
		
	DPets.List["puffin"] = {
			Model = "models/mutiny/puffin.mdl",
			Category = "Arctic Animals",

			FollowSpeed = 1, -- How fast it should follow the player? If your pet is flying, you'd need to increase that value since there is no more ground checking and pet would move much slower
			Offset = Vector(50, 25),
			FollowRotation = true, -- if true, then pet would rotate with player
			GroundCheck = true, -- if true, then pet would stay on the ground. In short, set this to false if your pet is flying, if your pet is walking - set to true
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

			Funny = { -- Idle tasks when player AFK for DPets.AFKtime seconds. They're some sort of a rare
				DPets.Funny.Jumping,
				DPets.Funny.Spinning,
				DPets.Funny.RunningAround,
			},

			Sequences = {
				-- Name = Name of the sequence
				-- Speed = How fast would be played that sequence
				-- NOTE: All these animations and fields MUST be filled (you can't remove Walk or Run or Jump, they must exist)

				Idle = {
					-- Here you can list all idle animations, which would be picked randomly
					-- 'Length' means for how long would be played that sequence, before choosing next random sequence
					-- BUT first animation must be always "idle", it would be played when player stops walking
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

					Middle = .5, -- When player jumped, pet's animation would cycle to that value, then stop, before player would fall down 
					Grounded = .7 -- Animation would be played from middle to this, when pet starting to fall
				},
				Fly = {
					Speed = 2,
					Name = "fly",
				},
			}
		}

		
		
	DPets.List["snowleopard"] = {
			Model = "models/mutiny/snowleopard.mdl",
			Category = "Arctic Animals",

			FollowSpeed = 1, -- How fast it should follow the player? If your pet is flying, you'd need to increase that value since there is no more ground checking and pet would move much slower
			Offset = Vector(50, 25),
			FollowRotation = true, -- if true, then pet would rotate with player
			GroundCheck = true, -- if true, then pet would stay on the ground. In short, set this to false if your pet is flying, if your pet is walking - set to true

			Funny = { -- Idle tasks when player AFK for DPets.AFKtime seconds. They're some sort of a rare
				DPets.Funny.Jumping,
				DPets.Funny.Spinning,
				DPets.Funny.RunningAround,
			},

			Sequences = {
				-- Name = Name of the sequence
				-- Speed = How fast would be played that sequence
				-- NOTE: All these animations and fields MUST be filled (you can't remove Walk or Run or Jump, they must exist)

				Idle = {
					-- Here you can list all idle animations, which would be picked randomly
					-- 'Length' means for how long would be played that sequence, before choosing next random sequence
					-- BUT first animation must be always "idle", it would be played when player stops walking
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
						Name = "munch",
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

					Middle = .5, -- When player jumped, pet's animation would cycle to that value, then stop, before player would fall down 
					Grounded = .7 -- Animation would be played from middle to this, when pet starting to fall
				},
			}
		}

		
	DPets.List["snowowl"] = {
			Model = "models/mutiny/snowowl.mdl",
			Category = "Arctic Animals",

			FollowSpeed = 1, -- How fast it should follow the player? If your pet is flying, you'd need to increase that value since there is no more ground checking and pet would move much slower
			Offset = Vector(50, 25),
			FollowRotation = true, -- if true, then pet would rotate with player
			GroundCheck = true, -- if true, then pet would stay on the ground. In short, set this to false if your pet is flying, if your pet is walking - set to true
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

			Funny = { -- Idle tasks when player AFK for DPets.AFKtime seconds. They're some sort of a rare
				DPets.Funny.Jumping,
				DPets.Funny.Spinning,
				DPets.Funny.RunningAround,
			},

			Sequences = {
				-- Name = Name of the sequence
				-- Speed = How fast would be played that sequence
				-- NOTE: All these animations and fields MUST be filled (you can't remove Walk or Run or Jump, they must exist)

				Idle = {
					-- Here you can list all idle animations, which would be picked randomly
					-- 'Length' means for how long would be played that sequence, before choosing next random sequence
					-- BUT first animation must be always "idle", it would be played when player stops walking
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

					Middle = .5, -- When player jumped, pet's animation would cycle to that value, then stop, before player would fall down 
					Grounded = .7 -- Animation would be played from middle to this, when pet starting to fall
				},
				Fly = {
					Speed = 2,
					Name = "fly",
				},
			}
		}
end)
