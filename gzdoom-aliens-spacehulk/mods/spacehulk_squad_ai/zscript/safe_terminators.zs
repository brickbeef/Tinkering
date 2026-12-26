// TerminatorBase in spacehulktest.pk3 can recurse infinitely between Spawn
// (nodelay) and See (0-tic) when Distance3D(player) > nearFriendlyDistance * 2
// and target is null/dead, because CharacterBase.FarFriendlyTargetSwitchChance
// defaults to 16/256 (93.75% chance CheckPlayerDistance returns false without
// setting target = player) and CheckPlayerDistance only checks pp.health < 0
// instead of <= 0. Setting farFriendlyTargetSwitchChance = 256 while alive and
// nearFriendlyDistance = 999999 while dead eliminates that native stack
// overflow on every Terminator without modifying spacehulktest.pk3.

class SpaceHulkSafeTerminator
{
	static play void Stabilize(Actor mate)
	{
		if (!mate || mate.bDestroyed || mate.health <= 0)
		{
			return;
		}
		PlayerPawn player = players[0].mo;
		bool playerAlive = (player && !player.bDestroyed && player.health > 0
			&& (!player.player || player.player.playerstate != PST_DEAD));

		CharacterBase cb = CharacterBase(mate);
		if (cb)
		{
			cb.farFriendlyTargetSwitchChance = 256.0;
			cb.nearFriendlyDistance = playerAlive ? 128.0 : 999999.0;
		}

		if (playerAlive && mate.Distance3D(player) > 200.0
			&& (!mate.target || mate.target.bDestroyed || mate.target.health <= 0))
		{
			mate.target = player;
		}
	}
}