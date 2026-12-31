// Clean Terminator Tactical HUD (Auspex Motion Tracker, Mission Compass,
// Clean Magazine Bar, Tool Strip, Squad Integrity, Door Weld Prompt, and
// Mission Complete / Mission Failed Overlay). Zero killfeed clutter.

// Smoothed Battle-Brother helmet-cam rig. The brothers move at full speed; only this
// invisible camera actor eases toward the watched brother's eye position and view angles.
class SH_HelmetCamRig : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		+NOTIMEFREEZE
		RenderStyle "None";
		CameraHeight 0;
	}
}

class SpaceHulkHudHandler : EventHandler
{
	const SCAN_INTERVAL = 6;
	const RADAR_RANGE = 1024.0;
	const UNIT_METERS = 32.0;
	const VW = 1280;
	const VH = 720;

	bool hudOn;
	bool havePlayer;
	int missionState; // 0=active, 1=complete, 2=failed
	string modeLabel;
	string forceFactionLabel;
	int activeForceType;
	string objectiveHeadline;
	string objectiveSubline;
	double progressFrac;
	string compassText;
	string trackerReadout;

	string playerClassLabel;
	int playerHealth;
	int playerMaxHealth;
	int playerArmor;
	int playerAmmo;
	int playerMagMax;
	string playerWeapon;
	int playerStimms;

	// Tool status
	bool torchOn;
	int meleeCd;
	int flareCd;
	int grenadeCd;
	int grenadeCharges;
	int grenadeMaxCharges;
	int grenadeRechargeTic;
	int chargeCd;
	int libSmiteCd;
	int apothSynthCd;
	int contestedHp;
	int chargeActive;
	int weldedCount;
	int aimedDoorState;
	int aimedDoorHpPct;
	string doorPrompt;
	int doorPromptColor;
	string ambushAlertText;
	int ambushAlertTicksLeft;

	// Mission end stats
	int missionKills;
	int missionElapsedSec;
	int squadAliveCount;
	int squadTotalCount;

	string squadNames[7];
	int squadHealthPct[7];
	int squadColors[7];
	int squadVetRank[7];
	int squadCount;

	// Context Command, Boss HP Bar, Operation & Perk HUD state
	int activeCmdMode;
	string activeCmdLabel;
	bool bossAlive;
	string bossTitle;
	int bossHp;
	int bossMaxHp;
	string opPerkBadge;
	string chapterBadge;
	bool bossJamming;

	string feedLines[3];
	int feedColors[3];
	int feedCount;

	// Auspex blips (local player-relative coords in [-1..1])
	double blipX[48];
	double blipY[48];
	int blipColor[48];
	int blipSize[48];
	int blipCount;

	double nearestHostile;
	int lastScanTic;

	// Directional damage indicators (tics remaining, decay each tick)
	int dmgDirFront;
	int dmgDirRear;
	int dmgDirLeft;
	int dmgDirRight;

	// Squad Helmet-Cam PiP
	int camIndex;
	int camMateCount;
	Actor camMate;
	string camName;
	int camHp;
	int camMaxHp;
	bool camAlive;
	bool camLinked;
	Actor camRig;
	Actor camRigTarget;
	Actor camHiddenMate; // watched brother hidden from the helmet-cam rig (MASTERNOSEE)

	// Squad Vox / Kill-Feed ticker (4-slot rolling feed)
	string voxText[4];
	int voxColor[4];
	int voxExpire[4];
	bool voxStartSent;

	// Mission Mutator & AI Director (cached in WorldTick; never read CVars from ui)
	int mutatorId;
	string mutatorName;
	bool dirOn;
	int dirPhase;

	// Post-Mission Battle Report stats
	int statPurges;
	int statElites;
	int statBosses;
	int statDmgTaken;
	int statAlliesDown;
	int statEndTic;

	override void WorldLoaded(WorldEvent e)
	{
		hudOn = true;
		havePlayer = false;
		missionState = 0;
		modeLabel = "SPACE HULK";
		forceFactionLabel = "";
		activeForceType = 0;
		objectiveHeadline = "STANDBY";
		objectiveSubline = "";
		progressFrac = 0.0;
		compassText = "";
		trackerReadout = "AUSPEX: CLEAR";
		playerClassLabel = "TERMINATOR";
		playerHealth = 150;
		playerMaxHealth = 150;
		playerArmor = 0;
		playerAmmo = -1;
		playerMagMax = 0;
		playerWeapon = "";
		playerStimms = 0;
		torchOn = true;
		meleeCd = 0;
		flareCd = 0;
		grenadeCd = 0;
		grenadeCharges = -1;
		grenadeMaxCharges = 1;
		grenadeRechargeTic = 0;
		chargeCd = 0;
		libSmiteCd = 0;
		apothSynthCd = 0;
		contestedHp = 0;
		chargeActive = 0;
		weldedCount = 0;
		aimedDoorState = 0;
		aimedDoorHpPct = 0;
		doorPrompt = "";
		doorPromptColor = Font.CR_GOLD;
		ambushAlertText = "";
		ambushAlertTicksLeft = 0;
		missionKills = 0;
		missionElapsedSec = 0;
		squadAliveCount = 0;
		squadTotalCount = 0;
		squadCount = 0;
		feedCount = 0;
		blipCount = 0;
		nearestHostile = -1.0;
		lastScanTic = -1000;
	dmgDirFront = 0;
	dmgDirRear = 0;
	dmgDirLeft = 0;
	dmgDirRight = 0;
		camIndex = 0;
		camMateCount = 0;
		camMate = null;
		camRig = null;
		camRigTarget = null;
		camName = "";
		camHp = 0;
		camMaxHp = 1;
		camAlive = false;
		camLinked = false;
		for (int v = 0; v < 4; v++)
		{
			voxText[v] = "";
			voxColor[v] = Font.CR_GREEN;
			voxExpire[v] = 0;
		}
		voxStartSent = false;
		mutatorId = 0;
		mutatorName = "NONE";
		dirOn = false;
		dirPhase = 0;
		statPurges = 0;
		statElites = 0;
		statBosses = 0;
		statDmgTaken = 0;
		statAlliesDown = 0;
		statEndTic = -1;
	}

	bool ReadHudCVar()
	{
		CVar cv = CVar.FindCVar("sh_squad_hud");
		return !cv || cv.GetBool();
	}

	string ClassShortName(PlayerPawn p)
	{
		if (p is "SpaceHulkAstartes") return "STANDARD ASTARTES";
		if (p is "SpaceHulkChaplain") return "CHAPLAIN";
		if (p is "SpaceHulkAssaultTerm") return "ASSAULT TERMINATOR";
		if (p is "SpaceHulkVanguard") return "ASSAULT VANGUARD";
		if (p is "SpaceHulkHeavy" || p is "PlayerTMC") return "HEAVY";
		if (p is "SpaceHulkApothecary" || p is "PlayerTME") return "APOTHECARY";
		if (p is "SpaceHulkLibrarian" || p is "PlayerTSD") return "LIBRARIAN";
		return "TACTICAL";
	}

	override void WorldTick()
	{
		if (dmgDirFront > 0) dmgDirFront--;
		if (dmgDirRear > 0) dmgDirRear--;
		if (dmgDirLeft > 0) dmgDirLeft--;
		if (dmgDirRight > 0) dmgDirRight--;

		hudOn = ReadHudCVar();
		havePlayer = false;
		squadCount = 0;
		squadAliveCount = 0;
		squadTotalCount = 0;
		feedCount = 0;
		compassText = "";

		PlayerPawn player = null;
		if (players[0].mo && !players[0].mo.bDestroyed)
		{
			player = players[0].mo;
			havePlayer = true;
			playerClassLabel = ClassShortName(player);
			playerHealth = max(0, player.health);
			playerMaxHealth = max(100, player.SpawnHealth());
			BasicArmor ba = BasicArmor(player.FindInventory("BasicArmor"));
			playerArmor = ba ? max(0, ba.Amount) : 0;
			playerStimms = player.CountInv("SpaceHulkMedicaeCharge");
			playerAmmo = -1;
			playerMagMax = 0;
			playerWeapon = "";

			if (player.player && player.player.ReadyWeapon)
			{
				Weapon w = player.player.ReadyWeapon;
				Name wCls = w.GetClassName();
				playerWeapon = w.GetTag();
				if (!playerWeapon || playerWeapon.Length() == 0)
				{
					playerWeapon = wCls;
				}
				if (wCls == 'Stormbolter')
				{
					playerAmmo = player.CountInv("StormbolterAmmo");
					playerMagMax = 40;
				}
				else if (wCls == 'AssaultCannon')
				{
					playerAmmo = player.CountInv("AssaultCannonAmmo");
					playerMagMax = 200;
				}
				else if (wCls == 'HeavyFlamer')
				{
					playerAmmo = player.CountInv("HeavyFlamerAmmo");
					playerMagMax = 300;
				}
				else if (w.Ammo1)
				{
					playerAmmo = w.Ammo1.Amount;
					playerMagMax = w.Ammo1.MaxAmount;
				}
			}
		}

		SpaceHulkSquadHandler squad = SpaceHulkSquadHandler(EventHandler.Find("SpaceHulkSquadHandler"));
		SpaceHulkToolsHandler tools = SpaceHulkToolsHandler(EventHandler.Find("SpaceHulkToolsHandler"));
		SpaceHulkMissionHandler mission = SpaceHulkMissionHandler(EventHandler.Find("SpaceHulkMissionHandler"));

		if (tools)
		{
			torchOn = tools.flashlightOn;
			meleeCd = tools.meleeCd;
			flareCd = tools.flareCd;
			grenadeCd = tools.grenadeCd;
			grenadeCharges = tools.grenadeCharges;
			grenadeMaxCharges = tools.grenadeMaxCharges;
			grenadeRechargeTic = tools.grenadeRechargeTic;
			chargeCd = tools.chargeCd;
			libSmiteCd = tools.libSmiteCd;
			apothSynthCd = max(0, tools.nextApothStimmTic - level.time);
			contestedHp = int(tools.contestedHealth);
			chargeActive = tools.chargeTicksLeft;
			weldedCount = tools.weldedCount;
			aimedDoorState = tools.aimedDoorState;
			aimedDoorHpPct = tools.aimedDoorHpPct;
			doorPrompt = tools.doorPromptText;
			doorPromptColor = tools.doorPromptColor;
		}

		if (squad)
		{
			for (int i = 0; i < squad.tracked.Size() && squadCount < 7; i++)
			{
				SpaceHulkSquadTrack rec = squad.tracked[i];
				if (!rec) continue;
				squadTotalCount++;
				string cs = rec.callsign ? rec.callsign : "Brother";
				if (!rec.mate || rec.mate.bDestroyed || rec.mate.health <= 0)
				{
					squadNames[squadCount] = cs;
					squadHealthPct[squadCount] = 0;
					squadColors[squadCount] = Font.CR_DARKGRAY;
					squadVetRank[squadCount] = rec.vetRank;
				}
				else
				{
					squadAliveCount++;
					int cap = max(100, rec.mate.SpawnHealth());
					int pct = clamp((rec.mate.health * 100) / cap, 0, 100);
					int tint = Font.CR_GREEN;
					if (pct <= 35) tint = Font.CR_RED;
					else if (pct <= 70) tint = Font.CR_GOLD;
					squadNames[squadCount] = cs;
					squadHealthPct[squadCount] = pct;
					squadColors[squadCount] = tint;
					squadVetRank[squadCount] = rec.vetRank;
				}
				squadCount++;
			}

			for (int f = 0; f < 3; f++)
			{
				if (!squad.feedText[f]) continue;
				int age = level.time - squad.feedTic[f];
				if (age > 240) continue;
				feedLines[feedCount] = squad.feedText[f];
				feedColors[feedCount] = (age > 170) ? Font.CR_GRAY : Font.CR_LIGHTBLUE;
				feedCount++;
			}
		}

		activeForceType = SH_ForceHelper.GetForceType();
		chapterBadge = SH_ChapterHelper.ChapterLabel();
		forceFactionLabel = chapterBadge.." // "..SH_ForceHelper.ForceLabel(activeForceType).." // "..SH_FactionHelper.FactionLabel();

		if (mission)
		{
			missionState = mission.missionState;
			modeLabel = mission.modeLabel;
			objectiveHeadline = mission.objectiveHeadline;
			objectiveSubline = mission.objectiveSubline;
			progressFrac = mission.progressFrac;
			missionKills = mission.missionKills;
			ambushAlertText = mission.ambushAlertText;
			ambushAlertTicksLeft = mission.ambushAlertTicksLeft;
			int endT = (mission.missionState == 0) ? level.time : mission.missionEndTic;
			missionElapsedSec = max(0, (endT - mission.missionStartTic) / 35);

			if (player && mission.haveObjective)
			{
				double dx = mission.objectiveX - player.pos.x;
				double dy = mission.objectiveY - player.pos.y;
				double dist = sqrt(dx * dx + dy * dy);
				int meters = max(1, int(dist / UNIT_METERS));
				double angTo = atan2(dy, dx);
				double rel = Actor.DeltaAngle(player.angle, angTo);
				string dir = DirectionLabel(rel);
				compassText = String.Format("OBJ %s  %dm", dir, meters);
			}
		}

		SpaceHulkCommandHandler cmd = SpaceHulkCommandHandler(EventHandler.Find("SpaceHulkCommandHandler"));
		if (cmd)
		{
			activeCmdMode = cmd.activeCmd;
			activeCmdLabel = cmd.activeCmdLabel;
		}
		else
		{
			activeCmdMode = 0;
			activeCmdLabel = "FOLLOW";
		}

		bossAlive = false;
		bossJamming = false;
		if (mission && mission.activeBoss && !mission.activeBoss.bDestroyed && mission.activeBoss.health > 0)
		{
			bossAlive = true;
			bossTitle = mission.bossTitle;
			bossHp = mission.activeBoss.health;
			bossMaxHp = max(1, mission.activeBoss.SpawnHealth());
			if (player && mission.activeBoss.Distance2D(player) <= 700.0)
			{
				bossJamming = true;
			}
		}

		opPerkBadge = "";
		if (mission && mission.opTotalStages >= 3)
		{
			opPerkBadge = String.Format("OP STAGE %d/%d: %s", mission.opStage, mission.opTotalStages, mission.opStageLabel);
		}
		string pkLbl = SH_PerkHelper.PerkLabel();
		if (pkLbl.Length() > 0)
		{
			opPerkBadge = (opPerkBadge.Length() > 0) ? (opPerkBadge.." | PERK: "..pkLbl) : ("PERK: "..pkLbl);
		}

		if (player && (level.time - lastScanTic >= SCAN_INTERVAL || lastScanTic < 0))
		{
			lastScanTic = level.time;
			ScanAuspex(player, mission);
		}

		CVar mutCv = CVar.FindCVar("sh_mutator");
		mutatorId = mutCv ? clamp(mutCv.GetInt(), 0, 4) : 0;
		mutatorName = SH_FactionHelper.MutatorLabel(mutatorId);
		dirOn = (mission && mission.dirEnabled);
		dirPhase = mission ? mission.dirPhase : 0;

		if (!voxStartSent && level.time >= 2)
		{
			voxStartSent = true;
			PushVox("VOX: Squad deployed. Auspex online.", Font.CR_GREEN);
			if (mutatorId > 0)
			{
				PushVox("VOX: Mutator active - " .. mutatorName, Font.CR_ORANGE);
			}
		}

		if (statEndTic < 0 && (missionState == 1 || missionState == 2))
		{
			statEndTic = (mission && mission.missionEndTic > 0) ? mission.missionEndTic : level.time;
		}

		if (ReadBoolCVar("sh_helmet_cam", true))
		{
			UpdateHelmetCam(false);
		}
		else
		{
			camLinked = false;
			ReleaseCamHiddenMate();
		}
	}

	string DirectionLabel(double relDeg)
	{
		if (relDeg >= -22.5 && relDeg <= 22.5) return "^ AHEAD";
		if (relDeg > 22.5 && relDeg <= 67.5) return "< FRONT-LEFT";
		if (relDeg > 67.5 && relDeg <= 112.5) return "<< LEFT";
		if (relDeg > 112.5 && relDeg <= 157.5) return "< REAR-LEFT";
		if (relDeg < -22.5 && relDeg >= -67.5) return "> FRONT-RIGHT";
		if (relDeg < -67.5 && relDeg >= -112.5) return ">> RIGHT";
		if (relDeg < -112.5 && relDeg >= -157.5) return "> REAR-RIGHT";
		return "v BEHIND";
	}

	void PushBlip(double nx, double ny, int col, int sz)
	{
		if (blipCount >= 48) return;
		double mag = sqrt(nx * nx + ny * ny);
		if (mag > 0.94)
		{
			nx = (nx / mag) * 0.94;
			ny = (ny / mag) * 0.94;
		}
		blipX[blipCount] = nx;
		blipY[blipCount] = ny;
		blipColor[blipCount] = col;
		blipSize[blipCount] = sz;
		blipCount++;
	}

	void ScanAuspex(PlayerPawn player, SpaceHulkMissionHandler mission)
	{
		blipCount = 0;
		nearestHostile = -1.0;

		double effRange = RADAR_RANGE * SH_PerkHelper.AuspexRangeMult();
		// ZScript cos()/sin() take DEGREES
		double ca = cos(player.angle);
		double sa = sin(player.angle);

		// Objective blip (always pinned to edge if beyond radar range)
		if (mission && mission.haveObjective)
		{
			double dx = mission.objectiveX - player.pos.x;
			double dy = mission.objectiveY - player.pos.y;
			double fwd = dx * ca + dy * sa;
			double right = dx * sa - dy * ca;
			PushBlip(right / effRange, -fwd / effRange, 0xFFFFD24A, 6);
		}

		// Closest-32 regular hostiles within range (insertion-sorted by distance)
		double hDist[32];
		double hX[32];
		double hY[32];
		int hCount = 0;
		int priCount = 0;

		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while ((mo = Actor(it.Next())))
		{
			if (!mo || mo.bDestroyed || mo == player)
			{
				continue;
			}
			bool isFoe = (mo.bIsMonster && !mo.bFriendly && mo.health > 0);
			bool isNest = (mo is "SpaceHulkBroodNest" && mo.health > 0);
			bool isMate = (mo.bFriendly && mo.bIsMonster && mo.health > 0);
			bool isKey = (mo is "Key" && !mo.bInvisible && mo.bSpecial);
			if (!isFoe && !isNest && !isMate && !isKey)
			{
				continue;
			}

			double dx = mo.pos.x - player.pos.x;
			double dy = mo.pos.y - player.pos.y;
			double dist = sqrt(dx * dx + dy * dy);
			if (isFoe && (nearestHostile < 0 || dist < nearestHostile))
			{
				nearestHostile = dist;
			}

			double fwd = dx * ca + dy * sa;
			double right = dx * sa - dy * ca;
			double nx = right / effRange;
			double ny = -fwd / effRange;

			// Keycards/skull keys are always pinned to the edge of the Auspex so they're easy to find
			if (isKey)
			{
				int kcol = 0xFFFFFFFF;
				if (mo is "RedCard" || mo is "RedSkull") kcol = 0xFFFF2222;
				else if (mo is "BlueCard" || mo is "BlueSkull") kcol = 0xFF3399FF;
				else if (mo is "YellowCard" || mo is "YellowSkull") kcol = 0xFFFFEE22;
				PushBlip(nx, ny, kcol, 7);
				continue;
			}
			if (dist > effRange)
			{
				continue;
			}

			bool isBoss = (mo is "SH_ApexBossBase");
			if (isMate || isNest || isBoss)
			{
				if (priCount >= 16) continue;
				priCount++;
				if (isMate) PushBlip(nx, ny, (mo is "SH_ImperialGuard") ? 0xFF33EECC : 0xFF4CA6FF, 4);
				else if (isNest) PushBlip(nx, ny, 0xFFD455FF, 6);
				else PushBlip(nx, ny, 0xFFFF22CC, 7);
				continue;
			}

			// Regular hostile: insert into closest-32 list
			if (hCount >= 32 && dist >= hDist[31]) continue;
			int pos = (hCount < 32) ? hCount : 31;
			while (pos > 0 && hDist[pos - 1] > dist)
			{
				hDist[pos] = hDist[pos - 1];
				hX[pos] = hX[pos - 1];
				hY[pos] = hY[pos - 1];
				pos--;
			}
			hDist[pos] = dist;
			hX[pos] = nx;
			hY[pos] = ny;
			if (hCount < 32) hCount++;
		}

		// Remote switches / exit panels within Auspex range (cyan blips, max 8)
		int swCount = 0;
		for (int i = 0; i < level.lines.Size() && swCount < 8; i++)
		{
			Line ln = level.lines[i];
			if (!ln || !ln.v1 || !ln.v2) continue;
			if ((ln.activation & SPAC_Use) == 0 || ln.special == 0) continue;
			bool isSwitch = (ln.special == 10 || ln.special == 11 || ln.special == 14 || ln.special == 20 || ln.special == 23 || ln.special == 243 || ln.special == 244);
			if (!isSwitch && !(ln.special == 12 || ln.special == 13 || ln.special == 202)) continue;
			if (ln.args[0] == 0 && ln.special != 243 && ln.special != 244) continue;
			double mx = (ln.v1.p.x + ln.v2.p.x) * 0.5;
			double my = (ln.v1.p.y + ln.v2.p.y) * 0.5;
			double dx = mx - player.pos.x;
			double dy = my - player.pos.y;
			if (sqrt(dx * dx + dy * dy) > effRange) continue;
			double fwd = dx * ca + dy * sa;
			double right = dx * sa - dy * ca;
			PushBlip(right / effRange, -fwd / effRange, 0xFF66FFFF, 5);
			swCount++;
		}

		for (int i = 0; i < hCount; i++)
		{
			int col = 0xFFEED844;
			if (hDist[i] < 240.0) col = 0xFFFF3333;
			else if (hDist[i] < 560.0) col = 0xFFFF9922;
			PushBlip(hX[i], hY[i], col, 4);
		}

		if (nearestHostile < 0 || nearestHostile > effRange)
		{
			trackerReadout = "AUSPEX: CLEAR";
		}
		else
		{
			int m = max(1, int(nearestHostile / UNIT_METERS));
			trackerReadout = String.Format("CONTACT: %dm", m);
		}
	}


	ui int HudTextWidth(string s)
	{
		double sx = Screen.GetWidth() / double(VW);
		if (sx < 0.01) sx = 1.0;
		return int(NewConsoleFont.StringWidth(s) / sx + 0.5);
	}

	ui void HudText(int color, double vx, double vy, string text, double alpha = 1.0)
	{
		int sw = Screen.GetWidth();
		int sh = Screen.GetHeight();
		double sx = sw / double(VW);
		double sy = sh / double(VH);
		Screen.DrawText(NewConsoleFont, color, int(vx * sx), int(vy * sy), text, DTA_VirtualWidth, sw, DTA_VirtualHeight, sh, DTA_Alpha, alpha);
	}

	ui void DrawBox(double x, double y, double w, double h, Color fill, Color border)
	{
		Screen.Dim(fill, fill.a / 255.0, int(x), int(y), int(w), int(h));
		Screen.Dim(border, border.a / 255.0, int(x), int(y), int(w), 1);
		Screen.Dim(border, border.a / 255.0, int(x), int(y + h - 1), int(w), 1);
		Screen.Dim(border, border.a / 255.0, int(x), int(y), 1, int(h));
		Screen.Dim(border, border.a / 255.0, int(x + w - 1), int(y), 1, int(h));
	}

	int BumpDirTimer(int cur)
	{
		return min(28, max(cur, 24));
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (!e.Thing || e.Damage <= 0)
		{
			return;
		}
		PlayerPawn player = players[consoleplayer].mo;
		if (player && e.Thing == player && missionState == 0)
		{
			statDmgTaken += e.Damage;
		}
		if (!player || player.bDestroyed || e.Thing != player)
		{
			return;
		}
		Actor src = e.DamageSource ? e.DamageSource : e.Inflictor;
		if (!src || src.bDestroyed || src == player)
		{
			return;
		}

		double ca = cos(player.angle);
		double sa = sin(player.angle);
		double dx = src.pos.x - player.pos.x;
		double dy = src.pos.y - player.pos.y;
		double fwd = dx * ca + dy * sa;
		double right = dx * sa - dy * ca;
		double len = sqrt(dx * dx + dy * dy);

		if (len < 1.0)
		{
			dmgDirFront = BumpDirTimer(dmgDirFront);
			dmgDirRear = BumpDirTimer(dmgDirRear);
			return;
		}

		if (fwd < -0.25 * len) dmgDirRear = BumpDirTimer(dmgDirRear);
		if (fwd > 0.25 * len) dmgDirFront = BumpDirTimer(dmgDirFront);
		if (right > 0.25 * len) dmgDirRight = BumpDirTimer(dmgDirRight);
		if (right < -0.25 * len) dmgDirLeft = BumpDirTimer(dmgDirLeft);
	}

	ui void DrawDamageDirs(int sw, int sh, double sx, double sy)
	{
		int barW = max(8, int(210 * sx));
		int barH = max(3, int(9 * sy));
		int sideW = max(3, int(9 * sx));
		int sideH = max(8, int(150 * sy));
		int inset = max(4, int(10 * sy));
		int sideInset = max(4, int(10 * sx));

		if (dmgDirFront > 0)
		{
			double a = 0.55 * clamp(dmgDirFront / 24.0, 0.0, 1.0);
			Screen.Dim(Color(235, 196, 22, 32), a, int((sw - barW) / 2), inset, barW, barH);
			Screen.Dim(Color(245, 255, 86, 78), min(0.75, a + 0.12), int((sw - barW / 3) / 2), inset, max(4, int(barW / 3)), max(2, int(barH * 0.45)));
		}
		if (dmgDirRear > 0)
		{
			double a = 0.55 * clamp(dmgDirRear / 24.0, 0.0, 1.0);
			Screen.Dim(Color(235, 196, 22, 32), a, int((sw - barW) / 2), sh - inset - barH, barW, barH);
			Screen.Dim(Color(245, 255, 86, 78), min(0.75, a + 0.12), int((sw - barW / 3) / 2), sh - inset - max(2, int(barH * 0.45)), max(4, int(barW / 3)), max(2, int(barH * 0.45)));
		}
		if (dmgDirLeft > 0)
		{
			double a = 0.55 * clamp(dmgDirLeft / 24.0, 0.0, 1.0);
			Screen.Dim(Color(235, 196, 22, 32), a, sideInset, int((sh - sideH) / 2), sideW, sideH);
			Screen.Dim(Color(245, 255, 86, 78), min(0.75, a + 0.12), sideInset, int((sh - sideH / 3) / 2), max(2, int(sideW * 0.45)), max(4, int(sideH / 3)));
		}
		if (dmgDirRight > 0)
		{
			double a = 0.55 * clamp(dmgDirRight / 24.0, 0.0, 1.0);
			Screen.Dim(Color(235, 196, 22, 32), a, sw - sideInset - sideW, int((sh - sideH) / 2), sideW, sideH);
			Screen.Dim(Color(245, 255, 86, 78), min(0.75, a + 0.12), sw - sideInset - max(2, int(sideW * 0.45)), int((sh - sideH / 3) / 2), max(2, int(sideW * 0.45)), max(4, int(sideH / 3)));
		}
	}

	ui void DrawKeybindHint(double sx, double sy)
	{
		CVar cv = CVar.FindCVar("sh_keybind_hint");
		if (cv && !cv.GetBool())
		{
			return;
		}
		if (level.time >= 315 || missionState != 0)
		{
			return;
		}
		double alpha = 1.0;
		if (level.time > 227)
		{
			alpha = clamp((315.0 - level.time) / 88.0, 0.0, 1.0);
		}
		if (alpha <= 0.02)
		{
			return;
		}
		string hint = "[C] Command  |  [RMB] Cleave  |  [Q] Flare  |  [G] Weld  |  [K] Stimm  |  [F] Torch  |  Charge (Menu Bind)";
		int tw = HudTextWidth(hint);
		int pw = tw + 28;
		int px = int((VW - pw) * 0.5);
		int tx = int((VW - tw) * 0.5);
		// Center gap between the bottom HUD boxes, below the bulkhead prompt.
		DrawBox(px * sx, 512 * sy, pw * sx, 24 * sy, Color(int(190 * alpha), 8, 12, 16), Color(int(210 * alpha), 180, 150, 70));
		HudText(Font.CR_GOLD, tx, 518, hint, alpha);
	}

	clearscope bool ReadBoolCVar(string name, bool def)
	{
		CVar cv = CVar.FindCVar(name);
		if (!cv) return def;
		return cv.GetBool();
	}

	void PushVox(string msg, int col)
	{
		if (!msg || msg.Length() == 0) return;
		for (int i = 3; i > 0; i--)
		{
			voxText[i] = voxText[i - 1];
			voxColor[i] = voxColor[i - 1];
			voxExpire[i] = voxExpire[i - 1];
		}
		voxText[0] = msg;
		voxColor[0] = col;
		voxExpire[0] = level.time + 190;
	}

	static void SendVox(string msg, int col)
	{
		SpaceHulkHudHandler h = SpaceHulkHudHandler(EventHandler.Find("SpaceHulkHudHandler"));
		if (h) h.PushVox(msg, col);
	}

	string MateCallsign(Actor mo)
	{
		if (!mo) return "";
		SpaceHulkSquadHandler squad = SpaceHulkSquadHandler(EventHandler.Find("SpaceHulkSquadHandler"));
		if (squad)
		{
			for (int i = 0; i < squad.tracked.Size(); i++)
			{
				SpaceHulkSquadTrack rec = squad.tracked[i];
				if (rec && rec.mate == mo && rec.callsign && rec.callsign.Length() > 0)
				{
					return rec.callsign;
				}
			}
		}
		string tag = mo.GetTag();
		if (tag && tag.Length() > 0) return tag;
		return mo.GetClassName();
	}

	bool IsSquadMate(Actor mo)
	{
		if (!mo) return false;
		SpaceHulkSquadHandler squad = SpaceHulkSquadHandler(EventHandler.Find("SpaceHulkSquadHandler"));
		if (!squad) return false;
		for (int i = 0; i < squad.tracked.Size(); i++)
		{
			SpaceHulkSquadTrack rec = squad.tracked[i];
			if (rec && rec.mate == mo) return true;
		}
		return false;
	}

	// Collect living squadmates (tracked Terminators / Astartes) for the helmet cam.
	int CollectCamMates(out Array<Actor> list, out Array<string> names)
	{
		int n = 0;
		list.Clear();
		names.Clear();
		SpaceHulkSquadHandler squad = SpaceHulkSquadHandler(EventHandler.Find("SpaceHulkSquadHandler"));
		if (!squad) return 0;
		for (int i = 0; i < squad.tracked.Size() && n < 8; i++)
		{
			SpaceHulkSquadTrack rec = squad.tracked[i];
			if (!rec || !rec.mate || rec.mate.bDestroyed || rec.mate.health <= 0) continue;
			list.Push(rec.mate);
			names.Push((rec.callsign && rec.callsign.Length() > 0) ? rec.callsign : rec.mate.GetTag());
			n++;
		}
		return n;
	}

	// The helmet-cam rig sits inside the watched brother. UZDoom skips the camera
	// actor's own sprite, and skips a MASTERNOSEE actor whose master is the camera,
	// but it does not skip a different actor whose sprite the camera is inside
	// (its "too close" cull only applies while that actor is moving). Without this,
	// the watched brother's own chapter-tinted sprite is drawn across the lens,
	// which reads as the Ultramarines blue flashing over the squad cam.
	void ReleaseCamHiddenMate()
	{
		if (camHiddenMate && !camHiddenMate.bDestroyed && camRig && camHiddenMate.master == camRig)
		{
			camHiddenMate.bMasterNoSee = false;
			camHiddenMate.master = null;
		}
		camHiddenMate = null;
	}

	void HideCamMateFromRig()
	{
		if (!camRig || camRig.bDestroyed || !camMate || camMate.bDestroyed)
		{
			ReleaseCamHiddenMate();
			return;
		}
		if (camHiddenMate && camHiddenMate != camMate)
		{
			ReleaseCamHiddenMate();
		}
		// Do not steal a master pointer owned by something else.
		if (camMate.master && camMate.master != camRig && !camMate.master.bDestroyed) return;
		camMate.master = camRig;
		camMate.bMasterNoSee = true;
		camHiddenMate = camMate;
	}

	void UpdateCamRig(bool switched)
	{
		if (!camMate || camMate.bDestroyed) return;
		if (!camRig || camRig.bDestroyed)
		{
			camRig = Actor.Spawn("SH_HelmetCamRig", camMate.pos, ALLOW_REPLACE);
			if (!camRig) return;
			switched = true;
		}
		// Stay inside the brother's center so the PiP does not poke through a nearby wall.
		Vector3 eye = camMate.pos + (0, 0, camMate.height * 0.62);
		double wantPitch = camMate.pitch;
		if (camMate.target && !camMate.target.bDestroyed && camMate.target.health > 0 && camMate.bIsMonster)
		{
			Vector2 flat = camMate.target.pos.xy - camMate.pos.xy;
			double dz = (camMate.pos.z + camMate.height * 0.8) - (camMate.target.pos.z + camMate.target.height * 0.5);
			double fd = flat.Length();
			if (fd > 1.0) wantPitch = atan2(dz, fd);
		}
		// Snap the rig to the brother. Smoothing used to lag the camera through corners.
		camRig.SetOrigin(eye, false);
		if (switched || camRigTarget != camMate)
		{
			camRig.angle = camMate.angle;
			camRig.pitch = wantPitch;
		}
		else
		{
			camRig.angle = camRig.angle + Actor.deltaangle(camRig.angle, camMate.angle) * 0.28;
			camRig.pitch = camRig.pitch + Actor.deltaangle(camRig.pitch, wantPitch) * 0.28;
		}
		camRigTarget = camMate;
	}

	void UpdateHelmetCam(bool announce)
	{
		Array<Actor> list;
		Array<string> names;
		int n = CollectCamMates(list, names);
		camMateCount = n;
		if (n <= 0)
		{
			ReleaseCamHiddenMate();
			camMate = null;
			camRigTarget = null;
			camAlive = false;
			camLinked = false;
			camName = "NO SIGNAL";
			camHp = 0;
			camMaxHp = 1;
			return;
		}
		if (camIndex < 0 || camIndex >= n)
		{
			camIndex = 0;
		}
		// Auto-advance if the watched brother died.
		if (camMate && (camMate.bDestroyed || camMate.health <= 0) && list[camIndex] != camMate)
		{
			// camIndex already points at a living brother after compaction; keep it.
		}
		Actor prev = camMate;
		camMate = list[camIndex];
		camName = names[camIndex];
		camHp = max(0, camMate.health);
		camMaxHp = max(1, camMate.SpawnHealth());
		camAlive = true;
		camLinked = true;
		UpdateCamRig(prev != camMate);
		HideCamMateFromRig();
		TexMan.SetCameraToTexture(camRig ? camRig : camMate, "SHCAM", 85.0);
		if (announce || (prev && prev != camMate && announce))
		{
			PushVox("CAM: Linked to "..camName, Font.CR_CYAN);
		}
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Name ~== "sh_cycle_cam")
		{
			if (e.Player != 0 && e.Player != consoleplayer) return;
			Array<Actor> list;
			Array<string> names;
			int n = CollectCamMates(list, names);
			if (n > 0)
			{
				camIndex = (camIndex + 1) % n;
			}
			else
			{
				camIndex = 0;
			}
			UpdateHelmetCam(false);
			if (camLinked)
			{
				PushVox("CAM: Linked to "..camName, Font.CR_CYAN);
			}
			else
			{
				PushVox("CAM: No living squadmates.", Font.CR_GRAY);
			}
		}
	}

	string KillerLabel(WorldEvent e)
	{
		Actor src = e.DamageSource;
		if (!src) return "";
		if (src.player) return "You";
		if (IsSquadMate(src)) return MateCallsign(src);
		if (src is "SH_ImperialGuard") return "Guardsman";
		return "";
	}

	override void WorldThingDied(WorldEvent e)
	{
		Actor mo = e.Thing;
		if (!mo) return;

		if (mo is "SH_Broodlord" || mo is "SH_CultPatriarch" || mo is "SH_ChaosLord" || mo is "SH_OrkWarboss")
		{
			statBosses++;
			statPurges++;
			string bn = mo.GetTag();
			if (!bn || bn.Length() == 0) bn = mo.GetClassName();
			PushVox("APEX PURGED: "..bn, Font.CR_GOLD);
			return;
		}

		if (IsSquadMate(mo))
		{
			statAlliesDown++;
			PushVox("VOX: "..MateCallsign(mo).." DOWN!", Font.CR_RED);
			return;
		}
		if (mo is "SH_ImperialGuard")
		{
			statAlliesDown++;
			PushVox("VOX: Imperial Guard ally DOWN!", Font.CR_RED);
			return;
		}

		if (mo.bIsMonster && !mo.bFriendly && !(mo is "PlayerPawn"))
		{
			statPurges++;
		}
		bool elite = (mo is "SH_TraitorMarine" || mo is "SH_OrkNob" || mo is "SH_CultMagus" || mo.GetClassName() == 'SH_CultAberrant' || mo is "SpaceHulkBroodNest");
		if (elite)
		{
			statElites++;
			string en = mo.GetTag();
			if (!en || en.Length() == 0) en = mo.GetClassName();
			if (mo is "SpaceHulkBroodNest") en = "Brood Nest";
			string killer = KillerLabel(e);
			string line = "ELITE DOWN: "..en;
			if (killer.Length() > 0) line = line.." ("..killer..")";
			PushVox(line, Font.CR_ORANGE);
		}
	}

	ui void DrawHelmetCam(double sx, double sy)
	{
		if (!ReadBoolCVar("sh_helmet_cam", true)) return;

		// Top-right, directly below the Auspex (which ends at y=182, readout ~y=188-200).
		double px = 1046;
		double py = 214;
		double pw = 216;
		double ph = 168;
		DrawBox(px * sx, py * sy, pw * sx, ph * sy, Color(215, 6, 12, 10), Color(220, 70, 190, 120));
		HudText(Font.CR_GREEN, int(px + 6), int(py + 4), "CAM // "..camName, 1.0);

		int hpPct = camLinked ? clamp((camHp * 100) / max(1, camMaxHp), 0, 100) : 0;
		int hpCol = Font.CR_GREEN;
		if (hpPct <= 35) hpCol = Font.CR_RED;
		else if (hpPct <= 70) hpCol = Font.CR_GOLD;
		string hpTxt = camLinked ? String.Format("%d%%", hpPct) : "--";
		HudText(camLinked ? hpCol : Font.CR_DARKGRAY, int(px + pw - 6 - HudTextWidth(hpTxt)), int(py + 4), hpTxt, 1.0);

		double vx = px + 8;
		double vy = py + 24;
		double camW = 200;
		double camH = 122;
		Screen.Dim(Color(255, 2, 6, 4), 0.95, int(vx * sx), int(vy * sy), int(camW * sx), int(camH * sy));
		if (camLinked)
		{
			TextureID camTex = TexMan.CheckForTexture("SHCAM", TexMan.Type_Any);
			if (camTex.IsValid())
			{
				Screen.DrawTexture(camTex, false, vx * sx, vy * sy, DTA_DestWidth, int(camW * sx), DTA_DestHeight, int(camH * sy));
			}
			// Subtle green CRT scanlines
			for (int y = 0; y < int(camH); y += 4)
			{
				Screen.Dim(Color(255, 20, 60, 30), 0.10, int(vx * sx), int((vy + y) * sy), int(camW * sx), max(1, int(sy)));
			}
		}
		else
		{
			string ns = "NO SIGNAL";
			HudText(Font.CR_DARKGREEN, int(vx + (camW - HudTextWidth(ns)) * 0.5), int(vy + camH * 0.5 - 4), ns, 1.0);
		}
		string foot = String.Format("CAM  %d/%d", camLinked ? camIndex + 1 : 0, camMateCount);
		HudText(Font.CR_GRAY, int(px + 8), int(py + ph - 18), foot, 1.0);
	}

	ui void DrawVoxFeed()
	{
		if (!ReadBoolCVar("sh_vox_feed", true)) return;
		// Left side, above the bottom-left HUD box (worst case top y=523 with 7 squad rows).
		int shown = 0;
		for (int i = 3; i >= 0; i--)
		{
			if (!voxText[i] || voxText[i].Length() == 0) continue;
			int left = voxExpire[i] - level.time;
			if (left <= 0) continue;
			double alpha = (left < 35) ? clamp(left / 35.0, 0.0, 1.0) : 1.0;
			int y = 508 - shown * 16;
			HudText(voxColor[i], 22, y, voxText[i], alpha);
			shown++;
		}
	}

	ui void DrawBattleReport(double sx, double sy)
	{
		bool won = (missionState == 1);
		Screen.Dim(won ? Color(170, 8, 22, 14) : Color(185, 28, 6, 8), 0.72, 0, 0, Screen.GetWidth(), Screen.GetHeight());
		int cardX = 420;
		int cardY = 226;
		int cardW = 440;
		int cardH = 252;
		DrawBox(cardX * sx, cardY * sy, cardW * sx, cardH * sy, Color(238, 10, 12, 16), won ? Color(255, 214, 176, 72) : Color(255, 214, 58, 48));
		Screen.Dim(won ? Color(255, 214, 176, 72) : Color(255, 214, 58, 48), 0.9, int((cardX + 10) * sx), int((cardY + 34) * sy), int((cardW - 20) * sx), max(1, int(1 * sy)));

		string header = won ? "IMPERIAL BATTLE REPORT // SECTOR PURGED" : "IMPERIAL BATTLE REPORT // SQUAD LOST";
		int hx = int((VW - HudTextWidth(header)) * 0.5);
		HudText(won ? Font.CR_GOLD : Font.CR_RED, hx, cardY + 14, header, 1.0);

		int lx = cardX + 28;
		int vx = cardX + 250;
		int ry = cardY + 46;
		int step = 20;
		int endTic = (statEndTic >= 0) ? statEndTic : level.time;
		int totalSec = max(0, endTic / 35);
		string mutName = (mutatorId > 0) ? mutatorName : "NONE";

		HudText(Font.CR_GRAY, lx, ry, "MUTATOR:", 1.0);
		HudText(mutatorId > 0 ? Font.CR_ORANGE : Font.CR_WHITE, vx, ry, mutName, 1.0);
		ry += step;
		HudText(Font.CR_GRAY, lx, ry, "HOSTILES PURGED:", 1.0);
		HudText(Font.CR_WHITE, vx, ry, String.Format("%d", statPurges), 1.0);
		ry += step;
		HudText(Font.CR_GRAY, lx, ry, "ELITES / APEX SLAIN:", 1.0);
		HudText(Font.CR_ORANGE, vx, ry, String.Format("%d / %d", statElites, statBosses), 1.0);
		ry += step;
		HudText(Font.CR_GRAY, lx, ry, "DAMAGE SUSTAINED:", 1.0);
		HudText(Font.CR_RED, vx, ry, String.Format("%d", statDmgTaken), 1.0);
		ry += step;
		HudText(Font.CR_GRAY, lx, ry, "SQUAD STATUS:", 1.0);
		HudText(Font.CR_LIGHTBLUE, vx, ry, String.Format("%d/%d STANDING (%d DOWNED)", squadAliveCount, squadTotalCount, statAlliesDown), 1.0);
		ry += step;
		HudText(Font.CR_GRAY, lx, ry, "MISSION TIME:", 1.0);
		HudText(Font.CR_WHITE, vx, ry, String.Format("%02d:%02d", totalSec / 60, totalSec % 60), 1.0);

		DrawBox((cardX + 20) * sx, (cardY + 176) * sy, (cardW - 40) * sx, 32 * sy, Color(200, 24, 34, 42), Color(220, 120, 200, 150));
		string prompt = "[R] RETRY SECTOR    |    [N] NEXT RANDOM MISSION";
		int px = int((VW - HudTextWidth(prompt)) * 0.5);
		HudText(Font.CR_GOLD, px, cardY + 185, prompt, 1.0);
		string esc = "[R] RETRY SECTOR  |  [ESC] COMMAND MENU / QUIT TO LAUNCHER";
		HudText(Font.CR_GRAY, int((VW - HudTextWidth(esc)) * 0.5), cardY + 222, esc, 1.0);
	}

	ui void DrawMutatorTag()
	{
		if (missionState != 0) return;
		if (dirOn)
		{
			string dTag = "DIR: BUILD";
			int dCol = Font.CR_CYAN;
			if (dirPhase == 1) { dTag = "DIR: SURGE"; dCol = Font.CR_ORANGE; }
			else if (dirPhase == 2) { dTag = "DIR: LULL"; dCol = Font.CR_GREEN; }
			int dtw = HudTextWidth(dTag);
			HudText(dCol, 1254 - dtw, 176, dTag, 1.0);
		}
		if (mutatorId <= 0) return;
		string tag = "MUTATOR: " .. mutatorName;
		int tw = HudTextWidth(tag);
		int tx = 1254 - tw;
		HudText(Font.CR_ORANGE, tx, 188, tag, 1.0);
	}

	ui void DrawLowHpWarning(int sw, int sh, double sx, double sy)
	{
		if (missionState != 0 || playerHealth <= 0 || playerMaxHealth <= 0)
		{
			return;
		}
		if (playerHealth * 100 > playerMaxHealth * 25)
		{
			return;
		}

		// ZScript sin() takes DEGREES. Gentle ~1 Hz heartbeat pulse.
		double pulse = 0.5 + 0.5 * sin(level.time * 10.0);
		double sev = clamp(1.0 - (double(playerHealth) / max(1.0, double(playerMaxHealth) * 0.25)), 0.0, 1.0);
		double alpha = clamp(0.10 + 0.14 * pulse + 0.08 * sev, 0.0, 0.32);

		// Subtle crimson edge vignette: layered thin strips fading inward.
		int bandY = max(2, int(6 * sy));
		int bandX = max(2, int(6 * sx));
		for (int i = 0; i < 6; i++)
		{
			double a = alpha * (1.0 - i * 0.15);
			if (a <= 0.01) continue;
			int oy = i * bandY;
			int ox = i * bandX;
			Screen.Dim(Color(180, 10, 10), a, 0, oy, sw, bandY);
			Screen.Dim(Color(180, 10, 10), a, 0, sh - oy - bandY, sw, bandY);
			Screen.Dim(Color(180, 10, 10), a, ox, bandY * 6, bandX, sh - bandY * 12);
			Screen.Dim(Color(180, 10, 10), a, sw - ox - bandX, bandY * 6, bandX, sh - bandY * 12);
		}

		// Prompt sits above the bulkhead prompt (y=466) and the vox feed (top line y~460).
		string msg = (playerStimms > 0) ? "CRITICAL ARMOR // MEDICAE STIMM READY" : "CRITICAL ARMOR // SEEK APOTHECARY";
		int tw = HudTextWidth(msg);
		int pw = tw + 28;
		int px = int((VW - pw) * 0.5);
		int tx = int((VW - tw) * 0.5);
		int py = 424;
		double boxA = 0.70 + 0.30 * pulse;
		DrawBox(px * sx, py * sy, pw * sx, 24 * sy, Color(int(205 * boxA), 30, 6, 6), Color(int(235 * boxA), 225, 50, 42));
		int col = (playerStimms > 0) ? ((pulse > 0.5) ? Font.CR_GOLD : Font.CR_RED) : Font.CR_RED;
		HudText(col, tx, py + 7, msg, boxA);
	}

	override void RenderOverlay(RenderEvent e)
	{
		if (!havePlayer || automapactive)
		{
			return;
		}

		int sw = Screen.GetWidth();
		int sh = Screen.GetHeight();
		double sx = sw / double(VW);
		double sy = sh / double(VH);

		DrawDamageDirs(sw, sh, sx, sy);
		DrawKeybindHint(sx, sy);
		DrawVoxFeed();
		DrawMutatorTag();
		DrawLowHpWarning(sw, sh, sx, sy);

		if (!hudOn)
		{
			return;
		}

		DrawHelmetCam(sx, sy);



		// 1. TOP-LEFT: Mission Card + Objective Compass + Tactical Comms
		double objX = 18;
		double objY = 16;
		double objPad = 14;
		double objW = 440;
		int needW = HudTextWidth(modeLabel) + int(objPad) * 2;
		if (compassText.Length() > 0)
		{
			needW = max(needW, HudTextWidth(modeLabel) + HudTextWidth(compassText) + int(objPad) * 2 + 24);
		}
		needW = max(needW, HudTextWidth(objectiveHeadline) + int(objPad) * 2);
		needW = max(needW, HudTextWidth(objectiveSubline) + int(objPad) * 2);
		needW = max(needW, HudTextWidth(forceFactionLabel) + int(objPad) * 2);
		objW = clamp(needW, 440, 720);
		double objH = 122;
		DrawBox(objX * sx, objY * sy, objW * sx, objH * sy, Color(190, 8, 12, 16), Color(220, 70, 150, 120));
		HudText(Font.CR_GOLD, int(objX + objPad), int(objY + 10), modeLabel, 1.0);
		if (compassText.Length() > 0)
		{
			int cxText = int(objX + objW - objPad - HudTextWidth(compassText));
			HudText(Font.CR_CYAN, cxText, int(objY + 10), compassText, 1.0);
		}
		HudText(Font.CR_WHITE, int(objX + objPad), int(objY + 32), objectiveHeadline, 1.0);
		if (objectiveSubline.Length() > 0)
		{
			HudText(Font.CR_GRAY, int(objX + objPad), int(objY + 52), objectiveSubline, 1.0);
		}
		DrawBox((objX + objPad) * sx, (objY + 74) * sy, (objW - objPad * 2) * sx, 12 * sy, Color(200, 20, 28, 32), Color(180, 70, 120, 100));
		if (progressFrac > 0.0)
		{
			int pw = int((objW - objPad * 2 - 2) * clamp(progressFrac, 0.0, 1.0) * sx);
			Screen.Dim(Color(235, 80, 210, 140), 0.92, int((objX + objPad + 1) * sx), int((objY + 75) * sy), pw, max(1, int(10 * sy)));
		}
		if (forceFactionLabel.Length() > 0)
		{
			HudText(Font.CR_LIGHTBLUE, int(objX + objPad), int(objY + 94), forceFactionLabel, 1.0);
		}

		// Tactical Vox Comms (below mission card - no killfeed!)
		double feedY = objY + objH + 10;
		if (missionState == 0 && opPerkBadge.Length() > 0)
		{
			feedY += 24;
		}
		for (int f = 0; f < feedCount; f++)
		{
			HudText(feedColors[f], int(objX + 6), int(feedY + f * 18), feedLines[f], 1.0);
		}

		// 2. TOP-RIGHT: Auspex Motion Tracker
		double rx = 1046;
		double ry = 16;
		double rw = 216;
		double rh = 156;
		DrawBox(rx * sx, ry * sy, rw * sx, rh * sy, Color(180, 6, 22, 16), Color(220, 60, 180, 120));
		double cx = rx + rw * 0.5;
		double cy = ry + rh * 0.5;
		// Crosshair & range box lines inside Auspex
		Screen.Dim(Color(90, 60, 190, 120), 0.35, int(cx * sx), int((ry + 4) * sy), 1, int((rh - 8) * sy));
		Screen.Dim(Color(90, 60, 190, 120), 0.35, int((rx + 4) * sx), int(cy * sy), int((rw - 8) * sx), 1);
		// Inner range ring (~50% range), stepped circle
		for (int a = 0; a < 360; a += 6)
		{
			double px = cx + cos(a) * (rw * 0.23);
			double py = cy + sin(a) * (rh * 0.23);
			Screen.Dim(Color(85, 60, 190, 120), 0.45, int(px * sx), int(py * sy), max(1, int(sx)), max(1, int(sy)));
		}
		// Forward ~90 deg FOV cone (diagonals from center toward top corners)
		for (int t = 4; t < 74; t += 2)
		{
			Screen.Dim(Color(110, 80, 220, 140), 0.55, int((cx - t) * sx), int((cy - t) * sy), max(1, int(sx)), max(1, int(sy)));
			Screen.Dim(Color(110, 80, 220, 140), 0.55, int((cx + t) * sx), int((cy - t) * sy), max(1, int(sx)), max(1, int(sy)));
		}
		// Player chevron (points forward/up)
		for (int k = 0; k < 4; k++)
		{
			Screen.Dim(Color(255, 220, 255, 235), 1.0, int((cx - k) * sx), int((cy - 3 + k) * sy), max(1, int(sx)), max(1, int(sy)));
			Screen.Dim(Color(255, 220, 255, 235), 1.0, int((cx + k) * sx), int((cy - 3 + k) * sy), max(1, int(sx)), max(1, int(sy)));
		}

		// Blips (with subtle jitter & static when an Apex Boss is stalking within 700u)
		double jamX = bossJamming ? (sin(level.time * 28.0) * 3.5) : 0.0;
		double jamY = bossJamming ? (cos(level.time * 37.0) * 3.5) : 0.0;
		for (int b = 0; b < blipCount; b++)
		{
			double bx = cx + blipX[b] * (rw * 0.46) + jamX;
			double by = cy + blipY[b] * (rh * 0.46) + jamY;
			int sz = max(3, int(blipSize[b] * sx));
			Screen.Dim(Color(blipColor[b]), 0.95, int((bx - blipSize[b] * 0.5) * sx), int((by - blipSize[b] * 0.5) * sy), sz, sz);
		}
		if (bossJamming)
		{
			// Periodic Auspex static scanlines
			int bandY = int(ry + 12 + ((level.time * 17) % int(rh - 24)));
			Screen.Dim(Color(140, 220, 40, 140), 0.35, int((rx + 4) * sx), int(bandY * sy), int((rw - 8) * sx), max(2, int(4 * sy)));
			if ((level.time / 8) % 2 == 0)
			{
				HudText(Font.CR_RED, int(rx + 26), int(ry + 6), "AUSPEX JAMMING", 1.0);
			}
		}
		int trColor = bossJamming ? Font.CR_RED : ((nearestHostile >= 0 && nearestHostile < 260.0) ? Font.CR_RED : ((nearestHostile >= 0 && nearestHostile < 600.0) ? Font.CR_GOLD : Font.CR_GREEN));
		string trOut = bossJamming ? "AUSPEX: INTERFERENCE" : trackerReadout;
		HudText(trColor, int(rx + 8), int(ry + rh + 4), trOut, 1.0);

		// 3. BOTTOM-LEFT: Imperial Integrity + Battle-Brother Squad Bars
		int shownSquad = min(squadCount, 7);
		double rowH = 18.0;
		double extraH = (shownSquad > 3) ? ((shownSquad - 3) * rowH) : 0.0;
		double bxL = 18;
		double panelHL = 132 + extraH; // extra bottom padding so the last squad row sits clear of the frame
		double byL = 704 - panelHL;
		double panelWL = 390;
		DrawBox(bxL * sx, byL * sy, panelWL * sx, panelHL * sy, Color(200, 8, 12, 16), Color(220, 70, 140, 115));
		string unitSuffix = (activeForceType == 1) ? " ASTARTES" : " TERMINATOR";
		bool isExplicitClass = (playerClassLabel == "STANDARD ASTARTES" || playerClassLabel == "ASSAULT TERMINATOR" || playerClassLabel == "ASSAULT VANGUARD");
		string fullClassLabel = isExplicitClass ? playerClassLabel : (playerClassLabel..unitSuffix);
		HudText(Font.CR_GOLD, int(bxL + 14), int(byL + 8), fullClassLabel, 1.0);

		double hpFrac = clamp(double(playerHealth) / double(max(1, playerMaxHealth)), 0.0, 1.0);
		HudText(hpFrac <= 0.35 ? Font.CR_RED : Font.CR_GREEN, int(bxL + 14), int(byL + 30), String.Format("HP %d/%d", playerHealth, playerMaxHealth), 1.0);
		double barX = bxL + 128;
		double barW = 244;
		DrawBox(barX * sx, (byL + 32) * sy, barW * sx, 12 * sy, Color(200, 30, 16, 16), Color(170, 90, 90, 90));
		Screen.Dim(hpFrac <= 0.35 ? Color(235, 220, 50, 50) : Color(235, 60, 210, 95), 0.94, int((barX + 1) * sx), int((byL + 33) * sy), int((barW - 2) * hpFrac * sx), max(1, int(10 * sy)));

		double armFrac = clamp(double(playerArmor) / 180.0, 0.0, 1.0);
		HudText(Font.CR_CYAN, int(bxL + 14), int(byL + 50), String.Format("ARMOR %d", playerArmor), 1.0);
		DrawBox(barX * sx, (byL + 52) * sy, barW * sx, 12 * sy, Color(200, 16, 26, 36), Color(170, 80, 120, 140));
		Screen.Dim(Color(235, 70, 170, 240), 0.94, int((barX + 1) * sx), int((byL + 53) * sy), int((barW - 2) * armFrac * sx), max(1, int(10 * sy)));

		for (int s = 0; s < squadCount && s < 7; s++)
		{
			double syRow = byL + 74 + s * rowH;
			string sLabel = squadNames[s];
			int nameCol = squadColors[s];
			if (squadVetRank[s] >= 2) { sLabel = "** " .. sLabel; if (squadHealthPct[s] > 0) nameCol = Font.CR_GOLD; }
			else if (squadVetRank[s] == 1) { sLabel = "* " .. sLabel; }
			HudText(nameCol, int(bxL + 14), int(syRow), sLabel, 1.0);
			double sBarX = bxL + 168;
			double sBarW = 160;
			DrawBox(sBarX * sx, (syRow + 3) * sy, sBarW * sx, 10 * sy, Color(180, 18, 22, 26), Color(150, 70, 100, 100));
			if (squadHealthPct[s] > 0)
			{
				Color sc = squadHealthPct[s] <= 35 ? Color(230, 220, 60, 50) : (squadHealthPct[s] <= 70 ? Color(230, 230, 190, 60) : Color(230, 70, 200, 110));
				Screen.Dim(sc, 0.92, int((sBarX + 1) * sx), int((syRow + 4) * sy), int((sBarW - 2) * (squadHealthPct[s] / 100.0) * sx), max(1, int(8 * sy)));
				string pctTxt = String.Format("%d%%", squadHealthPct[s]);
				HudText(squadColors[s], int(bxL + panelWL - 14 - HudTextWidth(pctTxt)), int(syRow), pctTxt, 1.0);
			}
			else
			{
				HudText(Font.CR_DARKGRAY, int(bxL + panelWL - 14 - HudTextWidth("KIA")), int(syRow), "KIA", 1.0);
			}
		}

		// 4. BOTTOM-RIGHT: weapon, magazine, orders, tactical toggles
		double panelWR = 372;
		double bxR = VW - 18 - panelWR;
		double byR = 514;
		double panelHR = 190;
		DrawBox(bxR * sx, byR * sy, panelWR * sx, panelHR * sy, Color(200, 8, 12, 16), Color(220, 70, 140, 115));

		int ordCol = Font.CR_GREEN;
		if (activeCmdMode == 1) ordCol = Font.CR_CYAN;
		else if (activeCmdMode == 2) ordCol = Font.CR_RED;
		else if (activeCmdMode == 3) ordCol = Font.CR_GOLD;
		if (missionState == 0)
		{
			string ordTxt = String.Format("ORDER: %s", activeCmdLabel.Length() > 0 ? activeCmdLabel : "FOLLOW");
			HudText(ordCol, int(bxR + 14), int(byR + 8), ordTxt, 1.0);
		}
		HudText(Font.CR_WHITE, int(bxR + 14), int(byR + 28), playerWeapon, 1.0);

		if (playerAmmo >= 0 && playerMagMax > 0)
		{
			double magFrac = clamp(double(playerAmmo) / double(playerMagMax), 0.0, 1.0);
			bool lowMag = (playerAmmo == 0 || magFrac <= 0.22);
			string magStr = String.Format("MAG %d / %d", playerAmmo, playerMagMax);
			if (playerAmmo == 0) magStr = "EMPTY - RELOAD";
			else if (lowMag) magStr = String.Format("MAG %d/%d RELOAD", playerAmmo, playerMagMax);
			HudText(lowMag ? Font.CR_RED : Font.CR_GOLD, int(bxR + 14), int(byR + 48), magStr, 1.0);
			DrawBox((bxR + 14) * sx, (byR + 68) * sy, (panelWR - 28) * sx, 10 * sy, Color(200, 24, 24, 24), Color(170, 95, 95, 80));
			Screen.Dim(lowMag ? Color(235, 230, 60, 45) : Color(235, 235, 195, 70), 0.94, int((bxR + 15) * sx), int((byR + 69) * sy), int((panelWR - 30) * magFrac * sx), max(1, int(8 * sy)));
		}
		else
		{
			HudText(Font.CR_GOLD, int(bxR + 14), int(byR + 48), "MELEE ARMAMENT READY", 1.0);
		}

		CVar mCv = CVar.FindCVar("sh_melee_loadout");
		int mSel = mCv ? clamp(mCv.GetInt(), 0, 5) : 0;
		string mLbl = "FIST";
		if (mSel == 2 || (mSel == 0 && playerClassLabel == "LIBRARIAN")) mLbl = "FORCE";
		else if (mSel == 3 || (mSel == 0 && (playerClassLabel == "APOTHECARY" || playerClassLabel == "STANDARD ASTARTES"))) mLbl = "CHAIN";
		else if (mSel == 4 || (mSel == 0 && playerClassLabel == "ASSAULT TERMINATOR")) mLbl = "HAMMER";
		else if (mSel == 5 || (mSel == 0 && playerClassLabel == "ASSAULT VANGUARD")) mLbl = "CLAWS";
		string meleeStr = meleeCd > 0 ? String.Format("%s ..", mLbl) : String.Format("%s OK", mLbl);
		string torchStr = torchOn ? "TORCH ON" : "TORCH OFF";
		string flareStr = flareCd > 0 ? String.Format("FLARE %ds", (flareCd + 34) / 35) : "FLARE OK";
		string weldStr = weldedCount > 0 ? String.Format("WELD (%d)", weldedCount) : "WELD OK";
		string stimmStr = String.Format("STIMM x%d", playerStimms);
		double col2 = bxR + 196;

		HudText(meleeCd > 0 ? Font.CR_GRAY : Font.CR_GREEN, int(bxR + 14), int(byR + 88), meleeStr, 1.0);
		HudText(torchOn ? Font.CR_GOLD : Font.CR_GRAY, int(col2), int(byR + 88), torchStr, 1.0);
		HudText(flareCd > 0 ? Font.CR_GRAY : Font.CR_ORANGE, int(bxR + 14), int(byR + 110), flareStr, 1.0);
		if (playerClassLabel == "CHAPLAIN")
		{
			string chargeStr = chargeActive > 0 ? "CHARGING!" : (chargeCd > 0 ? String.Format("CHG %ds", (chargeCd + 34) / 35) : "CHARGE OK");
			HudText(chargeActive > 0 ? Font.CR_CYAN : (chargeCd > 0 ? Font.CR_GRAY : Font.CR_LIGHTBLUE), int(col2), int(byR + 110), chargeStr, 1.0);
		}
		HudText(Font.CR_GOLD, int(bxR + 14), int(byR + 132), weldStr, 1.0);
		HudText(playerStimms > 0 ? Font.CR_GREEN : Font.CR_DARKGRAY, int(col2), int(byR + 132), stimmStr, 1.0);
		string bombStr;
		int bombCol;
		if (playerClassLabel == "TACTICAL" || playerClassLabel == "STANDARD ASTARTES" || playerClassLabel == "CHAPLAIN")
		{
			if (grenadeCharges > 0)
			{
				bombStr = (grenadeCharges < grenadeMaxCharges && grenadeRechargeTic > 0)
					? String.Format("KRAK x%d (%ds)", grenadeCharges, (grenadeRechargeTic + 34) / 35)
					: String.Format("KRAK x%d", grenadeCharges);
				bombCol = Font.CR_RED;
			}
			else
			{
				bombStr = String.Format("KRAK %ds", (grenadeRechargeTic + 34) / 35);
				bombCol = Font.CR_GRAY;
			}
		}
		else if (playerClassLabel == "HEAVY")
		{
			bombStr = grenadeCharges > 0 ? "MELTA OK" : String.Format("MELTA %ds", (grenadeRechargeTic + 34) / 35);
			bombCol = grenadeCharges > 0 ? Font.CR_ORANGE : Font.CR_GRAY;
		}
		else if (playerClassLabel == "ASSAULT TERMINATOR")
		{
			bombStr = grenadeCd > 0 ? String.Format("TELE %ds", (grenadeCd + 34) / 35) : "TELEPORT OK";
			bombCol = grenadeCd > 0 ? Font.CR_GRAY : Font.CR_CYAN;
		}
		else if (playerClassLabel == "ASSAULT VANGUARD")
		{
			bombStr = grenadeCd > 0 ? String.Format("JUMP %ds", (grenadeCd + 34) / 35) : "JUMP OK";
			bombCol = grenadeCd > 0 ? Font.CR_GRAY : Font.CR_GOLD;
		}
		else if (playerClassLabel == "APOTHECARY")
		{
			bombStr = grenadeCd > 0 ? String.Format("GAS %ds", (grenadeCd + 34) / 35) : "GAS OK";
			bombCol = grenadeCd > 0 ? Font.CR_GRAY : Font.CR_GREEN;
		}
		else
		{
			bombStr = grenadeCd > 0 ? String.Format("BOMB %ds", (grenadeCd + 34) / 35) : "BOMB OK";
			bombCol = grenadeCd > 0 ? Font.CR_GRAY : Font.CR_RED;
		}
		HudText(bombCol, int(bxR + 14), int(byR + 154), bombStr, 1.0);
		string specStr = "KRAK x3";
		int specCol = Font.CR_GOLD;
		if (playerClassLabel == "LIBRARIAN") { specStr = libSmiteCd > 0 ? String.Format("SMITE %ds", (libSmiteCd + 34) / 35) : "SMITE OK"; specCol = libSmiteCd > 0 ? Font.CR_GRAY : Font.CR_CYAN; }
		else if (playerClassLabel == "APOTHECARY") { specStr = String.Format("SYNTH %ds", (apothSynthCd + 34) / 35); specCol = Font.CR_GREEN; }
		else if (playerClassLabel == "HEAVY") { specStr = "BREACH MLT"; specCol = Font.CR_ORANGE; }
		else if (playerClassLabel == "STANDARD ASTARTES") { specStr = "SHIELD 20%"; specCol = Font.CR_LIGHTBLUE; }
		else if (playerClassLabel == "CHAPLAIN") { specStr = "LITANY"; specCol = Font.CR_GOLD; }
		else if (playerClassLabel == "ASSAULT TERMINATOR") { specStr = "RALLY +5"; specCol = Font.CR_CYAN; }
		else if (playerClassLabel == "ASSAULT VANGUARD") { specStr = "SLAM/RALLY"; specCol = Font.CR_GOLD; }
		if (contestedHp >= 1) { specStr = String.Format("RALLY +%d", contestedHp); specCol = Font.CR_YELLOW; }
		HudText(specCol, int(col2), int(byR + 154), specStr, 1.0);

		// 4c. OPERATION STAGE / ACTIVE PERK TAG (below top-left mission panel)
		if (missionState == 0 && opPerkBadge.Length() > 0)
		{
			DrawBox(18 * sx, 146 * sy, 420 * sx, 22 * sy, Color(180, 12, 16, 24), Color(200, 165, 130, 60));
			HudText(Font.CR_GOLD, 30, 150, opPerkBadge, 1.0);
		}

		// 4d. TOP-CENTER: APEX BOSS HP BAR
		if (missionState == 0 && bossAlive)
		{
			double bFrac = clamp(double(bossHp) / double(max(1, bossMaxHp)), 0.0, 1.0);
			double bw = 420.0;
			double bx = (VW - bw) * 0.5;
			double by = 58.0;
			DrawBox(bx * sx, by * sy, bw * sx, 38 * sy, Color(210, 26, 8, 14), Color(245, 225, 55, 70));
			string bLbl = String.Format("%s  [%d / %d]", bossTitle, bossHp, bossMaxHp);
			int btx = int((VW - HudTextWidth(bLbl)) * 0.5);
			HudText(Font.CR_RED, btx, int(by + 5), bLbl, 1.0);
			DrawBox((bx + 14) * sx, (by + 22) * sy, (bw - 28) * sx, 10 * sy, Color(190, 24, 10, 14), Color(180, 160, 50, 60));
			Screen.Dim(Color(240, 220, 35, 65), 0.94, int((bx + 15) * sx), int((by + 23) * sy), int((bw - 30.0) * bFrac * sx), max(1, int(8 * sy)));
		}

		// 5. CENTER-BOTTOM: Bulkhead Door Weld Prompt (real doors only)
		if (missionState == 0 && aimedDoorState > 0 && doorPrompt.Length() > 0)
		{
			int pw = max(230, HudTextWidth(doorPrompt) + 36);
			int px = int((VW - pw) * 0.5);
			int tx = int((VW - HudTextWidth(doorPrompt)) * 0.5);
			Color borderCol = aimedDoorState == 2
				? (aimedDoorHpPct <= 35 ? Color(235, 225, 65, 50) : Color(230, 80, 210, 235))
				: Color(230, 220, 175, 65);
			DrawBox(px * sx, 466 * sy, pw * sx, 30 * sy, Color(195, 10, 14, 20), borderCol);
			HudText(doorPromptColor, tx, 474, doorPrompt, 1.0);
		}

		// 5b. TOP-CENTER: Rear-Corridor Ambush Alert Banner
		if (missionState == 0 && ambushAlertTicksLeft > 0 && ambushAlertText.Length() > 0)
		{
			int aw = max(360, HudTextWidth(ambushAlertText) + 40);
			int ax = int((VW - aw) * 0.5);
			int atx = int((VW - HudTextWidth(ambushAlertText)) * 0.5);
			bool pulse = ((ambushAlertTicksLeft / 6) % 2) == 0;
			Color aBorder = pulse ? Color(245, 245, 70, 50) : Color(230, 240, 165, 45);
			DrawBox(ax * sx, 22 * sy, aw * sx, 30 * sy, Color(210, 32, 8, 8), aBorder);
			HudText(pulse ? Font.CR_RED : Font.CR_GOLD, atx, 30, ambushAlertText, 1.0);
		}

		// 6. IMPERIAL BATTLE REPORT (Mission Complete / Mission Failed)
		if (missionState == 1 || missionState == 2)
		{
			DrawBattleReport(sx, sy);
		}
	}
}


