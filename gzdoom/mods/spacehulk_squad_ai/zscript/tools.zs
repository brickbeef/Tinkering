// Immersive-Sim Lite Tools, Off-Hand Melee Cleave, Unlimited Reserve Ammo,
// Heavy Terminator Charge Burst, Bulkhead Door Welding, Flares, and Auspex Ping.

class SpaceHulkWeldedDoor : Object
{
	Sector sec;
	Vector3 center;
	double closedZ;
	double openZ;
	int hp;
	int maxHp;
	int lastBashTic;
	bool active;
}

class SpaceHulkToolsHandler : EventHandler
{
	const MELEE_COOLDOWN = 12;
	const FLARE_COOLDOWN = 120;
	const GRENADE_COOLDOWN = 245;
	const CHARGE_DURATION = 36;
	const CHARGE_COOLDOWN = 245;
	const CHARGE_COOLDOWN_LIBRARIAN = 175;
	const DOOR_SCAN_RANGE = 136.0;

	Array<SpaceHulkWeldedDoor> weldedDoors;
	Array<Actor> chargeHitActors;

	int prevButtons;
	int meleeCd;
	int meleeAnimCd;
	int flareCd;
	int grenadeCd;
	int grenadeCharges;
	int grenadeMaxCharges;
	int grenadeRechargeTic;
	int chargeTicksLeft;
	int chargeCd;
	int libSmiteCd;
	double contestedHealth;
	int contestedDecayTic;
	int jumpSlamTicks;
	int jumpLeapTicks;
	int nextPingTic;
	int nextAmbienceTic;
	int nextApothStimmTic;
	bool strippedBaseSecondary;
	bool flashlightOn;

	Vector3 lastDoorHitPos;

	// HUD-readable state
	int aimedDoorState;
	int aimedDoorHpPct;
	string doorPromptText;
	int doorPromptColor;
	int weldedCount;


	// Brighter player shoulder torch: spacehulktest.pk3 TerminatorTorch defaults are
	// intensity/range 250 and spot cone 16/32 deg. Boost ~45% while the torch is on.
	void BoostPlayerTorches(PlayerPawn player)
	{
		PlayerBase pb = PlayerBase(player);
		if (!pb || pb.bDestroyed) return;
		for (int i = 0; i < pb.torches.Size(); i++)
		{
			TerminatorTorch tt = pb.torches[i];
			if (!tt || tt.bDestroyed) continue;
			if (tt.defaultIntensity < 520) tt.defaultIntensity = 520;
			if (tt.args[DynamicLight.LIGHT_INTENSITY] > 0 && tt.args[DynamicLight.LIGHT_INTENSITY] < 520)
			{
				tt.args[DynamicLight.LIGHT_INTENSITY] = 520;
			}
			tt.SpotInnerAngle = 26.0;
			tt.SpotOuterAngle = 50.0;
		}
	}

	// TerminatorTorch lights do not travel between maps. After MAP01 -> MAP02 the
	// player's torches array keeps its slot but the pointer is null, and
	// PlayerBase.SwitchLights() (bound to F / SwitchTorch) dereferences it.
	// SwitchLights is not virtual, so repair the array before F is processed.
	void RepairPlayerTorches(PlayerPawn player)
	{
		PlayerBase pb = PlayerBase(player);
		if (!pb || pb.bDestroyed)
		{
			return;
		}

		int want = 1;
		if (pb is "SpaceHulkLibrarian" || pb is "PlayerTSD")
		{
			want = 2;
		}

		// An empty array at map start usually means PostBeginPlay has not spawned
		// the shoulder torch yet. Spawning here would duplicate it.
		if (pb.torches.Size() == 0 && level.time < 3)
		{
			return;
		}

		bool dirty = pb.torches.Size() != want;
		int valid = 0;
		for (int i = 0; i < pb.torches.Size(); i++)
		{
			TerminatorTorch t = pb.torches[i];
			if (!t || t.bDestroyed)
			{
				dirty = true;
				continue;
			}
			valid++;
			if (t.master != pb)
			{
				t.master = pb;
			}
		}
		if (!dirty && valid >= want)
		{
			return;
		}

		Array<TerminatorTorch> kept;
		for (int i = 0; i < pb.torches.Size(); i++)
		{
			TerminatorTorch t = pb.torches[i];
			if (t && !t.bDestroyed)
			{
				kept.Push(t);
			}
		}
		pb.torches.Clear();
		for (int i = 0; i < kept.Size(); i++)
		{
			if (pb.torches.Size() >= want)
			{
				if (kept[i] && !kept[i].bDestroyed)
				{
					kept[i].Destroy();
				}
				continue;
			}
			pb.torches.Push(kept[i]);
		}

		int guard = 0;
		while (pb.torches.Size() < want && guard < 4)
		{
			guard++;
			Actor spawned = Actor.Spawn("TerminatorTorch", pb.pos);
			TerminatorTorch torch = TerminatorTorch(spawned);
			if (!torch)
			{
				break;
			}
			torch.master = pb;
			torch.offsetX = 0;
			torch.offsetY = (want == 2 && pb.torches.Size() == 1) ? -8 : 8;
			torch.offsetZ = int(pb.viewheight);
			torch.pitchOffset = 0;
			pb.torches.Push(torch);
		}
	}

	override void WorldLoaded(WorldEvent e)
	{
		weldedDoors.Clear();
		chargeHitActors.Clear();
		prevButtons = 0;
		meleeCd = 0;
	meleeAnimCd = 0;
		flareCd = 0;
		grenadeCd = 0;
		grenadeCharges = -1;
		grenadeMaxCharges = 1;
		grenadeRechargeTic = 0;
		chargeTicksLeft = 0;
		chargeCd = 0;
		libSmiteCd = 0;
		contestedHealth = 0.0;
		contestedDecayTic = 0;
		jumpSlamTicks = 0;
		jumpLeapTicks = 0;
		nextPingTic = 35;
		nextAmbienceTic = random(420, 780); // first ambient cue 12-22s in
		nextApothStimmTic = 2100;
		strippedBaseSecondary = false;
		flashlightOn = true;
		aimedDoorState = 0;
		aimedDoorHpPct = 0;
		doorPromptText = "";
		doorPromptColor = Font.CR_GOLD;
		weldedCount = 0;
		if (players[0].mo && !players[0].mo.bDestroyed)
		{
			RepairPlayerTorches(players[0].mo);
		}
	}

	override void PlayerSpawned(PlayerEvent e)
	{
		if (players[e.PlayerNumber].mo && !players[e.PlayerNumber].mo.bDestroyed)
		{
			RepairPlayerTorches(players[e.PlayerNumber].mo);
		}
	}

	PlayerPawn GetLivePlayer()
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

	int GetMaxWeldHp()
	{
		CVar cv = CVar.FindCVar("sh_door_weld_hp");
		if (!cv) return 240;
		return clamp(cv.GetInt(), 80, 600);
	}

	bool UnlimitedReserveEnabled()
	{
		CVar cv = CVar.FindCVar("sh_unlimited_reserve");
		return !cv || cv.GetBool();
	}

	bool AuspexPingEnabled()
	{
		CVar cv = CVar.FindCVar("sh_auspex_ping");
		if (cv && !cv.GetBool())
		{
			return false;
		}
		CVar audio = CVar.FindCVar("sh_auspex_audio");
		return !audio || audio.GetBool();
	}

	void PushSquadFeed(string msg)
	{
		SpaceHulkSquadHandler squad = SpaceHulkSquadHandler(EventHandler.Find("SpaceHulkSquadHandler"));
		if (squad)
		{
			squad.PushFeed(msg);
		}
	}

	void PlaySquadVox(string role, int syllables = 3)
	{
		SpaceHulkSquadHandler squad = SpaceHulkSquadHandler(EventHandler.Find("SpaceHulkSquadHandler"));
		if (squad && squad.vox)
		{
			squad.vox.PlayBurst(role, syllables);
		}
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (!e.Thing || e.Damage <= 0) return;
		PlayerPawn p = GetLivePlayer();
		if (p && e.Thing == p)
		{
			double maxHp = max(100.0, double(p.SpawnHealth()));
			contestedHealth = min(maxHp * 0.75, contestedHealth + double(e.Damage) * 0.80);
			contestedDecayTic = 140; // 4s full hold, then gradual decay
		}
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		PlayerPawn player = GetLivePlayer();
		if (!player)
		{
			return;
		}

		if (e.Name ~== "sh_offhand_melee")
		{
			TryOffhandCleave(player);
		}
		else if (e.Name ~== "sh_throw_flare")
		{
			TryThrowFlare(player);
		}
		else if (e.Name ~== "sh_throw_charge")
		{
			TryThrowFragMelta(player);
		}
		else if (e.Name ~== "sh_weld_door")
		{
			TryToggleDoorWeld(player);
		}
		else if (e.Name ~== "sh_charge")
		{
			TryStartCharge(player);
		}
		else if (e.Name ~== "SwitchTorch")
		{
			flashlightOn = !flashlightOn;
			player.A_StartSound("misc/i_pkup", CHAN_AUTO, CHANF_UI, 0.25, ATTN_NONE, flashlightOn ? 1.25 : 0.85);
		}
	}

	override void WorldTick()
	{
		PlayerPawn player = GetLivePlayer();
		if (!player)
		{
			doorPromptText = "";
			return;
		}
		RepairPlayerTorches(player);
		BoostPlayerTorches(player);

		// Strip spacehulktest.pk3's Ready-only secondary active overlay once so
		// our always-available Right-Click cleave never double-triggers.
		if (!strippedBaseSecondary && level.time >= 4)
		{
			strippedBaseSecondary = true;
			player.TakeInventory("PowerfistActive", 99);
			player.TakeInventory("ForceswordActive", 99);
			player.TakeInventory("ChainfistActive", 99);
			PlayerBase pb = PlayerBase(player);
			if (pb)
			{
				pb.readySecondaryWeaponActive = null;
			}
			// Apothecary starts with 5 stimms.
			if (player is "SpaceHulkApothecary")
			{
				int cur = player.CountInv("SpaceHulkMedicaeCharge");
				if (cur < 5)
				{
					player.GiveInventory("SpaceHulkMedicaeCharge", 5 - cur);
				}
			}
		}

		if (meleeCd > 0) meleeCd--;
		if (meleeAnimCd > 0) meleeAnimCd--;
		if (player.player)
		{
			PSprite secIdle = player.player.FindPSprite(-10);
			PSprite panicPsp = player.player.FindPSprite(-11);
			if (secIdle && panicPsp == null && secIdle.alpha < 1.0)
			{
				secIdle.alpha = 1.0;
			}
		}
		if (flareCd > 0) flareCd--;
		if (grenadeCd > 0) grenadeCd--;
		if (chargeCd > 0) chargeCd--;

		// Initialize / recharge charge-based grenades (Krak x3 @ 60s, Heavy Melta x1 @ 60s)
		bool isKrakClass = (player is "SpaceHulkTactical" || player is "SpaceHulkAstartes" || player is "SpaceHulkChaplain");
		bool isMeltaClass = (player is "SpaceHulkHeavy");
		if (isKrakClass || isMeltaClass)
		{
			int maxC = isKrakClass ? 3 : 1;
			grenadeMaxCharges = maxC;
			if (grenadeCharges < 0)
			{
				grenadeCharges = maxC;
				grenadeRechargeTic = 0;
			}
			else if (grenadeCharges < maxC)
			{
				if (grenadeRechargeTic <= 0) grenadeRechargeTic = 2100; // 60s
				grenadeRechargeTic--;
				if (grenadeRechargeTic <= 0)
				{
					grenadeCharges++;
					grenadeRechargeTic = (grenadeCharges < maxC) ? 2100 : 0;
					PushSquadFeed(isKrakClass ? "[Ordnance] +1 Krak grenade ready." : "[Ordnance] Heavy Melta charge ready.");
				}
			}
		}
		if (libSmiteCd > 0) libSmiteCd--;

		if (contestedDecayTic > 0)
		{
			contestedDecayTic--;
		}
		else if (contestedHealth > 0.0)
		{
			contestedHealth = max(0.0, contestedHealth - 0.55);
		}

		// Assault Vanguard single-press Jump Pack leap propulsion
		if (jumpLeapTicks > 0)
		{
			jumpLeapTicks--;
			double lSpd = 16.5;
			Vector2 lDir = (cos(player.angle) * lSpd, sin(player.angle) * lSpd);
			player.vel.x = player.vel.x * 0.35 + lDir.x * 0.65;
			player.vel.y = player.vel.y * 0.35 + lDir.y * 0.65;
			if (jumpLeapTicks > 12)
			{
				player.vel.z += 0.30;
			}
			if ((jumpLeapTicks % 3) == 0)
			{
				player.A_SpawnParticle(jumpLeapTicks % 6 == 0 ? 0xFF8822 : 0xFFDD44, SPF_FULLBRIGHT, 10, 6, frandom(0, 360), frandom(-8, 8), frandom(-8, 8), 6, frandom(-1.5, 1.5), frandom(-1.5, 1.5), -2.5, 0, 0, 0, 0.88, -1);
			}
		}

		// Assault Vanguard jump-pack landing slam
		if (jumpSlamTicks > 0)
		{
			jumpSlamTicks--;
			if (jumpSlamTicks <= 42 && player.pos.z <= player.floorz + 4.0)
			{
				jumpSlamTicks = 0;
		jumpLeapTicks = 0;
				player.A_StartSound("hulk/tools/doorbash", CHAN_BODY, CHANF_OVERLAP, 0.90, ATTN_NORM, 0.78);
				for (int i = 0; i < 20; i++)
				{
					double a = i * 18.0;
					player.A_SpawnParticle(0xFFAA33, SPF_FULLBRIGHT, random(12, 20), 7, a, cos(a)*14, sin(a)*14, 10, cos(a)*7, sin(a)*7, frandom(1.0, 3.0), 0, 0, -0.15, 0.92, -1);
				}
				ThinkerIterator jit = ThinkerIterator.Create("Actor");
				Actor fo;
				while (fo = Actor(jit.Next()))
				{
					if (!fo || fo.bDestroyed || fo.health <= 0 || !fo.bIsMonster || fo.bFriendly) continue;
					if (player.Distance3D(fo) <= 135.0 + fo.radius)
					{
						double ang = player.AngleTo(fo);
						fo.DamageMobj(player, player, 45, 'Melee', DMG_NO_PROTECT);
						if (fo && !fo.bDestroyed && fo.health > 0)
						{
							fo.Thrust(14.0, ang);
							State pst = fo.FindState("Pain");
							if (pst) fo.SetState(pst);
						}
					}
				}
			}
		}

		// Chaplain passive golden rally aura (+1 HP every 1.5s to nearby allies)
		if ((player is "SpaceHulkChaplain") && (level.time % 52) == 0)
		{
			ThinkerIterator cit = ThinkerIterator.Create("Actor");
			Actor mate;
			while (mate = Actor(cit.Next()))
			{
				if (!mate || mate.bDestroyed || !mate.bFriendly || mate.health <= 0 || mate == player) continue;
				if (mate.Distance3D(player) <= 260.0 && mate.health < mate.SpawnHealth())
				{
					mate.health = min(mate.SpawnHealth(), mate.health + 1);
				}
			}
		}

		// Check player inputs for Right-Click off-hand melee and Shift Charge burst.
		if (player.player)
		{
			int buttons = player.player.cmd.buttons;
			bool altPressed = (buttons & BT_ALTATTACK) != 0;
			bool speedJustPressed = ((buttons & BT_SPEED) != 0) && ((prevButtons & BT_SPEED) == 0);

			bool weaponOwnsAlt = false;
			if (player.player.ReadyWeapon)
			{
				Weapon rw = player.player.ReadyWeapon;
				if (rw is "SH_Narthecium" || rw is "SH_ForceSword")
					weaponOwnsAlt = true;
			}
			if (altPressed && !weaponOwnsAlt && meleeCd <= 0)
			{
				TryOffhandCleave(player);
			}
			if (speedJustPressed && (player is "SpaceHulkChaplain") && chargeCd <= 0 && chargeTicksLeft <= 0)
			{
				TryStartCharge(player);
			}
			prevButtons = buttons;
		}

		// Active Terminator Charge Burst tick
		if (chargeTicksLeft > 0)
		{
			TickCharge(player);
		}

		// Unlimited reserve ammo (keeps real magazine sizes & reload animations intact!)
		if ((level.time % 4) == 0 && UnlimitedReserveEnabled())
		{
			TopUpReserveAmmo(player);
		}

		// Apothecary passive aura: slow squad heal + stimm recharge
		if (player is "SpaceHulkApothecary")
		{
			if ((level.time % 35) == 0)
			{
				ThinkerIterator it = ThinkerIterator.Create("Actor");
				Actor mate;
				while (mate = Actor(it.Next()))
				{
					if (!mate.bDestroyed && mate.bFriendly && mate.health > 0 && mate != player && mate.Distance3D(player) <= 280.0)
					{
						int cap = mate.SpawnHealth();
						if (mate.health < cap)
						{
							mate.health = min(cap, mate.health + 3);
						}
					}
				}
			}
			if (level.time >= nextApothStimmTic)
			{
				nextApothStimmTic = level.time + 1050;
				if (player.CountInv("SpaceHulkMedicaeCharge") < 5)
				{
					player.GiveInventory("SpaceHulkMedicaeCharge", 1);
					PushSquadFeed("[Apothecary] Narthecium synthesized +1 Medicae stimm.");
				}
			}
		}

		// Welded doors maintenance & Genestealer bashing
		TickWeldedDoors(player);

		// Door aim prompt
		if ((level.time % 4) == 0)
		{
			UpdateDoorPrompt(player);
		}

		// Auspex motion tracker ping audio
		TickAuspexPing(player);

		// Ambient Space Hulk soundscape
		TickHulkAmbience(player);
	}

	void TopUpReserveAmmo(PlayerPawn player)
	{
		if (player.CountInv("Stormbolter") > 0 && player.CountInv("StormbolterMag") < 200)
		{
			player.GiveInventory("StormbolterMag", 200 - player.CountInv("StormbolterMag"));
		}
		if (player.CountInv("AssaultCannon") > 0 && player.CountInv("AssaultCannonBox") < 800)
		{
			player.GiveInventory("AssaultCannonBox", 800 - player.CountInv("AssaultCannonBox"));
		}
		if (player.CountInv("HeavyFlamer") > 0 && player.CountInv("LargeFlamerTank") < 1800)
		{
			player.GiveInventory("LargeFlamerTank", 1800 - player.CountInv("LargeFlamerTank"));
		}
		if (player.CountInv("SH_PlasmaGun") > 0 && player.CountInv("SH_PlasmaAmmo") < 240)
		{
			player.GiveInventory("SH_PlasmaAmmo", 240 - player.CountInv("SH_PlasmaAmmo"));
		}
		if (player.CountInv("SH_MeltaGun") > 0 && player.CountInv("SH_MeltaAmmo") < 12)
		{
			player.GiveInventory("SH_MeltaAmmo", 12 - player.CountInv("SH_MeltaAmmo"));
		}
	}

	void TryOffhandCleave(PlayerPawn player)
	{
		if (meleeCd > 0 || !player)
		{
			return;
		}
		meleeCd = MELEE_COOLDOWN;

		// Visual off-hand weapon swing overlay on layer -11 (works even mid-reload!).
		// Attack cooldown is independent of the swing: damage, knockback, and sound
		// fire on demand, but the overlay only starts when layer -11 is idle so a
		// rapid cleave never restarts and glitches the swing animation.
		string overlayItem = "SpaceHulkPanicPowerfist";
		int baseDmg = 75;
		string hitSnd = "powerfist/hitgs";
		string swingSnd = "powerfist/fire";
		int overlayTics = 17; // Punch frames: 2+2+2+1+1+3+2+2+2
		CVar meleeCv = CVar.FindCVar("sh_melee_loadout");
		int meleeSel = meleeCv ? clamp(meleeCv.GetInt(), 0, 5) : 0;
		bool useSword = (meleeSel == 2) || (meleeSel == 0 && (player is "SpaceHulkLibrarian" || player is "PlayerTSD"));
		bool useChain = (meleeSel == 3) || (meleeSel == 0 && (player is "SpaceHulkApothecary" || player is "PlayerTME" || player is "SpaceHulkAstartes"));
		bool useHammer = (meleeSel == 4) || (meleeSel == 0 && (player is "SpaceHulkAssaultTerm"));
		bool useClaws = (meleeSel == 5) || (meleeSel == 0 && (player is "SpaceHulkVanguard"));
		if (useHammer)
		{
			overlayItem = "SpaceHulkPanicPowerfist";
			baseDmg = 110;
			hitSnd = "powerfist/hitgs";
			swingSnd = "powerfist/fire";
			overlayTics = 17;
		}
		else if (useClaws)
		{
			overlayItem = "SpaceHulkPanicForcesword";
			baseDmg = 85;
			hitSnd = "forcesword/hit";
			swingSnd = "forcesword/fire";
			overlayTics = 14;
		}
		else if (useSword)
		{
			overlayItem = "SpaceHulkPanicForcesword";
			baseDmg = 90;
			hitSnd = "forcesword/hit";
			swingSnd = "forcesword/fire";
			overlayTics = 20; // Slash frames: 2+2+1+2+2+1+1+1+2+2+2+2
		}
		else if (useChain)
		{
			overlayItem = "SpaceHulkPanicChainfist";
			baseDmg = 70;
			hitSnd = "powerfist/hitgs";
			swingSnd = "chainfist/start";
			overlayTics = 12; // Saw frames: 2+2+2+2+2+2
		}

		bool overlayBusy = meleeAnimCd > 0;
		if (player.player && player.player.FindPSprite(-11) != null)
		{
			overlayBusy = true;
		}
		if (!overlayBusy)
		{
			if (player.CountInv(overlayItem) == 0)
			{
				player.GiveInventory(overlayItem, 1);
			}
			Inventory inv = player.FindInventory(overlayItem);
			if (inv)
			{
				player.UseInventory(inv);
			}
			meleeAnimCd = overlayTics + 2;
		}
		player.A_StartSound(swingSnd, CHAN_WEAPON, CHANF_OVERLAP, 0.72);

		// Forward cleave arc hitting all nearby hostiles & brood nests in front of J
		int hits = 0;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!mo || mo.bDestroyed || mo.health <= 0 || mo == player || mo.bFriendly)
			{
				continue;
			}
			bool validTarget = (mo.bIsMonster && !mo.bFriendly) || (mo is "SpaceHulkBroodNest");
			if (!validTarget)
			{
				continue;
			}
			double dist = player.Distance3D(mo);
			if (dist > 104.0 + mo.radius)
			{
				continue;
			}
			double angTo = player.AngleTo(mo);
			double dAng = abs(Actor.DeltaAngle(player.angle, angTo));
			if (dAng > 62.0 && dist > 56.0)
			{
				continue;
			}
			if (!player.CheckSight(mo))
			{
				continue;
			}

			mo.DamageMobj(player, player, baseDmg, 'Melee', DMG_NO_PROTECT);
			if (mo && !mo.bDestroyed && !(mo is "SpaceHulkBroodNest"))
			{
				mo.Thrust(11.5, angTo);
				mo.vel.z += 3.2;
				State painSt = mo.FindState("Pain");
				if (painSt && mo.health > 0)
				{
					mo.SetState(painSt);
				}
			}
			// Impact sparks
			for (int s = 0; s < 6; s++)
			{
				mo.A_SpawnParticle(0x77CCFF, SPF_FULLBRIGHT, 12, 6, frandom(0, 360), frandom(-8, 8), frandom(-8, 8), mo.height * 0.5, frandom(-4, 4), frandom(-4, 4), frandom(1, 4), 0, 0, -0.2, 1.0, -1);
			}
			if (mo && (mo.bDestroyed || mo.health <= 0) && (player is "SpaceHulkAssaultTerm" || player is "SpaceHulkVanguard"))
			{
				player.GiveBody(5, max(100, player.SpawnHealth()));
			}
			hits++;
		}

		if (hits > 0)
		{
			player.A_StartSound(hitSnd, CHAN_BODY, CHANF_OVERLAP, 0.90);
			int perHit = (player is "SpaceHulkAssaultTerm" || player is "SpaceHulkVanguard" || player is "SpaceHulkChaplain") ? 22 : 14;
			if (contestedHealth >= 1.0 && player.health < max(100, player.SpawnHealth()))
			{
				int gain = min(int(contestedHealth), hits * perHit);
				if (gain > 0)
				{
					player.GiveBody(gain, max(100, player.SpawnHealth()));
					contestedHealth = max(0.0, contestedHealth - gain);
				}
			}
		}

		// Librarian instant Psychic Smite on Right-Click cleave (no weapon swap needed)
		if ((player is "SpaceHulkLibrarian") && libSmiteCd <= 0)
		{
			libSmiteCd = 88; // ~2.5s cooldown
			player.A_StartSound("weapons/plasmaf", CHAN_WEAPON, CHANF_OVERLAP, 0.85, ATTN_NORM, 1.25);
			player.SpawnPlayerMissile("SH_PlayerSmiteBolt");
		}
	}

	void TryStartCharge(PlayerPawn player)
	{
		if (chargeCd > 0 || chargeTicksLeft > 0 || !player)
		{
			return;
		}
		// Class-lock charge variants to Chaplain and Librarian.
		if (!(player is "SpaceHulkChaplain") && !(player is "SpaceHulkLibrarian"))
		{
			return;
		}
		chargeTicksLeft = CHARGE_DURATION;
		chargeCd = (player is "SpaceHulkLibrarian") ? CHARGE_COOLDOWN_LIBRARIAN : CHARGE_COOLDOWN;
		chargeHitActors.Clear();
		player.A_StartSound("hulk/tools/charge", CHAN_BODY, CHANF_OVERLAP, 0.72);

		if (player is "SpaceHulkLibrarian")
		{
			player.A_StartSound("weapons/plasmax", CHAN_AUTO, CHANF_OVERLAP, 0.75, ATTN_NORM, 1.18);
			for (int i = 0; i < 24; i++)
			{
				double ang = i * 15.0;
				player.A_SpawnParticle(0x44DDFF, SPF_FULLBRIGHT, random(14, 24), random(6, 10), ang,
					cos(ang) * 16.0, sin(ang) * 16.0, 28.0,
					cos(ang) * 8.5, sin(ang) * 8.5, frandom(0.2, 1.6), 0, 0, 0, 0.95, -1);
			}
			ThinkerIterator pit = ThinkerIterator.Create("Actor");
			Actor fo;
			while (fo = Actor(pit.Next()))
			{
				if (!fo || fo.bDestroyed || fo.health <= 0 || !fo.bIsMonster || fo.bFriendly) continue;
				if (player.Distance3D(fo) <= 180.0 + fo.radius)
				{
					double a = player.AngleTo(fo);
					fo.DamageMobj(player, player, 55, 'Melee', DMG_NO_PROTECT);
					if (fo && !fo.bDestroyed && fo.health > 0)
					{
						fo.Thrust(16.0, a);
						fo.vel.z += 3.0;
						State pst = fo.FindState("Pain");
						if (pst) fo.SetState(pst);
					}
				}
			}
		}
		else if (player is "SpaceHulkChaplain")
		{
			player.A_StartSound("misc/i_pkup", CHAN_AUTO, CHANF_OVERLAP, 0.85, ATTN_NORM, 0.82);
			for (int i = 0; i < 24; i++)
			{
				double ang = i * 15.0;
				player.A_SpawnParticle(0xFFCC44, SPF_FULLBRIGHT, random(16, 26), 7, ang,
					cos(ang) * 18.0, sin(ang) * 18.0, 26.0,
					cos(ang) * 8.0, sin(ang) * 8.0, frandom(0.4, 2.0), 0, 0, 0, 0.95, -1);
			}
			ThinkerIterator rit = ThinkerIterator.Create("Actor");
			Actor mo;
			while (mo = Actor(rit.Next()))
			{
				if (!mo || mo.bDestroyed || mo.health <= 0 || mo == player) continue;
				if (player.Distance3D(mo) > 220.0) continue;
				if (mo.bFriendly)
				{
					mo.GiveBody(8, max(100, mo.SpawnHealth()));
				}
				else if (mo.bIsMonster)
				{
					State pst = mo.FindState("Pain");
					if (pst) mo.SetState(pst);
				}
			}
			PushSquadFeed("[Chaplain] Litany of Hate! Squad rallied.");
		}
	}

	void TickCharge(PlayerPawn player)
	{
		chargeTicksLeft--;
		double dirAng = player.angle;
		double speed = 13.5;
		Vector2 desired = (cos(dirAng) * speed, sin(dirAng) * speed);
		player.vel.x = player.vel.x * 0.45 + desired.x * 0.55;
		player.vel.y = player.vel.y * 0.45 + desired.y * 0.55;

		if ((chargeTicksLeft % 8) == 0)
		{
			player.A_StartSound("terminator/step", CHAN_AUTO, CHANF_OVERLAP, 0.75, ATTN_NORM, 0.85);
		}

		// Shoulder-bash any Genestealer directly in front of J during the burst
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!mo || mo.bDestroyed || mo.health <= 0 || !mo.bIsMonster || mo.bFriendly)
			{
				continue;
			}
			if (player.Distance3D(mo) > 64.0 + mo.radius)
			{
				continue;
			}
			double angTo = player.AngleTo(mo);
			if (abs(Actor.DeltaAngle(player.angle, angTo)) > 55.0)
			{
				continue;
			}
			if (chargeHitActors.Find(mo) != chargeHitActors.Size())
			{
				continue;
			}
			chargeHitActors.Push(mo);
			mo.DamageMobj(player, player, 32, 'Melee', DMG_NO_PROTECT);
			if (mo && !mo.bDestroyed)
			{
				mo.Thrust(14.0, angTo);
				mo.vel.z += 4.0;
				State painSt = mo.FindState("Pain");
				if (painSt && mo.health > 0)
				{
					mo.SetState(painSt);
				}
			}
			player.A_StartSound("powerfist/hitgs", CHAN_AUTO, CHANF_OVERLAP, 0.85);
		}
	}

	void TryThrowFlare(PlayerPawn player)
	{
		if (flareCd > 0 || !player)
		{
			return;
		}
		flareCd = (SH_FactionHelper.GetMutator() == 1) ? FLARE_COOLDOWN / 2 : FLARE_COOLDOWN;
		double p = clamp(player.pitch, -55.0, 45.0);
		for (int i = 0; i < 2; i++)
		{
			double angOff = (i == 0) ? -9.0 : 9.0;
			double sideOff = (i == 0) ? -6.0 : 6.0;
			double spd = (i == 0) ? 15.5 : 17.0;
			double throwAng = player.angle + angOff;
			Vector3 spawnPos = (
				player.pos.x + cos(player.angle) * 20.0 - sin(player.angle) * sideOff,
				player.pos.y + sin(player.angle) * 20.0 + cos(player.angle) * sideOff,
				player.pos.z + player.viewheight - 6.0
			);
			Actor flare = Actor.Spawn("SpaceHulkTacticalFlare", spawnPos);
			if (flare)
			{
				flare.target = player;
				flare.angle = throwAng;
				flare.vel = (
					cos(throwAng) * cos(p) * spd + player.vel.x * 0.4,
					sin(throwAng) * cos(p) * spd + player.vel.y * 0.4,
					-sin(p) * spd + 3.2
				);
			}
		}
	}

	void TryThrowFragMelta(PlayerPawn player)
	{
		if (grenadeCd > 0 || !player)
		{
			return;
		}
		// Assault Terminator: Tactical Teleport (8s cd)
		if (player is "SpaceHulkAssaultTerm")
		{
			grenadeCd = 280;
			double dist = 0.0;
			Vector3 targetPos = player.pos;
			for (int step = 1; step <= 19; step++)
			{
				double d = step * 20.0;
				Vector3 testPos = (player.pos.x + cos(player.angle) * d, player.pos.y + sin(player.angle) * d, player.pos.z);
				if (player.CheckMove(testPos.xy))
				{
					targetPos = testPos;
					dist = d;
				}
				else break;
			}
			if (dist >= 40.0)
			{
				for (int i = 0; i < 16; i++)
				{
					double a = i * 22.5;
					player.A_SpawnParticle(0x44DDFF, SPF_FULLBRIGHT, 14, 6, a, cos(a)*12, sin(a)*12, 28, cos(a)*4, sin(a)*4, frandom(-1,2), 0, 0, 0, 0.92, -1);
				}
				player.SetOrigin(targetPos, true);
				player.A_StartSound("weapons/plasmax", CHAN_AUTO, CHANF_OVERLAP, 0.78, ATTN_NORM, 1.32);
				for (int i = 0; i < 20; i++)
				{
					double a = i * 18.0;
					player.A_SpawnParticle(0xFFDD55, SPF_FULLBRIGHT, 16, 7, a, cos(a)*14, sin(a)*14, 28, cos(a)*6, sin(a)*6, frandom(0,2), 0, 0, 0, 0.95, -1);
				}
				ThinkerIterator tit = ThinkerIterator.Create("Actor");
				Actor fo;
				while (fo = Actor(tit.Next()))
				{
					if (!fo || fo.bDestroyed || fo.health <= 0 || !fo.bIsMonster || fo.bFriendly) continue;
					if (player.Distance3D(fo) <= 95.0 + fo.radius)
					{
						fo.DamageMobj(player, player, 40, 'Melee', DMG_NO_PROTECT);
						State pst = fo.FindState("Pain");
						if (pst && fo && !fo.bDestroyed && fo.health > 0) fo.SetState(pst);
					}
				}
			}
			else
			{
				grenadeCd = 20;
				PushSquadFeed("[Teleport] Path blocked!");
			}
			return;
		}
		// Assault Vanguard: Jump Pack Leap (6s cd)
		if (player is "SpaceHulkVanguard")
		{
			grenadeCd = 210;
			jumpSlamTicks = 55;
			jumpLeapTicks = 22;
			player.vel.x = cos(player.angle) * 18.0;
			player.vel.y = sin(player.angle) * 18.0;
			player.vel.z = 13.5;
			player.A_StartSound("hulk/tools/charge", CHAN_BODY, CHANF_OVERLAP, 0.85, ATTN_NORM, 1.25);
			for (int i = 0; i < 18; i++)
			{
				double a = frandom(0, 360);
				player.A_SpawnParticle(i % 2 == 0 ? 0xFF8822 : 0xFFDD44, SPF_FULLBRIGHT, random(10, 18), 7, a, frandom(-10,10), frandom(-10,10), 8, frandom(-2,2), frandom(-2,2), -3.5, 0, 0, 0, 0.92, -1);
			}
			return;
		}
		bool isKrak = (player is "SpaceHulkTactical" || player is "SpaceHulkAstartes" || player is "SpaceHulkChaplain");
		bool isMelta = (player is "SpaceHulkHeavy");
		int cd = GRENADE_COOLDOWN;
		double spd = 17.5;
		int variant = 0; // 0=Krak, 1=Heavy Melta (breaches doors), 3=Plasma Overload, 4=Warp Vortex, 5=Biochem Gas

		if (isKrak || isMelta)
		{
			if (grenadeCharges <= 0)
			{
				return;
			}
			grenadeCharges--;
			if (grenadeRechargeTic <= 0) grenadeRechargeTic = 2100; // 60s per charge
			cd = 16; // brief throw cadence guard
			variant = isMelta ? 1 : 0;
		}
		else if (player is "SpaceHulkLibrarian") { cd = 245; variant = 4; }
		else if (player is "SpaceHulkApothecary") { cd = 350; variant = 5; } // 10s cd for 8s gas cloud

		grenadeCd = cd;
		double p = clamp(player.pitch, -55.0, 45.0);
		Vector3 spawnPos = (
			player.pos.x + cos(player.angle) * 20.0,
			player.pos.y + sin(player.angle) * 20.0,
			player.pos.z + player.viewheight - 6.0
		);
		string bombCls = (variant == 5) ? "SH_ApothecaryGasGrenade" : "SH_FragMeltaCharge";
		Actor bomb = Actor.Spawn(bombCls, spawnPos);
		if (bomb)
		{
			SH_FragMeltaCharge fc = SH_FragMeltaCharge(bomb);
			if (fc && variant != 5) fc.ApplyVariant(variant);
			bomb.target = player;
			bomb.angle = player.angle;
			bomb.vel = (
				cos(player.angle) * cos(p) * spd + player.vel.x * 0.45,
				sin(player.angle) * cos(p) * spd + player.vel.y * 0.45,
				-sin(p) * spd + 3.6
			);
			player.A_StartSound("hulk/tools/flare", CHAN_AUTO, CHANF_OVERLAP, 0.55, ATTN_NORM, 0.72);
		}
	}

	bool IsDoorSpecial(int spec)
	{
		// Hexen / UDMF door specials + classic Doom door specials
		return spec == 10 || spec == 11 || spec == 12 || spec == 13 || spec == 14
			|| spec == 105 || spec == 106 || spec == 202 || spec == 249
			|| spec == 1 || spec == 26 || spec == 27 || spec == 28
			|| spec == 31 || spec == 32 || spec == 33 || spec == 34
			|| spec == 117 || spec == 118;
	}

	int GetSectorDoorLock(Sector sec)
	{
		if (!sec) return 0;
		for (int i = 0; i < sec.Lines.Size(); i++)
		{
			Line ln = sec.Lines[i];
			if (!ln) continue;
			if (ln.special == 13 && ln.args[3] > 0) return ln.args[3];
			else if (ln.special == 202 && ln.args[4] > 0) return ln.args[4];
			else if (ln.special == 83 && ln.args[4] > 0) return ln.args[4];
			else if (ln.special == 26 || ln.special == 32) return 2; // Blue key
			else if (ln.special == 27 || ln.special == 34) return 3; // Yellow key
			else if (ln.special == 28 || ln.special == 33) return 1; // Red key
		}
		return 0;
	}

	bool IsRemoteOnlyDoor(Sector sec)
	{
		if (!sec) return false;
		bool hasLocalUseDoor = false;
		for (int i = 0; i < sec.Lines.Size(); i++)
		{
			Line ln = sec.Lines[i];
			if (!ln) continue;
			if ((ln.activation & SPAC_Use) != 0 && (ln.special == 10 || ln.special == 11 || ln.special == 12 || ln.special == 13 || ln.special == 202))
			{
				hasLocalUseDoor = true;
				break;
			}
		}
		return (!hasLocalUseDoor && sec.GetTag(0) != 0);
	}

	double GetDoorOpenCeilingZ(Sector sec, double floorZ)
	{
		double minAdj = 1000000.0;
		if (sec)
		{
			for (int i = 0; i < sec.Lines.Size(); i++)
			{
				Line ln = sec.Lines[i];
				if (!ln || !ln.frontsector || !ln.backsector) continue;
				Sector other = (ln.frontsector == sec) ? ln.backsector : ln.frontsector;
				if (!other || other == sec) continue;
				double az = other.ceilingplane.ZatPoint(sec.centerspot);
				if (az < minAdj) minAdj = az;
			}
		}
		double targetZ = (minAdj < 999999.0) ? (minAdj - 4.0) : (floorZ + 96.0);
		if (targetZ < floorZ + 96.0) targetZ = floorZ + 96.0;
		return targetZ;
	}

	bool IsRealDoorSector(Sector sec)
	{
		if (!sec) return false;
		if (FindWeldedDoor(sec)) return true;
		int n = sec.Lines.Size();
		if (n <= 0 || n > 12) return false;
		for (int i = 0; i < n; i++)
		{
			Line l = sec.Lines[i];
			if (l && l.frontsector && l.backsector && l.backsector == sec && IsDoorSpecial(l.special))
			{
				return true;
			}
		}
		return false;
	}

	Sector FindTargetDoorSector(PlayerPawn player)
	{
		lastDoorHitPos = player.pos;
		FLineTraceData tr;
		bool hit = player.LineTrace(
			player.angle,
			DOOR_SCAN_RANGE,
			player.pitch,
			TRF_THRUACTORS,
			player.viewheight,
			0.0,
			0.0,
			tr
		);
		if (!hit || tr.HitType != TRACE_HitWall || !tr.HitLine)
		{
			return null;
		}

		Line ln = tr.HitLine;
		lastDoorHitPos = tr.HitLocation;

		// Strictly genuine doors only (two-sided doorway line or real door jamb)
		if (ln.backsector && ln.frontsector)
		{
			Sector sFront = ln.frontsector;
			Sector sBack = ln.backsector;

			if (FindWeldedDoor(sBack)) return sBack;
			if (FindWeldedDoor(sFront)) return sFront;

			if (IsDoorSpecial(ln.special))
			{
				return (tr.LineSide == Line.front) ? sBack : sFront;
			}

			if (IsRealDoorSector(sBack)) return sBack;
			if (IsRealDoorSector(sFront)) return sFront;
			return null;
		}

		// One-sided door track/jamb inside an open doorway (strictly real door sectors only)
		if (ln.frontsector && IsRealDoorSector(ln.frontsector))
		{
			return ln.frontsector;
		}
		return null;
	}

	SpaceHulkWeldedDoor FindWeldedDoor(Sector sec)
	{
		if (!sec) return null;
		for (int i = 0; i < weldedDoors.Size(); i++)
		{
			if (weldedDoors[i] && weldedDoors[i].active && weldedDoors[i].sec == sec)
			{
				return weldedDoors[i];
			}
		}
		return null;
	}

	void SpawnWeldSparks(Vector3 pos, int count, int col = 0xFFAA33)
	{
		// Spawn a transient spark burst using an invisible actor helper or player? Use level.SpawnParticle if available,
		// or spawn sparks from player/actor. In ZScript 4.14.2, FSpawnParticleParams / Level.SpawnParticle works anywhere!
		FSpawnParticleParams pp;
		pp.color1 = col;
		pp.flags = SPF_FULLBRIGHT;
		pp.lifetime = 18;
		pp.size = 6.0;
		pp.sizestep = -0.25;
		pp.startalpha = 1.0;
		pp.fadestep = -1.0;
		pp.accel = (0, 0, -0.28);
		for (int i = 0; i < count; i++)
		{
			pp.pos = pos + (frandom(-12, 12), frandom(-12, 12), frandom(-8, 18));
			pp.vel = (frandom(-4.5, 4.5), frandom(-4.5, 4.5), frandom(1.0, 5.5));
			level.SpawnParticle(pp);
		}
	}

	void TryToggleDoorWeld(PlayerPawn player)
	{
		Sector sec = FindTargetDoorSector(player);
		Vector3 hitPos = lastDoorHitPos;
		if (!sec)
		{
			return;
		}

		SpaceHulkWeldedDoor existing = FindWeldedDoor(sec);
		if (existing)
		{
			// Unseal the welded bulkhead and open it cleanly to full height
			existing.active = false;
			double curZ = sec.ceilingplane.ZatPoint(existing.center.xy);
			double openDelta = max(128.0, abs(existing.openZ - curZ));
			sec.MoveCeiling(openDelta, existing.openZ, 0, 1, false);
			SpawnWeldSparks(existing.center, 18, 0x66DDFF);
			player.A_StartSound("hulk/tools/weld", CHAN_AUTO, CHANF_OVERLAP, 0.72, ATTN_NORM, 1.15);
			PushSquadFeed("[Weld] Bulkhead weld cut - doorway unsealed.");
			return;
		}

		if (GetSectorDoorLock(sec) > 0)
		{
			PushSquadFeed("[Weld] Locked bulkhead requires a keycard - cannot weld.");
			return;
		}
		if (IsRemoteOnlyDoor(sec))
		{
			PushSquadFeed("[Weld] Remote bulkhead is switch-operated - cannot weld.");
			return;
		}

		double floorZ = sec.floorplane.ZatPoint(hitPos.xy);
		double curCeilZ = sec.ceilingplane.ZatPoint(hitPos.xy);
		double openZ = GetDoorOpenCeilingZ(sec, floorZ);
		if (curCeilZ > openZ) openZ = curCeilZ;

		// Force door shut immediately
		double closeDelta = max(256.0, abs(curCeilZ - floorZ));
		sec.MoveCeiling(closeDelta, floorZ, 0, -1, false);

		SpaceHulkWeldedDoor wd = new("SpaceHulkWeldedDoor");
		wd.sec = sec;
		wd.center = (hitPos.x, hitPos.y, floorZ + 36.0);
		wd.closedZ = floorZ;
		wd.openZ = openZ;
		wd.maxHp = GetMaxWeldHp();
		wd.hp = wd.maxHp;
		wd.lastBashTic = 0;
		wd.active = true;
		weldedDoors.Push(wd);

		SpawnWeldSparks(wd.center, 22, 0xFFBB33);
		player.A_StartSound("hulk/tools/weld", CHAN_AUTO, CHANF_OVERLAP, 0.80);
		PushSquadFeed(String.Format("[Weld] Bulkhead sealed (%d integrity).", wd.hp));
		PlaySquadVox("sergeant", 2);
	}

	void TickWeldedDoors(PlayerPawn player)
	{
		int activeCount = 0;
		for (int i = 0; i < weldedDoors.Size(); i++)
		{
			SpaceHulkWeldedDoor wd = weldedDoors[i];
			if (!wd || !wd.active || !wd.sec)
			{
				continue;
			}
			activeCount++;

			// Keep welded bulkhead locked shut against Use presses / doom door timers
			double curCeil = wd.sec.ceilingplane.ZatPoint(wd.center.xy);
			if (curCeil > wd.closedZ + 1.0)
			{
				double closeDelta = max(256.0, abs(curCeil - wd.closedZ));
				wd.sec.MoveCeiling(closeDelta, wd.closedZ, 0, -1, false);
			}

			// Every 12 tics, check for Genestealers clawing/bashing this welded bulkhead
			if ((level.time % 12) == 0 && (level.time - wd.lastBashTic) >= 26)
			{
				ThinkerIterator it = ThinkerIterator.Create("Actor");
				Actor mo;
				int bashers = 0;
				while (mo = Actor(it.Next()))
				{
					if (!mo || mo.bDestroyed || mo.health <= 0 || !mo.bIsMonster || mo.bFriendly)
					{
						continue;
					}
					if ((mo.pos - wd.center).Length() <= 124.0)
					{
						bashers++;
						if (bashers == 1)
						{
							mo.A_StartSound("hulk/tools/doorbash", CHAN_AUTO, CHANF_OVERLAP, 0.90, ATTN_NORM, frandom(0.90, 1.10));
						}
					}
				}
				if (bashers > 0)
				{
					wd.lastBashTic = level.time;
					int dmg = min(bashers, 3) * 18;
					wd.hp -= dmg;
					SpawnWeldSparks(wd.center, 14, 0xFF8822);

					if (wd.hp <= 0)
					{
						// BREACH!
						wd.active = false;
						double curZ = wd.sec.ceilingplane.ZatPoint(wd.center.xy);
						double openDelta = max(128.0, abs(wd.openZ - curZ));
						wd.sec.MoveCeiling(openDelta, wd.openZ, 0, 1, false);
						SpawnWeldSparks(wd.center, 32, 0xFF4422);
						if (player)
						{
							S_StartSound("hulk/tools/doorbash", CHAN_AUTO, CHANF_UI, 0.70, ATTN_NONE, 0.72);
						}
						PushSquadFeed("[ALERT] Welded bulkhead BREACHED!");
						PlaySquadVox("assault", 3);
					}
				}
			}
		}
		weldedCount = activeCount;

		// Allow monsters to breach ordinary CLOSED (unwelded) doors so they never stall outside sealed Holdout rooms.
		if (player && (level.time % 35) == 0)
		{
			Array<Actor> nearHostiles;
			ThinkerIterator mit = ThinkerIterator.Create("Actor");
			Actor mo;
			while (mo = Actor(mit.Next()))
			{
				if (!mo || mo.bDestroyed || mo.health <= 0 || !mo.bIsMonster || mo.bFriendly) continue;
				if ((mo.pos.xy - player.pos.xy).Length() <= 1180.0)
				{
					nearHostiles.Push(mo);
				}
			}
			if (nearHostiles.Size() > 0)
			{
				for (int s = 0; s < level.Sectors.Size(); s++)
				{
					Sector sec = level.Sectors[s];
					if (!sec || sec.ceilingdata || FindWeldedDoor(sec)) continue;
					Vector2 sc = (sec.centerspot.x, sec.centerspot.y);
					if ((sc - player.pos.xy).Length() > 1024.0) continue;
					double fz = sec.floorplane.ZatPoint(sc);
					double cz = sec.ceilingplane.ZatPoint(sc);
					if (cz - fz > 16.0) continue;
					bool isDoor = false;
					for (int li = 0; li < sec.lines.Size(); li++)
					{
						Line ln = sec.lines[li];
						if (ln && IsDoorSpecial(ln.special)) { isDoor = true; break; }
					}
					if (!isDoor) continue;
					// Never let monsters breach or jam key-locked or remote-switch doors.
					if (GetSectorDoorLock(sec) > 0 || IsRemoteOnlyDoor(sec)) continue;
					for (int hi = 0; hi < nearHostiles.Size(); hi++)
					{
						Actor hm = nearHostiles[hi];
						if (!hm || hm.bDestroyed) continue;
						if ((hm.pos.xy - sc).Length() <= 160.0)
						{
							double targetOpen = GetDoorOpenCeilingZ(sec, fz);
							double openDelta = max(96.0, targetOpen - cz);
							sec.MoveCeiling(openDelta, targetOpen, 0, 1, false);
							Vector3 doorPos = (sc.x, sc.y, fz + 36.0);
							SpawnWeldSparks(doorPos, 10, 0xFF9933);
							hm.A_StartSound("hulk/tools/doorbash", CHAN_AUTO, CHANF_OVERLAP, 0.80, ATTN_NORM, frandom(0.88, 1.08));
							if (!hm.target) hm.target = player;
							break;
						}
					}
				}
			}
		}
	}

	void UpdateDoorPrompt(PlayerPawn player)
	{
		aimedDoorState = 0;
		aimedDoorHpPct = 0;
		doorPromptText = "";
		Sector sec = FindTargetDoorSector(player);
		if (!sec)
		{
			return;
		}
		SpaceHulkWeldedDoor wd = FindWeldedDoor(sec);
		if (wd)
		{
			int pct = wd.maxHp > 0 ? clamp((wd.hp * 100) / wd.maxHp, 0, 100) : 0;
			aimedDoorState = 2;
			aimedDoorHpPct = pct;
			doorPromptText = String.Format("UNSEAL BULKHEAD (%d%%)", pct);
			doorPromptColor = pct <= 35 ? Font.CR_RED : Font.CR_CYAN;
		}
		else
		{
			// Check if this door sector is key-locked or remotely switch-operated
			int lockNum = GetSectorDoorLock(sec);
			if (lockNum > 0)
			{
				aimedDoorState = 1;
				aimedDoorHpPct = 100;
				if (lockNum == 1 || lockNum == 129) { doorPromptText = "LOCKED: REQUIRES RED KEYCARD"; doorPromptColor = Font.CR_RED; }
				else if (lockNum == 2 || lockNum == 130) { doorPromptText = "LOCKED: REQUIRES BLUE KEYCARD"; doorPromptColor = Font.CR_BLUE; }
				else if (lockNum == 3 || lockNum == 131) { doorPromptText = "LOCKED: REQUIRES YELLOW KEYCARD"; doorPromptColor = Font.CR_YELLOW; }
				else if (lockNum == 4 || lockNum == 132) { doorPromptText = "LOCKED: REQUIRES RED SKULL KEY"; doorPromptColor = Font.CR_RED; }
				else if (lockNum == 5 || lockNum == 133) { doorPromptText = "LOCKED: REQUIRES BLUE SKULL KEY"; doorPromptColor = Font.CR_BLUE; }
				else if (lockNum == 6 || lockNum == 134) { doorPromptText = "LOCKED: REQUIRES YELLOW SKULL KEY"; doorPromptColor = Font.CR_YELLOW; }
				else { doorPromptText = "LOCKED: REQUIRES KEY / ACCESS"; doorPromptColor = Font.CR_ORANGE; }
			}
			else if (IsRemoteOnlyDoor(sec))
			{
				aimedDoorState = 1;
				aimedDoorHpPct = 100;
				doorPromptText = "BULKHEAD: OPEN VIA REMOTE SWITCH";
				doorPromptColor = Font.CR_CYAN;
			}
			else
			{
				aimedDoorState = 1;
				aimedDoorHpPct = 100;
				doorPromptText = "WELD BULKHEAD";
				doorPromptColor = Font.CR_GOLD;
			}
		}
	}

	void TickHulkAmbience(PlayerPawn player)
	{
		CVar cv = CVar.FindCVar("sh_hulk_ambience");
		if (cv && !cv.GetBool())
		{
			return;
		}
		if (!player || player.health <= 0 || level.time < nextAmbienceTic)
		{
			return;
		}
		nextAmbienceTic = level.time + random(630, 1260); // ~18-36s between cues

		// Stay silent while hostiles are close; retry sooner once things quiet down.
		SpaceHulkHudHandler hud = SpaceHulkHudHandler(EventHandler.Find("SpaceHulkHudHandler"));
		if (hud && hud.nearestHostile >= 0.0 && hud.nearestHostile < 520.0)
		{
			nextAmbienceTic = level.time + random(210, 350);
			return;
		}

		// Every name below is defined in spacehulktest.pk3, freedoom2.wad, or uzdoom.pk3.
		string snd;
		double vol = frandom(0.16, 0.28);
		double pitch = frandom(0.55, 0.82);
		int pick = random(0, 4);
		if (pick == 0)
		{
			snd = "doors/dr2_clos"; // distant bulkhead groan
			pitch = frandom(0.55, 0.70);
		}
		else if (pick == 1)
		{
			snd = "world/quake"; // hull rumble
			pitch = frandom(0.55, 0.72);
			vol = frandom(0.16, 0.24);
		}
		else if (pick == 2)
		{
			snd = "plats/pt1_mid"; // distant machinery grind
			pitch = frandom(0.58, 0.78);
		}
		else if (pick == 3)
		{
			snd = "doors/dr1_clos"; // far metal door thud
			pitch = frandom(0.55, 0.74);
		}
		else
		{
			int faction = SH_FactionHelper.GetEnemyFaction();
			if (faction == 3) snd = "baron/sight";        // Chaos roar
			else if (faction == 4) snd = "demon/sight";   // Ork bellow
			else if (faction == 1) snd = "grunt/sight";   // cult shout
			else snd = "genestealer/idle";                // far-off stealer hiss
			pitch = frandom(0.55, 0.76);
			vol = frandom(0.16, 0.22);
		}
		S_StartSound(snd, CHAN_AUTO, CHANF_UI, vol, ATTN_NONE, pitch);
	}

	void TickAuspexPing(PlayerPawn player)
	{
		if (!AuspexPingEnabled() || level.time < nextPingTic)
		{
			return;
		}
		SpaceHulkHudHandler hud = SpaceHulkHudHandler(EventHandler.Find("SpaceHulkHudHandler"));
		if (!hud)
		{
			nextPingTic = level.time + 15;
			return;
		}

		// Boss within 700u jams the Auspex: muted erratic interference instead of a clean ping.
		if (hud.bossJamming)
		{
			int wobble = (level.time * 7) % 17;
			double jamVol = 0.12 + ((level.time * 3) % 5) * 0.012;
			double jamPitch = 0.62 + wobble * 0.012;
			S_StartSound("hulk/vox/clickoff", CHAN_AUTO, CHANF_UI, jamVol, ATTN_NONE, jamPitch);
			nextPingTic = level.time + 28 + wobble;
			return;
		}

		if (hud.nearestHostile < 0 || hud.nearestHostile > 1280.0)
		{
			nextPingTic = level.time + 15;
			return;
		}

		double d = hud.nearestHostile;
		double frac = 0.0;
		if (d >= 220.0)
		{
			frac = clamp((d - 220.0) / (1280.0 - 220.0), 0.0, 1.0);
		}
		// ~11 tics when a hostile is inside 220u, ~52 tics at the 1280u edge.
		int interval = int(11.0 + frac * 41.0);
		double pitch = 1.32 - frac * 0.36;
		double vol = 0.40 - frac * 0.16;
		S_StartSound("hulk/auspex/ping", CHAN_AUTO, CHANF_UI, vol, ATTN_NONE, pitch);
		nextPingTic = level.time + interval;
	}
}

// Bouncing Frag / Melta Charge: clears tight corridors, suppresses elites,
// and blasts open nearby welded bulkheads on detonation.
class SH_FragMeltaCharge : Actor
{
	int fuseTicks;
	bool detonated;
	int blastDmg;
	int blastRad;
	double supAmt;
	bool forceStagger;
	int variantId;
	Color cueCol;
	Color altCol;

	void ApplyVariant(int v)
	{
		variantId = v;
		if (v == 1) { blastDmg = 210; blastRad = 220; supAmt = 100.0; forceStagger = false; cueCol = 0xFF3300; altCol = 0xFFAA22; }
		else if (v == 3) { blastDmg = 175; blastRad = 200; supAmt = 90.0; forceStagger = false; cueCol = 0x33CCFF; altCol = 0x88EEFF; }
		else if (v == 4) { blastDmg = 150; blastRad = 220; supAmt = 100.0; forceStagger = true; cueCol = 0xAA44FF; altCol = 0x44DDFF; }
		else if (v == 5) { blastDmg = 0; blastRad = 145; supAmt = 0.0; forceStagger = false; cueCol = 0x22FF66; altCol = 0x88FFAA; }
		else { blastDmg = 155; blastRad = 180; supAmt = 85.0; forceStagger = false; cueCol = 0xFF5511; altCol = 0xFFAA22; }
		A_AttachLight("meltacue", DynamicLight.PointLight, cueCol, 78, 56, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 8));
	}

	Default
	{
		Radius 7;
		Height 10;
		Gravity 0.85;
		BounceType "Doom";
		BounceFactor 0.48;
		WallBounceFactor 0.42;
		BounceSound "hulk/tools/doorbash";
		Scale 0.72;
		+MISSILE
		+BOUNCEONWALLS
		+BOUNCEONFLOORS
		+BOUNCEONCEILINGS
		+NOTELEPORT
		+FORCEXYBILLBOARD
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		fuseTicks = 42; // ~1.2s fuse
		detonated = false;
		if (blastDmg <= 0) ApplyVariant(0);
	}

	override void OnDestroy()
	{
		A_RemoveLight("meltacue");
		Super.OnDestroy();
	}

	void DetonateCharge()
	{
		if (detonated) return;
		detonated = true;
		A_RemoveLight("meltacue");
		if (variantId == 5)
		{
			A_StartSound("hulk/tools/flare", CHAN_BODY, CHANF_OVERLAP, 0.75, ATTN_NORM, 0.65);
			Actor cloud = Actor.Spawn("SH_MedGasCloud", (pos.x, pos.y, floorz));
			if (cloud) cloud.target = target;
			Destroy();
			return;
		}
		A_StartSound("weapons/rocklx", CHAN_BODY, CHANF_OVERLAP, 1.0, ATTN_NORM, 0.90);
		A_Explode(blastDmg > 0 ? blastDmg : 155, blastRad > 0 ? blastRad : 180, 0, true, 72);
		for (int i = 0; i < 28; i++)
		{
			double ang = i * (360.0 / 28.0);
			double spd = frandom(2.5, 8.5);
			Color col = (i % 2 == 0) ? altCol : cueCol;
			A_SpawnParticle(col, SPF_FULLBRIGHT, random(16, 28), random(6, 12), ang,
				cos(ang) * 8.0, sin(ang) * 8.0, frandom(4.0, 22.0),
				cos(ang) * spd, sin(ang) * spd, frandom(1.0, 6.0), 0, 0, -0.18, 0.96, -1);
		}
		// Heavy suppression (and stagger for Concussion Breacher / Warp Vortex)
		double effRad = double(blastRad > 0 ? blastRad : 180) + 60.0;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!mo || mo.bDestroyed || mo.health <= 0 || mo.bFriendly || !mo.bIsMonster) continue;
			if (Distance2D(mo) <= effRad)
			{
				SH_CultBase cb = SH_CultBase(mo);
				if (cb) cb.AddSuppression(supAmt > 0 ? supAmt : 85.0);
				if (forceStagger)
				{
					State pst = mo.FindState("Pain");
					if (pst) mo.SetState(pst);
				}
			}
		}
		// Melta breach: blast open welded bulkheads (and regular closed doors for Heavy Melta)
		SpaceHulkToolsHandler tools = SpaceHulkToolsHandler(EventHandler.Find("SpaceHulkToolsHandler"));
		if (tools)
		{
			double breachRad = (variantId == 1) ? 180.0 : 130.0;
			for (int i = 0; i < tools.weldedDoors.Size(); i++)
			{
				SpaceHulkWeldedDoor wd = tools.weldedDoors[i];
				if (!wd || !wd.active || !wd.sec) continue;
				if ((pos - wd.center).Length() <= breachRad)
				{
					wd.active = false;
					wd.hp = 0;
					double curZ = wd.sec.ceilingplane.ZatPoint(wd.center.xy);
					double openDelta = max(128.0, abs(wd.openZ - curZ));
					wd.sec.MoveCeiling(openDelta, wd.openZ, 0, 1, false);
					tools.SpawnWeldSparks(wd.center, 30, 0xFF6622);
				}
			}
			if (variantId == 1)
			{
				for (int si = 0; si < level.Sectors.Size(); si++)
				{
					Sector sc = level.Sectors[si];
					if (!sc || !tools.IsRealDoorSector(sc)) continue;
					if (tools.GetSectorDoorLock(sc) > 0 || tools.IsRemoteOnlyDoor(sc)) continue;
					Vector3 scMid = (sc.centerspot.x, sc.centerspot.y, pos.z);
					if ((pos - scMid).Length() <= 150.0)
					{
						double curZ = sc.ceilingplane.ZAtPoint(sc.centerspot);
						double flrZ = sc.floorplane.ZAtPoint(sc.centerspot);
						if (curZ - flrZ < 64.0)
						{
							double targetZ = tools.GetDoorOpenCeilingZ(sc, flrZ);
							double openDelta = max(96.0, targetZ - curZ);
							sc.MoveCeiling(openDelta, targetZ, 0, 1, false);
							tools.SpawnWeldSparks((sc.centerspot.x, sc.centerspot.y, flrZ + 48.0), 28, 0xFF5511);
						}
					}
				}
			}
		}
		Destroy();
	}

	override void Tick()
	{
		Super.Tick();
		if (isFrozen() || detonated) return;
		fuseTicks--;
		int pulse = (fuseTicks <= 14 && (fuseTicks % 4) < 2) ? 128 : 74;
		A_AttachLight("meltacue", DynamicLight.PointLight, 0xFF5511, pulse, 56, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 8));
		if (fuseTicks <= 0)
		{
			DetonateCharge();
		}
	}

	States
	{
	Spawn:
		BAL1 AB 3 Bright;
		Loop;
	Death:
		MISL B 1 Bright { DetonateCharge(); }
		Stop;
	}
}

// Dedicated Apothecary Biochem Gas Grenade so variantId=5 is always active inside PostBeginPlay()
// (prevents instant same-tic wall/floor impacts from detonating as a default frag grenade).
class SH_ApothecaryGasGrenade : SH_FragMeltaCharge
{
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		ApplyVariant(5);
	}
}

// Apothecary knee-high biochemical gas cloud: heals allies & damages enemies over time for 8s.
class SH_MedGasCloud : Actor
{
	int lifeTicks;

	Default
	{
		Radius 16;
		Height 24;
		+NOINTERACTION
		+NOGRAVITY
		+NOTELEPORT
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		lifeTicks = 280; // 8 seconds
		A_AttachLight("medgas", DynamicLight.PointLight, 0x22EE55, 110, 88, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 14));
	}

	override void OnDestroy()
	{
		A_RemoveLight("medgas");
		Super.OnDestroy();
	}

	override void Tick()
	{
		Super.Tick();
		if (isFrozen()) return;
		lifeTicks--;
		// Knee-high drifting green mist particles
		for (int i = 0; i < 4; i++)
		{
			double ang = frandom(0.0, 360.0);
			double rad = frandom(6.0, 128.0);
			double zOff = frandom(4.0, 26.0);
			A_SpawnParticle(i % 2 == 0 ? 0x22EE55 : 0x66FF99, SPF_FULLBRIGHT, random(16, 26), random(7, 13), ang,
				cos(ang) * rad, sin(ang) * rad, zOff,
				frandom(-0.5, 0.5), frandom(-0.5, 0.5), frandom(0.15, 0.65), 0, 0, 0, 0.72, -1);
		}
		// Every 0.5s: heal friendly allies (+5 HP), DoT enemies (8 dmg + suppression)
		if ((lifeTicks % 18) == 0)
		{
			ThinkerIterator it = ThinkerIterator.Create("Actor");
			Actor mo;
			while (mo = Actor(it.Next()))
			{
				if (!mo || mo.bDestroyed || mo.health <= 0) continue;
				if (Distance2D(mo) > 145.0) continue;
				if (mo.bFriendly || mo.player)
				{
					int cap = mo.SpawnHealth();
					if (cap < 100) cap = 100;
					if (mo.health < cap)
					{
						mo.GiveBody(5, cap);
					}
				}
				else if (mo.bIsMonster)
				{
					mo.DamageMobj(self, target, 8, 'Poison', 0);
					SH_CultBase cb = SH_CultBase(mo);
					if (cb) cb.AddSuppression(15.0);
				}
			}
		}
		if (lifeTicks <= 0) Destroy();
	}

	States
	{
	Spawn:
		TNT1 A 1;
		Loop;
	}
}