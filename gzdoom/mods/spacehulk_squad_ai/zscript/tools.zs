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
	int chargeTicksLeft;
	int chargeCd;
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
			if (tt.defaultIntensity < 360) tt.defaultIntensity = 360;
			if (tt.args[DynamicLight.LIGHT_INTENSITY] > 0 && tt.args[DynamicLight.LIGHT_INTENSITY] < 360)
			{
				tt.args[DynamicLight.LIGHT_INTENSITY] = 360;
			}
			tt.SpotInnerAngle = 24.0;
			tt.SpotOuterAngle = 46.0;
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
		chargeTicksLeft = 0;
		chargeCd = 0;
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
		else if (e.Name ~== "sh_weld_door" || e.Name ~== "sh_squad_follow")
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
		if (flareCd > 0) flareCd--;
		if (chargeCd > 0) chargeCd--;

		// Check player inputs for Right-Click off-hand melee and Shift Charge burst.
		if (player.player)
		{
			int buttons = player.player.cmd.buttons;
			bool altPressed = (buttons & BT_ALTATTACK) != 0;
			bool speedJustPressed = ((buttons & BT_SPEED) != 0) && ((prevButtons & BT_SPEED) == 0);

			if (altPressed && meleeCd <= 0)
			{
				TryOffhandCleave(player);
			}
			if (speedJustPressed && chargeCd <= 0 && chargeTicksLeft <= 0)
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
				ThinkerIterator it = ThinkerIterator.Create("TerminatorBase");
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
				nextApothStimmTic = level.time + 2100;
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
		if (player is "SpaceHulkLibrarian" || player is "PlayerTSD")
		{
			overlayItem = "SpaceHulkPanicForcesword";
			baseDmg = 90;
			hitSnd = "forcesword/hit";
			swingSnd = "forcesword/fire";
			overlayTics = 20; // Slash frames: 2+2+1+2+2+1+1+1+2+2+2+2
		}
		else if (player is "SpaceHulkApothecary" || player is "PlayerTME")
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
			hits++;
		}

		if (hits > 0)
		{
			player.A_StartSound(hitSnd, CHAN_BODY, CHANF_OVERLAP, 0.90);
		}
	}

	void TryStartCharge(PlayerPawn player)
	{
		if (chargeCd > 0 || chargeTicksLeft > 0 || !player)
		{
			return;
		}
		chargeTicksLeft = CHARGE_DURATION;
		chargeCd = (player is "SpaceHulkLibrarian") ? CHARGE_COOLDOWN_LIBRARIAN : CHARGE_COOLDOWN;
		chargeHitActors.Clear();
		player.A_StartSound("hulk/tools/charge", CHAN_BODY, CHANF_OVERLAP, 0.72);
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
		Vector3 spawnPos = (
			player.pos.x + cos(player.angle) * 20.0,
			player.pos.y + sin(player.angle) * 20.0,
			player.pos.z + player.viewheight - 6.0
		);
		Actor flare = Actor.Spawn("SpaceHulkTacticalFlare", spawnPos);
		if (flare)
		{
			flare.target = player;
			flare.angle = player.angle;
			double p = clamp(player.pitch, -55.0, 45.0);
			double spd = 16.0;
			flare.vel = (
				cos(player.angle) * cos(p) * spd + player.vel.x * 0.4,
				sin(player.angle) * cos(p) * spd + player.vel.y * 0.4,
				-sin(p) * spd + 3.2
			);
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
			// Unseal the welded bulkhead and open it cleanly
			existing.active = false;
			sec.MoveCeiling(128.0, existing.openZ, 0, 1, false);
			SpawnWeldSparks(existing.center, 18, 0x66DDFF);
			player.A_StartSound("hulk/tools/weld", CHAN_AUTO, CHANF_OVERLAP, 0.72, ATTN_NORM, 1.15);
			PushSquadFeed("[Weld] Bulkhead weld cut - doorway unsealed.");
			return;
		}

		double floorZ = sec.floorplane.ZatPoint(hitPos.xy);
		double curCeilZ = sec.ceilingplane.ZatPoint(hitPos.xy);
		double openZ = curCeilZ;
		if (openZ - floorZ < 72.0)
		{
			openZ = floorZ + 96.0;
		}

		// Force door shut immediately
		sec.MoveCeiling(256.0, floorZ, 0, -1, false);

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
				wd.sec.MoveCeiling(256.0, wd.closedZ, 0, -1, false);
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
						wd.sec.MoveCeiling(128.0, wd.openZ, 0, 1, false);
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
			doorPromptText = String.Format("[G] UNSEAL BULKHEAD (%d%%)", pct);
			doorPromptColor = pct <= 35 ? Font.CR_RED : Font.CR_CYAN;
		}
		else
		{
			aimedDoorState = 1;
			aimedDoorHpPct = 100;
			doorPromptText = "[G] WELD BULKHEAD";
			doorPromptColor = Font.CR_GOLD;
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
