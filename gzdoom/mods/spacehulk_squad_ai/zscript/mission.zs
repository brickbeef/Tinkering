// 4-Mode Space Hulk Mission Director (Evac, Purge Nests, Relic Recovery, Holdout)
// + Clean Mission Failed / Mission Complete Screen with [R] Retry & [N] Next Random Mission.

class SpaceHulkMissionHandler : EventHandler
{
	const MODE_EVAC = 1;
	const MODE_PURGE = 2;
	const MODE_RELIC = 3;
	const MODE_HOLDOUT = 4;
	const MODE_ASSAULT = 5;
	const MODE_SIEGE = 6;

	const STATE_ACTIVE = 0;
	const STATE_COMPLETE = 1;
	const STATE_FAILED = 2;

	const EXTRACT_RADIUS = 112.0;
	const RELIC_RADIUS = 72.0;
	const MAX_ACTIVE_HOSTILES = 24;
	const MAX_SIEGE_HOSTILES = 32;
	const CAPTURE_RADIUS = 192.0;

	bool reinforced;
	int missionMode;
	int missionState;
	int missionStartTic;
	int missionEndTic;
	int missionKills;
	bool initialized;

	// Evac state
	bool evacCycling;
	int evacTicksLeft;
	int evacTotalTicks;
	int nextEvacWaveTic;
	int evacWave;
	int evacWaveWarnTic;
	int evacWaveSpawned;
	Actor extractBeacon;

	// Purge Nests state
	Array<Actor> nests;
	int totalNests;

	// Relic Recovery state
	Array<Actor> relics;
	int totalRelics;
	int collectedRelics;
	bool relicExtractReady;

	// Holdout / Garrison Siege state
	int holdoutWave;
	int holdoutMaxWaves;
	int holdoutTicksLeft;
	int holdoutWaveTotalTicks;
	int nextHoldoutSpawnTic;
	Actor holdoutNode;

	// Sector Assault state (Battlefront-style fortified strongpoints)
	Array<Actor> strongpoints;
	Array<int> strongpointCaptured;
	Array<double> strongpointProgress;
	int totalStrongpoints;
	int capturedStrongpoints;
	int nextAssaultSpawnTic;

	// Entrenched Imperial Guard / PDF & Dynamic Mid-Mission Events
	Array<Actor> guardAllies;
	bool pdfContacted;
	bool dropPodTriggered;
	int promethiumSpawned;

	// Active HUD objective target
	bool haveObjective;
	double objectiveX;
	double objectiveY;
	double objectiveZ;
	string modeLabel;
	string objectiveHeadline;
	string objectiveSubline;
	double progressFrac; // 0..1 for HUD bar

	// Rear-Corridor Ambush Director state
	Vector3 spawnStartPos;
	bool hasLeftSpawn;
	int nextAmbushTic;
	int nextTrailTic;
	int ambushCount;
	string ambushAlertText;
	int ambushAlertTicksLeft;
	Array<double> trailX;
	Array<double> trailY;
	Array<double> trailZ;

	// Apex Boss state
	bool bossSpawned;
	Actor activeBoss;
	string bossTitle;
	int bossSecondSpawned;

	// Adaptive AI Director (0=BUILD-UP, 1=PEAK SURGE, 2=BREATHER)
	double dirIntensity;
	int dirPhase;
	int dirPhaseTics;
	bool dirEnabled;

	// Multi-Map Operation state
	int opStage;
	int opTotalStages;
	string opStageLabel;
	int stageAdvanceTic;
	string pendingNextMap;

	// Power-Outage Event state
	Array<int> savedSectorLights;
	bool lightsCaptured;
	bool powerOutActive;
	int nextPowerOutTic;
	int powerRestoreTic;

	// Valid map spawn points collected at map load
	Array<double> spotX;
	Array<double> spotY;
	Array<double> spotZ;

	override void WorldLoaded(WorldEvent e)
	{
		missionMode = MODE_EVAC;
		missionState = STATE_ACTIVE;
		missionStartTic = 0;
		missionEndTic = 0;
		missionKills = 0;
		initialized = false;
		reinforced = false;

		evacCycling = false;
		evacTicksLeft = 0;
		evacTotalTicks = 2100; // 60s bay cycle
		nextEvacWaveTic = 0;
		evacWave = 0;
		evacWaveWarnTic = 0;
		evacWaveSpawned = 0;
		extractBeacon = null;

		nests.Clear();
		totalNests = 0;

		relics.Clear();
		totalRelics = 0;
		collectedRelics = 0;
		relicExtractReady = false;

		holdoutWave = 1;
		holdoutMaxWaves = 4;
		holdoutTicksLeft = 0;
		holdoutWaveTotalTicks = 875;
		nextHoldoutSpawnTic = 0;
		holdoutNode = null;
		strongpoints.Clear();
		strongpointCaptured.Clear();
		strongpointProgress.Clear();
		totalStrongpoints = 0;
		capturedStrongpoints = 0;
		nextAssaultSpawnTic = 0;
		guardAllies.Clear();
		pdfContacted = false;
		dropPodTriggered = false;
		promethiumSpawned = 0;

		haveObjective = false;
		objectiveX = 0;
		objectiveY = 0;
		objectiveZ = 0;
		modeLabel = "INITIALIZING";
		objectiveHeadline = "ESTABLISHING AUSPEX LOCK...";
		objectiveSubline = "";
		progressFrac = 0.0;

		spawnStartPos = (0, 0, 0);
		hasLeftSpawn = false;
		nextAmbushTic = 0;
		nextTrailTic = 0;
		ambushCount = 0;
		ambushAlertText = "";
		ambushAlertTicksLeft = 0;
		trailX.Clear();
		trailY.Clear();
		trailZ.Clear();

		bossSpawned = false;
		activeBoss = null;
		bossSecondSpawned = 0;
		dirIntensity = 15.0;
		dirPhase = 0;
		dirPhaseTics = 0;
		dirEnabled = true;
		bossTitle = "";

		CVar opCv = CVar.FindCVar("sh_operation_stages");
		int reqStages = opCv ? opCv.GetInt() : 1;
		opTotalStages = (reqStages >= 4) ? 4 : ((reqStages >= 3) ? 3 : 1);
		opStage = ParseMapStageNumber();
		if (opTotalStages <= 1) opStage = 1;
		opStageLabel = StageNameFor(opStage);
		stageAdvanceTic = 0;
		pendingNextMap = "";

		savedSectorLights.Clear();
		lightsCaptured = false;
		powerOutActive = false;
		nextPowerOutTic = 35 * random(75, 115);
		powerRestoreTic = 0;

		spotX.Clear();
		spotY.Clear();
		spotZ.Clear();
	}

	int ParseMapStageNumber()
	{
		string mn = level.MapName;
		mn.ToUpper();
		if (mn.Length() >= 5 && mn.Left(3) == "MAP")
		{
			int n = mn.Mid(3).ToInt();
			if (n >= 1 && n <= 4) return n;
		}
		return 1;
	}

	string StageNameFor(int st)
	{
		if (st == 1) return "BREACH";
		if (st == 2) return "DEPOT";
		if (st == 3) return "STRONGHOLD";
		return "FINAL PURGE";
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		if (!e.Thing || e.Thing.bDestroyed || level.time > 10)
		{
			return;
		}
		if ((e.Thing.bIsMonster && !e.Thing.bFriendly) || (e.Thing is "Inventory"))
		{
			Sector tSec = e.Thing.CurSector;
			if (spotX.Size() < 300 && level.IsPointInLevel(e.Thing.pos) && tSec && (e.Thing.ceilingz - e.Thing.floorz) >= 64.0)
			{
				spotX.Push(e.Thing.pos.x);
				spotY.Push(e.Thing.pos.y);
				spotZ.Push(e.Thing.floorz);
			}
		}
	}

	override void WorldThingDied(WorldEvent e)
	{
		if (!e.Thing)
		{
			return;
		}
		if (e.Thing is "PlayerPawn")
		{
			if (missionState == STATE_ACTIVE)
			{
				missionState = STATE_FAILED;
				missionEndTic = level.time;
			}
			return;
		}
		if (e.Thing.bIsMonster && !e.Thing.bFriendly && missionState == STATE_ACTIVE)
		{
			missionKills++;
			if (dirEnabled)
			{
				dirIntensity = clamp(dirIntensity + 3.0, 0.0, 100.0);
			}
		}
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (!dirEnabled || missionState != STATE_ACTIVE || !e.Thing || e.Damage <= 0) return;
		if (e.Thing is "PlayerPawn")
		{
			dirIntensity = clamp(dirIntensity + min(18.0, e.Damage * 0.45), 0.0, 100.0);
		}
	}

	override bool InputProcess(InputEvent e)
	{
		if (missionState != STATE_FAILED && missionState != STATE_COMPLETE)
		{
			return false;
		}
		if (e.Type == InputEvent.Type_KeyDown)
		{
			// 'r' or 'R' -> Retry current map
			if (e.KeyChar == 114 || e.KeyChar == 82)
			{
				EventHandler.SendNetworkEvent("sh_retry_map");
				return true;
			}
			// 'n' or 'N' -> Next random Space Hulk mission
			if (e.KeyChar == 110 || e.KeyChar == 78)
			{
				EventHandler.SendNetworkEvent("sh_next_mission");
				return true;
			}
		}
		return false;
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Name ~== "sh_retry_map")
		{
			level.ChangeLevel(level.MapName, 0, CHANGELEVEL_NOINTERMISSION | CHANGELEVEL_RESETINVENTORY | CHANGELEVEL_RESETHEALTH);
		}
		else if (e.Name ~== "sh_next_mission")
		{
			string nextMap = PickNextMap();
			level.ChangeLevel(nextMap, 0, CHANGELEVEL_NOINTERMISSION | CHANGELEVEL_RESETINVENTORY | CHANGELEVEL_RESETHEALTH);
		}
	}

	string PickNextMap()
	{
		// Cycle across generated multi-map Space Hulk pack (MAP01..MAP11) if present.
		Array<string> available;
		for (int i = 1; i <= 11; i++)
		{
			string cand = String.Format("MAP%02d", i);
			if (Wads.CheckNumForName(cand, Wads.ns_global) != -1)
			{
				available.Push(cand);
			}
		}
		if (available.Size() <= 1)
		{
			return level.MapName;
		}
		// Pick a different map than the current one
		int curIdx = -1;
		for (int i = 0; i < available.Size(); i++)
		{
			if (available[i] ~== level.MapName)
			{
				curIdx = i;
				break;
			}
		}
		if (curIdx >= 0)
		{
			return available[(curIdx + 1) % available.Size()];
		}
		return available[0];
	}

	bool Enabled()
	{
		CVar cv = CVar.FindCVar("sh_mission_director");
		return !cv || cv.GetBool();
	}

	PlayerPawn LivePlayer()
	{
		if (!players[0].mo || players[0].mo.bDestroyed || players[0].mo.health <= 0)
		{
			return null;
		}
		if (players[0].playerstate == PST_DEAD)
		{
			return null;
		}
		return players[0].mo;
	}

	void PushComms(string msg, string role = "sergeant", int syl = 3)
	{
		SpaceHulkSquadHandler squad = SpaceHulkSquadHandler(EventHandler.Find("SpaceHulkSquadHandler"));
		if (squad)
		{
			squad.PushFeed(msg);
			if (squad.vox)
			{
				squad.vox.PlayBurst(role, syl);
			}
		}
	}

	int CountActiveHostiles()
	{
		int n = 0;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (mo && !mo.bDestroyed && mo.bIsMonster && !mo.bFriendly && mo.health > 0 && !(mo is "PlayerPawn"))
			{
				n++;
			}
		}
		return n;
	}

	int PickMissionMode()
	{
		CVar cv = CVar.FindCVar("sh_mission_mode");
		if (cv)
		{
			int forced = cv.GetInt();
			if (forced >= 1 && forced <= 6)
			{
				return forced;
			}
		}
		// Rotation across all 4 modes, keyed to the map slot so MAP01..MAP04
		// (and each [N] Next Random Mission) cycle Evac, Purge, Relic, Holdout
		// in a shuffled order that changes every full cycle.
		int slot = 0;
		string mn = level.MapName;
		if (mn.Length() >= 5 && mn.Left(3) ~== "MAP")
		{
			slot = mn.Mid(3).ToInt();
		}
		if (slot <= 1) return random(1, 4);
		int idx = slot - 1;
		int cycle = idx / 4;
		int pos = idx % 4;
		int perm[4];
		perm[0] = 1; perm[1] = 2; perm[2] = 3; perm[3] = 4;
		uint seed = uint(cycle) * 2654435761 + 0x9E3779B9;
		for (int i = 3; i > 0; i--)
		{
			seed = seed * 1664525 + 1013904223;
			int j = int((seed >> 16) % uint(i + 1));
			int tmp = perm[i]; perm[i] = perm[j]; perm[j] = tmp;
		}
		return perm[pos];
	}

	Vector3 PickFarthestSpot(Vector3 fromPos, double minDist = 300.0)
	{
		Vector3 best = fromPos + (256, 0, 0);
		double bestDist = -1.0;
		for (int i = 0; i < spotX.Size(); i++)
		{
			Vector3 sp = (spotX[i], spotY[i], spotZ[i]);
			double d = (sp - fromPos).Length();
			if (d >= minDist && d > bestDist)
			{
				bestDist = d;
				best = sp;
			}
		}
		return best;
	}

	Vector3 PickSpreadSpot(Vector3 playerPos, Array<Actor> existing, double minFromPlayer = 360.0, double minBetween = 280.0)
	{
		Vector3 best = playerPos + (320, 0, 0);
		double bestScore = -1.0;
		for (int i = 0; i < spotX.Size(); i++)
		{
			Vector3 sp = (spotX[i], spotY[i], spotZ[i]);
			double dp = (sp - playerPos).Length();
			if (dp < minFromPlayer)
			{
				continue;
			}
			double minOther = 99999.0;
			for (int j = 0; j < existing.Size(); j++)
			{
				if (existing[j] && !existing[j].bDestroyed)
				{
					double dj = (sp - existing[j].pos).Length();
					if (dj < minOther) minOther = dj;
				}
			}
			if (existing.Size() > 0 && minOther < minBetween)
			{
				continue;
			}
			double score = min(dp, 1800.0) + min(minOther, 1200.0) + frandom(0, 220.0);
			if (score > bestScore)
			{
				bestScore = score;
				best = sp;
			}
		}
		return best;
	}

	int SpawnSwarm(PlayerPawn player, int count, double minDist = 320.0, double maxDist = 1600.0)
	{
		if (!player) return 0;
		int live = CountActiveHostiles();
		int room = MAX_ACTIVE_HOSTILES - live;
		if (room <= 0) return 0;
		int want = min(count, room);
		int spawned = 0;

		if (spotX.Size() > 0)
		{
			int startIdx = random(0, spotX.Size() - 1);
			for (int k = 0; k < spotX.Size() && spawned < want; k++)
			{
				int idx = (startIdx + k) % spotX.Size();
				Vector3 sp = (spotX[idx], spotY[idx], spotZ[idx]);
				double d = (sp - player.pos).Length();
				if (d < minDist || d > maxDist)
				{
					continue;
				}
				Name foeCls = SH_FactionHelper.PickHostileClass(false, false);
				Actor foe = Actor.Spawn(foeCls, sp, ALLOW_REPLACE);
				if (foe && IsSafeSpawnSpot(foe))
				{
					foe.SetOrigin((foe.pos.x, foe.pos.y, foe.floorz), false);
					foe.target = player;
					spawned++;
				}
				else if (foe)
				{
					foe.Destroy();
				}
			}
		}
		return spawned;
	}

	void InitMission(PlayerPawn player)
	{
		initialized = true;
		missionStartTic = level.time;
		spawnStartPos = player.pos;
		hasLeftSpawn = false;
		nextAmbushTic = level.time + 35 * 28;
		nextTrailTic = level.time + 70;
		missionMode = PickMissionMode();

		if (missionMode == MODE_EVAC)
		{
			modeLabel = "EVAC / EXTRACTION";
			Vector3 ex = PickFarthestSpot(player.pos, 320.0);
			extractBeacon = Actor.Spawn("SpaceHulkExtractBeacon", ex, ALLOW_REPLACE);
			if (extractBeacon)
			{
				extractBeacon.SetOrigin((ex.x, ex.y, extractBeacon.floorz), false);
			}
			evacCycling = false;
			evacTotalTicks = 2100; // 60 seconds
			evacTicksLeft = evacTotalTicks;
			PushComms("[Mission] EVAC: Fight to the extraction airlock and cycle the bay!", "sergeant", 4);
		}
		else if (missionMode == MODE_PURGE)
		{
			modeLabel = "PURGE BROOD NESTS";
			totalNests = 3;
			for (int i = 0; i < totalNests; i++)
			{
				Vector3 np = PickSpreadSpot(player.pos, nests, 380.0, 260.0);
				Actor nest = Actor.Spawn("SpaceHulkBroodNest", np, ALLOW_REPLACE);
				if (nest)
				{
					nest.SetOrigin((np.x, np.y, nest.floorz), false);
					nests.Push(nest);
				}
			}
			totalNests = nests.Size();
			PushComms(String.Format("[Mission] PURGE: Locate and destroy all %d Brood Nests!", totalNests), "sergeant", 4);
		}
		else if (missionMode == MODE_RELIC)
		{
			modeLabel = "RELIC RECOVERY";
			totalRelics = 3;
			for (int i = 0; i < totalRelics; i++)
			{
				Vector3 rp = PickSpreadSpot(player.pos, relics, 360.0, 260.0);
				Actor rel = Actor.Spawn("SpaceHulkRelic", rp, ALLOW_REPLACE);
				if (rel)
				{
					rel.SetOrigin((rp.x, rp.y, rel.floorz), false);
					relics.Push(rel);
				}
			}
			totalRelics = relics.Size();
			collectedRelics = 0;
			relicExtractReady = false;
			PushComms(String.Format("[Mission] RELICS: Recover %d Gene-Seed Relics, then extract!", totalRelics), "sergeant", 4);
		}
		else if (missionMode == MODE_ASSAULT)
		{
			modeLabel = "SECTOR ASSAULT";
			totalStrongpoints = (spotX.Size() >= 20) ? 4 : 3;
			capturedStrongpoints = 0;
			for (int i = 0; i < totalStrongpoints; i++)
			{
				Vector3 spPos = PickSpreadSpot(player.pos, strongpoints, 380.0, 320.0);
				Actor beacon = Actor.Spawn("SH_StrongpointBeacon", spPos, ALLOW_REPLACE);
				if (beacon)
				{
					beacon.SetOrigin((spPos.x, spPos.y, beacon.floorz), false);
					strongpoints.Push(beacon);
					strongpointCaptured.Push(0);
					strongpointProgress.Push(0.0);
					SpawnStrongpointGarrison(spPos, player, (i == totalStrongpoints - 1));
				}
			}
			totalStrongpoints = max(1, strongpoints.Size());
			nextAssaultSpawnTic = level.time + 240;
			PushComms(String.Format("[Mission] SECTOR ASSAULT: Push forward and capture all %d fortified strongpoints!", totalStrongpoints), "sergeant", 4);
		}
		else if (missionMode == MODE_SIEGE)
		{
			modeLabel = "GARRISON SIEGE";
			Vector3 sp = PickFarthestSpot(player.pos, 180.0);
			for (int i = 0; i < spotX.Size(); i++)
			{
				Vector3 cand = (spotX[i], spotY[i], spotZ[i]);
				double d = (cand - player.pos).Length();
				if (d >= 160.0 && d <= 520.0)
				{
					sp = cand;
					break;
				}
			}
			holdoutNode = Actor.Spawn("SpaceHulkHoldoutNode", sp, ALLOW_REPLACE);
			if (holdoutNode)
			{
				holdoutNode.SetOrigin((sp.x, sp.y, holdoutNode.floorz), false);
			}
			holdoutWave = 1;
			holdoutMaxWaves = 5;
			holdoutWaveTotalTicks = 840; // 24s per wave
			holdoutTicksLeft = holdoutWaveTotalTicks;
			nextHoldoutSpawnTic = level.time + 70;
			PushComms("[Mission] GARRISON SIEGE: Hold the stronghold line against 5 heavy assault waves!", "sergeant", 4);
		}
		else
		{
			modeLabel = "HOLDOUT / LAST STAND";
			Vector3 hp = PickFarthestSpot(player.pos, 180.0);
			// Prefer a spot closer to start (200..650u) so holdout starts fast
			for (int i = 0; i < spotX.Size(); i++)
			{
				Vector3 cand = (spotX[i], spotY[i], spotZ[i]);
				double d = (cand - player.pos).Length();
				if (d >= 180.0 && d <= 600.0)
				{
					hp = cand;
					break;
				}
			}
			holdoutNode = Actor.Spawn("SpaceHulkHoldoutNode", hp, ALLOW_REPLACE);
			if (holdoutNode)
			{
				holdoutNode.SetOrigin((hp.x, hp.y, holdoutNode.floorz), false);
			}
			holdoutWave = 1;
			holdoutMaxWaves = 4;
			holdoutWaveTotalTicks = 875; // 25s Wave 1
			holdoutTicksLeft = holdoutWaveTotalTicks;
			nextHoldoutSpawnTic = level.time + 70;
			PushComms("[Mission] HOLDOUT: Hold the sector through 4 escalating xenos waves!", "sergeant", 4);
		}
		SpawnGuardAllies(player);
		SpawnPromethiumBarrels(player);
		Console.Printf("[Mission] Operation stage=%d/%d (%s) perk=%d (%s) power_outages=%d", opStage, opTotalStages, opStageLabel, SH_PerkHelper.GetPerk(), SH_PerkHelper.PerkLabel(), CVar.FindCVar("sh_power_outages") ? CVar.FindCVar("sh_power_outages").GetInt() : 1);
		int mutInit = SH_FactionHelper.GetMutator();
		if (mutInit > 0)
		{
			PushComms("VOX: Mutator active - " .. SH_FactionHelper.MutatorLabel(mutInit), "sergeant", 3);
			Console.Printf("[Mutator] active=%d (%s)", mutInit, SH_FactionHelper.MutatorLabel(mutInit));
		}
		Console.Printf("[Mission] Initialized mode=%d (%s) force=%d (%s) faction=%d (%s) strongpoints=%d",
			missionMode, modeLabel,
			SH_ForceHelper.GetForceType(), SH_ForceHelper.ForceLabel(),
			SH_FactionHelper.GetEnemyFaction(), SH_FactionHelper.FactionLabel(),
			strongpoints.Size());
	}

	void CompleteMission()
	{
		if (missionState != STATE_ACTIVE) return;
		RestorePowerLights();

		// Multi-Map Operation stage transition (MAP01 -> MAP02 -> MAP03)
		if (opTotalStages >= 3 && opStage < opTotalStages)
		{
			int nextSt = opStage + 1;
			pendingNextMap = String.Format("MAP%02d", nextSt);
			stageAdvanceTic = level.time + 140;
			progressFrac = 1.0;
			string nextName = StageNameFor(nextSt);
			objectiveHeadline = String.Format("STAGE %d/%d CLEARED - ADVANCING TO %s", opStage, opTotalStages, nextName);
			objectiveSubline = "Reforming squad for next operation sector...";
			ambushAlertText = String.Format("STAGE %d/%d CLEARED - ADVANCING TO %s", opStage, opTotalStages, nextName);
			ambushAlertTicksLeft = 140;
			S_StartSound("misc/secret", CHAN_AUTO, CHANF_UI, 0.85, ATTN_NONE, 1.1);
			PushComms(String.Format("[Operation] Stage %d/%d cleared! Advancing to %s.", opStage, opTotalStages, nextName), "sergeant", 4);
			Console.Printf("[Operation] Stage %d/%d complete -> transitioning to %s", opStage, opTotalStages, pendingNextMap);
			return;
		}

		missionState = STATE_COMPLETE;
		missionEndTic = level.time;
		progressFrac = 1.0;
		objectiveHeadline = "MISSION COMPLETE";
		objectiveSubline = "Press [N] for Next Random Mission or [R] to Retry";
		S_StartSound("misc/i_pkup", CHAN_AUTO, CHANF_UI, 0.75, ATTN_NONE, 1.15);
		PushComms("[Mission] OBJECTIVE COMPLETE - Emperor protects!", "sergeant", 4);
		CVar secCv = CVar.FindCVar("sh_campaign_sector");
		int secId = secCv ? secCv.GetInt() : 0;
		SpaceHulkSquadHandler sqWin = SpaceHulkSquadHandler(EventHandler.Find("SpaceHulkSquadHandler"));
		if (sqWin) sqWin.LogSquadReport();
		Console.Printf("[CAMPAIGN_VICTORY] sector=%d mode=%d stages=%d", secId, missionMode, opTotalStages);
	}

	void SpawnApexBoss(PlayerPawn player)
	{
		if (bossSpawned || !player || spotX.Size() == 0) return;
		bossSpawned = true;
		Name bossCls = SH_FactionHelper.PickBossClass(missionMode);

		int startIdx = random(0, spotX.Size() - 1);
		Actor spawnedBoss = null;
		for (int k = 0; k < spotX.Size(); k++)
		{
			int idx = (startIdx + k * 5) % spotX.Size();
			Vector3 pt = (spotX[idx], spotY[idx], spotZ[idx]);
			double d = (pt.xy - player.pos.xy).Length();
			if (d < 420.0 || d > 1250.0) continue;
			Actor cand = Actor.Spawn(bossCls, pt, ALLOW_REPLACE);
			if (cand && cand.TestMobjLocation() && !cand.CheckSight(player))
			{
				spawnedBoss = cand;
				break;
			}
			if (cand) cand.Destroy();
		}
		// Fallback if every spot had LOS
		if (!spawnedBoss)
		{
			for (int k = 0; k < spotX.Size(); k++)
			{
				int idx = (startIdx + k * 3) % spotX.Size();
				Vector3 pt = (spotX[idx], spotY[idx], spotZ[idx]);
				double d = (pt.xy - player.pos.xy).Length();
				if (d < 360.0 || d > 1400.0) continue;
				Actor cand = Actor.Spawn(bossCls, pt, ALLOW_REPLACE);
				if (cand && cand.TestMobjLocation())
				{
					spawnedBoss = cand;
					break;
				}
				if (cand) cand.Destroy();
			}
		}

		if (spawnedBoss)
		{
			if (IsRelentlessBoss())
			{
				int relHp = int(spawnedBoss.health * 1.25);
				spawnedBoss.health = relHp;
				spawnedBoss.StartHealth = relHp;
			}
			spawnedBoss.target = player;
			activeBoss = spawnedBoss;
			SH_ApexBossBase ab = SH_ApexBossBase(spawnedBoss);
			bossTitle = (ab && ab.bossTitle.Length() > 0) ? ab.bossTitle : "APEX XENOS";
			ambushAlertText = "[AUSPEX] APEX XENOS SIGNATURE DETECTED - "..bossTitle.."!";
			ambushAlertTicksLeft = 175;
			S_StartSound("baron/sight", CHAN_AUTO, CHANF_UI, 0.85, ATTN_NONE, 0.78);
			PushComms("[Auspex] WARNING! "..bossTitle.." hunting in this sector! Focus fire!", "sergeant", 4);
			Console.Printf("[Boss] Spawned %s (%s) hp=%d", String.Format("%s", bossCls), bossTitle, spawnedBoss.health);
		}
	}

	void CaptureSectorLights()
	{
		if (lightsCaptured) return;
		lightsCaptured = true;
		savedSectorLights.Clear();
		for (int i = 0; i < level.Sectors.Size(); i++)
		{
			savedSectorLights.Push(level.Sectors[i].lightlevel);
		}
	}

	void RestorePowerLights()
	{
		if (!lightsCaptured || !powerOutActive) return;
		powerOutActive = false;
		int n = min(savedSectorLights.Size(), level.Sectors.Size());
		for (int i = 0; i < n; i++)
		{
			level.Sectors[i].SetLightLevel(savedSectorLights[i]);
		}
	}

	void SpawnGuardAllies(PlayerPawn player)
	{
		if (!player || spotX.Size() == 0) return;
		CVar cv = CVar.FindCVar("sh_guard_allies");
		if (!cv || !cv.GetBool()) return;

		int want = random(4, 6);
		Vector3 anchor = player.pos;
		bool hasAnchor = false;
		if (strongpoints.Size() > 0 && strongpoints[0] && !strongpoints[0].bDestroyed)
		{
			// Place PDF holdout near the first strongpoint or midpoint toward it
			anchor = (player.pos + strongpoints[0].pos) * 0.5;
			hasAnchor = true;
		}
		if (!hasAnchor)
		{
			for (int i = 0; i < spotX.Size(); i++)
			{
				Vector3 pt = (spotX[i], spotY[i], spotZ[i]);
				double d = (pt.xy - player.pos.xy).Length();
				if (d >= 360.0 && d <= 1050.0)
				{
					anchor = pt;
					hasAnchor = true;
					break;
				}
			}
		}
		if (!hasAnchor) return;

		int placed = 0;
		for (int k = 0; k < want * 10 && placed < want; k++)
		{
			double ang = k * 55.0 + frandom(-20.0, 20.0);
			double dist = frandom(28.0, 110.0);
			Vector3 sp = anchor + (cos(ang) * dist, sin(ang) * dist, 0);
			if (!Level.IsPointInLevel(sp)) continue;
			Actor g = Actor.Spawn("SH_ImperialGuard", sp, ALLOW_REPLACE);
			if (!g) continue;
			g.SetOrigin((g.pos.x, g.pos.y, g.floorz), false);
			if (!g.TestMobjLocation() || !g.CheckSight(player))
			{
				g.Destroy();
				continue;
			}
			SH_ImperialGuard ig = SH_ImperialGuard(g);
			if (ig)
			{
				ig.postPos = g.pos;
				ig.postCaptured = true;
			}
			guardAllies.Push(g);
			placed++;
		}
		if (placed > 0)
		{
			Console.Printf("[Guard] Deployed %d Imperial Guard/PDF defenders", placed);
		}
	}

	void SpawnPromethiumBarrels(PlayerPawn player)
	{
		if (!player || spotX.Size() == 0) return;
		CVar cv = CVar.FindCVar("sh_dynamic_events");
		if (cv && !cv.GetBool()) return;

		int want = clamp(spotX.Size() / 3, 6, 12);
		int startIdx = random(0, spotX.Size() - 1);
		int stride = max(1, spotX.Size() / max(1, want));
		int placed = 0;
		for (int k = 0; k < spotX.Size() && placed < want; k++)
		{
			int idx = (startIdx + k * stride) % spotX.Size();
			Vector3 pt = (spotX[idx], spotY[idx], spotZ[idx]);
			if ((pt.xy - player.pos.xy).Length() < 220.0) continue;
			Vector3 sp = pt + (frandom(-48.0, 48.0), frandom(-48.0, 48.0), 0);
			Actor brl = Actor.Spawn("SH_PromethiumBarrel", sp, ALLOW_REPLACE);
			if (!brl) continue;
			if (!brl.TestMobjLocation())
			{
				brl.Destroy();
				continue;
			}
			brl.SetOrigin((brl.pos.x, brl.pos.y, brl.floorz), false);
			placed++;
		}
		promethiumSpawned = placed;
		if (placed > 0)
		{
			Console.Printf("[Events] Spawned %d explosive promethium barrels", placed);
		}
	}

	void TickDynamicEvents(PlayerPawn player)
	{
		if (!player || player.health <= 0) return;

		// 1. Entrenched PDF comms callout when player approaches their holdout
		if (!pdfContacted && guardAllies.Size() > 0 && (level.time % 15) == 0)
		{
			for (int i = 0; i < guardAllies.Size(); i++)
			{
				Actor g = guardAllies[i];
				if (g && !g.bDestroyed && g.health > 0 && player.Distance2D(g) <= 380.0)
				{
					pdfContacted = true;
					PushComms("[PDF] Astartes sighted! Hold the barricade!", "sergeant", 4);
					break;
				}
			}
		}

		// 2. Orbital Drop Pod Reinforcements (once per map in Sector Assault / Garrison Siege under heavy pressure)
		CVar cv = CVar.FindCVar("sh_dynamic_events");
		if (cv && !cv.GetBool()) return;
		if (dropPodTriggered) return;
		if (missionMode != MODE_ASSAULT && missionMode != MODE_SIEGE) return;
		if (level.time - missionStartTic < 1575) return; // 45 seconds in-map
		if ((level.time % 35) != 0) return;

		SpaceHulkSquadHandler sq = SpaceHulkSquadHandler(EventHandler.Find("SpaceHulkSquadHandler"));
		int downAllies = sq ? sq.CountDownAllies() : 0;
		int maxHp = max(100, player.MaxHealth);
		bool lowPlayer = (player.health * 100 / maxHp) < 45;
		if (downAllies < 2 && !lowPlayer) return;

		// Find an open drop zone 140..320u from player
		Vector3 podPos = player.pos;
		bool foundPod = false;
		for (int t = 0; t < 16; t++)
		{
			double ang = player.angle + t * 22.5;
			double dist = 160.0 + (t % 3) * 55.0;
			Vector3 cand = player.pos + (cos(ang) * dist, sin(ang) * dist, 0);
			Actor probe = Actor.Spawn("SH_DropPodImpact", cand);
			if (probe)
			{
				if (probe.TestMobjLocation())
				{
					podPos = (probe.pos.x, probe.pos.y, probe.floorz);
					foundPod = true;
					break;
				}
				probe.Destroy();
			}
		}
		if (!foundPod)
		{
			Actor.Spawn("SH_DropPodImpact", player.pos);
			podPos = player.pos;
		}

		dropPodTriggered = true;
		int added = sq ? sq.SpawnDropPodReinforcements(player, podPos) : 0;
		ambushAlertText = "[ORBITAL] DROP POD INBOUND - ASTARTES REINFORCEMENTS ON DECK!";
		ambushAlertTicksLeft = 175;
		PushComms("[ORBITAL] Drop Pod inbound - reinforcements on deck!", "sergeant", 4);
		Console.Printf("[Events] Drop Pod deployed +%d Astartes reinforcements", added);
	}

	void TickPowerOutage()
	{
		// Lights Out mutator: permanent deep blackout (torches & flares still shine).
		if (SH_FactionHelper.GetMutator() == 1)
		{
			if (!lightsCaptured) CaptureSectorLights();
			if (!powerOutActive)
			{
				powerOutActive = true;
				ambushAlertText = "[AUSPEX] LIGHTS OUT - FLARES & TORCHES!";
				ambushAlertTicksLeft = 150;
				Console.Printf("[Mutator] Lights Out: permanent blackout");
			}
			if ((level.time % 4) == 0)
			{
				int ln = min(savedSectorLights.Size(), level.Sectors.Size());
				for (int i = 0; i < ln; i++)
				{
					level.Sectors[i].SetLightLevel(min(savedSectorLights[i], 22));
				}
			}
			return;
		}

		CVar cv = CVar.FindCVar("sh_power_outages");
		if (cv && !cv.GetBool()) return;
		if (!lightsCaptured) CaptureSectorLights();

		if (!powerOutActive)
		{
			if (level.time >= nextPowerOutTic)
			{
				powerOutActive = true;
				powerRestoreTic = level.time + 35 * random(18, 24);
				ambushAlertText = "[AUSPEX] POWER GRID FAILURE - FLARES & TORCHES!";
				ambushAlertTicksLeft = 150;
				S_StartSound("doors/dr1_clos", CHAN_AUTO, CHANF_UI, 0.72, ATTN_NONE, 0.55);
				S_StartSound("hulk/auspex/ping", CHAN_AUTO, CHANF_UI, 0.55, ATTN_NONE, 0.62);
				PushComms("[Auspex] Power grid failure! Engage torches and flares!", "sergeant", 4);
				Console.Printf("[Power] Blackout started at t=%d", level.time);
			}
			return;
		}

		int n = min(savedSectorLights.Size(), level.Sectors.Size());
		if (level.time >= powerRestoreTic)
		{
			RestorePowerLights();
			nextPowerOutTic = level.time + 35 * random(80, 125);
			S_StartSound("hulk/auspex/ping", CHAN_AUTO, CHANF_UI, 0.45, ATTN_NONE, 1.15);
			PushComms("[Auspex] Auxiliary power restored.", "sergeant", 3);
			Console.Printf("[Power] Blackout ended at t=%d", level.time);
			return;
		}

		// Brief 2-second flicker at start, then deep blackout
		int elapsed = powerRestoreTic - level.time;
		bool flicker = (elapsed > 35 * 16) && ((level.time % 8) < 4);
		if ((level.time % 4) == 0)
		{
			for (int i = 0; i < n; i++)
			{
				int orig = savedSectorLights[i];
				int targetLvl = flicker ? min(orig, 56) : min(orig, 26);
				level.Sectors[i].SetLightLevel(targetLvl);
			}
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
			if (initialized && missionState == STATE_ACTIVE && players[0].mo && (players[0].mo.health <= 0 || players[0].playerstate == PST_DEAD))
			{
				missionState = STATE_FAILED;
				missionEndTic = level.time;
			}
			return;
		}

		if (!initialized && level.time >= 16)
		{
			InitMission(player);
		}
		if (!reinforced && level.time >= 20)
		{
			ReinforceHostiles(player);
		}
		if (level.time == 24)
		{
			PurgeWallStuckHostiles();
		}
		if (!initialized || missionState != STATE_ACTIVE)
		{
			return;
		}

		if (missionMode == MODE_EVAC)
		{
			TickEvac(player);
		}
		else if (missionMode == MODE_PURGE)
		{
			TickPurge(player);
		}
		else if (missionMode == MODE_RELIC)
		{
			TickRelic(player);
		}
		else if (missionMode == MODE_HOLDOUT)
		{
			TickHoldout(player);
		}
		else if (missionMode == MODE_ASSAULT)
		{
			TickAssault(player);
		}
		else if (missionMode == MODE_SIEGE)
		{
			TickSiege(player);
		}

		if (stageAdvanceTic > 0)
		{
			if (level.time >= stageAdvanceTic && pendingNextMap.Length() > 0)
			{
				string goMap = pendingNextMap;
				stageAdvanceTic = 0;
				pendingNextMap = "";
				level.ChangeLevel(goMap, 0, CHANGELEVEL_NOINTERMISSION);
			}
			return;
		}

		if (activeBoss && (activeBoss.bDestroyed || activeBoss.health <= 0))
		{
			PushComms("[Auspex] "..bossTitle.." SLAIN! For the Emperor!", "sergeant", 4);
			activeBoss = null;
		}

		TickAiDirector(player);
		TickRearAmbush(player);
		TickPowerOutage();
		TickDynamicEvents(player);
	}

	bool IsRelentlessBoss()
	{
		CVar cv = CVar.FindCVar("sh_boss_intensity");
		return (cv && cv.GetInt() >= 1);
	}

	void TickAiDirector(PlayerPawn player)
	{
		CVar cvDir = CVar.FindCVar("sh_ai_director");
		dirEnabled = (!cvDir || cvDir.GetBool());
		if (!dirEnabled)
		{
			dirPhase = 0;
			return;
		}

		// Relentless Boss Intensity: second Apex Boss wave in long modes once first boss falls
		if (IsRelentlessBoss() && bossSpawned && bossSecondSpawned == 0 && !activeBoss)
		{
			if ((missionMode == MODE_HOLDOUT || missionMode == MODE_ASSAULT || missionMode == MODE_SIEGE) && (level.time - missionStartTic) > 35 * 25)
			{
				bossSecondSpawned = 1;
				bossSpawned = false;
				SpawnApexBoss(player);
				SpaceHulkHudHandler.SendVox("VOX: Second Apex signature detected!", Font.CR_RED);
			}
		}

		dirPhaseTics++;
		int maxHp = max(100, player.SpawnHealth());
		int hpPct = (player.health * 100) / maxHp;

		if ((level.time % 35) == 0)
		{
			int nearFoes = CountNearbyHostiles(player, 620.0);
			if (dirPhase == 2)
			{
				dirIntensity = max(0.0, dirIntensity - 2.8);
			}
			else if (nearFoes == 0)
			{
				dirIntensity = max(0.0, dirIntensity - 0.25);
			}
			else
			{
				dirIntensity = min(100.0, dirIntensity + min(4.5, nearFoes * 0.6));
			}
			if (hpPct < 45 && dirPhase != 2)
			{
				dirIntensity = min(100.0, dirIntensity + 6.0);
			}
		}

		if (dirPhase == 0)
		{
			// BUILD-UP -> PEAK SURGE
			if (hasLeftSpawn && (dirIntensity >= 68.0 || dirPhaseTics >= 35 * 48))
			{
				dirPhase = 1;
				dirPhaseTics = 0;
				int surgeWant = 3 + GetSwarmLevel();
				int sp = SpawnRearAmbush(player, surgeWant);
				if (sp <= 0) sp = SpawnSwarm(player, surgeWant, 380.0, 1100.0);
				SpaceHulkHudHandler.SendVox("VOX: Director surge incoming!", Font.CR_ORANGE);
			}
		}
		else if (dirPhase == 1)
		{
			// PEAK SURGE -> BREATHER
			if (dirPhaseTics >= 35 * 19 || (dirPhaseTics >= 35 * 5 && hpPct < 35))
			{
				dirPhase = 2;
				dirPhaseTics = 0;
				SpaceHulkHudHandler.SendVox("VOX: Contact lull - regroup and heal.", Font.CR_GREEN);
			}
		}
		else
		{
			// BREATHER -> BUILD-UP
			if (dirPhaseTics >= 35 * 22)
			{
				dirPhase = 0;
				dirPhaseTics = 0;
				dirIntensity = min(dirIntensity, 28.0);
			}
		}
	}

	void SetObjectivePoint(Vector3 pt)
	{
		haveObjective = true;
		objectiveX = pt.x;
		objectiveY = pt.y;
		objectiveZ = pt.z;
	}

	void TickEvac(PlayerPawn player)
	{
		if (!extractBeacon || extractBeacon.bDestroyed)
		{
			CompleteMission();
			return;
		}
		SetObjectivePoint(extractBeacon.pos);
		double dist = player.Distance3D(extractBeacon);

		if (!evacCycling)
		{
			objectiveHeadline = "REACH EXTRACTION AIRLOCK";
			objectiveSubline = "Fight through the hulk and activate the evac beacon";
			progressFrac = 0.0;
			if (dist <= EXTRACT_RADIUS)
			{
				evacCycling = true;
				SpaceHulkExtractBeacon eb = SpaceHulkExtractBeacon(extractBeacon);
				if (eb) eb.cycling = true;
				evacWave = 0;
				evacWaveSpawned = 0;
				// First wave is announced shortly after the bay starts cycling.
				nextEvacWaveTic = level.time + 150;
				evacWaveWarnTic = nextEvacWaveTic - 60;
				PushComms("[Evac] Airlock cycling! Hold the bay, the brood will come for us!", "sergeant", 4);
			}
		}
		else
		{
			bool inside = dist <= EXTRACT_RADIUS * 2.2;
			if (inside)
			{
				evacTicksLeft--;
			}
			int secLeft = max(0, (evacTicksLeft + 34) / 35);
			double progress = clamp(1.0 - (double(evacTicksLeft) / double(max(1, evacTotalTicks))), 0.0, 1.0);
			progressFrac = progress;

			// Escalating holdout waves: bursts get bigger and arrive sooner as the timer winds down.
			if (evacWaveWarnTic > 0 && level.time >= evacWaveWarnTic)
			{
				evacWaveWarnTic = 0;
				S_StartSound("hulk/tools/doorbash", CHAN_AUTO, CHANF_UI, 0.55, ATTN_NONE, 0.62);
				PushComms(String.Format("[Auspex] Wave %d inbound! Movement in the corridors, watch the approaches!", evacWave + 1), "sergeant", 3);
			}
			if (level.time >= nextEvacWaveTic)
			{
				evacWave++;
				int burst = 3 + int(progress * 6.0) + min(evacWave, 3); // ~4 early, up to ~12 late
				int cap = 14 + int(progress * 8.0);                     // 14 -> 22 active hostiles
				int spawned = SpawnEvacWave(player, extractBeacon, burst, cap);
				evacWaveSpawned += spawned;
				int gap = int(330.0 - progress * 150.0);                 // ~9.5s -> ~5s between waves
				nextEvacWaveTic = level.time + max(150, gap);
				evacWaveWarnTic = (evacTicksLeft > 260) ? nextEvacWaveTic - 60 : 0;
				if (spawned > 0)
				{
					S_StartSound("hulk/tools/charge", CHAN_AUTO, CHANF_UI, 0.6, ATTN_NONE, 0.8);
				}
				Console.Printf("[Evac] wave %d progress %.2f burst %d spawned %d active %d",
					evacWave, progress, burst, spawned, CountActiveHostiles());
			}

			objectiveHeadline = inside
				? String.Format("HOLD AIRLOCK - BAY CYCLING (%ds)", secLeft)
				: String.Format("RETURN TO AIRLOCK ZONE! (%ds)", secLeft);
			if (evacWaveWarnTic == 0 && level.time < nextEvacWaveTic && nextEvacWaveTic - level.time <= 60 && evacTicksLeft > 260)
			{
				objectiveSubline = String.Format("WAVE %d INCOMING - cover the corridor approaches", evacWave + 1);
			}
			else if (evacWave > 0)
			{
				objectiveSubline = String.Format("Wave %d hit - hold the chokepoints, weld flank bulkheads", evacWave);
			}
			else
			{
				objectiveSubline = "Seal bulkheads or hold the chokepoint until extraction";
			}

			if (!bossSpawned && progress >= 0.65)
			{
				SpawnApexBoss(player);
			}
			if (evacTicksLeft <= 0)
			{
				CompleteMission();
			}
		}
	}

	// Holdout wave for Evac: spawn from distant, out-of-sight corridor spots so
	// Genestealers rush in through the halls instead of appearing on top of the squad.
	int SpawnEvacWave(PlayerPawn player, Actor anchor, int count, int cap)
	{
		if (!player) return 0;
		int live = CountActiveHostiles();
		int room = min(MAX_ACTIVE_HOSTILES, cap) - live;
		if (room <= 0) return 0;
		int want = min(count, room);
		int spawned = 0;
		Vector3 focus = anchor && !anchor.bDestroyed ? anchor.pos : player.pos;

		// Pass 0: strict (hidden, 420..1500 from bay). Pass 1: relaxed if the layout is cramped.
		for (int pass = 0; pass < 2 && spawned < want; pass++)
		{
			double minD = pass == 0 ? 420.0 : 300.0;
			double maxD = pass == 0 ? 1500.0 : 2200.0;
			if (spotX.Size() == 0) break;
			int startIdx = random(0, spotX.Size() - 1);
			int stride = spotX.Size() > 7 ? 7 : 1; // spread picks around the bay rather than clustering
			for (int k = 0; k < spotX.Size() && spawned < want; k++)
			{
				int idx = (startIdx + k * stride) % spotX.Size();
				Vector3 sp = (spotX[idx], spotY[idx], spotZ[idx]);
				double dBay = (sp.xy - focus.xy).Length();
				double dPlayer = (sp.xy - player.pos.xy).Length();
				if (dBay < minD || dBay > maxD || dPlayer < minD)
				{
					continue;
				}
				Name evacCls = SH_FactionHelper.PickHostileClass(false, (evacWave >= 3));
				Actor foe = Actor.Spawn(evacCls, sp, ALLOW_REPLACE);
				if (!foe) continue;
				if (!IsSafeSpawnSpot(foe))
				{
					foe.Destroy();
					continue;
				}
				foe.SetOrigin((foe.pos.x, foe.pos.y, foe.floorz), false);
				if (pass == 0 && (player.CheckSight(foe) || (anchor && !anchor.bDestroyed && anchor.CheckSight(foe) && dBay < 900.0)))
				{
					foe.Destroy();
					continue;
				}
				if (pass == 1 && player.CheckSight(foe) && dPlayer < 800.0)
				{
					foe.Destroy();
					continue;
				}
				foe.target = player;
				spawned++;
			}
		}
		return spawned;
	}

	void TickPurge(PlayerPawn player)
	{
		int alive = 0;
		Actor nearest = null;
		double bestDist = 999999.0;

		for (int i = 0; i < nests.Size(); i++)
		{
			Actor n = nests[i];
			if (!n || n.bDestroyed || n.health <= 0)
			{
				continue;
			}
			alive++;
			double d = player.Distance3D(n);
			if (d < bestDist)
			{
				bestDist = d;
				nearest = n;
			}
			// Periodically spawn a defender from active nests when J is nearby
			SpaceHulkBroodNest bn = SpaceHulkBroodNest(n);
			if (bn && level.time >= bn.nextSpawnTic)
			{
				bn.nextSpawnTic = level.time + random(350, 560);
				if (d <= 1100.0 && CountActiveHostiles() < MAX_ACTIVE_HOSTILES)
				{
					Vector3 sp = bn.pos + (frandom(-48, 48), frandom(-48, 48), 0);
					Actor foe = Actor.Spawn("Genestealer1", sp);
					if (foe && IsSafeSpawnSpot(foe))
					{
						foe.target = player;
					}
					else if (foe)
					{
						foe.Destroy();
					}
				}
			}
		}

		int destroyed = max(0, totalNests - alive);
		progressFrac = totalNests > 0 ? (double(destroyed) / double(totalNests)) : 1.0;

		if (!bossSpawned && alive == 1 && totalNests >= 2)
		{
			SpawnApexBoss(player);
		}
		if (alive <= 0)
		{
			CompleteMission();
			return;
		}
		if (nearest)
		{
			SetObjectivePoint(nearest.pos);
		}
		objectiveHeadline = String.Format("DESTROY BROOD NESTS (%d / %d)", destroyed, totalNests);
		objectiveSubline = "Shoot or cleave pulsing purple Brood Nests to purge the hive";
	}

	void TickRelic(PlayerPawn player)
	{
		if (!relicExtractReady)
		{
			Actor nearest = null;
			double bestDist = 999999.0;
			int remaining = 0;

			for (int i = 0; i < relics.Size(); i++)
			{
				SpaceHulkRelic r = SpaceHulkRelic(relics[i]);
				if (!r || r.bDestroyed || r.collected)
				{
					continue;
				}
				double d = player.Distance3D(r);
				if (d <= RELIC_RADIUS)
				{
					r.collected = true;
					r.A_RemoveLight("relicglow");
					r.Destroy();
					collectedRelics++;
					S_StartSound("misc/i_pkup", CHAN_AUTO, CHANF_UI, 0.70, ATTN_NONE, 1.2);
					PushComms(String.Format("[Relic] Gene-Seed secured (%d / %d)!", collectedRelics, totalRelics), "apothecary", 3);
					SpawnSwarm(player, 4, 300.0, 1100.0);
					continue;
				}
				remaining++;
				if (d < bestDist)
				{
					bestDist = d;
					nearest = r;
				}
			}

			progressFrac = totalRelics > 0 ? (double(collectedRelics) / double(totalRelics + 1)) : 0.0;
			if (remaining <= 0)
			{
				relicExtractReady = true;
				Vector3 ex = PickFarthestSpot(player.pos, 360.0);
				extractBeacon = Actor.Spawn("SpaceHulkExtractBeacon", ex, ALLOW_REPLACE);
				if (extractBeacon)
				{
					extractBeacon.SetOrigin((ex.x, ex.y, extractBeacon.floorz), false);
				}
				PushComms("[Relic] All Gene-Seed secured! Fight to the Extraction Airlock!", "sergeant", 4);
				SpawnSwarm(player, 6, 360.0, 1400.0);
			}
			else
			{
				if (nearest) SetObjectivePoint(nearest.pos);
				objectiveHeadline = String.Format("RECOVER GENE-SEED RELICS (%d / %d)", collectedRelics, totalRelics);
				objectiveSubline = "Follow Auspex cyan marker to recover Chapter relics";
			}
		}
		else
		{
			if (!extractBeacon || extractBeacon.bDestroyed)
			{
				CompleteMission();
				return;
			}
			SetObjectivePoint(extractBeacon.pos);
			progressFrac = 0.85;
			objectiveHeadline = "EXTRACT WITH GENE-SEED";
			objectiveSubline = "Reach the golden extraction beacon";
			if (player.Distance3D(extractBeacon) <= EXTRACT_RADIUS)
			{
				CompleteMission();
			}
		}
	}

	void TickHoldout(PlayerPawn player)
	{
		if (holdoutNode && !holdoutNode.bDestroyed)
		{
			SetObjectivePoint(holdoutNode.pos);
		}
		else
		{
			haveObjective = false;
		}

		holdoutTicksLeft--;
		if (level.time >= nextHoldoutSpawnTic)
		{
			nextHoldoutSpawnTic = level.time + max(240, 380 - holdoutWave * 35);
			SpawnSwarm(player, 4 + holdoutWave * 2, 320.0, 1300.0);
		}

		int secLeft = max(0, (holdoutTicksLeft + 34) / 35);
		double waveFrac = 1.0 - (double(max(0, holdoutTicksLeft)) / double(max(1, holdoutWaveTotalTicks)));
		progressFrac = clamp((double(holdoutWave - 1) + waveFrac) / double(holdoutMaxWaves), 0.0, 1.0);
		objectiveHeadline = String.Format("HOLDOUT - WAVE %d / %d (%ds)", holdoutWave, holdoutMaxWaves, secLeft);
		objectiveSubline = "Hold your ground and weld flank bulkheads";

		if (holdoutTicksLeft <= 0)
		{
			if (holdoutWave >= holdoutMaxWaves)
			{
				CompleteMission();
			}
			else
			{
				holdoutWave++;
				holdoutWaveTotalTicks = 700 + holdoutWave * 175; // 30s, 35s, 40s
				holdoutTicksLeft = holdoutWaveTotalTicks;
				nextHoldoutSpawnTic = level.time + 70;
				PushComms(String.Format("[Holdout] Wave %d incoming! Brace the perimeter!", holdoutWave), "sergeant", 3);
				SpawnSwarm(player, 5 + holdoutWave * 2, 340.0, 1300.0);
			}
		}
	}
	int GetSwarmLevel()
	{
		CVar cv = CVar.FindCVar("sh_swarm_level");
		if (!cv) return 2;
		return clamp(cv.GetInt(), 1, 3);
	}

	void RecordTrailSpot(PlayerPawn player)
	{
		if (!player || level.time < nextTrailTic) return;
		nextTrailTic = level.time + 90;
		int sz = trailX.Size();
		if (sz > 0)
		{
			Vector2 last = (trailX[sz - 1], trailY[sz - 1]);
			if ((player.pos.xy - last).Length() < 128.0) return;
		}
		if (sz >= 32)
		{
			trailX.Delete(0);
			trailY.Delete(0);
			trailZ.Delete(0);
		}
		trailX.Push(player.pos.x);
		trailY.Push(player.pos.y);
		trailZ.Push(player.pos.z);
	}

	int CountNearbyHostiles(PlayerPawn player, double radius)
	{
		int n = 0;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!mo || mo.bDestroyed || !mo.bIsMonster || mo.bFriendly || mo.health <= 0 || (mo is "PlayerPawn"))
			{
				continue;
			}
			if ((mo.pos.xy - player.pos.xy).Length() <= radius)
			{
				n++;
			}
		}
		return n;
	}

	void TickRearAmbush(PlayerPawn player)
	{
		if (!player || missionState != STATE_ACTIVE)
		{
			return;
		}
		if (ambushAlertTicksLeft > 0)
		{
			ambushAlertTicksLeft--;
		}

		RecordTrailSpot(player);

		if (!hasLeftSpawn)
		{
			if ((player.pos.xy - spawnStartPos.xy).Length() >= 260.0)
			{
				hasLeftSpawn = true;
				int swarmLvl = GetSwarmLevel();
				int minGap = swarmLvl == 3 ? 35 * 20 : (swarmLvl == 1 ? 35 * 32 : 35 * 24);
				int maxGap = swarmLvl == 3 ? 35 * 30 : (swarmLvl == 1 ? 35 * 44 : 35 * 34);
				if (SH_FactionHelper.GetMutator() == 2)
				{
					minGap = int(minGap * 0.6);
					maxGap = int(maxGap * 0.6);
				}
				nextAmbushTic = level.time + random(minGap, maxGap);
			}
			return;
		}

		if (dirEnabled && dirPhase == 2)
		{
			return;
		}

		if (level.time < nextAmbushTic)
		{
			return;
		}

		int swarmLvl = GetSwarmLevel();
		int nearbyCap = 20 + swarmLvl * 6; // 26 / 32 / 38 nearby hostiles
		int nearby = CountNearbyHostiles(player, 1400.0);
		int totalLive = CountActiveHostiles();
		if (nearby >= nearbyCap || totalLive >= 880)
		{
			nextAmbushTic = level.time + 35 * 10;
			return;
		}

		int packSize = swarmLvl == 3 ? random(5, 6) : (swarmLvl == 1 ? random(3, 4) : random(4, 5));
		if (SH_FactionHelper.GetMutator() == 2) packSize += 2; // Hunting Grounds: +2 stalkers per wave
		int room = min(nearbyCap - nearby, 880 - totalLive);
		packSize = min(packSize, room);
		int spawned = SpawnRearAmbush(player, packSize);

		int nextMin = swarmLvl == 3 ? 35 * 22 : (swarmLvl == 1 ? 35 * 36 : 35 * 28);
		int nextMax = swarmLvl == 3 ? 35 * 32 : (swarmLvl == 1 ? 35 * 46 : 35 * 42);
		if (SH_FactionHelper.GetMutator() == 2)
		{
			// Hunting Grounds: ambushes fire ~40% faster.
			nextMin = int(nextMin * 0.6);
			nextMax = int(nextMax * 0.6);
		}
		if (spawned > 0)
		{
			ambushCount++;
			ambushAlertText = "[AUSPEX] REAR CONTACT - AMBUSH BEHIND!";
			ambushAlertTicksLeft = 130;
			S_StartSound("hulk/auspex/ping", CHAN_AUTO, CHANF_UI, 0.58, ATTN_NONE, 1.46);
			int ambFac = SH_FactionHelper.GetEnemyFaction();
		string ambFoe = "Genestealers";
		if (ambFac == 1) ambFoe = "Cultists";
		else if (ambFac == 2) ambFoe = "Brood flankers";
		else if (ambFac == 3) ambFoe = "Chaos raiders";
		else if (ambFac == 4) ambFoe = "Ork boarders";
			PushComms(String.Format("[AUSPEX] Rear contact! %d %s flanking from behind!", spawned, ambFoe), "sergeant", 3);
			nextAmbushTic = level.time + random(nextMin, nextMax);
		}
		else
		{
			nextAmbushTic = level.time + 35 * 12;
		}
	}

	int SpawnRearAmbush(PlayerPawn player, int want)
	{
		if (!player || want <= 0) return 0;
		Vector2 fwd = (cos(player.angle), sin(player.angle));
		int spawned = 0;

		// Pass 0: prefer player's recently cleared corridor trail behind them
		for (int i = trailX.Size() - 1; i >= 0 && spawned < want; i--)
		{
			Vector3 base = (trailX[i], trailY[i], trailZ[i]);
			Vector2 delta = base.xy - player.pos.xy;
			double dist = delta.Length();
			if (dist < 380.0 || dist > 1200.0) continue;
			double fwdDot = (delta.x * fwd.x + delta.y * fwd.y) / dist;
			if (fwdDot >= -0.2) continue;

			// Spawn 1-2 stalkers around this cleared rear corridor point
			for (int tries = 0; tries < 4 && spawned < want; tries++)
			{
				double ox = frandom(-56.0, 56.0);
				double oy = frandom(-56.0, 56.0);
				Name ambCls0 = SH_FactionHelper.PickHostileClass(false, false);
				Actor foe = Actor.Spawn(ambCls0, (base.x + ox, base.y + oy, base.z), ALLOW_REPLACE);
				if (!foe) continue;
				if (!IsSafeSpawnSpot(foe) || player.CheckSight(foe))
				{
					foe.Destroy();
					continue;
				}
				foe.SetOrigin((foe.pos.x, foe.pos.y, foe.floorz), false);
				foe.target = player;
				foe.LastHeard = player;
				State seeSt = foe.FindState("See");
				if (seeSt) foe.SetState(seeSt);
				spawned++;
			}
		}

		// Pass 1: fall back to map spots strictly behind the player and out of direct LOS
		if (spawned < want && spotX.Size() > 0)
		{
			int startIdx = random(0, spotX.Size() - 1);
			int stride = spotX.Size() > 5 ? 5 : 1;
			for (int k = 0; k < spotX.Size() && spawned < want; k++)
			{
				int idx = (startIdx + k * stride) % spotX.Size();
				Vector3 sp = (spotX[idx], spotY[idx], spotZ[idx]);
				Vector2 delta = sp.xy - player.pos.xy;
				double dist = delta.Length();
				if (dist < 380.0 || dist > 1200.0) continue;
				double fwdDot = (delta.x * fwd.x + delta.y * fwd.y) / dist;
				if (fwdDot >= -0.2) continue;

				Name ambCls1 = SH_FactionHelper.PickHostileClass(false, false);
				Actor foe = Actor.Spawn(ambCls1, sp, ALLOW_REPLACE);
				if (!foe) continue;
				if (!IsSafeSpawnSpot(foe) || player.CheckSight(foe))
				{
					foe.Destroy();
					continue;
				}
				foe.SetOrigin((foe.pos.x, foe.pos.y, foe.floorz), false);
				foe.target = player;
				foe.LastHeard = player;
				State seeSt = foe.FindState("See");
				if (seeSt) foe.SetState(seeSt);
				spawned++;
			}
		}
		return spawned;
	}

	// Comprehensive wall/void/ceiling clearance check for enemy spawns
	bool IsSafeSpawnSpot(Actor foe)
	{
		if (!foe || foe.bDestroyed) return false;
		if (!level.IsPointInLevel(foe.pos)) return false;
		foe.SetOrigin((foe.pos.x, foe.pos.y, foe.floorz), false);
		if (foe.ceilingz - foe.floorz < foe.height + 4.0) return false;
		if (!foe.TestMobjLocation()) return false;
		double probe = max(8.0, foe.radius * 0.65);
		if (!foe.CheckMove((foe.pos.x + probe, foe.pos.y), false) &&
			!foe.CheckMove((foe.pos.x - probe, foe.pos.y), false)) return false;
		if (!foe.CheckMove((foe.pos.x, foe.pos.y + probe), false) &&
			!foe.CheckMove((foe.pos.x, foe.pos.y - probe), false)) return false;
		return true;
	}

	// One-time sweep to remove any Obsidian-placed or initial enemies wedged inside walls
	void PurgeWallStuckHostiles()
	{
		Array<Actor> bad;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!mo || mo.bDestroyed || !mo.bIsMonster || mo.bFriendly || mo.health <= 0) continue;
			if (mo is "PlayerPawn") continue;
			bool stuck = false;
			if (!level.IsPointInLevel(mo.pos)) stuck = true;
			else if (mo.ceilingz - mo.floorz < mo.height) stuck = true;
			else if (!mo.TestMobjLocation()) stuck = true;
			if (stuck) bad.Push(mo);
		}
		for (int i = 0; i < bad.Size(); i++)
		{
			if (bad[i] && !bad[i].bDestroyed) bad[i].Destroy();
		}
		if (bad.Size() > 0)
		{
			Console.Printf("[SpawnGuard] Removed %d wall-stuck hostile(s)", bad.Size());
		}
	}

	// Map-load swarm reinforcement scaled by sh_swarm_level (1=Standard, 2=Relentless, 3=Overwhelming).
	void ReinforceHostiles(PlayerPawn player)
	{
		reinforced = true;
		int swarmLvl = GetSwarmLevel();
		if (swarmLvl <= 1)
		{
			Console.Printf("[Swarm] standard density (sh_swarm_level=1), no extra reinforcement");
			return;
		}
		int cap = swarmLvl >= 3 ? 850 : 700;
		int mult = swarmLvl >= 3 ? 3 : 2;
		Array<Actor> spots;
		int live = 0;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!mo || mo.bDestroyed || !mo.bIsMonster || mo.bFriendly || mo.health <= 0) continue;
			if (mo is "PlayerPawn") continue;
			live++;
			spots.Push(mo);
		}
		if (spots.Size() == 0) return;
		int want = live * mult;
		int spawned = 0;
		int guard = 0;
		int idx = random(0, spots.Size() - 1);
		while (spawned < want && live + spawned < cap && guard < spots.Size() * 6)
		{
			guard++;
			idx = (idx + 1 + random(0, 2)) % spots.Size();
			Vector3 base = spots[idx].pos;
			if ((base.xy - player.pos.xy).Length() < 384.0) continue;
			double ang = frandom(0, 360);
			double dist = frandom(40, 140);
			Vector3 sp = base + (cos(ang) * dist, sin(ang) * dist, 0);
			Name reinfCls = SH_FactionHelper.PickHostileClass((spawned % 2) == 0, (spawned % 11) == 0);
			Actor foe = Actor.Spawn(reinfCls, (sp.x, sp.y, base.z), ALLOW_REPLACE);
			if (!foe) continue;
			if (!IsSafeSpawnSpot(foe))
			{
				foe.Destroy();
				continue;
			}
			foe.SetOrigin((foe.pos.x, foe.pos.y, foe.floorz), false);
			spawned++;
		}
		Console.Printf("[Swarm] level=%d faction=%d map hostiles %d, reinforced +%d (cap %d)", swarmLvl, SH_FactionHelper.GetEnemyFaction(), live, spawned, cap);
	}

	void SpawnStrongpointGarrison(Vector3 center, PlayerPawn player, bool withLeader)
	{
		int count = 4 + GetSwarmLevel();
		int placed = 0;
		for (int k = 0; k < count * 3 && placed < count; k++)
		{
			double ang = frandom(0, 360);
			double dist = frandom(56, 175);
			Vector3 sp = center + (cos(ang) * dist, sin(ang) * dist, 0);
			Name cls = (withLeader && placed == 0 && SH_FactionHelper.GetEnemyFaction() > 0)
				? SH_FactionHelper.PickLeaderClass()
				: SH_FactionHelper.PickHostileClass((placed % 2) == 0, false);
			Actor foe = Actor.Spawn(cls, sp, ALLOW_REPLACE);
			if (!foe) continue;
			if (!IsSafeSpawnSpot(foe))
			{
				foe.Destroy();
				continue;
			}
			foe.SetOrigin((foe.pos.x, foe.pos.y, foe.floorz), false);
			placed++;
		}
	}

	int SpawnSiegeWave(PlayerPawn player, int count, int cap, bool includeLeader)
	{
		if (!player) return 0;
		int live = CountActiveHostiles();
		int room = cap - live;
		if (room <= 0) return 0;
		int want = min(count, room);
		int spawned = 0;
		bool spawnedLeader = false;

		if (spotX.Size() > 0)
		{
			int startIdx = random(0, spotX.Size() - 1);
			int stride = spotX.Size() > 5 ? 5 : 1;
			for (int k = 0; k < spotX.Size() && spawned < want; k++)
			{
				int idx = (startIdx + k * stride) % spotX.Size();
				Vector3 sp = (spotX[idx], spotY[idx], spotZ[idx]);
				double d = (sp - player.pos).Length();
				if (d < 340.0 || d > 1900.0) continue;
				Name cls;
				if (includeLeader && !spawnedLeader && SH_FactionHelper.GetEnemyFaction() > 0)
				{
					cls = SH_FactionHelper.PickLeaderClass();
					spawnedLeader = true;
				}
				else
				{
					cls = SH_FactionHelper.PickHostileClass((spawned % 2) == 0, false);
				}
				Actor foe = Actor.Spawn(cls, sp, ALLOW_REPLACE);
				if (!foe) continue;
				if (!IsSafeSpawnSpot(foe))
				{
					foe.Destroy();
					continue;
				}
				foe.SetOrigin((foe.pos.x, foe.pos.y, foe.floorz), false);
				foe.target = player;
				spawned++;
			}
		}
		return spawned;
	}

	void TickAssault(PlayerPawn player)
	{
		int activeIdx = -1;
		capturedStrongpoints = 0;
		for (int i = 0; i < strongpoints.Size(); i++)
		{
			if (strongpointCaptured[i] != 0)
			{
				capturedStrongpoints++;
			}
			else if (activeIdx < 0)
			{
				activeIdx = i;
			}
		}
		if (activeIdx < 0 || capturedStrongpoints >= totalStrongpoints)
		{
			CompleteMission();
			return;
		}

		Actor beacon = strongpoints[activeIdx];
		if (!beacon || beacon.bDestroyed)
		{
			strongpointCaptured[activeIdx] = 1;
			return;
		}
		SetObjectivePoint(beacon.pos);

		if (!bossSpawned && activeIdx >= totalStrongpoints - 1 && player.Distance2D(beacon) <= 820.0)
		{
			SpawnApexBoss(player);
		}
		bool playerInZone = (player.Distance2D(beacon) <= CAPTURE_RADIUS);
		int alliesInZone = playerInZone ? 1 : 0;
		int foesInZone = 0;

		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!mo || mo.bDestroyed || !mo.bIsMonster || mo.health <= 0 || mo is "PlayerPawn") continue;
			if (mo.Distance2D(beacon) > CAPTURE_RADIUS) continue;
			if (mo.bFriendly) alliesInZone++;
			else foesInZone++;
		}

		if (playerInZone && foesInZone <= 2)
		{
			double rate = (0.0022 + 0.0005 * min(alliesInZone - 1, 4));
			strongpointProgress[activeIdx] = min(1.0, strongpointProgress[activeIdx] + rate);
			if (strongpointProgress[activeIdx] >= 1.0)
			{
				strongpointCaptured[activeIdx] = 1;
				SH_StrongpointBeacon sb = SH_StrongpointBeacon(beacon);
				if (sb) sb.SetCaptured();
				S_StartSound("misc/secret", CHAN_AUTO, CHANF_UI, 0.80, ATTN_NONE, 1.0);
				int nowCap = capturedStrongpoints + 1;
				if (nowCap >= totalStrongpoints)
				{
					CompleteMission();
					return;
				}
				PushComms(String.Format("[Mission] Strongpoint %d/%d SECURED! Advance to next sector!", nowCap, totalStrongpoints), "sergeant", 4);
				return;
			}
		}

		if (level.time >= nextAssaultSpawnTic)
		{
			int burst = 4 + GetSwarmLevel() * 2;
			SpawnSiegeWave(player, burst, 30, (activeIdx >= totalStrongpoints - 1));
			nextAssaultSpawnTic = level.time + 35 * 14;
		}

		double capPct = strongpointProgress[activeIdx];
		progressFrac = (double(capturedStrongpoints) + capPct) / double(max(1, totalStrongpoints));
		objectiveHeadline = String.Format("STRONGPOINT %d/%d - %d%% CAPTURED", capturedStrongpoints + 1, totalStrongpoints, int(capPct * 100.0));
		if (playerInZone && foesInZone > 2)
		{
			objectiveSubline = String.Format("CONTESTED! Clear %d hostiles in the strongpoint", foesInZone);
		}
		else if (playerInZone)
		{
			objectiveSubline = String.Format("SECURING ZONE (%d Imperial troops holding)", alliesInZone);
		}
		else
		{
			objectiveSubline = "Advance with Astartes allies to capture the red beacon";
		}
	}

	void TickSiege(PlayerPawn player)
	{
		if (holdoutNode && !holdoutNode.bDestroyed)
		{
			SetObjectivePoint(holdoutNode.pos);
		}
		holdoutTicksLeft--;
		if (level.time >= nextHoldoutSpawnTic)
		{
			int burst = 5 + holdoutWave * 2 + GetSwarmLevel();
			SpawnSiegeWave(player, burst, MAX_SIEGE_HOSTILES, (holdoutWave >= 2));
			nextHoldoutSpawnTic = level.time + max(150, 260 - holdoutWave * 24);
		}
		if (holdoutTicksLeft <= 0)
		{
			if (holdoutWave >= holdoutMaxWaves)
			{
				CompleteMission();
				return;
			}
			holdoutWave++;
			holdoutWaveTotalTicks = 840 + (holdoutWave - 1) * 140;
			holdoutTicksLeft = holdoutWaveTotalTicks;
			nextHoldoutSpawnTic = level.time + 35;
			S_StartSound("hulk/auspex/ping", CHAN_AUTO, CHANF_UI, 0.55, ATTN_NONE, 1.25);
			PushComms(String.Format("[Mission] SIEGE WAVE %d/%d INCOMING! Hold the line!", holdoutWave, holdoutMaxWaves), "sergeant", 4);
			if (!bossSpawned && holdoutWave >= holdoutMaxWaves)
			{
				SpawnApexBoss(player);
			}
		}
		int secs = max(0, (holdoutTicksLeft + 34) / 35);
		double waveDone = double(holdoutWaveTotalTicks - holdoutTicksLeft) / double(max(1, holdoutWaveTotalTicks));
		progressFrac = (double(holdoutWave - 1) + clamp(waveDone, 0.0, 1.0)) / double(max(1, holdoutMaxWaves));
		objectiveHeadline = String.Format("SIEGE WAVE %d/%d - %ds REMAINING", holdoutWave, holdoutMaxWaves, secs);
		objectiveSubline = String.Format("Active hostiles: %d | Defend the Imperial stronghold", CountActiveHostiles());
	}
}

class SH_StrongpointBeacon : Actor
{
	bool captured;

	Default
	{
		Radius 18;
		Height 56;
		+NOGRAVITY
		+NOBLOCKMAP
		+BRIGHT
		Translation "0:255=%[0.10,0.02,0.02]:[1.00,0.32,0.18]";
		Scale 1.15;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		captured = false;
		A_AttachLight("spglow", DynamicLight.PointLight, 0xFF3838, 160, 128, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 44));
	}

	void SetCaptured()
	{
		captured = true;
		A_AttachLight("spglow", DynamicLight.PointLight, 0x3C9AFF, 168, 136, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 44));
		State st = FindState("Captured");
		if (st) SetState(st);
	}

	override void Tick()
	{
		Super.Tick();
		if (isFrozen()) return;
		int pulse = 148 + int(sin(level.time * 8.0) * 24.0);
		Color col = captured ? Color(0x3C, 0x9A, 0xFF) : Color(0xFF, 0x38, 0x38);
		A_AttachLight("spglow", DynamicLight.PointLight, col, pulse, 112, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 44));
	}

	States
	{
		Spawn:
			TRED ABCD 4 Bright;
			Loop;
		Captured:
			TBLU ABCD 4 Bright;
			Loop;
	}
}



