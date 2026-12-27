class SpaceHulkMissionHandler : EventHandler
{
	const PHASE_PURGE = 1;
	const PHASE_EXTRACT = 2;
	const SCAN_INTERVAL = 6;
	const EXTRACT_RADIUS = 96.0;

	int phase;
	int sectorWave;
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
	Array<double> spotX;
	Array<double> spotY;
	Array<double> spotZ;

	override void WorldLoaded(WorldEvent e)
	{
		phase = PHASE_PURGE;
		sectorWave = 1;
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
		spotX.Clear();
		spotY.Clear();
		spotZ.Clear();
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		if (!e.Thing || e.Thing.bDestroyed || level.time > 10)
		{
			return;
		}
		if ((e.Thing.bIsMonster && !e.Thing.bFriendly) || (e.Thing is "Inventory"))
		{
			Sector tSec = e.Thing.CurSector; if (spotX.Size() < 256 && level.IsPointInLevel(e.Thing.pos) && tSec && (e.Thing.ceilingz - e.Thing.floorz) >= 64.0)
			{
				Vector3 p = (e.Thing.pos.x, e.Thing.pos.y, e.Thing.floorz);
				if ((e.Thing.ceilingz - e.Thing.floorz) >= 64.0)
				{
					spotX.Push(p.x); spotY.Push(p.y); spotZ.Push(p.z);
				}
			}
		}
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

	bool IsPlayableCorridorSpot(Actor cand, PlayerPawn player, double minDist)
	{
		if (!cand || !player) return false;
		if (!level.IsPointInLevel(cand.pos)) return false;
		if (!cand.TestMobjLocation()) return false;
		if ((cand.pos - player.pos).Length() < minDist) return false;
		if (abs(cand.floorz - player.pos.z) > 48.0) return false;
		if ((cand.ceilingz - cand.floorz) < 72.0) return false;
		if (!cand.CheckSight(player)) return false;
		return true;
	}

	int SpawnWave(PlayerPawn player, int count, double minDist = 320.0)
	{
		if (!player)
		{
			return 0;
		}
		int spawned = 0;
		// Prefer real map spawn points (guaranteed inside playable rooms, never in pipes/out-of-bounds).
		if (spotX.Size() > 0)
		{
			int startIdx = random(0, spotX.Size() - 1);
			for (int k = 0; k < spotX.Size() && spawned < count; k++)
			{
				int idx = (startIdx + k) % spotX.Size(); Vector3 sp = (spotX[idx], spotY[idx], spotZ[idx]);
				double d = (sp - player.pos).Length();
				if (d < minDist || d > 2200.0)
				{
					continue;
				}
				Actor foe = Actor.Spawn("Genestealer1", sp);
				if (foe && foe.TestMobjLocation())
				{
					foe.SetOrigin((foe.pos.x, foe.pos.y, foe.floorz), false);
					spawned++;
				}
				else if (foe)
				{
					foe.Destroy();
				}
			}
		}

		// Fallback to in-sight corridor ring only if mapSpots couldn't fill the wave.
		for (int i = spawned; i < count; i++)
		{
			bool placed = false;
			for (int attempt = 0; attempt < 12 && !placed; attempt++)
			{
				double ang = player.angle + 120.0 + attempt * 30.0 + i * 17.0;
				double dist = 200.0 + (attempt % 3) * 80.0;
				Vector3 spot = (player.pos.x + cos(ang) * dist, player.pos.y + sin(ang) * dist, player.pos.z);
				if (!level.IsPointInLevel(spot))
				{
					continue;
				}
				Actor foe = Actor.Spawn("Genestealer1", spot);
				if (IsPlayableCorridorSpot(foe, player, 140.0))
				{
					foe.SetOrigin((foe.pos.x, foe.pos.y, foe.floorz), false);
					spawned++;
					placed = true;
				}
				else if (foe)
				{
					foe.Destroy();
				}
			}
		}
		if (spawned > 0)
		{
			waveSpawned = true;
			lastScanTic = -1000;
		}
		return spawned;
	}

	bool IsExitSpecial(int special)
	{
		return special == 11 || special == 51 || special == 52 || special == 74 || special == 75
			|| special == 124 || special == 197 || special == 198 || special == 243 || special == 244;
	}

	void FindExtract(PlayerPawn player)
	{
		haveExtract = false;
		extractUsesBeacon = false;
		if (beacon && !beacon.bDestroyed)
		{
			beacon.Destroy();
			beacon = null;
		}

		// 1. If the map has a real exit switch/line AND a real next map, guide the player there.
		bool hasNextMap = (level.NextMap.Length() > 0 && !(level.NextMap ~== "TITLEMAP") && level.NextMap.Left(7) != "EndGame");
		if (hasNextMap)
		{
			for (int i = 0; i < level.Lines.Size(); i++)
			{
				Line ln = level.Lines[i];
				if (!ln || !IsExitSpecial(ln.special) || !ln.v1 || !ln.v2)
				{
					continue;
				}
				double ex = (ln.v1.p.x + ln.v2.p.x) * 0.5;
				double ey = (ln.v1.p.y + ln.v2.p.y) * 0.5;
				double ez = player ? player.pos.z : 0;
				if (!player || (player.pos - (ex, ey, ez)).Length() >= 256.0)
				{
					extractX = ex;
					extractY = ey;
					extractZ = ez;
					haveExtract = true;
					return;
				}
			}
		}

		if (!player)
		{
			return;
		}

		// 2. Pick the furthest real map spawn point (guaranteed in-bounds, playable room, never spawn room).
		int bestIdx = -1;
		double bestDist = -1.0;
		for (int i = 0; i < spotX.Size(); i++)
		{
			double d = ((spotX[i], spotY[i], spotZ[i]) - player.pos).Length();
			if (d > bestDist)
			{
				bestDist = d;
				bestIdx = i;
			}
		}
		if (bestIdx >= 0)
		{
			Vector3 dest = (spotX[bestIdx], spotY[bestIdx], spotZ[bestIdx]);
			Actor cand = Actor.Spawn("SpaceHulkExtractBeacon", dest);
			if (cand)
			{
				cand.SetOrigin((cand.pos.x, cand.pos.y, cand.floorz), false);
				beacon = cand;
				extractX = beacon.pos.x;
				extractY = beacon.pos.y;
				extractZ = beacon.pos.z;
				haveExtract = true;
				extractUsesBeacon = true;
				return;
			}
		}

		// 3. Fallback: playable corridor search around player.
		static const double radii[] = { 420.0, 320.0, 240.0, 180.0 };
		for (int r = 0; r < 4 && !beacon; r++)
		{
			double dist = radii[r];
			for (int a = 0; a < 16 && !beacon; a++)
			{
				double ang = player.angle + a * 22.5;
				Vector3 spot = (player.pos.x + cos(ang) * dist, player.pos.y + sin(ang) * dist, player.pos.z);
				if (!level.IsPointInLevel(spot))
				{
					continue;
				}
				Actor cand = Actor.Spawn("SpaceHulkExtractBeacon", spot);
				if (IsPlayableCorridorSpot(cand, player, 140.0))
				{
					cand.SetOrigin((cand.pos.x, cand.pos.y, cand.floorz), false);
					beacon = cand;
				}
				else if (cand)
				{
					cand.Destroy();
				}
			}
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

	void ResupplyAndStartNextWave(PlayerPawn player)
	{
		if (beacon && !beacon.bDestroyed)
		{
			beacon.Destroy();
			beacon = null;
		}
		sectorWave++;
		// Reward player: +50 HP, refill Medicae Stimms to 3, and top up reserve ammo.
		int maxHp = player.SpawnHealth();
		if (maxHp < 100) maxHp = 100;
		int nextHp = min(maxHp, player.health + 50);
		player.health = nextHp;
		if (player.player) player.player.health = nextHp;
		int curStimms = player.CountInv("SpaceHulkMedicaeCharge");
		if (curStimms < 3) player.GiveInventory("SpaceHulkMedicaeCharge", 3 - curStimms);
		player.GiveInventory("BolterMag", 80);
		player.GiveInventory("AssaultCannonBox", 400);
		player.GiveInventory("FlamerTank", 600);
		player.A_StartSound("misc/i_pkup", CHAN_ITEM);

		int waveCount = min(16, 6 + sectorWave * 2);
		int spawned = SpawnWave(player, waveCount, 480.0);
		if (spawned < 4)
		{
			spawned += SpawnWave(player, 4 - spawned, 220.0);
		}
		phase = PHASE_PURGE;
		killed = 0;
		quota = max(1, spawned);
		extractAnnounced = false;
		ambushSpawned = false;
		extractComplete = false;
		haveExtract = false;
		lastScanTic = -1000;
		Announce(String.Format("[Mission] Extraction complete! Resupplied. Sector Wave %d inbound (%d hostiles).", sectorWave, quota));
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
				SpawnWave(player, 5, 320.0);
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
			else if (CountHostiles() <= 0 && killed < quota && level.time > 70)
			{
				lastScanTic = -1000;
				RefreshHostileCache(player);
				objective = NearestHostile(player);
				if (objective)
				{
					objectiveX = objective.pos.x;
					objectiveY = objective.pos.y;
					objectiveZ = objective.pos.z;
					haveObjective = true;
				}
			}
			if ((killed >= quota && quota > 0) || (killed > 0 && CountHostiles() <= 0 && level.time > 105))
			{
				phase = PHASE_EXTRACT;
				FindExtract(player);
				if (!ambushSpawned)
				{
					SpawnWave(player, 4, 340.0);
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
			if (extractUsesBeacon && !extractComplete && level.time > 210 && (player.pos - (extractX, extractY, extractZ)).Length() <= EXTRACT_RADIUS)
			{
				extractComplete = true;
				if (level.NextMap.Length() > 0 && !(level.NextMap ~== "TITLEMAP") && level.NextMap.Left(7) != "EndGame")
				{
					Announce("[Mission] Extraction beacon reached. Leaving the sector.");
					Level.ExitLevel(0, false);
				}
				else
				{
					ResupplyAndStartNextWave(player);
				}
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
			return String.Format("MISSION: REACH EXTRACTION (WAVE %d)", sectorWave);
		}
		return String.Format("MISSION: PURGE WAVE %d (%d / %d KILLED)", sectorWave, killed, quota);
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