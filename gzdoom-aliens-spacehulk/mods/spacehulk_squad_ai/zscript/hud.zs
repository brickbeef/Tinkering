class SpaceHulkHudHandler : EventHandler
{
	const SCAN_INTERVAL = 6;
	const RADAR_RANGE = 1024.0;
	const UNIT_METERS = 32.0;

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

	override void WorldLoaded(WorldEvent e)
	{
		hudOn = true;
		playerDown = false;
		orderText = "FOLLOW";
		objectiveText = "MISSION: STANDBY";
		objectiveHint = "";
		compassText = "";
		trackerReadout = "MOTION TRACKER  |  CLEAR";
		squadCount = 0;
		feedCount = 0;
		blipCount = 0;
		havePlayer = false;
		lastScanTic = -1000;
		nearestHostile = -1;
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
			int pulse = 180 + int(70 * abs(sin(level.time * 8 + dist)));
			if (pulse > 255) pulse = 255;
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
			trackerReadout = "TRACKER  |  CLEAR";
		}
		else
		{
			trackerReadout = String.Format("TRACKER  |  NEAREST: %dm", int(nearestHostile / UNIT_METERS + 0.5));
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
		double worldAng = atan2(dest.y - player.pos.y, dest.x - player.pos.x) * (180.0 / 3.14159265);
		double rel = Actor.deltaangle(player.angle, worldAng);
		if (abs(rel) <= 25) return String.Format("FOLLOW GOLD MARKER   ^   %dm AHEAD", meters);
		if (abs(rel) >= 140) return String.Format("TURN AROUND   v   %dm", meters);
		if (rel > 0) return String.Format("TURN LEFT   <   %dm", meters);
		return String.Format("TURN RIGHT   >   %dm", meters);
	}

	ui double HudScale(out int ox, out int oy)
	{
		int sw = Screen.GetWidth();
		int sh = Screen.GetHeight();
		double scaleX = sw / 640.0;
		double scaleY = sh / 360.0;
		double scale = scaleX;
		if (scaleY < scale) scale = scaleY;
		ox = int((sw - 640.0 * scale) * 0.5);
		oy = int((sh - 360.0 * scale) * 0.5);
		return scale;
	}

	ui void DimBox(int vx, int vy, int vw, int vh, int color, double alpha, double scale, int ox, int oy)
	{
		Screen.Dim(color, alpha, ox + int(vx * scale), oy + int(vy * scale), int(vw * scale), int(vh * scale));
	}

	ui void DrawHudText(Font fnt, int color, int vx, int vy, string text)
	{
		Screen.DrawText(fnt, color, vx, vy, text, DTA_VirtualWidth, 640, DTA_VirtualHeight, 360, DTA_KeepRatio, true);
	}

	override void RenderOverlay(RenderEvent e)
	{
		Font fnt = Font.GetFont("SmallFont");
		Font big = Font.GetFont("BigFont");
		if (!big) big = fnt;
		int ox;
		int oy;
		double scale = HudScale(ox, oy);

		if (playerDown && fnt)
		{
			DimBox(70, 168, 500, 28, 0x000000, 0.72, scale, ox, oy);
			DrawHudText(fnt, Font.CR_RED, 86, 176, "TERMINATOR DOWN  -  PRESS USE (E/SPACE) TO RESTART OR ESC FOR MENU");
		}
		if (!hudOn || !fnt)
		{
			return;
		}

		DimBox(118, 6, 404, 36, 0x000000, 0.70, scale, ox, oy);
		DimBox(118, 6, 404, 1, 0xC8A020, 0.95, scale, ox, oy);
		int titleW = big.StringWidth(objectiveText);
		Screen.DrawText(big, Font.CR_GOLD, 320 - titleW / 2, 8, objectiveText, DTA_VirtualWidth, 640, DTA_VirtualHeight, 360, DTA_KeepRatio, true);
		if (objectiveHint)
		{
			int hw = fnt.StringWidth(objectiveHint);
			DrawHudText(fnt, Font.CR_YELLOW, 320 - hw / 2, 22, objectiveHint);
		}
		if (compassText)
		{
			int cw = fnt.StringWidth(compassText);
			DrawHudText(fnt, Font.CR_GOLD, 320 - cw / 2, 32, compassText);
		}

		DimBox(6, 6, 248, 28 + squadCount * 16, 0x000000, 0.68, scale, ox, oy);
		DrawHudText(fnt, Font.CR_GREEN, 10, 10, "SQUAD: "..orderText);
		DrawHudText(fnt, Font.CR_DARKGREEN, 10, 20, "[G] Follow  [H] Hold  [J] Regroup");
		for (int i = 0; i < squadCount; i++)
		{
			int rowY = 34 + i * 16;
			DrawHudText(fnt, squadColors[i], 10, rowY, squadLines[i]);
			int barX = 150;
			int barY = rowY + 2;
			DimBox(barX, barY, 76, 7, 0x1A1A1A, 0.90, scale, ox, oy);
			int fill = squadHealth[i];
			if (fill < 0) fill = 0;
			if (fill > 100) fill = 100;
			int fillW = (76 * fill) / 100;
			int barColor = 0x33CC55;
			if (fill <= 40) barColor = 0xCC3333;
			else if (fill <= 70) barColor = 0xD4B03A;
			if (fillW > 0)
			{
				DimBox(barX, barY, fillW, 7, barColor, 0.95, scale, ox, oy);
			}
		}

		if (havePlayer)
		{
			DrawTracker(scale, ox, oy, fnt);
		}

		if (feedCount > 0)
		{
			DimBox(6, 292, 280, 12 + feedCount * 12, 0x000000, 0.68, scale, ox, oy);
			int fy = 296;
			for (int i = feedCount - 1; i >= 0; i--)
			{
				DrawHudText(fnt, feedColors[i], 10, fy, feedLines[i]);
				fy += 12;
			}
		}
	}

	ui void DrawTracker(double scale, int ox, int oy, Font fnt)
	{
		int radar = 48;
		int cx = 640 - radar - 18;
		int cy = 16 + radar;
		DimBox(cx - radar - 6, cy - radar - 6, radar * 2 + 12, radar * 2 + 30, 0x031003, 0.78, scale, ox, oy);
		DimBox(cx - radar - 6, cy - radar - 6, radar * 2 + 12, 1, 0x33FF66, 0.95, scale, ox, oy);
		DimBox(cx - radar - 6, cy + radar + 5, radar * 2 + 12, 1, 0x33FF66, 0.95, scale, ox, oy);
		DimBox(cx - radar - 6, cy - radar - 6, 1, radar * 2 + 12, 0x33FF66, 0.95, scale, ox, oy);
		DimBox(cx + radar + 5, cy - radar - 6, 1, radar * 2 + 12, 0x33FF66, 0.95, scale, ox, oy);

		DrawRing(cx, cy, radar / 2, 0x1E7A33, scale, ox, oy);
		DrawRing(cx, cy, radar, 0x2FBF55, scale, ox, oy);
		DrawNativeLine(cx - radar, cy, cx + radar, cy, 0x1A5528, scale, ox, oy);
		DrawNativeLine(cx, cy - radar, cx, cy + radar, 0x1A5528, scale, ox, oy);
		DrawNativeLine(cx, cy, cx - int(radar * 0.70), cy - int(radar * 0.70), 0x2A8840, scale, ox, oy);
		DrawNativeLine(cx, cy, cx + int(radar * 0.70), cy - int(radar * 0.70), 0x2A8840, scale, ox, oy);

		DimBox(cx - 2, cy - 5, 5, 8, 0x66EEFF, 0.95, scale, ox, oy);
		DimBox(cx - 1, cy - 8, 3, 4, 0xFFFFFF, 0.95, scale, ox, oy);

		for (int b = 0; b < blipCount; b++)
		{
			DrawBlip(blipX[b], blipY[b], cx, cy, radar, blipColor[b], blipKind[b], scale, ox, oy);
		}

		DrawHudText(fnt, Font.CR_GREEN, cx - radar - 4, cy + radar + 8, trackerReadout);
	}

	ui void DrawRing(int cx, int cy, int radius, int color, double scale, int ox, int oy)
	{
		int prevX = cx + radius;
		int prevY = cy;
		for (int a = 12; a <= 360; a += 12)
		{
			int nx = cx + int(cos(a) * radius);
			int ny = cy - int(sin(a) * radius);
			DrawNativeLine(prevX, prevY, nx, ny, color, scale, ox, oy);
			prevX = nx;
			prevY = ny;
		}
	}

	ui void DrawNativeLine(int x1, int y1, int x2, int y2, int color, double scale, int ox, int oy)
	{
		Screen.DrawLine(ox + int(x1 * scale), oy + int(y1 * scale), ox + int(x2 * scale), oy + int(y2 * scale), color, 220);
	}

	ui void DrawBlip(double destX, double destY, int cx, int cy, int radar, int tint, int kind, double scale, int ox, int oy)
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
		double worldAng = atan2(dy, dx) * (180.0 / 3.14159265);
		// Doom angles increase counter-clockwise. deltaangle > 0 is to the player's left.
		double rel = Actor.deltaangle(playerAngle, worldAng);
		double plot = radar / RADAR_RANGE;
		int bx = cx - int(sin(rel) * dist * plot);
		int by = cy - int(cos(rel) * dist * plot);
		int size = 5;
		if (kind == 1 && dist < 256) size = 6;
		if (kind == 2)
		{
			size = 6;
			if (clamped || dist >= RADAR_RANGE - 1)
			{
				double edge = radar - 3;
				bx = cx - int(sin(rel) * edge);
				by = cy - int(cos(rel) * edge);
			}
		}
		DimBox(bx - size / 2, by - size / 2, size, size, tint, 0.95, scale, ox, oy);
		if (kind == 2)
		{
			DimBox(bx - 1, by - size / 2 - 1, 3, size + 2, 0xFFE58A, 0.90, scale, ox, oy);
		}
	}
}
