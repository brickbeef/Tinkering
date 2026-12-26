class SpaceHulkMissionHandler : EventHandler
{
	const PHASE_PURGE = 1;
	const PHASE_EXTRACT = 2;

	int phase;
	int quota;
	int killed;
	int startHostileCount;
	bool waveSpawned;
	bool extractAnnounced;
	bool ambushSpawned;
	Actor objective;
	double extractX;
	double extractY;
	double extractZ;
	bool haveExtract;
	Actor beacon;
	double objectiveX;
	double objectiveY;
	double objectiveZ;
	bool haveObjective;

	override void WorldLoaded(WorldEvent e)
	{
		phase = PHASE_PURGE;
		quota = 0;
		killed = 0;
		startHostileCount = 0;
		waveSpawned = false;
		extractAnnounced = false;
		ambushSpawned = false;
		objective = null;
		haveExtract = false;
		haveObjective = false;
		beacon = null;
	}

	bool Enabled()
	{
		CVar cv = CVar.FindCVar("sh_mission_director");
		if (!cv)
		{
			return true;
		}
		return cv.GetBool();
	}

	PlayerPawn LivePlayer()
	{
		if (!players[0].mo || players[0].mo.bDestroyed || players[0].mo.health <= 0)
		{
			return null;
		}
		return players[0].mo;
	}

	bool IsHostile(Actor a)
	{
		return a && !a.bDestroyed && a.bIsMonster && !a.bFriendly && a.health > 0 && !(a is "PlayerPawn") && !a.bDormant;
	}

	int CountHostiles()
	{
		int n = 0;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (IsHostile(mo))
			{
				n++;
			}
		}
		return n;
	}

	Actor NearestHostile(PlayerPawn player)
	{
		if (!player)
		{
			return null;
		}
		Actor best = null;
		double bestDist = 1000000;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!IsHostile(mo))
			{
				continue;
			}
			double d = player.Distance3D(mo);
			if (mo is "GenestealerBase")
			{
				d -= 32;
			}
			if (d < bestDist)
			{
				bestDist = d;
				best = mo;
			}
		}
		return best;
	}

	void SpawnWave(PlayerPawn player, int count)
	{
		if (!player)
		{
			return;
		}
		int spawned = 0;
		for (int i = 0; i < count; i++)
		{
			double ang = player.angle + 140 + i * 28;
			Vector3 spot;
			spot.x = player.pos.x + cos(ang) * (220 + i * 18);
			spot.y = player.pos.y + sin(ang) * (220 + i * 18);
			spot.z = player.pos.z;
			string cls = "Genestealer1";
			if (i % 2 == 1)
			{
				cls = "Genestealer2";
			}
			Actor foe = Actor.Spawn(cls, spot);
			if (foe && foe.TestMobjLocation())
			{
				spawned++;
			}
			else if (foe)
			{
				foe.Destroy();
			}
		}
		if (spawned > 0)
		{
			waveSpawned = true;
		}
	}

	bool IsExitSpecial(int special)
	{
		return special == 11 || special == 51 || special == 52 || special == 124
			|| special == 197 || special == 198 || special == 243 || special == 244;
	}

	void FindExtract(PlayerPawn player)
	{
		haveExtract = false;
		for (int i = 0; i < level.Lines.Size(); i++)
		{
			Line ln = level.Lines[i];
			if (!ln || !IsExitSpecial(ln.special))
			{
				continue;
			}
			if (!ln.v1 || !ln.v2)
			{
				continue;
			}
			extractX = (ln.v1.p.x + ln.v2.p.x) * 0.5;
			extractY = (ln.v1.p.y + ln.v2.p.y) * 0.5;
			extractZ = player ? player.pos.z : 0;
			haveExtract = true;
			return;
		}

		if (!player)
		{
			return;
		}
		Vector3 spot;
		spot.x = player.pos.x + cos(player.angle) * 192;
		spot.y = player.pos.y + sin(player.angle) * 192;
		spot.z = player.pos.z;
		beacon = Actor.Spawn("SpaceHulkExtractBeacon", spot);
		if (beacon)
		{
			extractX = beacon.pos.x;
			extractY = beacon.pos.y;
			extractZ = beacon.pos.z;
			haveExtract = true;
		}
	}

	void Announce(string msg)
	{
		SpaceHulkSquadHandler squad = SpaceHulkSquadHandler(EventHandler.Find("SpaceHulkSquadHandler"));
		if (squad)
		{
			squad.PushFeed(msg);
			if (squad.vox)
			{
				squad.vox.PlayBurst("sergeant", 4);
			}
		}
		Console.Printf("%s", msg);
	}

	override void WorldThingDied(WorldEvent e)
	{
		if (!Enabled() || !e.Thing)
		{
			return;
		}
		if (e.Thing is "PlayerPawn")
		{
			return;
		}
		if (phase == PHASE_PURGE && e.Thing.bIsMonster && !e.Thing.bFriendly)
		{
			killed++;
		}
	}

	override void WorldTick()
	{
		if (!Enabled())
		{
			return;
		}
		PlayerPawn player = LivePlayer();
		if (!player)
		{
			return;
		}

		if (quota <= 0)
		{
			startHostileCount = CountHostiles();
			if (startHostileCount < 4 && !waveSpawned)
			{
				SpawnWave(player, 5);
				startHostileCount = CountHostiles();
			}
			quota = startHostileCount;
			if (quota < 1)
			{
				quota = 1;
			}
			if (quota > 16)
			{
				quota = 16;
			}
			Announce("[Mission] Purge sector. Brood targets remaining.");
		}

		haveObjective = false;
		if (phase == PHASE_PURGE)
		{
			objective = NearestHostile(player);
			if (objective)
			{
				objectiveX = objective.pos.x;
				objectiveY = objective.pos.y;
				objectiveZ = objective.pos.z;
				haveObjective = true;
			}
			if (killed >= quota || CountHostiles() <= 0)
			{
				phase = PHASE_EXTRACT;
				FindExtract(player);
				if (!ambushSpawned)
				{
					SpawnWave(player, 4);
					ambushSpawned = true;
				}
				if (!extractAnnounced)
				{
					extractAnnounced = true;
					Announce("[Mission] Sector purged. Advance to extraction.");
				}
			}
		}
		else if (haveExtract)
		{
			objective = beacon;
			objectiveX = extractX;
			objectiveY = extractY;
			objectiveZ = extractZ;
			haveObjective = true;
		}
	}

	string ObjectiveText()
	{
		if (!Enabled())
		{
			return "FREE HUNT";
		}
		if (phase == PHASE_EXTRACT)
		{
			return "EXTRACT / ADVANCE";
		}
		int left = quota - killed;
		if (left < 0)
		{
			left = 0;
		}
		return String.Format("PURGE SECTOR  %d LEFT", left);
	}

	bool GetObjectivePos(out Vector3 pos)
	{
		if (!haveObjective)
		{
			return false;
		}
		pos.x = objectiveX;
		pos.y = objectiveY;
		pos.z = objectiveZ;
		return true;
	}
}
