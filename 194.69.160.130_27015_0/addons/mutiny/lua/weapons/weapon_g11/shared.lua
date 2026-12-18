-- oink.industries
-- lua source: addons/mutiny/lua/weapons/weapon_g11/shared.lua
if (SERVER) then
	sound.Add({
		name =		"Weapon_G11.Clipout",
		channel =	CHAN_ITEM,
		volume = 	1.0,
		sound =		"weapons/hk_g11/clipout.wav"
	})
	sound.Add({
		name =		"Weapon_G11.Clipin",
		channel =	CHAN_ITEM,
		volume = 	1.0,
		sound =		"weapons/hk_g11/clipin.wav"
	})
	sound.Add({
		name =		"Weapon_G11.Draw",
		channel =	CHAN_ITEM,
		volume = 	1.0,
		sound =		"weapons/hk_g11/draw.wav"
	})
	sound.Add({
		name =		"Weapon_G111.Tap",
		channel =	CHAN_ITEM,
		volume = 	1.0,
		sound =		"weapons/hk_g11/tap.wav"
	})
	util.PrecacheSound("Weapon_G11.Clipout")
	util.PrecacheSound("Weapon_G11.Clipin")
	util.PrecacheSound("Weapon_G11.Draw")
	util.PrecacheSound("Weapon_G11.Tap")
	end
	SWEP.PrintName = "H&K G11 K2"
	SWEP.Author = "Karltroid51"
	SWEP.Contact = ""
	SWEP.Purpose = "The H&K G11 is a non-production prototype assault rifle developed from the late 1960s all the way to the 1980s. This model is the G11 K2, with an integrated optical sight and a modified metal frame. Loads a 50-round 4.73x33mm caseless ammunition box magazine."
	SWEP.Instructions = "Hold left click to fire, and press right click to sight in. Press your use key and your primary fire key to switch firemodes."

	SWEP.Category = "Other"

	SWEP.Spawnable= true
	SWEP.AdminSpawnable= true
	SWEP.AdminOnly = false

	SWEP.HoldType = "ar2"
	SWEP.ViewModelFOV = 75
	SWEP.ViewModelFlip = true
	SWEP.UseHands = true
	SWEP.ViewModel = "models/weapons/v_rif_g11.mdl"
	SWEP.WorldModel = "models/weapons/w_snip_g11.mdl"

	SWEP.CSMuzzleFlashes = true

	SWEP.AutoSwitchTo = false
	SWEP.AutoSwitchFrom = false

	SWEP.Slot = 2
	SWEP.SlotPos = 1

	SWEP.UseHands = true

	SWEP.FiresUnderwater = false

	SWEP.DrawCrosshair = true

	SWEP.DrawAmmo = true

	SWEP.ReloadSound = ""

	SWEP.Base = "weapon_base"

	SWEP.Primary.Round = ("")
	SWEP.Sounds = {Sound("weapons/hk_g11/galil-1.wav")}
	SWEP.Primary.Damage = 30
	SWEP.Primary.TakeAmmo = 1
	SWEP.Primary.ClipSize = 50
	SWEP.Primary.Ammo = "ar2"
	SWEP.Primary.DefaultClip = 50
	SWEP.Primary.Spread = 0.016
	SWEP.Primary.NumberofShots = 1
	SWEP.Primary.Automatic = true
	SWEP.Primary.Recoil = 1
	SWEP.Primary.Delay = 0.1
	SWEP.Primary.Force = 1
	SWEP.Primary.RPM = 460
	SWEP.Primary.KickUp = 0
	SWEP.Primary.KickDown = 460
	SWEP.Primary.KickHorizontal = 460

	SWEP.Secondary.ClipSize = 0
	SWEP.Secondary.DefaultClip = 0
	SWEP.Secondary.Automatic = false
	SWEP.Secondary.Ammo = ""
	SWEP.Secondary.RPM = 2100

	SWEP.ZoomFOV = 45
	SWEP.ZoomDelay = 0.1

	SWEP.FireMode = 0
	SWEP.NextSwitch = 0

	function SWEP:Initialize()
	self:SetWeaponHoldType( self.HoldType )
	end

	function SWEP:Holster( weapon )
		if ( CLIENT ) then return end
		self:StopIdle()
		return true
	end

	function SWEP:DrawWorldModel()
		local hand, offset, rotate
		if not IsValid(self.Owner) then
			self:DrawModel()
			return
		end
		hand = self.Owner:GetAttachment(self.Owner:LookupAttachment("anim_attachment_rh"))
		if not hand then
			self:DrawModel()
			return
		end
		offset = hand.Ang:Right() * 1 + hand.Ang:Forward() * -2.4 + hand.Ang:Up() * -1.5
		hand.Ang:RotateAroundAxis(hand.Ang:Right(), 10)
		hand.Ang:RotateAroundAxis(hand.Ang:Forward(), 10)
		hand.Ang:RotateAroundAxis(hand.Ang:Up(), 0)
		self:SetRenderOrigin(hand.Pos + offset)
		self:SetRenderAngles(hand.Ang)
		self:DrawModel()
		if (CLIENT) then
			self:SetModelScale(1,1,1)
		end
	end

	function SWEP:Deploy()
		self:SendWeaponAnim(ACT_VM_DRAW)
		self:SetNextPrimaryFire( CurTime() + self:SequenceDuration())
		self:SetNextSecondaryFire( CurTime() + self:SequenceDuration())
		self:NextThink( CurTime() + self:SequenceDuration() )
		self:Idle()
	end

	function SWEP:PrimaryAttack()
	if (self.Owner:KeyDown(IN_USE)) then
	self:SwitchModes()
	self.NextSwitch = CurTime() + 0.5
	return
	end
	if self:Clip1() <= 0 then
	self.Weapon:EmitSound("weapons/ar2/ar2_empty.wav")
	self.Weapon:SendWeaponAnim(ACT_VM_DRYFIRE)
	self.Primary.Automatic = false
	return
	end

		if ( !self:CanPrimaryAttack() ) then return end
		if ( self:Clip1() < 3 && self:Ammo1() > 0 && self.FireMode == 1 ) then
			self:Reload()
			return
		end

		if (self.FireMode == 0 || self:Clip1() < 3 ) then
			self:ShootBullet( self.Primary.Damage, 1, self.Primary.Spread )
			self:EmitSound( Sound("weapons/hk_g11/galil-1.wav") )
			self.Weapon:SetNextPrimaryFire(CurTime()+1/(self.Primary.RPM/60))
			self.Owner:ViewPunch( Angle( math.Rand(-0.3,-0.3) * self.Primary.Recoil, math.Rand(-0.3,0.3) *self.Primary.Recoil, math.Rand(-0.1,0.1) ) )
			self:TakePrimaryAmmo( 1 )
		  else
			self:ShootBullet( self.Primary.Damage - 3, 1, 0.01 )
			timer.Create("FireBurstShot1" .. tostring(self.Owner),0.08,1, function() BurstFire(self,self.Primary.Damage - 3,1,0.01) end)
			timer.Create("FireBurstShot2" .. tostring(self.Owner),0.16,1, function() BurstFire(self,self.Primary.Damage - 3,1,0.01) end)
			self.Weapon:SetNextPrimaryFire(CurTime()+0.4)
			self:EmitSound( Sound("weapons/hk_g11/galil-burst.wav") )
			self.Owner:ViewPunch( Angle( math.Rand(-0.3,-0.3) * self.Primary.Recoil, math.Rand(-0.3,0.3) *self.Primary.Recoil, math.Rand(-0.1,0.1) ) )
			self:TakePrimaryAmmo( 1 )
		   end
	end

	function BurstFire( self, damage, number, accuracy)
	if self:Clip1() <= 0 then
	self.Weapon:EmitSound("weapons/ar2/ar2_empty.wav")
	self.Weapon:SendWeaponAnim(ACT_VM_DRYFIRE)
	self.Primary.Automatic = false
	return
	end
		if ( !self:CanPrimaryAttack() ) then return end
		self:ShootBullet( damage, number, accuracy )
		self:TakePrimaryAmmo( 1 )
	end

	function SWEP:SwitchModes()
		if(self.NextSwitch > CurTime()) then return end
		if(self.FireMode == 0) then
			self:EmitSound("weapons/smg1/switch_burst.wav")
			self.FireMode = 1
			self.Owner:ChatPrint(MutinyChat.Format("Weapons", "Switched to Burst-Fire"))
		else
			self:EmitSound("weapons/smg1/switch_single.wav")
			self.FireMode = 0
			self.Owner:ChatPrint(MutinyChat.Format("Weapons", "Switched to Full-Auto"))
		end
	end

	function SWEP:SecondaryAttack()
		 if !self.Zoomed then
			self.Zoomed = true
			if SERVER then
				self.Weapon:EmitSound("weapons/sniper/sniper_zoomin.wav")
				self.Owner:SetFOV( self.ZoomFOV, self.ZoomDelay )
			end
		else
			self.Zoomed = false
			if SERVER then
				self.Weapon:EmitSound("weapons/sniper/sniper_zoomout.wav")
				self.Owner:SetFOV( 0, self.ZoomDelay )
			end
		end
	end

	function SWEP:FireAnimationEvent( pos, ang, event, options )
		if ( event == 6001 ) then return true end
		if ( !self.CSMuzzleFlashes ) then return end

		if ( event == 5001 or event == 5011 or event == 5021 or event == 5031 ) then
			local data = EffectData()
			data:SetFlags( 0 )
			data:SetEntity( self.Owner:GetViewModel() )
			data:SetAttachment( math.floor( ( event - 4991 ) / 10 ) )
			data:SetScale( 1 )
			if ( self.CSMuzzleX ) then
				util.Effect( "CS_MuzzleFlash_X", data )
			else
				util.Effect( "CS_MuzzleFlash", data )
			end
			return true
		end
	end

	function SWEP:Reload()
	if (self.FireMode == 1) then
	self.Primary.Automatic = true
	else
	self.Primary.Automatic = true
	end
	if self:DefaultReload( ACT_VM_RELOAD ) then
	self:Idle()
	end
	if self:Clip1() >= self.Primary.ClipSize then return end
	self.Weapon:DefaultReload(ACT_VM_RELOAD)
	if self.Zoomed == true then
	timer.Simple(self:SequenceDuration(),function() self.Weapon:EmitSound("weapons/sniper/sniper_zoomout.wav")end)
	self.Owner:SetFOV( 0, self.ZoomDelay )
	self.Zoomed = false
	timer.Simple(self:SequenceDuration(),function() self.Owner:SetFOV( self.ZoomFOV, self.ZoomDelay )end)
	timer.Simple(self:SequenceDuration(),function() self.Weapon:EmitSound("weapons/sniper/sniper_zoomin.wav")end)
	self.Zoomed = true
	end
			if (self.Weapon:Clip1() < self.Primary.ClipSize) and (self.Owner:GetAmmoCount(self.Primary.Ammo) > 0) then
			if not (CLIENT) then
				self.Owner:DrawViewModel(true)
			end
		end
	end

	function SWEP:Idle()
		if ( CLIENT || !IsValid( self.Owner ) ) then return end
		timer.Create( "weapon_idle" .. self:EntIndex(), self:SequenceDuration() - 0.2, 1, function()
			if ( !IsValid( self ) ) then return end
			self:DoIdle()
		end )
	end

	function SWEP:DoIdleAnimation()
		self:SendWeaponAnim( ACT_VM_IDLE )
	end

	function SWEP:DoIdle()
		self:DoIdleAnimation()

		timer.Adjust( "weapon_idle" .. self:EntIndex(), self:SequenceDuration(), 0, function()
			if ( !IsValid( self ) ) then timer.Destroy( "weapon_idle" .. self:EntIndex() ) return end

			self:DoIdleAnimation()
		end )
	end

	function SWEP:StopIdle()
		timer.Destroy( "weapon_idle" .. self:EntIndex() )
	end

	function SWEP:Think()
	if ( self.Owner:KeyReleased( IN_ATTACK ) || ( !self.Owner:KeyDown( IN_ATTACK ) && self.Sound ) ) then
			self:Idle()
		end
	end
