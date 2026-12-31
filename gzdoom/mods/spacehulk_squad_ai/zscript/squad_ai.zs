// Non-destructive squad AI for Space Hulk: Deathwing TC.
// Uses TerminatorBase subclasses from spacehulktest.pk3. Does not replace those classes.

class SpaceHulkSquadTrack : Object
{
	Actor mate;
	Vector3 lastPos;
	Vector3 holdPos;
	int stillTics;
	int lastDamageTic;
	int lastHealth;
	int lastArmorBarkTic;
	bool regenAnnounced;
	bool lowArmorAnnounced;
	string callsign;
	string role;
	string rosterKey;
	int vetRank;
	bool isReplacement;
	bool vetApplied;
}

class SpaceHulkEnemyTrack : Object
{
	Actor foe;
	Actor lastTarget;
	Vector3 lastPos;
	int stallTics;
	int lastSightTic;
	int lastRetargetTic;
	int lastHealth;
	bool alerted;
	double lastTargetDist;
	int noCloseTics;
}

class SpaceHulkSquadHandler : EventHandler
{
	const ORDER_FOLLOW = 0;
	const ORDER_HOLD = 1;
	const ORDER_REGROUP = 2;

	const FOLLOW_DRIFT = 260.0;
	const CLOSE_THREAT = 512.0;
	const STRANDED_DIST = 1024.0;
	const STUCK_TICS = 30;
	const REGEN_DELAY = 315;
	const SCAN_INTERVAL = 8;

	const ENEMY_SCAN = 8;
	const PACK_ALERT_RANGE = 512.0;
	const CLOSE_ENGAGE = 192.0;
	const ENEMY_SIGHT_RANGE = 768.0;
	const STALL_TICS = 32;
	const RETARGET_GAP = 24;

	const CHAT_GLOBAL = 70;
	const CHAT_CONTACT = 140;
	const CHAT_FLANK = 105;
	const CHAT_KILL = 90;
	const CHAT_DAMAGE = 280;
	const CHAT_DOWN = 40;
	const CHAT_ORDER = 35;
	const CHAT_CLEAR = 245;
	const CHAT_REGEN = 210;
	const CHAT_DEPLOY = 35;
	const CLEAR_WAIT = 140;
	const HEAVY_HIT = 36;
	const LOW_ARMOR_PCT = 40;

	const CAT_CONTACT = 0;
	const CAT_FLANK = 1;
	const CAT_KILL = 2;
	const CAT_DAMAGE = 3;
	const CAT_DOWN = 4;
	const CAT_ORDER = 5;
	const CAT_CLEAR = 6;
	const CAT_REGEN = 7;
	const CAT_DEPLOY = 8;
	const CAT_COUNT = 9;

	int squadOrder;
	int regroupUntil;
	int lastChatterTic;
	int lastContactTic;
	int lastPackAlertTic;
	int lastDownTic;
	int lastFightTic;
	int lastClearTic;
	bool deployedThisMap;
	bool appliedForceProfile;
	bool gaveStartStimms;
	bool spawnPending;
	bool skirmishActive;
	bool clearAnnounced;
	string lastBark;
	Vector3 foundSpot;

	int catLastTic[9];

	Array<SpaceHulkSquadTrack> tracked;
	Array<SpaceHulkEnemyTrack> enemies;

	SpaceHulkVox vox;
	string feedText[3];
	int feedTic[3];
	bool playerDownHandled;
	bool pendingTakeover;
	int swapGraceUntil;

	override void WorldLoaded(WorldEvent e)
	{
		squadOrder = ORDER_FOLLOW;
		regroupUntil = 0;
		lastChatterTic = -1;
		lastContactTic = -1000;
		lastPackAlertTic = -1000;
		lastDownTic = -1000;
		lastFightTic = -1000;
		lastClearTic = -1000;
		deployedThisMap = false;
		appliedForceProfile = false;
		gaveStartStimms = false;
		spawnPending = true;
		skirmishActive = false;
		clearAnnounced = true;
		lastBark = "";
		tracked.Clear();
		enemies.Clear();
		playerDownHandled = false;
		pendingTakeover = false;
		swapGraceUntil = -1;
		if (!vox)
		{
			vox = new("SpaceHulkVox");
		}
		vox.Reset();
		for (int f = 0; f < 3; f++)
		{
			feedText[f] = "";
			feedTic[f] = -1000;
		}
		for (int i = 0; i < CAT_COUNT; i++)
		{
			catLastTic[i] = -1000;
		}
		ThinkerIterator preIt = ThinkerIterator.Create("TerminatorBase");
		Actor preMate;
		while (preMate = Actor(preIt.Next()))
		{
			SpaceHulkSafeTerminator.Stabilize(preMate);
		}
		TryDeploySquad();
	}

	override void CheckReplacement(ReplaceEvent e)
	{
		SHCheckReplacementBase(e);
		if (!e.Replacement) return;
		class<Actor> ov = String.Format("SH_OV_%s", e.Replacement.GetClassName());
		if (ov) e.Replacement = ov;
	}

	void SHCheckReplacementBase(ReplaceEvent e)
	{
		if (!e.Replacee)
		{
			return;
		}
		Name cls = e.Replacee.GetClassName();
		if (cls == 'Genestealer1')
		{
			return;
		}
		if (cls == 'Chainsaw' || cls == 'Shotgun' || cls == 'SuperShotgun' || cls == 'Chaingun'
			|| cls == 'RocketLauncher' || cls == 'PlasmaRifle' || cls == 'BFG9000'
			|| cls == 'Clip' || cls == 'ClipBox' || cls == 'Shell' || cls == 'ShellBox'
			|| cls == 'RocketAmmo' || cls == 'RocketBox' || cls == 'Cell' || cls == 'CellPack'
			|| cls == 'Backpack')
		{
			e.Replacement = 'SpaceHulkAmmoCache';
			return;
		}
		if (cls == 'Stimpack' || cls == 'Medikit' || cls == 'Soulsphere' || cls == 'Megasphere')
		{
			e.Replacement = 'SpaceHulkMedicaePack';
			return;
		}
		if (cls == 'GreenArmor' || cls == 'BlueArmor' || cls == 'ArmorBonus')
		{
			e.Replacement = 'SpaceHulkArmorRepair';
			return;
		}
		if (cls == 'Genestealer2')
		{
			e.Replacement = 'Genestealer1';
			return;
		}
		Name brood = BroodReplacement(cls);
		if (brood == 'None')
		{
			return;
		}
		e.Replacement = brood;
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		Actor mo = e.Thing;
		if (!mo || mo.bDestroyed)
		{
			return;
		}
		if (mo.bIsMonster && !mo.bFriendly && !(mo is "PlayerPawn"))
		{
			// Prevent fuzzy/invisible monsters (e.g. Spectre leftovers or alpha glitches).
			mo.bInvisible = false;
			mo.bShadow = false;
			mo.A_SetRenderStyle(1.0, STYLE_Normal);
		}
		if (mo is "SH_AstartesBase")
		{
			mo.bFriendly = true;
			if (mo.CountInv("SpaceHulkFriendlyFireShield") == 0) { mo.GiveInventory("SpaceHulkFriendlyFireShield", 1); }
		}
		if (mo is "GenestealerBase")
		{
			if (mo.CountInv("SpaceHulkGenestealerClaws") == 0) { mo.GiveInventory("SpaceHulkGenestealerClaws", 1); }
			// Strictly lock ranged spit by default; unlocked dynamically ONLY as melee-unreachable fallback
			mo.MaxTargetRange = 1;
			mo.MeleeThreshold = 999999;
			mo.MinMissileChance = 256;
		}
	}

	Name SafeTerminatorClass(Name cls)
	{
		if (cls == 'Terminator1') return 'SpaceHulkSafeTerminator1';
		if (cls == 'Terminator2') return 'SpaceHulkSafeTerminator2';
		if (cls == 'Terminator3') return 'SpaceHulkSafeTerminator3';
		if (cls == 'Terminator6') return 'SpaceHulkSafeTerminator6';
		if (cls == 'Terminator7') return 'SpaceHulkSafeTerminator7';
		if (cls == 'TerminatorSergeant4') return 'SpaceHulkSafeSergeant4';
		return 'None';
	}

	Name BroodReplacement(Name cls)
	{
		if (cls == 'Genestealer1' || cls == 'Genestealer2')
		{
			return SH_FactionHelper.PickHostileClass(false, false);
		}
		if (!IsDoom2HostileClass(cls))
		{
			return 'None';
		}
		if (cls == 'HellKnight' || cls == 'BaronOfHell' || cls == 'Archvile' || cls == 'Cyberdemon' || cls == 'SpiderMastermind' || cls == 'Mancubus' || cls == 'Fatso')
		{
			return SH_FactionHelper.PickHostileClass(false, true);
		}
		if (cls == 'ZombieMan' || cls == 'Zombieman' || cls == 'ShotgunGuy' || cls == 'ChaingunGuy' || cls == 'Arachnotron' || cls == 'WolfensteinSS')
		{
			return SH_FactionHelper.PickHostileClass(true, false);
		}
		return SH_FactionHelper.PickHostileClass(false, false);
	}

	bool IsDoom2HostileClass(Name cls)
	{
		return cls == 'DoomImp' || cls == 'ZombieMan' || cls == 'Zombieman' || cls == 'ShotgunGuy'
			|| cls == 'ChaingunGuy' || cls == 'Demon' || cls == 'Spectre' || cls == 'LostSoul'
			|| cls == 'Cacodemon' || cls == 'PainElemental' || cls == 'Revenant' || cls == 'Fatso'
			|| cls == 'Mancubus' || cls == 'Arachnotron' || cls == 'HellKnight' || cls == 'BaronOfHell'
			|| cls == 'Archvile' || cls == 'Cyberdemon' || cls == 'SpiderMastermind'
			|| cls == 'WolfensteinSS' || cls == 'WolfensteinSS Nazi' || cls == 'CommanderKeen';
	}



	override void NetworkProcess(ConsoleEvent e)
	{
		if (IsPlayerDown())
		{
			return;
		}
		if (e.Name ~== "sh_squad_follow")
		{
			squadOrder = ORDER_FOLLOW;
			regroupUntil = 0;
			BarkOrder("follow");
		}
		else if (e.Name ~== "sh_squad_hold")
		{
			squadOrder = ORDER_HOLD;
			regroupUntil = 0;
			SnapshotHoldPositions();
			BarkOrder("hold");
		}
		else if (e.Name ~== "sh_squad_regroup")
		{
			squadOrder = ORDER_REGROUP;
			regroupUntil = level.time + 105;
			BarkOrder("regroup");
		}
		else if (e.Name ~== "sh_medicae" || e.Name ~== "sh_use_stimm")
		{
			PlayerPawn mp = GetLivePlayer();
			if (mp)
			{
				int maxHp = mp.SpawnHealth();
				if (maxHp < 100) maxHp = 100;
				if (mp.CountInv("SpaceHulkMedicaeCharge") <= 0)
				{
					PushFeed("[Medicae] No stimm charges remaining.");
				}
				else
				{
					bool isApoth = (mp is "SpaceHulkApothecary");
					int healedAllies = 0;
					if (isApoth)
					{
						ThinkerIterator it = ThinkerIterator.Create("Actor");
						Actor mo;
						while (mo = Actor(it.Next()))
						{
							if (!mo || mo.bDestroyed || mo == mp || !mo.bFriendly || mo.health <= 0) continue;
							if (mp.Distance3D(mo) <= 260.0 && mo.health < mo.SpawnHealth())
							{
								mo.GiveBody(35, mo.SpawnHealth());
								healedAllies++;
								for (int hp = 0; hp < 8; hp++)
								{
									double ha = hp * 45.0;
									mo.A_SpawnParticle(0x22FF88, SPF_FULLBRIGHT, 18, 6, ha, cos(ha) * 14.0, sin(ha) * 14.0, 24.0, 0, 0, frandom(1.5, 3.0), 0, 0, 0, 0.95, -1);
								}
							}
						}
					}
					if (mp.health >= maxHp && healedAllies == 0)
					{
						PushFeed(isApoth ? "[Medicae] Squad vitals already at 100%." : "[Medicae] Vitals already at 100%.");
					}
					else
					{
						mp.TakeInventory("SpaceHulkMedicaeCharge", 1);
						if (mp.health < maxHp)
						{
							int nextHp = min(maxHp, mp.health + 40);
							mp.health = nextHp;
							if (mp.player) mp.player.health = nextHp;
						}
						if (isApoth)
						{
							for (int hp = 0; hp < 20; hp++)
							{
								double ha = hp * 18.0;
								mp.A_SpawnParticle(0x22FF88, SPF_FULLBRIGHT, 20, 6, ha, cos(ha) * 18.0, sin(ha) * 18.0, 26.0, cos(ha) * 6.5, sin(ha) * 6.5, frandom(0.5, 1.8), 0, 0, 0, 0.95, -1);
							}
						}
						mp.A_StartSound("misc/i_pkup", CHAN_ITEM);
						if (healedAllies > 0)
							PushFeed(String.Format("[Medicae] Narthecium pulse! Healed %d allies (%d left).", healedAllies, mp.CountInv("SpaceHulkMedicaeCharge")));
						else
							PushFeed(String.Format("[Medicae] Narthecium stimm applied (+40 HP, %d left).", mp.CountInv("SpaceHulkMedicaeCharge")));
					}
				}
			}
		}
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (!e.Thing || e.Thing.bDestroyed)
		{
			return;
		}

		Actor source = e.DamageSource;
		if (!source && e.Inflictor)
		{
			source = e.Inflictor;
		}
		if (source && !source.bDestroyed && IsFriendlyActor(source) && IsFriendlyActor(e.Thing) && source != e.Thing)
		{
			e.NewDamage = 0;
			return;
		}

		if (IsPlayerDown())
		{
			return;
		}

		if (IsHostileMonster(e.Thing) && GetEnemyAiEnabled())
		{
			if (source && IsFriendlyActor(source))
			{
				AlertPack(e.Thing, source);
			}
			else if (e.Thing.target && !e.Thing.target.bDestroyed && IsFriendlyActor(e.Thing.target))
			{
				AlertPack(e.Thing, e.Thing.target);
			}
		}

		SpaceHulkSquadTrack rec = FindTracked(e.Thing);
		if (rec)
		{
			rec.lastDamageTic = level.time;
			rec.regenAnnounced = false;
			NoteCombat();
			CheckArmorCallouts(rec, e.Damage);
		}
		else if (e.Thing is "PlayerPawn")
		{
			NoteCombat();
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
			HandlePlayerDown(e.Thing);
			return;
		}

		if (IsPlayerDown())
		{
			return;
		}

		if (IsSquadMateCorpse(e.Thing))
		{
			BarkBrotherDown(e.Thing);
			return;
		}

		if (!e.Thing.bIsMonster || e.Thing.bFriendly)
		{
			return;
		}

		Actor killer = e.Thing.target;
		if (e.DamageSource && !e.DamageSource.bDestroyed)
		{
			killer = e.DamageSource;
		}
		else if (e.Inflictor && !e.Inflictor.bDestroyed)
		{
			killer = e.Inflictor;
		}
		if (killer && !killer.bDestroyed && (IsSquadMate(killer) || killer is "PlayerPawn"))
		{
			NoteCombat();
			BarkKill(killer, e.Thing);
		}
	}

	override void WorldTick()
	{
		if (vox) { vox.Tick(); }
		PlayerPawn p1Shield = GetPlayer1();
		if (p1Shield && p1Shield.health > 0 && p1Shield.CountInv("SpaceHulkFriendlyFireShield") == 0) { p1Shield.GiveInventory("SpaceHulkFriendlyFireShield", 1); }
		if (swapGraceUntil >= 0 && level.time >= swapGraceUntil)
		{
			swapGraceUntil = -1;
			PlayerPawn gp = GetPlayer1();
			if (gp)
			{
				gp.bInvulnerable = false;
			}
		}
		if (pendingTakeover)
		{
			pendingTakeover = false;
		swapGraceUntil = -1;
			PlayerPawn pp = GetPlayer1();
			if (pp && (pp.health <= 0 || (pp.player && pp.player.playerstate == PST_DEAD)))
			{
				if (!TryTakeoverSquadmate(pp) && !playerDownHandled)
				{
					playerDownHandled = true;
					StandDownSquad();
					PushFeed("[Squad] SQUAD WIPED");
				}
			}
		}
		if (!gaveStartStimms && players[0].mo && !players[0].mo.bDestroyed)
		{
			int curS = players[0].mo.CountInv("SpaceHulkMedicaeCharge");
			if (curS < 3) { players[0].mo.GiveInventory("SpaceHulkMedicaeCharge", 3 - curS); }
			gaveStartStimms = true;
		}
		if (spawnPending)
		{
			PlayerPawn p1Med = GetPlayer1();
			if (p1Med && p1Med.CountInv("SpaceHulkMedicaeCharge") < 3) { p1Med.GiveInventory("SpaceHulkMedicaeCharge", 3 - p1Med.CountInv("SpaceHulkMedicaeCharge")); }
			ThinkerIterator preIt = ThinkerIterator.Create("TerminatorBase");
		Actor preMate;
		while (preMate = Actor(preIt.Next()))
		{
			SpaceHulkSafeTerminator.Stabilize(preMate);
		}
		TryDeploySquad();
		}

		PlayerPawn player = GetPlayer1();
		if (!player)
		{
			return;
		}

		if (IsPlayerDown())
		{
			HandlePlayerDown(player);
			return;
		}

		if (squadOrder == ORDER_REGROUP && level.time >= regroupUntil)
		{
			squadOrder = ORDER_FOLLOW;
		}

		RefreshTracked();
		StabilizeSquadTargets(player);
		if (level.time % SCAN_INTERVAL == 0)
		{
			ScanClosestThreats(player);
			ScanFlankContacts(player);
		}

		if (GetEnemyAiEnabled() && (level.time % ENEMY_SCAN == 0))
		{
			UpdateEnemyAi(player);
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
			if (HasCombatTarget(rec.mate))
			{
				NoteCombat();
			}
		}

		UpdateRoomClear();
	}

	void TryDeploySquad()
	{
		PlayerPawn player = GetLivePlayer();
		if (!player)
		{
			spawnPending = true;
			return;
		}

		if (!appliedForceProfile)
		{
			appliedForceProfile = true;
			SH_ForceHelper.ApplyPlayerForceProfile(player);
			SH_LoadoutHelper.ApplyPlayerLoadout(player);
		}

		int forceType = SH_ForceHelper.GetForceType();
		int baseWant = GetSquadSize();
		int want = baseWant;
		if (forceType == 1)
		{
			want = max(baseWant, 4);
		}
		else if (forceType == 2)
		{
			want = 6; // 2 Terminator bodyguards + 4 allied Tactical/Assault/Devastator/Apothecary Marines
		}
		if (SH_PerkHelper.GetPerk() == 1)
		{
			want += 1; // Reinforced Squad perk (+1 allied Marine/Terminator)
		}

		int have = CountFriendlyTerminators();
		int spawned = 0;
		int guard = 0;
		while (have < want && guard < 10)
		{
			guard++;
			string cls = NextMissingSquadClassForForce(forceType, have);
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
			RefreshTracked();
			Console.Printf("[Squad] Deployed force=%d (%s) chapter=%d (%s) loadout=%d (%s) allies=%d", forceType, SH_ForceHelper.ForceLabel(forceType), SH_ChapterHelper.GetChapter(), SH_ChapterHelper.ChapterLabel(), SH_LoadoutHelper.GetLoadout(), SH_LoadoutHelper.LoadoutLabel(), tracked.Size());
			if (spawned > 0)
			{
				SpaceHulkSquadTrack lead = FindSergeant();
				string deployLine = "Deathwing on station. Form on me.";
				if (forceType == 1) deployLine = "Astartes Strike Force on station. Advance!";
				else if (forceType == 2) deployLine = "Combined Arms deployed. Terminators and Tactical Marines pushing up!";
				if (lead)
				{
					BarkNamed(lead, CAT_DEPLOY, deployLine);
				}
				else
				{
					BarkCategory(CAT_DEPLOY, "[Vox] "..deployLine);
				}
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
		ThinkerIterator itAst = ThinkerIterator.Create("SH_AstartesBase");
		Actor ast;
		while (ast = Actor(itAst.Next()))
		{
			if (IsSquadMate(ast))
			{
				live.Push(ast);
			}
		}

		Array<SpaceHulkSquadTrack> nextTracked;
		for (int i = 0; i < live.Size(); i++)
		{
			Actor mate = live[i];
			SpaceHulkSquadTrack old = FindTracked(mate);
			if (old)
			{
				if (!old.callsign)
				{
					AssignIdentity(old, i);
				}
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
				rec.lastHealth = mate.health;
				rec.lastArmorBarkTic = -1000;
				rec.regenAnnounced = true;
				rec.lowArmorAnnounced = false;
				AssignIdentity(rec, i);
				nextTracked.Push(rec);
			}
		}
		tracked.Move(nextTracked);
	}

	void AssignIdentity(SpaceHulkSquadTrack rec, int index)
	{
		Actor mate = rec.mate;
		string baseName = "Bro. Leon";
		string rKey = "Leon";
		if (mate is "TerminatorSergeant4")
		{
			baseName = "Sgt. Gideon";
			rKey = "Gideon";
			rec.role = "sergeant";
		}
		else if (mate is "Terminator3")
		{
			baseName = "Bro. Barachiel";
			rKey = "Barachiel";
			rec.role = "cannon";
		}
		else if (mate is "Terminator2")
		{
			baseName = "Bro. Nahaman";
			rKey = "Nahaman";
			rec.role = "flamer";
		}
		else if (mate is "Terminator1")
		{
			baseName = "Bro. Claudio";
			rKey = "Claudio";
			rec.role = "bolter";
		}
		else if (mate is "Terminator6")
		{
			baseName = "Bro. Leon";
			rKey = "Leon";
			rec.role = "hammer";
		}
		else if (mate is "Terminator7")
		{
			baseName = "Bro. Leon";
			rKey = "Leon";
			rec.role = "claws";
		}
		else if (mate is "SH_AstartesTactical")
		{
			int m3 = index % 3;
			baseName = (m3 == 0) ? "Bro. Titus" : ((m3 == 1) ? "Bro. Corvus" : "Bro. Cassian");
			rKey = (m3 == 0) ? "Titus" : ((m3 == 1) ? "Corvus" : "Cassian");
			rec.role = "astartes_tac";
		}
		else if (mate is "SH_AstartesAssault")
		{
			baseName = (index % 2 == 0) ? "Bro. Lucian" : "Bro. Varro";
			rKey = (index % 2 == 0) ? "Lucian" : "Varro";
			rec.role = "astartes_assault";
		}
		else if (mate is "SH_AstartesDevastator")
		{
			baseName = (index % 2 == 0) ? "Bro. Vael" : "Bro. Decimus";
			rKey = (index % 2 == 0) ? "Vael" : "Decimus";
			rec.role = "astartes_dev";
		}
		else if (mate is "SH_AstartesApothecary")
		{
			baseName = "Apo. Malakor";
			rKey = "Malakor";
			rec.role = "apothecary";
		}
		else if (index == 0)
		{
			baseName = "Sgt. Gideon";
			rKey = "Gideon";
			rec.role = "sergeant";
		}
		else if (index == 1)
		{
			baseName = "Bro. Barachiel";
			rKey = "Barachiel";
			rec.role = "cannon";
		}
		else if (index == 2)
		{
			baseName = "Bro. Nahaman";
			rKey = "Nahaman";
			rec.role = "flamer";
		}
		else if (index == 3)
		{
			baseName = "Bro. Claudio";
			rKey = "Claudio";
			rec.role = "bolter";
		}
		else
		{
			baseName = "Bro. Leon";
			rKey = "Leon";
			rec.role = "hammer";
		}

		rec.rosterKey = rKey;
		string styledName = SH_ChapterHelper.CallsignFor(rKey, baseName);
		SH_ChapterHelper.ApplyChapterArmor(mate);

		int vr = SH_VetHelper.GetRankFor(rKey);
		if (vr < 0)
		{
			// Recovering brother sits out 1 mission; fresh Initiate fills the slot
			rec.isReplacement = true;
			rec.vetRank = 0;
			rec.callsign = "Init. "..rKey;
		}
		else
		{
			rec.isReplacement = false;
			rec.vetRank = vr;
			rec.callsign = styledName;
			if (!rec.vetApplied && vr > 0 && mate && mate.health > 0)
			{
				rec.vetApplied = true;
				double hpMult = (vr >= 2) ? 1.30 : 1.15;
				int boosted = int(mate.SpawnHealth() * hpMult);
				mate.StartHealth = boosted;
				mate.A_SetHealth(boosted);
				rec.lastHealth = boosted;
				double fireMult = (vr >= 2) ? 0.72 : 0.85;
				mate.MinMissileChance = max(16, int(mate.MinMissileChance * fireMult));
			}
		}
	}

	void LogSquadReport()
	{
		string report = "";
		for (int i = 0; i < tracked.Size(); i++)
		{
			SpaceHulkSquadTrack rec = tracked[i];
			if (!rec || rec.rosterKey.Length() == 0) continue;
			if (rec.isReplacement) continue; // Recovering brother returns healthy automatically
			bool alive = (rec.mate && !rec.mate.bDestroyed && rec.mate.health > 0);
			string part = rec.rosterKey.."="..(alive ? "ALIVE" : "DOWN");
			report = (report.Length() > 0) ? (report..";"..part) : part;
		}
		if (report.Length() > 0)
		{
			Console.Printf("[SQUAD_REPORT] %s", report);
		}
	}

	int CountDownAllies()
	{
		int down = 0;
		for (int i = 0; i < tracked.Size(); i++)
		{
			SpaceHulkSquadTrack rec = tracked[i];
			if (!rec) continue;
			if (!rec.mate || rec.mate.bDestroyed || rec.mate.health <= 0) down++;
		}
		return down;
	}

	int SpawnDropPodReinforcements(PlayerPawn player, Vector3 dropPos)
	{
		if (!player) return 0;
		int added = 0;
		for (int k = 0; k < 2; k++)
		{
			bool placed = false;
			for (int attempt = 0; attempt < 8 && !placed; attempt++)
			{
				double ang = k * 180.0 + attempt * 45.0 + frandom(-15.0, 15.0);
				double dist = (attempt < 4) ? 36.0 : 64.0;
				Vector3 sp = dropPos + (cos(ang) * dist, sin(ang) * dist, 0);
				if (!Level.IsPointInLevel(sp)) continue;
				Actor mate = Actor.Spawn("SH_AstartesTactical", sp, ALLOW_REPLACE);
				if (!mate) continue;
				mate.SetOrigin((mate.pos.x, mate.pos.y, mate.floorz), false);
				if (!mate.TestMobjLocation())
				{
					mate.Destroy();
					continue;
				}
				mate.bFriendly = true;
				SH_ChapterHelper.ApplyChapterArmor(mate);
				added++;
				placed = true;
			}
		}
		RefreshTracked();
		return added;
	}

	void StabilizeSquadTargets(PlayerPawn player)
	{
		for (int i = 0; i < tracked.Size(); i++)
		{
			SpaceHulkSquadTrack rec = tracked[i];
			if (!rec || !rec.mate || rec.mate.health <= 0)
			{
				continue;
			}
			SpaceHulkSafeTerminator.Stabilize(rec.mate);
		}
	}

	void WakeIfIdle(Actor mo)
	{
		if (!mo || mo.bDestroyed || mo.health <= 0 || !mo.CurState)
		{
			return;
		}
		State sp = mo.ResolveState("Spawn");
		State i2 = mo.ResolveState("Idle2");
		State i3 = mo.ResolveState("Idle3");
		if ((sp && mo.InStateSequence(mo.CurState, sp))
			|| (i2 && mo.InStateSequence(mo.CurState, i2))
			|| (i3 && mo.InStateSequence(mo.CurState, i3)))
		{
			mo.SetStateLabel("See");
		}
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
				// Hold slots are walked to deliberately by SpaceHulkTacticsHandler (DoHoldOrder);
				// teleporting back onto the shared hold point made brothers snap around.
				if (drift > 140)
				{
					mate.vel.x *= 0.8;
					mate.vel.y *= 0.8;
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
					WakeIfIdle(mate);
				}
			}
			return;
		}

		if (!combat && dist > FOLLOW_DRIFT)
		{
			mate.target = player;
			WakeIfIdle(mate);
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
		bool hasTarget = HasCombatTarget(mate);
		bool seesTarget = hasTarget && mate.target && mate.CheckSight(mate.target);

		// First try nudging around corners/outcroppings when stuck (even in combat if target is around a corner)
		if (rec.stillTics >= STUCK_TICS && !seesTarget)
		{
			if (TryNudgeAroundCorner(mate))
			{
				rec.stillTics = 15;
				rec.lastPos = mate.pos;
				WakeIfIdle(mate);
				return;
			}
		}

		bool stranded = dist > STRANDED_DIST && !mate.CheckSight(player);
		bool stuckHard = rec.stillTics >= 55 && dist > 110 && !seesTarget;
		if (stranded || stuckHard)
		{
			if (RelocateNearPlayer(mate, player, 0))
			{
				rec.stillTics = 0;
				rec.lastPos = mate.pos;
				Actor visThreat = FindClosestThreat(mate, player, true);
				if (visThreat) { mate.target = visThreat; } else { mate.target = player; }
				WakeIfIdle(mate);
			}
		}
	}

	bool TryNudgeAroundCorner(Actor mo)
	{
		if (!mo || mo.bDestroyed || mo.health <= 0)
		{
			return false;
		}
		double baseAng = mo.target ? mo.AngleTo(mo.target) : mo.angle;
		static const double offsets[] = { 55.0, -55.0, 95.0, -95.0, 135.0, -135.0 };
		int start = random(0, 1);
		for (int i = 0; i < 6; i++)
		{
			int idx = (i + start) % 6;
			double ang = baseAng + offsets[idx];
			Vector2 dest = mo.pos.xy + (cos(ang) * 32.0, sin(ang) * 32.0);
			if (mo.TryMove(dest, true))
			{
				mo.angle = ang;
				mo.vel.x += cos(ang) * 4.0;
				mo.vel.y += sin(ang) * 4.0;
				return true;
			}
		}
		return false;
	}

	bool IsPlayerInLineOfFire(Actor mate, PlayerPawn player, Actor tgt)
	{
		if (!mate || !player || !tgt || player.health <= 0 || tgt.health <= 0)
		{
			return false;
		}
		double distPlayer = mate.Distance2D(player);
		double distTarget = mate.Distance2D(tgt);
		if (distPlayer + 12.0 >= distTarget)
		{
			return false;
		}
		double cone = (distPlayer < 160.0) ? 26.0 : 18.0;
		double delta = abs(Actor.deltaangle(mate.AngleTo(tgt), mate.AngleTo(player)));
		return (delta < cone && mate.CheckSight(player));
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

		if (IsPlayerInLineOfFire(mate, player, mate.target))
		{
			Actor alt = FindClosestThreat(mate, player, true);
			if (alt && alt != mate.target && !IsPlayerInLineOfFire(mate, player, alt))
			{
				mate.target = alt;
				return;
			}
			// No clear alternate target: cease fire immediately from both Missile and MissileWalk
			// so we don't blast the player in the back.
			mate.target = null;
			State ms = mate.ResolveState("Missile");
			State mw = mate.ResolveState("MissileWalk");
			State seeSt = mate.ResolveState("See");
			if (seeSt && mate.CurState
				&& ((ms && mate.InStateSequence(mate.CurState, ms))
					|| (mw && mate.InStateSequence(mate.CurState, mw))))
			{
				mate.SetState(seeSt);
			}
			double sideAng = mate.AngleTo(player) + ((mate.pos.x + mate.pos.y) >= 0 ? 90.0 : -90.0);
			Vector2 step = mate.pos.xy + (cos(sideAng) * 8.0, sin(sideAng) * 8.0);
			if (!mate.TryMove(step, true))
			{
				sideAng = mate.AngleTo(player) + ((mate.pos.x + mate.pos.y) >= 0 ? -90.0 : 90.0);
				mate.TryMove(mate.pos.xy + (cos(sideAng) * 8.0, sin(sideAng) * 8.0), true);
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
			if (!rec.regenAnnounced && mate.health >= rec.lastHealth)
			{
				rec.regenAnnounced = true;
				BarkNamed(rec, CAT_REGEN, PickRegenLine(rec.role));
			}
		}
		rec.lastHealth = mate.health;
		if (cap > 0 && (mate.health * 100) / cap > LOW_ARMOR_PCT)
		{
			rec.lowArmorAnnounced = false;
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
			double dMate = mate.Distance3D(threat);
			double dPlayer = player.Distance3D(threat);
			bool hasSight = mate.CheckSight(threat);
			bool engage = (hasSight && dMate <= 1280.0) || dMate < CLOSE_THREAT || dPlayer < CLOSE_THREAT;
			if (!engage)
			{
				continue;
			}
			if (mate.target != threat)
			{
				mate.target = threat;
				WakeIfIdle(mate);
				if (level.time - lastContactTic >= 175)
				{
					lastContactTic = level.time;
					BarkContact(rec, threat);
				}
			}
			// If Terminator has clear LOS and isn't already firing/meleeing/in pain, open fire!
			if (hasSight && dMate <= 1024.0 && mate.CurState)
			{
				State st = mate.CurState;
				State ms = mate.ResolveState("Missile");
				State mw = mate.ResolveState("MissileWalk");
				State ml = mate.ResolveState("Melee");
				State pn = mate.ResolveState("Pain");
				bool busy = (ms && mate.InStateSequence(st, ms))
					|| (mw && mate.InStateSequence(st, mw))
					|| (ml && mate.InStateSequence(st, ml))
					|| (pn && mate.InStateSequence(st, pn));
				if (!busy && ms && dMate > 64.0 && !IsPlayerInLineOfFire(mate, player, threat))
				{
					mate.A_FaceTarget();
					mate.SetState(ms);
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
			// Smart priority: threats pressing the player, and rushing Genestealers, come first.
			if (dPlayer < 320.0)
			{
				d -= (320.0 - dPlayer) * 0.5;
			}
			Vector2 toP = player.pos.xy - mo.pos.xy;
			if ((mo.vel.x * toP.x + mo.vel.y * toP.y) > 0.5 && dPlayer < 600.0)
			{
				d -= 90.0;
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
		ThinkerIterator itAst = ThinkerIterator.Create("SH_AstartesBase");
		Actor ast;
		while (ast = Actor(itAst.Next()))
		{
			if (IsSquadMate(ast))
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

	SpaceHulkSquadTrack FindSergeant()
	{
		for (int i = 0; i < tracked.Size(); i++)
		{
			if (tracked[i] && tracked[i].role == "sergeant" && tracked[i].mate && tracked[i].mate.health > 0)
			{
				return tracked[i];
			}
		}
		if (tracked.Size() > 0)
		{
			return tracked[0];
		}
		return null;
	}

	SpaceHulkSquadTrack FindClosestMate(Actor origin)
	{
		SpaceHulkSquadTrack best = null;
		double bestDist = 1000000;
		for (int i = 0; i < tracked.Size(); i++)
		{
			SpaceHulkSquadTrack rec = tracked[i];
			if (!rec || !rec.mate || rec.mate.health <= 0)
			{
				continue;
			}
			double d = origin ? origin.Distance3D(rec.mate) : 0;
			if (!best || d < bestDist)
			{
				best = rec;
				bestDist = d;
			}
		}
		return best;
	}

	bool IsSquadMate(Actor a)
	{
		return a && (a is "TerminatorBase" || a is "SH_AstartesBase") && a.bFriendly && a.health > 0 && !(a is "PlayerPawn");
	}

	bool IsSquadMateCorpse(Actor a)
	{
		return a && (a is "TerminatorBase" || a is "SH_AstartesBase") && a.bFriendly && !(a is "PlayerPawn");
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
		return (a is "TerminatorBase" || a is "SH_AstartesBase" || a is "SH_ImperialGuard") && a.bFriendly;
	}

	bool IsHostileMonster(Actor a)
	{
		return a && a.bIsMonster && !a.bFriendly && a.health > 0 && !(a is "PlayerPawn") && !a.bDormant;
	}

	bool IsSquadThreat(Actor a)
	{
		if (!a || a.health <= 0)
		{
			return false;
		}
		if (a is "PlayerPawn")
		{
			return true;
		}
		return IsSquadMate(a);
	}

	PlayerPawn GetPlayer1()
	{
		if (players[0].mo && !players[0].mo.bDestroyed)
		{
			return players[0].mo;
		}
		return null;
	}

	PlayerPawn GetLivePlayer()
	{
		PlayerPawn player = GetPlayer1();
		if (!player || player.health <= 0)
		{
			return null;
		}
		if (player.player && player.player.playerstate == PST_DEAD)
		{
			return null;
		}
		return player;
	}

	bool IsPlayerDown()
	{
		PlayerPawn player = GetPlayer1();
		if (!player)
		{
			return true;
		}
		if (player.health <= 0)
		{
			return true;
		}
		if (player.player && player.player.playerstate == PST_DEAD)
		{
			return true;
		}
		return false;
	}

	void SilenceDeathOverlay(Actor mo)
	{
		if (!mo || !mo.player)
		{
			return;
		}
		PSprite sec = mo.player.FindPSprite(-10);
		if (sec)
		{
			sec.SetState(null);
		}
	}

	void StandDownSquad()
	{
		ThinkerIterator it = ThinkerIterator.Create("TerminatorBase");
		Actor mate;
		while (mate = Actor(it.Next()))
		{
			if (!mate || mate is "PlayerPawn" || mate.health <= 0 || mate.bDestroyed)
			{
				continue;
			}
			mate.target = null;
			mate.Die(players[0].mo, players[0].mo);
		}
	}

	bool TryTakeoverSquadmate(PlayerPawn deadPlayer)
	{
		if (!deadPlayer || !deadPlayer.player)
		{
			return false;
		}
		int bestIdx = -1;
		int bestHp = -1;
		for (int i = 0; i < tracked.Size(); i++)
		{
			SpaceHulkSquadTrack rec = tracked[i];
			if (!rec || !rec.mate || rec.mate.bDestroyed || rec.mate.health <= 0)
			{
				continue;
			}
			if (rec.mate.health > bestHp)
			{
				bestHp = rec.mate.health;
				bestIdx = i;
			}
		}
		if (bestIdx < 0)
		{
			return false;
		}

		SpaceHulkSquadTrack pick = tracked[bestIdx];
		Actor bro = pick.mate;
		Vector3 dest = bro.pos;
		double ang = bro.angle;
		int maxHp = deadPlayer.SpawnHealth();
		if (maxHp < 100) maxHp = 100;
		int newHp = clamp(bro.health, 50, maxHp);
		string name = pick.callsign ? pick.callsign : "Brother";

		// Remove the AI brother and transfer Player 1 into his position and health.
		pick.mate = null;
		tracked.Delete(bestIdx);
		bro.Destroy();

		deadPlayer.player.Resurrect();
		deadPlayer.bInvulnerable = false;
		deadPlayer.bShootable = true;
		deadPlayer.bSolid = true;
		deadPlayer.bCorpse = false;
		deadPlayer.bBuddha = false;
		deadPlayer.bNoDamage = false;
		deadPlayer.player.cheats &= ~(CF_GODMODE | CF_GODMODE2 | CF_BUDDHA | CF_BUDDHA2 | CF_TOTALLYFROZEN);
		deadPlayer.player.playerstate = PST_LIVE;
		deadPlayer.height = deadPlayer.Default.height;
		deadPlayer.SetOrigin(dest, false);
		deadPlayer.angle = ang;
		deadPlayer.vel = (0, 0, 0);
		deadPlayer.health = newHp;
		deadPlayer.player.health = newHp;
		deadPlayer.A_ChangeLinkFlags(0, 0);
		swapGraceUntil = -1;
		playerDownHandled = false;
		pendingTakeover = false;

		PushFeed(String.Format("[Squad] Terminator down! Assuming control of %s.", name));
		if (vox)
		{
			vox.PlayBurst("sergeant", 4);
		}
		return true;
	}

	bool HasLivingSquadmate()
	{
		for (int i = 0; i < tracked.Size(); i++)
		{
			SpaceHulkSquadTrack rec = tracked[i];
			if (rec && rec.mate && !rec.mate.bDestroyed && rec.mate.health > 0)
			{
				return true;
			}
		}
		return false;
	}

	void HandlePlayerDown(Actor corpse)
	{
		SilenceDeathOverlay(corpse);
		pendingTakeover = false;
		if (!playerDownHandled)
		{
			playerDownHandled = true;
			StandDownSquad();
			PushFeed("[Squad] Terminator down! Mission failed.");
			if (vox)
			{
				vox.PlayBurst("sergeant", 3);
			}
		}
	}

	void PushFeed(string msg)
	{
		if (!msg)
		{
			return;
		}
		feedText[2] = feedText[1];
		feedTic[2] = feedTic[1];
		feedText[1] = feedText[0];
		feedTic[1] = feedTic[0];
		feedText[0] = msg;
		feedTic[0] = level.time;
	}

	int GetSpitterChance()
	{
		CVar cv = CVar.FindCVar("sh_spitter_chance");
		int n = 15;
		if (cv)
		{
			n = cv.GetInt();
		}
		return clamp(n, 0, 100);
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
		// Ironman mutator: no passive squad regeneration (Apothecary heals & stimms still work).
		if (SH_FactionHelper.GetMutator() == 4)
		{
			return false;
		}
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

	bool GetEnemyAiEnabled()
	{
		CVar cv = CVar.FindCVar("sh_enemy_ai");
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

	int CountFriendlyClass(string cls)
	{
		int n = 0;
		ThinkerIterator it = ThinkerIterator.Create("TerminatorBase");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (IsSquadMate(a) && MateMatchesSquadClass(a, cls))
			{
				n++;
			}
		}
		return n;
	}

	bool MateMatchesSquadClass(Actor a, string cls)
	{
		if (!a)
		{
			return false;
		}
		if (cls == "TerminatorSergeant4") return a is "TerminatorSergeant4";
		if (cls == "Terminator3") return a is "Terminator3";
		if (cls == "Terminator2") return a is "Terminator2";
		if (cls == "Terminator1") return a is "Terminator1";
		if (cls == "Terminator6") return a is "Terminator6";
		if (cls == "Terminator7") return a is "Terminator7";
		string an = a.GetClassName(); if (an.Left(6) ~== "SH_OV_") an = an.Mid(6); return an ~== cls;
	}

	string NextMissingSquadClass(int have)
	{
		for (int slot = 0; slot < 5; slot++)
		{
			string cls = SquadClassForSlot(slot);
			if (CountFriendlyClass(cls) == 0)
			{
				return cls;
			}
		}
		return SquadClassForSlot(have);
	}

	string NextMissingSquadClassForForce(int forceType, int have)
	{
		int lo = SH_LoadoutHelper.GetLoadout();
		if (forceType == 1)
		{
			int idx = have % 6;
			if (lo == 1)
			{
				// Heavy Assault: double Devastators
				if (idx == 0) return "SH_AstartesDevastator";
				if (idx == 1) return "SH_AstartesTactical";
				if (idx == 2) return "SH_AstartesDevastator";
				if (idx == 3) return "SH_AstartesApothecary";
				if (idx == 4) return "SH_AstartesAssault";
				return "SH_AstartesTactical";
			}
			if (lo == 2)
			{
				// Purge: aggressive Assault close-quarters
				if (idx == 0) return "SH_AstartesAssault";
				if (idx == 1) return "SH_AstartesAssault";
				if (idx == 2) return "SH_AstartesTactical";
				if (idx == 3) return "SH_AstartesApothecary";
				if (idx == 4) return "SH_AstartesDevastator";
				return "SH_AstartesAssault";
			}
			if (lo == 3)
			{
				// Spearhead: Plasma Devastator precision core
				if (idx == 0) return "SH_AstartesTactical";
				if (idx == 1) return "SH_AstartesDevastator";
				if (idx == 2) return "SH_AstartesDevastator";
				if (idx == 3) return "SH_AstartesApothecary";
				if (idx == 4) return "SH_AstartesTactical";
				return "SH_AstartesAssault";
			}
			if (idx == 0) return "SH_AstartesTactical";
			if (idx == 1) return "SH_AstartesAssault";
			if (idx == 2) return "SH_AstartesDevastator";
			if (idx == 3) return "SH_AstartesApothecary";
			if (idx == 4) return "SH_AstartesTactical";
			return "SH_AstartesAssault";
		}
		if (forceType == 2)
		{
			// 2 Terminator bodyguards + 4 Marines (role-biased by Loadout)
			if (have == 0) return "TerminatorSergeant4";
			if (have == 1) return (lo == 2) ? "Terminator2" : "Terminator3";
			if (have == 2) return (lo == 1 || lo == 3) ? "SH_AstartesDevastator" : "SH_AstartesTactical";
			if (have == 3) return (lo == 2) ? "SH_AstartesAssault" : ((lo == 3) ? "SH_AstartesTactical" : "SH_AstartesAssault");
			if (have == 4) return "SH_AstartesDevastator";
			if (have == 5) return "SH_AstartesApothecary";
			return "SH_AstartesTactical";
		}
		return NextMissingSquadClass(have);
	}

	Actor SpawnNearPlayer(string cls, PlayerPawn player, int index)
	{
		Actor mate = Actor.Spawn(cls, player.pos, ALLOW_REPLACE);
		if (!mate)
		{
			return null;
		}
		CharacterBase cb = CharacterBase(mate);
		if (cb)
		{
			cb.farFriendlyTargetSwitchChance = 256.0;
		}
		mate.target = player;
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
		dists[0] = 56 + (index * 10);
		dists[1] = 84;
		dists[2] = 40;
		dists[3] = 112;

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
				if (!Level.IsPointInLevel(cand)) continue;
				mate.SetOrigin(cand, false);
				mate.SetOrigin((mate.pos.x, mate.pos.y, mate.floorz), false);
				if (mate.ceilingz - mate.floorz < mate.height) continue;
				if (abs(mate.floorz - player.pos.z) > 40.0) continue;
				if (mate.TestMobjLocation()
					&& mate.CheckSight(player)
					&& mate.Distance2D(player) > player.radius + mate.radius + 6)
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
		if (!Level.IsPointInLevel(dest))
		{
			return false;
		}
		Vector3 saved = mate.pos;
		mate.SetOrigin(dest, false);
		mate.SetOrigin((mate.pos.x, mate.pos.y, mate.floorz), false);
		bool clear = (mate.ceilingz - mate.floorz >= mate.height) && mate.TestMobjLocation();
		if (clear && player)
		{
			if (!mate.CheckSight(player) || abs(mate.floorz - player.pos.z) > 40.0)
			{
				clear = false;
			}
			else if (mate.Distance2D(player) < player.radius + mate.radius + 4)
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

	void UpdateEnemyAi(PlayerPawn player)
	{
		RefreshEnemies();
		for (int i = 0; i < enemies.Size(); i++)
		{
			SpaceHulkEnemyTrack rec = enemies[i];
			if (!rec || !rec.foe || rec.foe.health <= 0)
			{
				continue;
			}
			UpdateEnemyTargeting(rec, player);
			UpdateEnemyStall(rec, player);
			UpdateEnemySightAlert(rec, player);
			UpdateFallbackSpit(rec);
		}
	}

	void UpdateFallbackSpit(SpaceHulkEnemyTrack rec)
	{
		if (!rec || !rec.foe || rec.foe.bDestroyed || !(rec.foe is "GenestealerBase"))
		{
			return;
		}
		Actor foe = rec.foe;
		CVar cv = CVar.FindCVar("sh_fallback_spit_only");
		bool fallbackOnly = !cv || cv.GetBool();
		if (!fallbackOnly)
		{
			foe.MaxTargetRange = 512;
			foe.MeleeThreshold = 256;
			foe.MinMissileChance = 200;
			return;
		}
		Actor tgt = foe.target;
		if (!tgt || tgt.bDestroyed || tgt.health <= 0 || !IsSquadThreat(tgt))
		{
			rec.noCloseTics = 0;
			rec.lastTargetDist = 99999.0;
			foe.MaxTargetRange = 1;
			foe.MeleeThreshold = 999999;
			foe.MinMissileChance = 256;
			return;
		}
		double dist = foe.Distance3D(tgt);
		double zDiff = abs(tgt.pos.z - foe.pos.z);
		if (rec.lastTargetDist <= 0.0) rec.lastTargetDist = dist;

		if (dist > 96.0 && dist >= rec.lastTargetDist - 12.0)
		{
			rec.noCloseTics += ENEMY_SCAN;
		}
		else
		{
			rec.noCloseTics = 0;
			rec.lastTargetDist = dist;
		}

		bool hasLos = foe.CheckSight(tgt);
		bool unreachableHeight = (zDiff > 48.0 && dist > 84.0);
		bool meleeStalled = (rec.noCloseTics >= 88 && dist > 96.0);
		if (hasLos && dist <= 640.0 && (unreachableHeight || meleeStalled))
		{
			// Fallback ONLY: melee is unreachable or stalled for ~2.5s+
			foe.MaxTargetRange = 640;
			foe.MeleeThreshold = 96;
			foe.MinMissileChance = 150;
		}
		else
		{
			foe.MaxTargetRange = 1;
			foe.MeleeThreshold = 999999;
			foe.MinMissileChance = 256;
		}
	}

	void RefreshEnemies()
	{
		Array<SpaceHulkEnemyTrack> nextEnemies;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!IsHostileMonster(mo))
			{
				continue;
			}
			SpaceHulkEnemyTrack old = FindEnemy(mo);
			if (old)
			{
				nextEnemies.Push(old);
			}
			else
			{
				SpaceHulkEnemyTrack rec = new("SpaceHulkEnemyTrack");
				rec.foe = mo;
				rec.lastTarget = mo.target;
				rec.lastPos = mo.pos;
				rec.stallTics = 0;
				rec.lastSightTic = level.time;
				rec.lastRetargetTic = -1000;
				rec.lastHealth = mo.health;
				rec.alerted = IsSquadThreat(mo.target);
				nextEnemies.Push(rec);
			}
		}
		enemies.Move(nextEnemies);
	}

	SpaceHulkEnemyTrack FindEnemy(Actor foe)
	{
		for (int i = 0; i < enemies.Size(); i++)
		{
			if (enemies[i] && enemies[i].foe == foe)
			{
				return enemies[i];
			}
		}
		return null;
	}

	void UpdateEnemyTargeting(SpaceHulkEnemyTrack rec, PlayerPawn player)
	{
		Actor foe = rec.foe;
		Actor current = foe.target;
		bool currentValid = IsSquadThreat(current);
		bool currentVisible = currentValid && foe.CheckSight(current);
		Actor bestVisible = FindClosestSquadThreat(foe, player, true);
		Actor bestAny = bestVisible;
		if (!bestAny)
		{
			bestAny = FindClosestSquadThreat(foe, player, false);
		}

		if (currentValid && currentVisible)
		{
			rec.lastSightTic = level.time;
		}

		Actor chosen = currentValid ? current : null;
		if (!currentValid)
		{
			chosen = bestAny;
		}
		else if (bestVisible)
		{
			double curDist = foe.Distance3D(current);
			double bestDist = foe.Distance3D(bestVisible);
			bool terminatorClose = IsSquadMate(bestVisible) && bestDist <= CLOSE_ENGAGE;
			bool currentBlocked = !currentVisible;
			bool closerActive = bestDist + 64 < curDist;
			if (terminatorClose && (currentBlocked || bestVisible != current && bestDist + 24 < curDist))
			{
				chosen = bestVisible;
			}
			else if (currentBlocked && bestVisible)
			{
				chosen = bestVisible;
			}
			else if (closerActive && bestVisible != current)
			{
				chosen = bestVisible;
			}
		}

		if (chosen && chosen != foe.target && level.time - rec.lastRetargetTic >= RETARGET_GAP)
		{
			AssignEnemyTarget(rec, chosen);
		}
		else if (chosen && !currentValid)
		{
			AssignEnemyTarget(rec, chosen);
		}

		if (IsSquadThreat(foe.target))
		{
			rec.alerted = true;
			NoteCombat();
		}
	}

	void UpdateEnemyStall(SpaceHulkEnemyTrack rec, PlayerPawn player)
	{
		Actor foe = rec.foe;
		double moved = (foe.pos.xy - rec.lastPos.xy).Length();
		if (moved < 2.5)
		{
			rec.stallTics = rec.stallTics + ENEMY_SCAN;
		}
		else
		{
			rec.stallTics = 0;
			rec.lastPos = foe.pos;
		}

		if (!IsSquadThreat(foe.target))
		{
			return;
		}

		bool lostSight = (level.time - rec.lastSightTic) >= STALL_TICS;
		bool stalled = rec.stallTics >= STALL_TICS;
		if (!lostSight && !stalled)
		{
			return;
		}

		Actor alt = FindCloserVisibleSquadThreat(foe, player, foe.target);
		if (alt && alt != foe.target)
		{
			AssignEnemyTarget(rec, alt);
			rec.stallTics = 0;
			rec.lastSightTic = level.time;
			return;
		}

		// Actively sidestep around pillars/corners/doorways instead of humping walls
		if (stalled)
		{
			if (TryNudgeAroundCorner(foe))
			{
				rec.stallTics = 12;
				rec.lastPos = foe.pos;
				WakeIfIdle(foe);
			}
		}
	}

	void UpdateEnemySightAlert(SpaceHulkEnemyTrack rec, PlayerPawn player)
	{
		Actor foe = rec.foe;
		if (rec.alerted)
		{
			return;
		}
		Actor seen = FindClosestSquadThreat(foe, player, true);
		if (!seen)
		{
			return;
		}
		if (foe.Distance3D(seen) > ENEMY_SIGHT_RANGE)
		{
			return;
		}
		AlertPack(foe, seen);
	}

	Actor FindClosestSquadThreat(Actor foe, PlayerPawn player, bool visibleOnly)
	{
		Actor best = null;
		double bestDist = 1000000;

		if (player && player.health > 0)
		{
			double d = foe.Distance3D(player);
			if (d <= ENEMY_SIGHT_RANGE && (!visibleOnly || foe.CheckSight(player)))
			{
				best = player;
				bestDist = d;
			}
		}

		for (int i = 0; i < tracked.Size(); i++)
		{
			SpaceHulkSquadTrack rec = tracked[i];
			if (!rec || !rec.mate || rec.mate.health <= 0)
			{
				continue;
			}
			Actor mate = rec.mate;
			double d = foe.Distance3D(mate);
			if (d > ENEMY_SIGHT_RANGE)
			{
				continue;
			}
			if (visibleOnly && !foe.CheckSight(mate))
			{
				continue;
			}
			if (IsSquadMate(mate) && d <= CLOSE_ENGAGE)
			{
				d -= 36;
			}
			if (foe is "GenestealerBase")
			{
				d -= 12;
			}
			if (d < bestDist)
			{
				bestDist = d;
				best = mate;
			}
		}
		return best;
	}

	Actor FindCloserVisibleSquadThreat(Actor foe, PlayerPawn player, Actor current)
	{
		Actor best = null;
		double bestDist = 1000000;
		double curDist = current ? foe.Distance3D(current) : 1000000;

		if (player && player.health > 0 && player != current && foe.CheckSight(player))
		{
			double d = foe.Distance3D(player);
			if (d + 32 < curDist)
			{
				best = player;
				bestDist = d;
			}
		}

		for (int i = 0; i < tracked.Size(); i++)
		{
			SpaceHulkSquadTrack rec = tracked[i];
			if (!rec || !rec.mate || rec.mate.health <= 0 || rec.mate == current)
			{
				continue;
			}
			if (!foe.CheckSight(rec.mate))
			{
				continue;
			}
			double d = foe.Distance3D(rec.mate);
			if (d + 32 < curDist && d < bestDist)
			{
				best = rec.mate;
				bestDist = d;
			}
		}
		return best;
	}

	void AssignEnemyTarget(SpaceHulkEnemyTrack rec, Actor threat)
	{
		if (!rec || !rec.foe || !threat || threat.health <= 0)
		{
			return;
		}
		Actor foe = rec.foe;
		foe.target = threat;
		foe.bAmbush = false;
		foe.reactiontime = 0;
		foe.threshold = 0;
		WakeIfIdle(foe);
		rec.lastTarget = threat;
		rec.lastRetargetTic = level.time;
		rec.alerted = true;
		rec.lastSightTic = level.time;
	}

	void AlertPack(Actor source, Actor threat)
	{
		if (!GetEnemyAiEnabled() || !source)
		{
			return;
		}
		if (level.time - lastPackAlertTic < 15)
		{
			return;
		}
		lastPackAlertTic = level.time;
		if (!threat || threat.health <= 0)
		{
			threat = source.target;
		}
		if (!IsSquadThreat(threat))
		{
			PlayerPawn player = GetPlayer1();
			threat = FindClosestSquadThreat(source, player, false);
		}
		if (!IsSquadThreat(threat))
		{
			return;
		}

		SpaceHulkEnemyTrack srcRec = FindEnemy(source);
		if (!srcRec)
		{
			RefreshEnemies();
			srcRec = FindEnemy(source);
		}
		if (srcRec)
		{
			if (!IsSquadThreat(source.target) || source.Distance3D(threat) + 48 < source.Distance3D(source.target))
			{
				AssignEnemyTarget(srcRec, threat);
			}
			srcRec.alerted = true;
		}
		else if (!IsSquadThreat(source.target))
		{
			source.target = threat;
			WakeIfIdle(source);
		}

		for (int ei = 0; ei < enemies.Size(); ei++)
		{
			SpaceHulkEnemyTrack er = enemies[ei];
			if (!er || !er.foe || er.foe.bDestroyed || er.foe == source || !IsHostileMonster(er.foe))
			{
				continue;
			}
			Actor mo = er.foe;
			if (source.Distance3D(mo) > PACK_ALERT_RANGE)
			{
				continue;
			}
			SpaceHulkEnemyTrack rec = FindEnemy(mo);
			if (rec && rec.alerted && IsSquadThreat(mo.target) && mo.CheckSight(mo.target))
			{
				continue;
			}
			Actor pick = threat;
			PlayerPawn player = GetPlayer1();
			Actor visible = FindClosestSquadThreat(mo, player, true);
			if (visible)
			{
				pick = visible;
			}
			if (rec)
			{
				AssignEnemyTarget(rec, pick);
			}
			else
			{
				mo.target = pick;
				mo.bAmbush = false;
				WakeIfIdle(mo);
			}
		}
		NoteCombat();
	}

	void ScanFlankContacts(PlayerPawn player)
	{
		Actor threat = FindRearThreat(player, 360);
		if (threat)
		{
			SpaceHulkSquadTrack speaker = FindClosestMate(player);
			if (speaker)
			{
				BarkNamed(speaker, CAT_FLANK, PickFlankLine(speaker.role, true));
			}
			return;
		}

		for (int i = 0; i < tracked.Size(); i++)
		{
			SpaceHulkSquadTrack rec = tracked[i];
			if (!rec || !rec.mate || rec.mate.health <= 0)
			{
				continue;
			}
			Actor rear = FindRearThreat(rec.mate, 300);
			if (rear)
			{
				BarkNamed(rec, CAT_FLANK, PickFlankLine(rec.role, false));
				return;
			}
		}
	}

	Actor FindRearThreat(Actor viewer, double range)
	{
		if (!viewer)
		{
			return null;
		}
		Actor best = null;
		double bestDist = 1000000;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!IsHostileMonster(mo))
			{
				continue;
			}
			double d = viewer.Distance3D(mo);
			if (d > range || d < 24)
			{
				continue;
			}
			if (!viewer.CheckSight(mo) && d > 160)
			{
				continue;
			}
			double ang = abs(Actor.deltaangle(viewer.angle, viewer.AngleTo(mo)));
			if (ang < 110)
			{
				continue;
			}
			if (d < bestDist)
			{
				bestDist = d;
				best = mo;
			}
		}
		return best;
	}

	void CheckArmorCallouts(SpaceHulkSquadTrack rec, int damage)
	{
		if (!rec || !rec.mate)
		{
			return;
		}
		int cap = rec.mate.SpawnHealth();
		if (cap <= 0)
		{
			cap = GetDefaultByType(rec.mate.GetClass()).health;
		}
		if (cap <= 0)
		{
			cap = 500;
		}
		int pct = (rec.mate.health * 100) / cap;
		bool heavy = damage >= HEAVY_HIT;
		bool low = pct <= LOW_ARMOR_PCT;
		if (heavy || (low && !rec.lowArmorAnnounced))
		{
			if (low)
			{
				rec.lowArmorAnnounced = true;
			}
			BarkNamed(rec, CAT_DAMAGE, PickDamageLine(rec.role, low));
		}
		rec.lastHealth = rec.mate.health;
	}

	void NoteCombat()
	{
		lastFightTic = level.time;
		skirmishActive = true;
		clearAnnounced = false;
	}

	void UpdateRoomClear()
	{
		if (!skirmishActive || clearAnnounced)
		{
			return;
		}
		if (level.time - lastFightTic < CLEAR_WAIT)
		{
			return;
		}
		if (SquadInCombat())
		{
			lastFightTic = level.time;
			return;
		}
		clearAnnounced = true;
		skirmishActive = false;
		lastClearTic = level.time;
		SpaceHulkSquadTrack lead = FindSergeant();
		if (lead)
		{
			BarkNamed(lead, CAT_CLEAR, PickClearLine(lead.role));
		}
	}

	bool SquadInCombat()
	{
		PlayerPawn player = GetPlayer1();
		for (int i = 0; i < tracked.Size(); i++)
		{
			if (tracked[i] && tracked[i].mate && HasCombatTarget(tracked[i].mate))
			{
				return true;
			}
		}
		for (int j = 0; j < enemies.Size(); j++)
		{
			SpaceHulkEnemyTrack rec = enemies[j];
			if (!rec || !rec.foe || rec.foe.health <= 0)
			{
				continue;
			}
			if (IsSquadThreat(rec.foe.target) && player && rec.foe.Distance3D(player) < 640)
			{
				return true;
			}
		}
		return false;
	}

	void BarkOrder(string order)
	{
		SpaceHulkSquadTrack lead = FindSergeant();
		if (!lead)
		{
			RefreshTracked();
			lead = FindSergeant();
		}
		if (!lead)
		{
			if (order == "follow")
			{
				BarkCategory(CAT_ORDER, "[Sgt. Gideon] Advancing. Stay in formation.");
			}
			else if (order == "hold")
			{
				BarkCategory(CAT_ORDER, "[Sgt. Gideon] Hold here. Overwatch.");
			}
			else
			{
				BarkCategory(CAT_ORDER, "[Sgt. Gideon] Regroup on me.");
			}
			return;
		}

		if (order == "follow")
		{
			BarkNamed(lead, CAT_ORDER, PickOrderLine(lead.role, "follow"));
		}
		else if (order == "hold")
		{
			BarkNamed(lead, CAT_ORDER, PickOrderLine(lead.role, "hold"));
		}
		else
		{
			BarkNamed(lead, CAT_ORDER, PickOrderLine(lead.role, "regroup"));
		}

		if (tracked.Size() > 1 && random(0, 255) < 140)
		{
			SpaceHulkSquadTrack other = tracked[1];
			if (other && other != lead && other.mate && other.mate.health > 0)
			{
				BarkNamed(other, CAT_ORDER, PickOrderAck(other.role, order));
			}
		}
	}

	void BarkContact(SpaceHulkSquadTrack rec, Actor threat)
	{
		NoteCombat();
		bool stealer = threat && threat is "GenestealerBase";
		BarkNamed(rec, CAT_CONTACT, PickContactLine(rec.role, stealer));
	}

	void BarkKill(Actor killer, Actor victim)
	{
		if (level.time - lastDownTic < 50)
		{
			return;
		}
		lastDownTic = level.time;
		if (killer is "PlayerPawn")
		{
			SpaceHulkSquadTrack rec = FindClosestMate(victim);
			if (rec)
			{
				BarkNamed(rec, CAT_KILL, PickPlayerAssistLine(rec.role));
			}
			return;
		}
		SpaceHulkSquadTrack rec = FindTracked(killer);
		if (rec)
		{
			BarkNamed(rec, CAT_KILL, PickKillLine(rec.role));
		}
	}

	void BarkBrotherDown(Actor fallen)
	{
		string fallenName = "Brother";
		SpaceHulkSquadTrack old = FindTracked(fallen);
		if (old && old.callsign)
		{
			fallenName = old.callsign;
		}
		else if (fallen is "TerminatorSergeant4")
		{
			fallenName = "Sgt. Gideon";
		}
		else if (fallen is "Terminator3")
		{
			fallenName = "Bro. Barachiel";
		}
		else if (fallen is "Terminator2")
		{
			fallenName = "Bro. Nahaman";
		}
		else if (fallen is "Terminator1")
		{
			fallenName = "Bro. Claudio";
		}
		else if (fallen is "Terminator6" || fallen is "Terminator7")
		{
			fallenName = "Bro. Leon";
		}

		SpaceHulkSquadTrack speaker = null;
		for (int i = 0; i < tracked.Size(); i++)
		{
			if (tracked[i] && tracked[i].mate && tracked[i].mate != fallen && tracked[i].mate.health > 0)
			{
				speaker = tracked[i];
				if (tracked[i].role == "sergeant")
				{
					break;
				}
			}
		}
		string line = fallenName.." is down!";
		if (speaker)
		{
			BarkNamed(speaker, CAT_DOWN, line);
		}
		else
		{
			BarkCategory(CAT_DOWN, "[Squad] "..line);
		}
	}

	string PickContactLine(string role, bool stealer)
	{
		int n = random(0, 4);
		if (role == "sergeant")
		{
			if (stealer)
			{
				if (n == 0) return "Genestealer contact, close!";
				if (n == 1) return "Xenos in the corridor - weapons free!";
				if (n == 2) return "Contact front! Hold the line!";
				if (n == 3) return "Brood movement ahead! Interlock fire!";
				return "For the Chapter! Drop them before they close!";
			}
			if (n == 0) return "Contact. Engage.";
			if (n == 1) return "Targets sighted. Fire at will.";
			if (n == 2) return "Hostiles ahead. Tighten formation.";
			if (n == 3) return "Breach contact! Keep the lane sealed!";
			return "Check your arcs. Enemy spotted.";
		}
		if (role == "cannon")
		{
			if (stealer)
			{
				if (n == 0) return "Cannon up - stealers closing!";
				if (n == 1) return "I have them. Suppressing!";
				if (n == 2) return "Pack contact! Keep them off the Sergeant!";
				if (n == 3) return "Barrels hot! Let them eat shells!";
				return "Feeding the belt - stay clear of my lane!";
			}
			if (n == 0) return "Assault cannon spinning. Contact.";
			if (n == 1) return "Laying down fire!";
			if (n == 2) return "Targets in the open. Suppressing.";
			if (n == 3) return "Heavy contact. Pinning them down!";
			return "Rotary spooling up - clear the sightline!";
		}
		if (role == "flamer")
		{
			if (stealer)
			{
				if (n == 0) return "Flamers ready - burn them out!";
				if (n == 1) return "Close contact! Stand clear of the cone!";
				if (n == 2) return "Stealers in the pipe. Lighting them up!";
				if (n == 3) return "Promethium hot! Purge the hatch!";
				return "Give them fire, brothers!";
			}
			if (n == 0) return "Heavy flamer ready. Contact.";
			if (n == 1) return "I will wash that corridor.";
			if (n == 2) return "Close targets. Flamer up.";
			if (n == 3) return "Pilot lit. Pushing up.";
			return "Hostiles ahead - cleansing with flame.";
		}
		if (role == "hammer" || role == "claws")
		{
			if (stealer)
			{
				if (n == 0) return "They want close work. I am ready.";
				if (n == 1) return "Contact! Let them come to the hammer!";
				if (n == 2) return "Melee range - hold them here!";
				if (n == 3) return "Steel and thunder! Stepping forward!";
				return "Let the xenos break against my shield!";
			}
			if (n == 0) return "Contact. Closing.";
			if (n == 1) return "I see them. Moving in.";
			if (n == 2) return "Hostiles. Shield up.";
			if (n == 3) return "Point man engaging!";
			return "No mercy. Advancing.";
		}
		if (role == "librarian")
		{
			if (stealer)
			{
				if (n == 0) return "The Hive Mind stirs ahead. Brace!";
				if (n == 1) return "Psychic static! Stealers on approach!";
				if (n == 2) return "I feel their hunger. Strike now!";
				if (n == 3) return "Warp-sight clear - xenos in the dark!";
				return "Hold your minds steady! They are close!";
			}
			if (n == 0) return "Taint detected ahead. Engaging.";
			if (n == 1) return "Heretics and filth in the warp-glow.";
			if (n == 2) return "Staff charged. Hostiles sighted.";
			if (n == 3) return "Foul signatures dead ahead.";
			return "My will be the blade. Contact!";
		}
		if (role == "apothecary")
		{
			if (stealer)
			{
				if (n == 0) return "Bio-signs spiking! Stealers inbound!";
				if (n == 1) return "Stay upright, brothers - xenos closing!";
				if (n == 2) return "Chitin signatures ahead. Engaging!";
				if (n == 3) return "Contact! Do not get flanked!";
				return "Clearing the corridor to protect the gene-seed!";
			}
			if (n == 0) return "Hostiles sighted. Covering the rear.";
			if (n == 1) return "Vitals steady. Engaging targets.";
			if (n == 2) return "Contact. I have your flank, brother.";
			if (n == 3) return "Enemy in range. Firing.";
			return "Keep the line intact!";
		}
		if (stealer)
		{
			if (n == 0) return "Genestealers! Storm bolter tracking!";
			if (n == 1) return "Contact close - cutting them down!";
			if (n == 2) return "Xenos on the rush. Firing!";
			if (n == 3) return "Claws in the dark! Open fire!";
			return "More xenos! Keep firing!";
		}
		if (n == 0) return "Contact. Bolter on target.";
		if (n == 1) return "I have a shot.";
		if (n == 2) return "Hostile spotted. Engaging.";
		if (n == 3) return "Enemy sighted down-corridor.";
		return "Target acquired. Firing.";
	}

	string PickFlankLine(string role, bool playerRear)
	{
		int n = random(0, 4);
		if (playerRear)
		{
			if (n == 0) return "Watch your six - contact behind you!";
			if (n == 1) return "Brother, they are on your back!";
			if (n == 2) return "Rear contact! Turn around!";
			if (n == 3) return "Behind you, Sergeant! Moving to intercept!";
			return "Check your rear auspex! Closing fast!";
		}
		if (role == "cannon")
		{
			if (n == 0) return "Flank contact! Swinging the cannon!";
			if (n == 1) return "They are on my left - covering!";
			if (n == 2) return "Side corridor contact!";
			if (n == 3) return "Crossfire on the flank - spraying the mouth!";
			return "Covering the vent breach!";
		}
		if (role == "librarian")
		{
			if (n == 0) return "Ambush from the side! My ward is up!";
			if (n == 1) return "They slip through the shadows on our flank!";
			if (n == 2) return "Unseen movement - side passage!";
			if (n == 3) return "Watch the bulkhead to our side!";
			return "A shadow approaches from the flank!";
		}
		if (n == 0) return "Contact on the flank!";
		if (n == 1) return "They are coming around us!";
		if (n == 2) return "Watch the side passage!";
		if (n == 3) return "Flankers in the junction!";
		return "Cross-corridor movement! Seal it!";
	}

	string PickKillLine(string role)
	{
		int n = random(0, 4);
		if (role == "sergeant")
		{
			if (n == 0) return "Target down. Next.";
			if (n == 1) return "One less xenos.";
			if (n == 2) return "Clean kill. Keep moving.";
			if (n == 3) return "Purged. Stay on the objective.";
			return "Good firing discipline. Advance.";
		}
		if (role == "cannon")
		{
			if (n == 0) return "Shredded. Cannon holds.";
			if (n == 1) return "That one is paste.";
			if (n == 2) return "Suppressed and dropped.";
			if (n == 3) return "Torn to ribbons.";
			return "Next target, step up!";
		}
		if (role == "flamer")
		{
			if (n == 0) return "Burned out. Next corridor.";
			if (n == 1) return "Ashes. Moving up.";
			if (n == 2) return "Flamer took that one.";
			if (n == 3) return "Reduced to cinders.";
			return "Smells like victory.";
		}
		if (role == "librarian")
		{
			if (n == 0) return "Returned to the void.";
			if (n == 1) return "Mind shattered. Target down.";
			if (n == 2) return "The Emperor judges that one.";
			if (n == 3) return "Psychic echo silenced.";
			return "One fewer taint upon this hulk.";
		}
		if (role == "apothecary")
		{
			if (n == 0) return "Vital signs terminated.";
			if (n == 1) return "Specimen neutralized.";
			if (n == 2) return "Target down. Squad status nominal.";
			if (n == 3) return "Clean elimination.";
			return "That threat is cleared.";
		}
		if (n == 0) return "Target down.";
		if (n == 1) return "Xenos down, brother.";
		if (n == 2) return "That one is finished.";
		if (n == 3) return "Confirmed kill.";
		return "Dropped! Re-acquiring.";
	}

	string PickPlayerAssistLine(string role)
	{
		int n = random(0, 4);
		if (n == 0) return "Good kill, brother!";
		if (n == 1) return "Fine shot. That one was close.";
		if (n == 2) return (role == "sergeant") ? "Well struck. Keep that pace." : "You saved the line there.";
		if (n == 3) return "Right on time! Owe you one.";
		return "Textbook execution, brother.";
	}

	string PickDamageLine(string role, bool low)
	{
		int n = random(0, 4);
		if (low)
		{
			if (n == 0) return "Armor is failing - below forty!";
			if (n == 1) return "I am badly hit. Seals cracking!";
			if (n == 2) return "Need a moment. Armor critical!";
			if (n == 3) return "Servos grinding! Still fighting!";
			return "Breach in the chestplate! Cover me!";
		}
		if (role == "flamer")
		{
			if (n == 0) return "Heavy hit - still standing!";
			if (n == 1) return "They tagged the tanks. I am fine.";
			if (n == 2) return "Armor rang. Holding.";
			if (n == 3) return "Check the fuel seals - still burning!";
			return "Glancing blow. Returning fire.";
		}
		if (role == "apothecary")
		{
			if (n == 0) return "Minor breach. Narthecium active.";
			if (n == 1) return "Taking fire - keep them off me!";
			if (n == 2) return "Plate scratched. Still operational.";
			if (n == 3) return "Heavy impact! Continuing support.";
			return "No fatal damage. Holding.";
		}
		if (n == 0) return "Taking fire! Armor holding.";
		if (n == 1) return "Heavy impact - still in the fight.";
		if (n == 2) return "Hit hard. I can continue.";
		if (n == 3) return "Ceramite cracked. Holding my post.";
		return "Took a hit! Still on target.";
	}

	string PickRegenLine(string role)
	{
		int n = random(0, 2);
		if (role == "sergeant")
		{
			if (n == 0) return "Armor seals reseating. Ready.";
			if (n == 1) return "Plate integrity returning.";
			return "Pressure stabilized. Back on point.";
		}
		if (n == 0) return "Armor seals repaired.";
		if (n == 1) return "Plate is knitting. Back in it.";
		return "Diagnostics green again.";
	}

	string PickClearLine(string role)
	{
		int n = random(0, 4);
		if (n == 0) return "Corridor clear. Status green.";
		if (n == 1) return "No contacts. Reform on me.";
		if (n == 2) return "Skirmish over. Check your brothers.";
		if (n == 3) return "Auspex is quiet... for now.";
		return "Area secure. Check magazines and advance.";
	}

	string PickOrderLine(string role, string order)
	{
		int n = random(0, 2);
		if (order == "follow")
		{
			if (n == 0) return "Advancing. Stay in formation.";
			if (n == 1) return "Move with me. Eyes open.";
			return "Push forward! Watch the corners.";
		}
		if (order == "hold")
		{
			if (n == 0) return "Hold here. Overwatch.";
			if (n == 1) return "Anchor this junction. Watch the dark.";
			return "Lock down this corridor. Weapons raised.";
		}
		if (n == 0) return "Regroup on my position.";
		if (n == 1) return "Close on me. Now.";
		return "Fall back to my beacon!";
	}

	string PickOrderAck(string role, string order)
	{
		int n = random(0, 1);
		if (order == "follow")
		{
			if (role == "cannon") return (n == 0) ? "Cannon following." : "Heavy weapons moving up.";
			if (role == "flamer") return (n == 0) ? "Flamer with you." : "On your six, tanks full.";
			if (role == "librarian") return (n == 0) ? "Moving with the squad." : "I follow your lead.";
			if (role == "apothecary") return (n == 0) ? "Right behind you." : "Tracking squad vitals.";
			return (n == 0) ? "Acknowledged. Moving." : "Copy. Advancing.";
		}
		if (order == "hold")
		{
			if (role == "cannon") return (n == 0) ? "Overwatch set. I have the lane." : "Bracing. Nothing gets past me.";
			if (role == "flamer") return (n == 0) ? "Holding. Flamer covering the mouth." : "Ready to burn anything that moves.";
			if (role == "librarian") return (n == 0) ? "Holding the ward here." : "Vigilant. Watching the dark.";
			if (role == "apothecary") return (n == 0) ? "Securing the rear." : "Holding position.";
			return (n == 0) ? "Holding position." : "Standing fast.";
		}
		if (role == "cannon") return (n == 0) ? "Collapsing back to you." : "Moving to rally point.";
		if (role == "librarian") return (n == 0) ? "Converging on your signal." : "Returning to formation.";
		return (n == 0) ? "Coming in." : "Regrouping now.";
	}

	void BarkNamed(SpaceHulkSquadTrack rec, int category, string line)
	{
		if (!rec || !line)
		{
			return;
		}
		string tag = rec.callsign;
		if (!tag)
		{
			tag = "Squad";
		}
		BarkCategory(category, "["..tag.."] "..line, rec.role);
	}

	void BarkCategory(int category, string msg, string speakerRole = "")
	{
		if (!GetChatterEnabled())
		{
			return;
		}
		if (category < 0 || category >= CAT_COUNT)
		{
			category = CAT_CONTACT;
		}
		int gap = CategoryGap(category);
		if (catLastTic[category] >= 0 && level.time - catLastTic[category] < gap)
		{
			return;
		}
		if (lastChatterTic >= 0 && level.time - lastChatterTic < CHAT_GLOBAL)
		{
			if (category != CAT_DOWN && category != CAT_ORDER)
			{
				return;
			}
		}
		if (msg == lastBark)
		{
			return;
		}
		catLastTic[category] = level.time;
		lastChatterTic = level.time;
		lastBark = msg;
		Console.Printf("%s", msg);
		PushFeed(msg);
		if (vox)
		{
			string role = speakerRole;
			if (!role || role.Length() == 0)
			{
				role = "bolter";
				if (msg.IndexOf("Sgt. Gideon") >= 0) role = "sergeant";
				else if (msg.IndexOf("Barachiel") >= 0) role = "cannon";
				else if (msg.IndexOf("Nahaman") >= 0) role = "flamer";
				else if (msg.IndexOf("Malakor") >= 0 || msg.IndexOf("Apothecary") >= 0) role = "apothecary";
				else if (msg.IndexOf("Leon") >= 0) role = "hammer";
			}
			int syl = clamp(2 + msg.Length() / 16, 2, 6);
			bool urgent = (category == CAT_DOWN || category == CAT_ORDER);
			vox.PlayBurst(role, syl, urgent);
		}
		if (category == CAT_DOWN)
		{
			PlayerPawn player = GetLivePlayer();
			if (player)
			{
				player.A_Print(msg, 2.5);
			}
		}
	}

	int CategoryGap(int category)
	{
		if (category == CAT_CONTACT) return CHAT_CONTACT;
		if (category == CAT_FLANK) return CHAT_FLANK;
		if (category == CAT_KILL) return CHAT_KILL;
		if (category == CAT_DAMAGE) return CHAT_DAMAGE;
		if (category == CAT_DOWN) return CHAT_DOWN;
		if (category == CAT_ORDER) return CHAT_ORDER;
		if (category == CAT_CLEAR) return CHAT_CLEAR;
		if (category == CAT_REGEN) return CHAT_REGEN;
		if (category == CAT_DEPLOY) return CHAT_DEPLOY;
		return CHAT_GLOBAL;
	}

	void Bark(string msg)
	{
		BarkCategory(CAT_CONTACT, msg);
	}
}


