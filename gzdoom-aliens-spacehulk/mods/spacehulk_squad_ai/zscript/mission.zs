class SpaceHulkMissionHandler : EventHandler
{
	const PHASE_PURGE = 1;
	const PHASE_EXTRACT = 2;
	const SCAN_INTERVAL = 6;
	const EXTRACT_RADIUS = 96.0;

	int phase;
	int quota;
	int killed;
	int startHostileCount;
	int cachedHostileCount;
	int lastScanTic;
	bool waveSpawned;
	bool extractAnnounced;
	bool ambushSpawned;
	bool extractUsesBeacon;
	bool extractComplete;
	Actor objective;
	Actor cachedNearest;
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
		cachedHostileCount = 0;
		lastScanTic = -1000;
		waveSpawned = false;
		extractAnnounced = false;
		ambushSpawned = false;
		extractUsesBeacon = false;
		extractComplete = false;
		objective = null;
		cachedNearest = null;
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

	void RefreshHostileCache(PlayerPawn player)
	{
		if (level.time - lastScanTic < SCAN_INTERVAL && lastScanTic >= 0)
		{
			if (cachedNearest && (cachedNearest.bDestroyed || cachedNearest.health <= 0))
			{
				cachedNearest = null;
			}
			return;
		}
		lastScanTic = level.time;
		int n = 0;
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
			n++;
			if (!player)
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
		cachedHostileCount = n;
		cachedNearest = best;
	}

	int CountHostiles()
	{
		return cachedHostileCount;
	}

	Actor NearestHostile(PlayerPawn player)
	{
		if (!player)
		{
			return null;
		}
		return cachedNearest;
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
			lastScanTic = -1000;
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
		extractUsesBeacon = false;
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
		if (beacon && !beacon.TestMobjLocation())
		{
			beacon.SetOrigin(player.pos, false);
		}
		if (beacon)
		{
			extractX = beacon.pos.x;
			extractY = beacon.pos.y;
			extractZ = beacon.pos.z;
			haveExtract = true;
			extractUsesBeacon = true;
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
			lastScanTic = -1000;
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

		RefreshHostileCache(player);

		if (quota <= 0)
		{
			startHostileCount = CountHostiles();
			if (startHostileCount < 4 && !waveSpawned)
			{
				SpawnWave(player, 5);
				RefreshHostileCache(player);
				startHostileCount = CountHostiles();
			}
			quota = startHostileCount;
			if (quota < 1)
			{
				quota = 1;
			}
			if (quota > 32)
			{
				quota = 32;
			}
			Announce("[Mission] Purge hostiles. Follow the gold marker to the nearest threat.");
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
					if (extractUsesBeacon)
					{
						Announce("[Mission] Sector purged. Follow the gold marker to the extraction beacon.");
					}
					else
					{
						Announce("[Mission] Sector purged. Follow the gold marker to the exit switch.");
					}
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
			if (extractUsesBeacon && !extractComplete && (player.pos - (extractX, extractY, extractZ)).Length() <= EXTRACT_RADIUS)
			{
				extractComplete = true;
				Announce("[Mission] Extraction beacon reached. Leaving the sector.");
				Level.ExitLevel(0, false);
			}
		}
	}

	string ObjectiveText()
	{
		if (!Enabled())
		{
			return "MISSION: FREE HUNT";
		}
		if (phase == PHASE_EXTRACT)
		{
			return "MISSION: REACH EXTRACTION";
		}
		return String.Format("MISSION: PURGE HOSTILES (%d / %d KILLED)", killed, quota);
	}

	string ObjectiveHint()
	{
		if (!Enabled())
		{
			return "Hunt remaining hostiles";
		}
		if (phase == PHASE_EXTRACT)
		{
			if (extractUsesBeacon)
			{
				return "Follow the GOLD marker to the EXTRACTION BEACON";
			}
			return "Follow the GOLD marker to the EXIT SWITCH";
		}
		return "Follow the GOLD marker to the nearest threat";
	}

	int GetPhase()
	{
		return phase;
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
