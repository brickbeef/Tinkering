// Mission objective actors, tactical flare, and fallback-only spitter helpers.
// Spitter gating is applied directly on GenestealerBase instances (never subclassing
// Genestealer1/2, because GenestealerBase.SpawnGibs() derives gib class names from
// GetClassName()).

class SpaceHulkExtractBeacon : Actor
{
	bool cycling;

	Default
	{
		Radius 20;
		Height 72;
		+NOBLOCKMAP
		+NOGRAVITY
		+BRIGHT
		+FORCEXYBILLBOARD
		RenderStyle "Add";
		Alpha 0.95;
		Scale 0.85;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		cycling = false;
		A_AttachLight("extract", DynamicLight.PointLight, 0xFFD24A, 144, 112, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 48));
	}

	override void Tick()
	{
		Super.Tick();
		if (isFrozen())
		{
			return;
		}
		int pulse = cycling ? (136 + ((level.time * 2) % 48)) : (112 + ((level.time / 3) % 28));
		int col = cycling ? 0x66FF88 : 0xFFD24A;
		A_AttachLight("extract", DynamicLight.PointLight, col, pulse, 96, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 48));
		if ((level.time % 3) == 0)
		{
			A_SpawnParticle(col, SPF_FULLBRIGHT | SPF_RELATIVE, 20, 8, frandom(0, 360), frandom(-10, 10), frandom(-10, 10), 48, frandom(-1.2, 1.2), frandom(-1.2, 1.2), frandom(1.4, 3.0), 0, 0, -0.04, 1.0, -1);
		}
	}

	States
	{
		Spawn:
			TRED A 4 Bright;
			TRED B 4 Bright;
			TRED C 4 Bright;
			TRED D 4 Bright;
			Loop;
	}
}

class SpaceHulkBroodNest : Actor
{
	int nextSpawnTic;

	Default
	{
		Tag "Genestealer Brood Nest";
		Health 450;
		Radius 26;
		Height 56;
		Mass 99999;
		+SOLID
		+SHOOTABLE
		+NOBLOOD
		+DONTTHRUST
		+NORADIUSDMG
		Scale 1.25;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		nextSpawnTic = level.time + random(280, 490);
		A_AttachLight("nestglow", DynamicLight.PointLight, 0xA832D6, 132, 96, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 30));
	}

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		int dealt = Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
		if (dealt > 0 && health > 0)
		{
			for (int i = 0; i < 6; i++)
			{
				A_SpawnParticle(0xC044FF, SPF_FULLBRIGHT, 16, 7, frandom(0, 360), frandom(-14, 14), frandom(-14, 14), frandom(12, 44), frandom(-3, 3), frandom(-3, 3), frandom(1, 4), 0, 0, -0.18, 1.0, -1);
			}
		}
		return dealt;
	}

	override void Die(Actor source, Actor inflictor, int dmgflags, Name MeansOfDeath)
	{
		A_RemoveLight("nestglow");
		A_StartSound("genestealer/die", CHAN_BODY, CHANF_DEFAULT, 1.0, ATTN_NORM, 0.72);
		A_StartSound("hulk/xenos/eggpop", CHAN_BODY, CHANF_DEFAULT, 0.95, ATTN_NORM, 0.92);
		A_StartSound("hulk/gore/splat", CHAN_AUTO, CHANF_DEFAULT, 0.78, ATTN_NORM, 0.95);
		A_StartSound("hulk/xenos/screech", CHAN_VOICE, CHANF_DEFAULT, 0.90, ATTN_NORM, 0.85);
		for (int i = 0; i < 28; i++)
		{
			A_SpawnParticle(0xD455FF, SPF_FULLBRIGHT, 28, 10, frandom(0, 360), frandom(-20, 20), frandom(-20, 20), frandom(8, 48), frandom(-6, 6), frandom(-6, 6), frandom(2, 7), 0, 0, -0.22, 1.0, -1);
		}
		Super.Die(source, inflictor, dmgflags, MeansOfDeath);
	}

	override void Tick()
	{
		Super.Tick();
		if (isFrozen() || health <= 0)
		{
			return;
		}
		int pulse = 112 + int(24.0 * sin(level.time * 6.0));
		A_AttachLight("nestglow", DynamicLight.PointLight, 0xA832D6, pulse, 84, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 30));
		if ((level.time % 5) == 0)
		{
			A_SpawnParticle(0x9A28C8, SPF_FULLBRIGHT, 22, 6, frandom(0, 360), frandom(-16, 16), frandom(-16, 16), frandom(16, 42), frandom(-0.6, 0.6), frandom(-0.6, 0.6), frandom(0.6, 1.6), 0, 0, 0.0, 0.85, -1);
		}
	}

	States
	{
		Spawn:
			TBLU A 6 Bright;
			TBLU B 6 Bright;
			TBLU C 6 Bright;
			TBLU D 6 Bright;
			Loop;
		Death:
			TNT1 A 1;
			Stop;
	}
}

class SpaceHulkRelic : Actor
{
	bool collected;

	Default
	{
		Tag "Gene-Seed Relic";
		Radius 18;
		Height 44;
		+NOBLOCKMAP
		+NOGRAVITY
		+BRIGHT
		+FORCEXYBILLBOARD
		Scale 0.9;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		collected = false;
		A_AttachLight("relicglow", DynamicLight.PointLight, 0x55E8FF, 124, 96, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 28));
	}

	override void Tick()
	{
		Super.Tick();
		if (isFrozen() || collected)
		{
			return;
		}
		int pulse = 108 + int(20.0 * sin(level.time * 5.0));
		A_AttachLight("relicglow", DynamicLight.PointLight, 0x55E8FF, pulse, 92, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 28));
		if ((level.time % 4) == 0)
		{
			A_SpawnParticle(0x70F0FF, SPF_FULLBRIGHT, 18, 6, frandom(0, 360), frandom(-10, 10), frandom(-10, 10), frandom(16, 36), frandom(-0.5, 0.5), frandom(-0.5, 0.5), frandom(0.8, 1.8), 0, 0, 0.0, 0.9, -1);
		}
	}

	States
	{
		Spawn:
			TGRN A 5 Bright;
			TGRN B 5 Bright;
			TGRN C 5 Bright;
			TGRN D 5 Bright;
			Loop;
	}
}

class SpaceHulkHoldoutNode : Actor
{
	Default
	{
		Tag "Vox-Relay Holdout Beacon";
		Radius 20;
		Height 64;
		+NOBLOCKMAP
		+NOGRAVITY
		+BRIGHT
		+FORCEXYBILLBOARD
		Scale 0.9;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight("holdglow", DynamicLight.PointLight, 0x4CA6FF, 140, 104, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 44));
	}

	override void Tick()
	{
		Super.Tick();
		if (isFrozen())
		{
			return;
		}
		int pulse = 124 + int(24.0 * sin(level.time * 7.0));
		A_AttachLight("holdglow", DynamicLight.PointLight, 0x4CA6FF, pulse, 96, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 44));
	}

	States
	{
		Spawn:
			TBLU A 4 Bright;
			TBLU B 4 Bright;
			TBLU C 4 Bright;
			TBLU D 4 Bright;
			Loop;
	}
}

class SpaceHulkTacticalFlare : Actor
{
	int lifeLeft;

	Default
	{
		Radius 6;
		Height 8;
		Speed 18;
		Mass 20;
		Gravity 0.65;
		BounceType "Doom";
		BounceFactor 0.42;
		WallBounceFactor 0.45;
		BounceCount 5;
		+MISSILE
		+NOBLOCKMAP
		+DROPOFF
		+THRUACTORS
		+BRIGHT
		Scale 0.45;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		lifeLeft = 1400; // ~40 seconds of corridor illumination
		A_StartSound("hulk/tools/flare", CHAN_BODY, CHANF_DEFAULT, 0.75, ATTN_NORM);
		A_AttachLight("flarelight", DynamicLight.PointLight, 0xFF5A2A, 224, 192, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 10));
	}

	override void Tick()
	{
		Super.Tick();
		if (isFrozen())
		{
			return;
		}
		lifeLeft--;
		if (lifeLeft <= 0)
		{
			A_RemoveLight("flarelight");
			Destroy();
			return;
		}
		double fade = lifeLeft < 175 ? (double(lifeLeft) / 175.0) : 1.0;
		int rad = int((208 + random(-18, 22)) * fade);
		if (rad < 24) rad = 24;
		A_AttachLight("flarelight", DynamicLight.PointLight, 0xFF5A2A, rad, int(rad * 0.85), DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 10));
		if ((level.time % 2) == 0)
		{
			A_SpawnParticle(0xFF7733, SPF_FULLBRIGHT, 16, 5, frandom(0, 360), frandom(-3, 3), frandom(-3, 3), 8, frandom(-0.9, 0.9), frandom(-0.9, 0.9), frandom(1.0, 2.5), 0, 0, -0.04, 0.95 * fade, -1);
		}
		if ((level.time % 6) == 0)
		{
			A_SpawnParticle(0xB8A89A, 0, 28, 7, frandom(0, 360), frandom(-2, 2), frandom(-2, 2), 10, frandom(-0.4, 0.4), frandom(-0.4, 0.4), frandom(0.7, 1.4), 0, 0, 0.01, 0.35 * fade, -1);
		}
	}

	States
	{
		Spawn:
			BAL1 A 2 Bright;
			Loop;
		Death:
			BAL1 A 4 Bright
			{
				vel = (0, 0, 0);
				bMissile = false;
				bNoGravity = false;
			}
			Goto Burn;
		Burn:
			BAL1 A 4 Bright;
			Loop;
	}
}
