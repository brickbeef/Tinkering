// TerminatorBase in spacehulktest.pk3 can jump See <-> Spawn in one tic when a
// combat target dies and Player 1 is farther than nearFriendlyDistance * 2.
// That native recursion overflowed on large Doom II / Obsidian maps after the
// squad left the first room. These subclasses keep a living target so the TC
// states never enter that loop. spacehulktest.pk3 itself is not modified.

class SpaceHulkSafeTerminator
{
	static play void Stabilize(Actor mate)
	{
		if (!mate || mate.bDestroyed || mate.health <= 0)
		{
			return;
		}
		if (!players[0].mo || players[0].mo.bDestroyed)
		{
			return;
		}
		PlayerPawn player = players[0].mo;
		if (player.health <= 0 || (player.player && player.player.playerstate == PST_DEAD))
		{
			return;
		}
		if (mate.Distance3D(player) > 256.0 && (!mate.target || mate.target.bDestroyed || mate.target.health <= 0))
		{
			mate.target = player;
		}
	}
}

class SpaceHulkSafeTerminator1 : Terminator1
{
	override void Tick()
	{
		SpaceHulkSafeTerminator.Stabilize(self);
		Super.Tick();
	}
}

class SpaceHulkSafeTerminator2 : Terminator2
{
	override void Tick()
	{
		SpaceHulkSafeTerminator.Stabilize(self);
		Super.Tick();
	}
}

class SpaceHulkSafeTerminator3 : Terminator3
{
	override void Tick()
	{
		SpaceHulkSafeTerminator.Stabilize(self);
		Super.Tick();
	}
}

class SpaceHulkSafeTerminator6 : Terminator6
{
	override void Tick()
	{
		SpaceHulkSafeTerminator.Stabilize(self);
		Super.Tick();
	}
}

class SpaceHulkSafeTerminator7 : Terminator7
{
	override void Tick()
	{
		SpaceHulkSafeTerminator.Stabilize(self);
		Super.Tick();
	}
}

class SpaceHulkSafeSergeant4 : TerminatorSergeant4
{
	override void Tick()
	{
		SpaceHulkSafeTerminator.Stabilize(self);
		Super.Tick();
	}
}
