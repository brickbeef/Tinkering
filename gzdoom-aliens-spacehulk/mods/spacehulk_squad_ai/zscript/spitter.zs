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
		Radius 16;
		Height 48;
		+NOBLOCKMAP
		+NOGRAVITY
		+BRIGHT
		RenderStyle "Add";
		Alpha 0.75;
	}

	States
	{
		Spawn:
			TNT1 A 8 Bright;
			Loop;
	}
}
