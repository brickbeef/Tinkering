// Non-destructive squad AI for Space Hulk: Deathwing TC.
// Uses TerminatorBase subclasses from spacehulktest.pk3. Does not replace those classes.

class SpaceHulkSquadTrack : Object
{
	Actor mate;
	Vector3 lastPos;
	Vector3 holdPos;
	int stillTics;
	int lastDamageTic;
}

class SpaceHulkSquadHandler : EventHandler
{
	const ORDER_FOLLOW = 0;
	const ORDER_HOLD = 1;
	const ORDER_REGROUP = 2;

	const FOLLOW_DRIFT = 280.0;
	const CLOSE_THREAT = 320.0;
	const STRANDED_DIST = 1024.0;
	const STUCK_TICS = 140;
	const REGEN_DELAY = 315;
	const CHATTER_GAP = 140;
	const SCAN_INTERVAL = 8;

	int squadOrder;
	int regroupUntil;
	int lastChatterTic;
	int lastContactTic;
	int lastDownTic;
	bool deployedThisMap;
	bool spawnPending;
	Vector3 foundSpot;

	Array<SpaceHulkSquadTrack> tracked;

	override void WorldLoaded(WorldEvent e)
	{
		squadOrder = ORDER_FOLLOW;
		regroupUntil = 0;
		lastChatterTic = -1;
		lastContactTic = -1000;
		lastDownTic = -1000;
		deployedThisMap = false;
		spawnPending = true;
		tracked.Clear();
		TryDeploySquad();
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Name ~== "sh_squad_follow")
		{
			squadOrder = ORDER_FOLLOW;
			regroupUntil = 0;
			Bark("Squad: advancing. Stay in formation.");
		}
		else if (e.Name ~== "sh_squad_hold")
		{
			squadOrder = ORDER_HOLD;
			regroupUntil = 0;
			SnapshotHoldPositions();
			Bark("Squad: holding overwatch.");
		}
		else if (e.Name ~== "sh_squad_regroup")
		{
			squadOrder = ORDER_REGROUP;
			regroupUntil = level.time + 105;
			Bark("Squad: regrouping on my position.");
		}
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (!e.Thing)
		{
			return;
		}
		if (!IsSquadMate(e.Thing) && !(e.Thing is "PlayerPawn"))
		{
			return;
		}

		Actor source = e.DamageSource;
		if (source && IsFriendlyActor(source) && IsFriendlyActor(e.Thing) && source != e.Thing)
		{
			e.NewDamage = 0;
			return;
		}

		SpaceHulkSquadTrack rec = FindTracked(e.Thing);
		if (rec)
		{
			rec.lastDamageTic = level.time;
		}
	}

	override void WorldThingDied(WorldEvent e)
	{
		if (!e.Thing || !e.Thing.bIsMonster || e.Thing.bFriendly)
		{
			return;
		}
		if (level.time - lastDownTic < 70)
		{
			return;
		}
		Actor killer = e.Thing.target;
		if (e.DamageSource)
		{
			killer = e.DamageSource;
		}
		if (killer && (IsSquadMate(killer) || killer is "PlayerPawn"))
		{
			lastDownTic = level.time;
			Bark("Squad: target down.");
		}
	}

	override void WorldTick()
	{
		if (spawnPending)
		{
			TryDeploySquad();
		}

		PlayerPawn player = GetPlayer1();
		if (!player)
		{
			return;
		}

		if (squadOrder == ORDER_REGROUP && level.time >= regroupUntil)
		{
			squadOrder = ORDER_FOLLOW;
		}

		RefreshTracked();
		if (level.time % SCAN_INTERVAL == 0)
		{
			ScanClosestThreats(player);
		}

		for (int i = 0; i < tracked.Size(); i++)
		{
			SpaceHulkSquadTrack rec = tracked[i];
			if (!rec || !rec.mate || rec.mate.health <= 0)
			{
				continue;
			}
			UpdateMovement(rec, player);
			UpdateAntiStuck(rec, player);
			UpdateFriendlyFireGuard(rec.mate, player);
			UpdateRegen(rec);
		}
	}

	void TryDeploySquad()
	{
		PlayerPawn player = GetPlayer1();
		if (!player)
		{
			spawnPending = true;
			return;
		}

		int want = GetSquadSize();
		int have = CountFriendlyTerminators();
		int spawned = 0;
		int slot = have;
		while (have < want && slot < 8)
		{
			string cls = SquadClassForSlot(slot);
			slot++;
			Actor mate = SpawnNearPlayer(cls, player, have);
			if (!mate)
			{
				break;
			}
			mate.bFriendly = true;
			have++;
			spawned++;
		}

		spawnPending = false;
		if (!deployedThisMap && (spawned > 0 || have > 0))
		{
			deployedThisMap = true;
			if (spawned > 0)
			{
				Bark("Squad: Deathwing deployed.");
			}
		}
	}

	void RefreshTracked()
	{
		Array<Actor> live;
		ThinkerIterator it = ThinkerIterator.Create("TerminatorBase");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (IsSquadMate(a))
			{
				live.Push(a);
			}
		}

		Array<SpaceHulkSquadTrack> nextTracked;
		for (int i = 0; i < live.Size(); i++)
		{
			Actor mate = live[i];
			SpaceHulkSquadTrack old = FindTracked(mate);
			if (old)
			{
				nextTracked.Push(old);
			}
			else
			{
				SpaceHulkSquadTrack rec = new("SpaceHulkSquadTrack");
				rec.mate = mate;
				rec.lastPos = mate.pos;
				rec.holdPos = mate.pos;
				rec.stillTics = 0;
				rec.lastDamageTic = level.time;
				nextTracked.Push(rec);
			}
		}
		tracked.Move(nextTracked);
	}

	void UpdateMovement(SpaceHulkSquadTrack rec, PlayerPawn player)
	{
		Actor mate = rec.mate;
		bool combat = HasCombatTarget(mate);
		double dist = mate.Distance3D(player);

		if (squadOrder == ORDER_HOLD)
		{
			if (mate.target && mate.target is "PlayerPawn")
			{
				mate.target = null;
			}
			if (!combat)
			{
				double drift = (mate.pos.xy - rec.holdPos.xy).Length();
				if (drift > 48)
				{
					TryRelocate(mate, rec.holdPos, player, false);
				}
			}
			return;
		}

		if (squadOrder == ORDER_REGROUP)
		{
			if (combat && mate.target && mate.Distance3D(mate.target) > CLOSE_THREAT)
			{
				mate.target = player;
			}
			if (!HasCombatTarget(mate) || dist > 96)
			{
				if (!HasCloseThreat(mate, player))
				{
					mate.target = player;
					mate.SetStateLabel("See");
				}
			}
			return;
		}

		if (!combat && dist > FOLLOW_DRIFT)
		{
			mate.target = player;
			mate.SetStateLabel("See");
		}
	}

	void UpdateAntiStuck(SpaceHulkSquadTrack rec, PlayerPawn player)
	{
		Actor mate = rec.mate;
		double moved = (mate.pos.xy - rec.lastPos.xy).Length();
		if (moved < 3.0)
		{
			rec.stillTics = rec.stillTics + 1;
		}
		else
		{
			rec.stillTics = 0;
			rec.lastPos = mate.pos;
		}

		if (squadOrder == ORDER_HOLD)
		{
			return;
		}

		double dist = mate.Distance3D(player);
		bool stranded = dist > STRANDED_DIST && !mate.CheckSight(player);
		bool stuckFollow = rec.stillTics >= STUCK_TICS && dist > 160 && !HasCombatTarget(mate);
		if (stranded || stuckFollow)
		{
			if (RelocateNearPlayer(mate, player, 0))
			{
				rec.stillTics = 0;
				rec.lastPos = mate.pos;
				mate.target = player;
			}
		}
	}

	void UpdateFriendlyFireGuard(Actor mate, PlayerPawn player)
	{
		if (!mate.target || mate.target.health <= 0)
		{
			return;
		}
		if (mate.target is "PlayerPawn" || IsSquadMate(mate.target))
		{
			if (squadOrder == ORDER_HOLD)
			{
				mate.target = null;
			}
			return;
		}

		double distPlayer = mate.Distance3D(player);
		double distTarget = mate.Distance3D(mate.target);
		if (distPlayer + 8 >= distTarget)
		{
			return;
		}
		double delta = abs(Actor.deltaangle(mate.AngleTo(mate.target), mate.AngleTo(player)));
		if (delta < 14 && mate.CheckSight(player))
		{
			Actor alt = FindClosestThreat(mate, player, true);
			if (alt)
			{
				mate.target = alt;
			}
			else if (squadOrder != ORDER_HOLD)
			{
				mate.A_Face(mate.target);
			}
		}
	}

	void UpdateRegen(SpaceHulkSquadTrack rec)
	{
		Actor mate = rec.mate;
		if (!GetRegenEnabled())
		{
			return;
		}
		if (HasCombatTarget(mate))
		{
			return;
		}
		if (level.time - rec.lastDamageTic < REGEN_DELAY)
		{
			return;
		}
		int cap = mate.SpawnHealth();
		if (cap <= 0)
		{
			cap = GetDefaultByType(mate.GetClass()).health;
		}
		if (mate.health > 0 && mate.health < cap && (level.time % 12) == 0)
		{
			mate.health += 1;
		}
	}

	void ScanClosestThreats(PlayerPawn player)
	{
		for (int i = 0; i < tracked.Size(); i++)
		{
			SpaceHulkSquadTrack rec = tracked[i];
			if (!rec || !rec.mate || rec.mate.health <= 0)
			{
				continue;
			}
			Actor mate = rec.mate;
			Actor threat = FindClosestThreat(mate, player, false);
			if (!threat)
			{
				continue;
			}
			bool close = mate.Distance3D(threat) < CLOSE_THREAT || player.Distance3D(threat) < CLOSE_THREAT;
			if (!close)
			{
				continue;
			}
			if (mate.target != threat)
			{
				mate.target = threat;
				if (level.time - lastContactTic >= 175)
				{
					lastContactTic = level.time;
					if (threat is "GenestealerBase")
					{
						Bark("Squad: genestealer contact, close!");
					}
					else
					{
						Bark("Squad: contact.");
					}
				}
			}
		}
	}

	Actor FindClosestThreat(Actor mate, PlayerPawn player, bool skipOccluded)
	{
		Actor best = null;
		double bestDist = 1000000;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!mo || mo == mate || mo.health <= 0)
			{
				continue;
			}
			if (!mo.bIsMonster || mo.bFriendly)
			{
				continue;
			}
			if (mo is "PlayerPawn")
			{
				continue;
			}
			double dMate = mate.Distance3D(mo);
			double dPlayer = player.Distance3D(mo);
			double d = dMate;
			if (dPlayer < d)
			{
				d = dPlayer;
			}
			if (d > 768)
			{
				continue;
			}
			if (!mate.CheckSight(mo) && !player.CheckSight(mo))
			{
				continue;
			}
			if (skipOccluded)
			{
				double distPlayer = mate.Distance3D(player);
				if (distPlayer + 8 < mate.Distance3D(mo))
				{
					double delta = abs(Actor.deltaangle(mate.AngleTo(mo), mate.AngleTo(player)));
					if (delta < 14 && mate.CheckSight(player))
					{
						continue;
					}
				}
			}
			if (mo is "GenestealerBase")
			{
				d -= 48;
			}
			if (d < bestDist)
			{
				bestDist = d;
				best = mo;
			}
		}
		return best;
	}

	bool HasCloseThreat(Actor mate, PlayerPawn player)
	{
		Actor threat = FindClosestThreat(mate, player, false);
		if (!threat)
		{
			return false;
		}
		return mate.Distance3D(threat) < CLOSE_THREAT || player.Distance3D(threat) < CLOSE_THREAT;
	}

	bool HasCombatTarget(Actor mate)
	{
		if (!mate.target || mate.target.health <= 0)
		{
			return false;
		}
		if (mate.target is "PlayerPawn")
		{
			return false;
		}
		if (IsSquadMate(mate.target) || mate.target.bFriendly)
		{
			return false;
		}
		return mate.target.bIsMonster || mate.target.bShootable;
	}

	void SnapshotHoldPositions()
	{
		RefreshTracked();
		for (int i = 0; i < tracked.Size(); i++)
		{
			if (tracked[i] && tracked[i].mate)
			{
				tracked[i].holdPos = tracked[i].mate.pos;
			}
		}
	}

	int CountFriendlyTerminators()
	{
		int n = 0;
		ThinkerIterator it = ThinkerIterator.Create("TerminatorBase");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (IsSquadMate(a))
			{
				n++;
			}
		}
		return n;
	}

	SpaceHulkSquadTrack FindTracked(Actor mate)
	{
		for (int i = 0; i < tracked.Size(); i++)
		{
			if (tracked[i] && tracked[i].mate == mate)
			{
				return tracked[i];
			}
		}
		return null;
	}

	bool IsSquadMate(Actor a)
	{
		return a && a is "TerminatorBase" && a.bFriendly && a.health > 0 && !(a is "PlayerPawn");
	}

	bool IsFriendlyActor(Actor a)
	{
		if (!a)
		{
			return false;
		}
		if (a is "PlayerPawn")
		{
			return true;
		}
		return a is "TerminatorBase" && a.bFriendly;
	}

	PlayerPawn GetPlayer1()
	{
		if (players[0].mo)
		{
			return players[0].mo;
		}
		return null;
	}

	int GetSquadSize()
	{
		CVar cv = CVar.FindCVar("sh_squad_size");
		int n = 3;
		if (cv)
		{
			n = cv.GetInt();
		}
		return clamp(n, 0, 5);
	}

	bool GetRegenEnabled()
	{
		CVar cv = CVar.FindCVar("sh_squad_regen");
		if (!cv)
		{
			return true;
		}
		return cv.GetBool();
	}

	bool GetChatterEnabled()
	{
		CVar cv = CVar.FindCVar("sh_squad_chatter");
		if (!cv)
		{
			return true;
		}
		return cv.GetBool();
	}

	string SquadClassForSlot(int slot)
	{
		int i = slot % 5;
		if (i == 0) return "TerminatorSergeant4";
		if (i == 1) return "Terminator3";
		if (i == 2) return "Terminator2";
		if (i == 3) return "Terminator1";
		return "Terminator6";
	}

	Actor SpawnNearPlayer(string cls, PlayerPawn player, int index)
	{
		Actor mate = Actor.Spawn(cls, player.pos);
		if (!mate)
		{
			return null;
		}
		if (!RelocateNearPlayer(mate, player, index))
		{
			if (!mate.TestMobjLocation())
			{
				mate.Destroy();
				return null;
			}
		}
		return mate;
	}

	bool RelocateNearPlayer(Actor mate, PlayerPawn player, int index)
	{
		if (!FindClearSpot(mate, player, index))
		{
			return false;
		}
		return TryRelocate(mate, foundSpot, player, true);
	}

	bool FindClearSpot(Actor mate, PlayerPawn player, int index)
	{
		double baseAng = player.angle;
		double angles[8];
		angles[0] = 180;
		angles[1] = 140;
		angles[2] = 220;
		angles[3] = 90;
		angles[4] = 270;
		angles[5] = 45;
		angles[6] = 315;
		angles[7] = 0;
		double dists[4];
		dists[0] = 56 + (index * 12);
		dists[1] = 88;
		dists[2] = 120;
		dists[3] = 40;

		Vector3 saved = mate.pos;
		for (int d = 0; d < 4; d++)
		{
			for (int a = 0; a < 8; a++)
			{
				double ang = baseAng + angles[a];
				Vector3 cand;
				cand.x = player.pos.x + cos(ang) * dists[d];
				cand.y = player.pos.y + sin(ang) * dists[d];
				cand.z = player.pos.z;
				mate.SetOrigin(cand, false);
				if (mate.TestMobjLocation() && mate.Distance2D(player) > player.radius + mate.radius + 6)
				{
					foundSpot = mate.pos;
					mate.SetOrigin(saved, false);
					return true;
				}
			}
		}
		mate.SetOrigin(saved, false);
		return false;
	}

	bool TryRelocate(Actor mate, Vector3 dest, PlayerPawn player, bool allowPlayerNear)
	{
		Vector3 saved = mate.pos;
		mate.SetOrigin(dest, false);
		bool clear = mate.TestMobjLocation();
		if (clear && player)
		{
			if (mate.Distance2D(player) < player.radius + mate.radius + 4)
			{
				clear = false;
			}
		}
		if (!clear)
		{
			mate.SetOrigin(saved, false);
			return false;
		}
		mate.vel = (0, 0, 0);
		return true;
	}

	void Bark(string msg)
	{
		if (!GetChatterEnabled())
		{
			return;
		}
		if (lastChatterTic >= 0 && level.time - lastChatterTic < CHATTER_GAP)
		{
			return;
		}
		lastChatterTic = level.time;
		Console.Printf("%s", msg);
		PlayerPawn player = GetPlayer1();
		if (player)
		{
			player.A_Print(msg, 2.5);
		}
	}
}
