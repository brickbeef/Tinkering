// Spitter throttling is applied directly on Genestealer1/Genestealer2 instances
// in SpaceHulkSquadHandler.WorldThingSpawned (via MaxTargetRange/MeleeThreshold)
// rather than subclassing Genestealer1/2, because GenestealerBase.SpawnGibs()
// derives gib class names from GetClassName() and overriding Missile on a
// subclass caused native engine hangs.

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