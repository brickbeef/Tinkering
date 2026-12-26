// Space Hulk has no separate spitter class. Genestealer1 and Genestealer2
// both inherit GenestealerBase, whose Missile state calls SpitAttack().
// These melee variants keep the same sprites and map identity family, but
// send Missile into the existing melee chain.

class SpaceHulkMeleeGenestealer1 : Genestealer1
{
	States
	{
		Missile:
			TNT1 A 0;
			Goto Melee;
	}
}

class SpaceHulkMeleeGenestealer2 : Genestealer2
{
	States
	{
		Missile:
			TNT1 A 0;
			Goto Melee;
	}
}

class SpaceHulkExtractBeacon : Actor
{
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
		A_AttachLight("extract", DynamicLight.PointLight, 0xFFD24A, 128, 96, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 48));
	}

	override void Tick()
	{
		Super.Tick();
		if (isFrozen())
		{
			return;
		}
		A_AttachLight("extract", DynamicLight.PointLight, 0xFFD24A, 112 + ((level.time / 4) % 24), 80, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 48));
		if ((level.time % 3) == 0)
		{
			A_SpawnParticle(0xFFD24A, SPF_FULLBRIGHT | SPF_RELATIVE, 18, 8, frandom(0, 360), 0, 0, 56, frandom(-1.5, 1.5), frandom(-1.5, 1.5), frandom(1.2, 2.8), 0, 0, -0.05, 1.0, -1);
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
