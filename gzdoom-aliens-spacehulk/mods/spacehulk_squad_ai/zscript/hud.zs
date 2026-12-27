class SpaceHulkHudHandler : EventHandler
{
	const SCAN_INTERVAL = 6;
	const RADAR_RANGE = 1024.0;
	const UNIT_METERS = 32.0;
	const VW = 1280;
	const VH = 720;

	bool hudOn;
	bool playerDown;
	string orderText;
	string objectiveText;
	string objectiveHint;
	string compassText;
	string trackerReadout;
	string squadLines[6];
	int squadColors[6];
	int squadHealth[6];
	int squadCount;
	string feedLines[3];
	int feedColors[3];
	int feedCount;
	double blipX[48];
	double blipY[48];
	int blipColor[48];
	int blipKind[48];
	int blipCount;
	bool havePlayer;
	double playerX;
	double playerY;
	double playerAngle;
	int lastScanTic;
	double nearestHostile;
	int playerHealth;
	int playerMaxHealth;
	int playerArmor;
	int playerAmmo1;
	int playerAmmo2;
	int playerMagMax;
	string playerWeapon;
	int playerStimms;

	override void WorldLoaded(WorldEvent e)
	{
		hudOn = true;
		playerDown = false;
		orderText = "FOLLOW";
		objectiveText = "MISSION: STANDBY";
		objectiveHint = "";
		compassText = "";
		trackerReadout = "TRACKER: CLEAR";
		squadCount = 0;
		feedCount = 0;
		blipCount = 0;
		havePlayer = false;
		lastScanTic = -1000;
		nearestHostile = -1;
		playerHealth = 100;
		playerMaxHealth = 100;
		playerArmor = 0;
		playerAmmo1 = -1;
		playerAmmo2 = -1;
		playerWeapon = "";
		playerStimms = 0;
	}

	bool ReadHudCVar()
	{
		CVar cv = CVar.FindCVar("sh_squad_hud");
		if (!cv)
		{
			return true;
		}
		return cv.GetBool();
	}

	override void WorldTick()
	{
		hudOn = ReadHudCVar();
		playerDown = true;
		havePlayer = false;
		squadCount = 0;
		feedCount = 0;
		compassText = "";
		objectiveText = "MISSION: STANDBY";
		objectiveHint = "";
		orderText = "FOLLOW";

		PlayerPawn player = null;
		if (players[0].mo && !players[0].mo.bDestroyed)
		{
			player = players[0].mo;
			havePlayer = true;
			playerX = player.pos.x;
			playerY = player.pos.y;
			playerAngle = player.angle;
			playerHealth = max(0, player.health);
			playerMaxHealth = player.SpawnHealth();
			if (playerMaxHealth < 100) playerMaxHealth = 100;
			BasicArmor ba = BasicArmor(player.FindInventory("BasicArmor"));
			playerArmor = ba ? max(0, ba.Amount) : 0;
			playerAmmo1 = -1;
			playerAmmo2 = -1;
			playerMagMax = 0;
			playerWeapon = "";
			playerStimms = player.CountInv("SpaceHulkMedicaeCharge");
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
					playerAmmo1 = player.CountInv("StormbolterAmmo");
					playerMagMax = 40;
				}
				else if (wCls == 'AssaultCannon')
				{
					playerAmmo1 = player.CountInv("AssaultCannonAmmo");
					playerMagMax = 200;
				}
				else if (wCls == 'HeavyFlamer')
				{
					playerAmmo1 = player.CountInv("HeavyFlamerAmmo");
					playerMagMax = 300;
				}
				else if (w.Ammo1)
				{
					playerAmmo1 = w.Ammo1.Amount;
					playerMagMax = w.Ammo1.MaxAmount;
				}
			}
			if (player.health > 0 && !(player.player && player.player.playerstate == PST_DEAD))
			{
				playerDown = false;
			}
		}

		SpaceHulkSquadHandler squad = SpaceHulkSquadHandler(EventHandler.Find("SpaceHulkSquadHandler"));
		SpaceHulkMissionHandler mission = SpaceHulkMissionHandler(EventHandler.Find("SpaceHulkMissionHandler"));

		if (squad)
		{
			if (squad.squadOrder == 1) orderText = "HOLD";
			else if (squad.squadOrder == 2) orderText = "REGROUP";
			else orderText = "FOLLOW";

			for (int i = 0; i < squad.tracked.Size() && squadCount < 6; i++)
			{
				SpaceHulkSquadTrack rec = squad.tracked[i];
				if (!rec)
				{
					continue;
				}
				string callsign = rec.callsign;
				if (!callsign) callsign = "Brother";
				string roleTag = rec.role;
				if (!roleTag) roleTag = "line";
				if (!rec.mate || rec.mate.bDestroyed || rec.mate.health <= 0)
				{
					squadLines[squadCount] = callsign.."  "..roleTag.."  KIA";
					squadColors[squadCount] = Font.CR_DARKGRAY;
					squadHealth[squadCount] = 0;
				}
				else
				{
					int cap = rec.mate.SpawnHealth();
					if (cap <= 0) cap = 500;
					int pct = (rec.mate.health * 100) / cap;
					int tint = Font.CR_GREEN;
					if (pct <= 40) tint = Font.CR_RED;
					else if (pct <= 70) tint = Font.CR_GOLD;
					squadLines[squadCount] = callsign.."  "..roleTag;
					squadColors[squadCount] = tint;
					squadHealth[squadCount] = pct;
				}
				squadCount++;
			}

			for (int f = 0; f < 3; f++)
			{
				if (!squad.feedText[f])
				{
					continue;
				}
				int age = level.time - squad.feedTic[f];
				if (age > 210)
				{
					continue;
				}
				feedLines[feedCount] = squad.feedText[f];
				feedColors[feedCount] = Font.CR_LIGHTBLUE;
				if (age > 140) feedColors[feedCount] = Font.CR_DARKGRAY;
				feedCount++;
			}
		}

		if (mission)
		{
			objectiveText = mission.ObjectiveText();
			objectiveHint = mission.ObjectiveHint();
			if (player && !playerDown && mission.haveObjective)
			{
				double dx = mission.objectiveX - player.pos.x;
				double dy = mission.objectiveY - player.pos.y;
				double dist = sqrt(dx * dx + dy * dy);
				Vector3 dest;
				dest.x = mission.objectiveX;
				dest.y = mission.objectiveY;
				dest.z = mission.objectiveZ;
				compassText = GuidanceText(player, dest, dist);
			}
		}

		if (player && !playerDown && (lastScanTic < 0 || level.time - lastScanTic >= SCAN_INTERVAL))
		{
			RefreshBlips(player, squad, mission);
			lastScanTic = level.time;
		}
	}

	void RefreshBlips(PlayerPawn player, SpaceHulkSquadHandler squad, SpaceHulkMissionHandler mission)
	{
		blipCount = 0;
		nearestHostile = -1;
		if (squad)
		{
			for (int i = 0; i < squad.tracked.Size(); i++)
			{
				SpaceHulkSquadTrack rec = squad.tracked[i];
				if (!rec || !rec.mate || rec.mate.bDestroyed || rec.mate.health <= 0)
				{
					continue;
				}
				AddBlip(rec.mate.pos.x, rec.mate.pos.y, 0x33FF55, 0);
			}
		}

		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!mo || mo.bDestroyed || !mo.bIsMonster || mo.bFriendly || mo.health <= 0 || mo is "PlayerPawn")
			{
				continue;
			}
			double dist = player.Distance3D(mo);
			if (nearestHostile < 0 || dist < nearestHostile)
			{
				nearestHostile = dist;
			}
			if (dist > RADAR_RANGE)
			{
				continue;
			}
			int tint = 0xFF4422;
			if (dist < 256)
			{
				tint = 0xFFAA33;
			}
			AddBlip(mo.pos.x, mo.pos.y, tint, 1);
		}

		if (mission && mission.haveObjective)
		{
			AddBlip(mission.objectiveX, mission.objectiveY, 0xFFD24A, 2);
		}

		if (nearestHostile < 0)
		{
			trackerReadout = "TRACKER: CLEAR";
		}
		else
		{
			trackerReadout = String.Format("TRACKER: %dm", int(nearestHostile / UNIT_METERS + 0.5));
		}
	}

	void AddBlip(double x, double y, int tint, int kind)
	{
		if (blipCount >= 48)
		{
			return;
		}
		blipX[blipCount] = x;
		blipY[blipCount] = y;
		blipColor[blipCount] = tint;
		blipKind[blipCount] = kind;
		blipCount++;
	}

	string GuidanceText(PlayerPawn player, Vector3 dest, double dist)
	{
		int meters = int(dist / UNIT_METERS + 0.5);
		double worldAng = atan2(dest.y - player.pos.y, dest.x - player.pos.x);
		double rel = Actor.deltaangle(player.angle, worldAng);
		if (abs(rel) <= 25) return String.Format("GOLD MARKER  ^  %dm AHEAD", meters);
		if (abs(rel) >= 140) return String.Format("TURN AROUND  v  %dm", meters);
		if (rel > 0) return String.Format("TURN LEFT  <  %dm", meters);
		return String.Format("TURN RIGHT  >  %dm", meters);
	}

	ui void DimBox(int vx, int vy, int vw, int vh, int color, double alpha, double sx, double sy)
	{
		Screen.Dim(color, alpha, int(vx * sx), int(vy * sy), int(vw * sx), int(vh * sy));
	}

	ui void DrawHudText(Font fnt, int color, int vx, int vy, string text)
	{
		Screen.DrawText(fnt, color, vx, vy, text, DTA_VirtualWidth, VW, DTA_VirtualHeight, VH, DTA_KeepRatio, false);
	}

	ui void DrawHudTextCentered(Font fnt, int color, int cx, int vy, string text)
	{
		int w = fnt.StringWidth(text);
		DrawHudText(fnt, color, cx - w / 2, vy, text);
	}

	override void RenderOverlay(RenderEvent e)
	{
		Font fnt = Font.GetFont("SmallFont");
		if (!fnt)
		{
			return;
		}
		double sx = Screen.GetWidth() / double(VW);
		double sy = Screen.GetHeight() / double(VH);

		if (playerDown)
		{
			DimBox(220, 326, 840, 44, 0x000000, 0.78, sx, sy);
			DrawHudTextCentered(fnt, Font.CR_RED, 640, 340, "SQUAD WIPED  -  PRESS USE (E/SPACE) TO RESTART OR ESC FOR MENU");
		}
		if (!hudOn)
		{
			return;
		}

		// Top-center mission banner (sits cleanly between left squad panel and right tracker).
		DimBox(424, 16, 588, 66, 0x000000, 0.72, sx, sy);
		DimBox(424, 16, 588, 2, 0xC8A020, 0.95, sx, sy);
		DrawHudTextCentered(fnt, Font.CR_GOLD, 718, 24, objectiveText);
		if (objectiveHint)
		{
			DrawHudTextCentered(fnt, Font.CR_YELLOW, 718, 43, objectiveHint);
		}
		if (compassText)
		{
			DrawHudTextCentered(fnt, Font.CR_GOLD, 718, 61, compassText);
		}

		// Top-left squad panel.
		int panelH = 54 + squadCount * 24;
		DimBox(16, 16, 392, panelH, 0x000000, 0.70, sx, sy);
		DrawHudText(fnt, Font.CR_GREEN, 26, 24, "SQUAD: "..orderText);
		DrawHudText(fnt, Font.CR_DARKGREEN, 26, 42, "[G] Follow  [H] Hold  [J] Regroup");
		for (int i = 0; i < squadCount; i++)
		{
			int rowY = 66 + i * 24;
			DrawHudText(fnt, squadColors[i], 26, rowY, squadLines[i]);
			int barX = 296;
			int barY = rowY + 3;
			int barW = 98;
			DimBox(barX, barY, barW, 10, 0x1A1A1A, 0.90, sx, sy);
			int fill = squadHealth[i];
			if (fill < 0) fill = 0;
			if (fill > 100) fill = 100;
			int fillW = (barW * fill) / 100;
			int barColor = 0x33CC55;
			if (fill <= 40) barColor = 0xCC3333;
			else if (fill <= 70) barColor = 0xD4B03A;
			if (fillW > 0)
			{
				DimBox(barX, barY, fillW, 10, barColor, 0.95, sx, sy);
			}
		}

		if (havePlayer)
		{
			DrawTracker(sx, sy, fnt);
			DrawPlayerVitals(sx, sy, fnt);
		}

		if (feedCount > 0)
		{
			int boxH = 16 + feedCount * 20;
			int boxY = VH - boxH - 18;
			DimBox(16, boxY, 720, boxH, 0x000000, 0.70, sx, sy);
			int fy = boxY + 8;
			for (int i = feedCount - 1; i >= 0; i--)
			{
				DrawHudText(fnt, feedColors[i], 26, fy, feedLines[i]);
				fy += 20;
			}
		}
	}

	ui void DrawScaledText(Font fnt, int color, int vx, int vy, string text, double sx, double sy)
	{
		Screen.DrawText(fnt, color, int(vx * sx), int(vy * sy), text,
			DTA_ScaleX, sx * 1.35, DTA_ScaleY, sy * 1.35);
	}

	ui void DrawPlayerVitals(double sx, double sy, Font fnt)
	{
		int bx = 876;
		int by = 532;
		int bw = 388;
		int bh = 172;
		// Solid dark frame + bright top accent border
		DimBox(bx, by, bw, bh, 0x05080D, 0.88, sx, sy);
		DimBox(bx, by, bw, 3, 0x44CCFF, 0.98, sx, sy);
		DimBox(bx, by + bh - 2, bw, 2, 0x224455, 0.90, sx, sy);

		// HP row + thick bar
		int hpPct = (playerHealth * 100) / max(1, playerMaxHealth);
		int hpClamp = clamp(hpPct, 0, 100);
		int hpColor = 0x33DD66;
		int hpTint = Font.CR_GREEN;
		if (hpClamp <= 35) { hpColor = 0xEE3333; hpTint = Font.CR_RED; }
		else if (hpClamp <= 65) { hpColor = 0xF0C040; hpTint = Font.CR_GOLD; }

		DrawScaledText(fnt, hpTint, bx + 14, by + 14, String.Format("HP  %d / %d", playerHealth, playerMaxHealth), sx, sy);
		int barX = bx + 196;
		int barW = 176;
		DimBox(barX, by + 16, barW, 18, 0x182028, 0.95, sx, sy);
		int hpW = (barW * hpClamp) / 100;
		if (hpW > 0) DimBox(barX, by + 16, hpW, 18, hpColor, 0.98, sx, sy);

		// Armor row + thick bar
		int armClamp = clamp(playerArmor, 0, 200);
		DrawScaledText(fnt, Font.CR_LIGHTBLUE, bx + 14, by + 48, String.Format("ARMOR  %d", playerArmor), sx, sy);
		DimBox(barX, by + 50, barW, 18, 0x182028, 0.95, sx, sy);
		int armW = (barW * armClamp) / 200;
		if (armW > 0) DimBox(barX, by + 50, armW, 18, 0x33AAFF, 0.98, sx, sy);

		// Divider
		DimBox(bx + 14, by + 82, bw - 28, 1, 0x335566, 0.70, sx, sy);

		// Weapon + Mag / INF readout
		string wLine = playerWeapon;
		if (wLine.Length() > 16) wLine = wLine.Left(16);
		DrawScaledText(fnt, Font.CR_GOLD, bx + 14, by + 94, wLine, sx, sy);

		string ammoLine = "MELEE";
		int ammoTint = Font.CR_WHITE;
		if (playerAmmo1 >= 0 && playerMagMax > 0)
		{
			ammoLine = String.Format("MAG %d/%d  INF", playerAmmo1, playerMagMax);
			if (playerAmmo1 <= playerMagMax / 4) ammoTint = Font.CR_RED;
			else ammoTint = Font.CR_YELLOW;
		}
		else if (playerAmmo1 >= 0)
		{
			ammoLine = String.Format("AMMO %d  INF", playerAmmo1);
			ammoTint = Font.CR_YELLOW;
		}
		DrawScaledText(fnt, ammoTint, bx + 196, by + 94, ammoLine, sx, sy);

		// Medicae Stimm row
		int stimmTint = playerStimms > 0 ? Font.CR_GREEN : Font.CR_DARKGRAY;
		DrawScaledText(fnt, stimmTint, bx + 14, by + 132, String.Format("[K] MEDICAE STIMM  x%d", playerStimms), sx, sy);
	}
	ui void DrawTracker(double sx, double sy, Font fnt)
	{
		int radar = 82;
		int cx = 1156;
		int cy = 114;
		int left = cx - radar - 12;
		int top = cy - radar - 12;
		int width = radar * 2 + 24;
		int height = radar * 2 + 52;
		DimBox(left, top, width, height, 0x031003, 0.80, sx, sy);
		DimBox(left, top, width, 2, 0x33FF66, 0.95, sx, sy);
		DimBox(left, top + radar * 2 + 22, width, 2, 0x33FF66, 0.95, sx, sy);
		DimBox(left, top, 2, radar * 2 + 24, 0x33FF66, 0.95, sx, sy);
		DimBox(left + width - 2, top, 2, radar * 2 + 24, 0x33FF66, 0.95, sx, sy);

		DrawRing(cx, cy, radar / 2, 0x1E7A33, sx, sy);
		DrawRing(cx, cy, radar, 0x2FBF55, sx, sy);
		DrawNativeLine(cx - radar, cy, cx + radar, cy, 0x1A5528, sx, sy);
		DrawNativeLine(cx, cy - radar, cx, cy + radar, 0x1A5528, sx, sy);
		DrawNativeLine(cx, cy, cx - int(radar * 0.70), cy - int(radar * 0.70), 0x2A8840, sx, sy);
		DrawNativeLine(cx, cy, cx + int(radar * 0.70), cy - int(radar * 0.70), 0x2A8840, sx, sy);

		DimBox(cx - 3, cy - 7, 7, 11, 0x66EEFF, 0.95, sx, sy);
		DimBox(cx - 2, cy - 11, 5, 5, 0xFFFFFF, 0.95, sx, sy);

		for (int b = 0; b < blipCount; b++)
		{
			DrawBlip(blipX[b], blipY[b], cx, cy, radar, blipColor[b], blipKind[b], sx, sy);
		}

		DrawHudTextCentered(fnt, Font.CR_GREEN, cx, cy + radar + 18, trackerReadout);
	}

	ui void DrawRing(int cx, int cy, int radius, int color, double sx, double sy)
	{
		int prevX = cx + radius;
		int prevY = cy;
		for (int a = 12; a <= 360; a += 12)
		{
			int nx = cx + int(cos(a) * radius);
			int ny = cy - int(sin(a) * radius);
			DrawNativeLine(prevX, prevY, nx, ny, color, sx, sy);
			prevX = nx;
			prevY = ny;
		}
	}

	ui void DrawNativeLine(int x1, int y1, int x2, int y2, int color, double sx, double sy)
	{
		Screen.DrawLine(int(x1 * sx), int(y1 * sy), int(x2 * sx), int(y2 * sy), color, 220);
	}

	ui void DrawBlip(double destX, double destY, int cx, int cy, int radar, int tint, int kind, double sx, double sy)
	{
		double dx = destX - playerX;
		double dy = destY - playerY;
		double dist = sqrt(dx * dx + dy * dy);
		bool clamped = false;
		if (dist > RADAR_RANGE)
		{
			dist = RADAR_RANGE;
			clamped = true;
		}
		double worldAng = atan2(dy, dx);
		// Doom angles increase counter-clockwise. deltaangle > 0 is to the player's left.
		double rel = Actor.deltaangle(playerAngle, worldAng);
		double plot = radar / RADAR_RANGE;
		int bx = cx - int(sin(rel) * dist * plot);
		int by = cy - int(cos(rel) * dist * plot);
		int size = 8;
		if (kind == 1 && dist < 256) size = 10;
		if (kind == 2)
		{
			size = 10;
			if (clamped || dist >= RADAR_RANGE - 1)
			{
				double edge = radar - 5;
				bx = cx - int(sin(rel) * edge);
				by = cy - int(cos(rel) * edge);
			}
		}
		DimBox(bx - size / 2, by - size / 2, size, size, tint, 0.95, sx, sy);
		if (kind == 2)
		{
			DimBox(bx - 2, by - size / 2 - 2, 4, size + 4, 0xFFE58A, 0.90, sx, sy);
		}
	}
}
