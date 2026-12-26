class SpaceHulkHudHandler : EventHandler
{
	bool hudOn;
	bool playerDown;
	string orderText;
	string objectiveText;
	string compassText;
	string squadLines[6];
	int squadColors[6];
	int squadCount;
	string feedLines[3];
	int feedColors[3];
	int feedCount;
	double blipX[32];
	double blipY[32];
	int blipColor[32];
	int blipCount;
	bool havePlayer;
	double playerX;
	double playerY;
	double playerAngle;

	override void WorldLoaded(WorldEvent e)
	{
		hudOn = true;
		playerDown = false;
		orderText = "FOLLOW";
		objectiveText = "NO OBJECTIVE";
		compassText = "";
		squadCount = 0;
		feedCount = 0;
		blipCount = 0;
		havePlayer = false;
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
		blipCount = 0;
		compassText = "";
		objectiveText = "NO OBJECTIVE";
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
				}
				else
				{
					int cap = rec.mate.SpawnHealth();
					if (cap <= 0) cap = 500;
					int pct = (rec.mate.health * 100) / cap;
					int tint = Font.CR_GREEN;
					if (pct <= 40) tint = Font.CR_RED;
					else if (pct <= 70) tint = Font.CR_GOLD;
					string bar = "";
					int fills = pct / 10;
					for (int b = 0; b < 10; b++)
					{
						if (b < fills) bar = bar.."|";
						else bar = bar..".";
					}
					squadLines[squadCount] = callsign.."  "..roleTag.."  "..bar;
					squadColors[squadCount] = tint;
					AddBlip(rec.mate.pos.x, rec.mate.pos.y, 0x33FF55);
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
			if (player && !playerDown && mission.haveObjective)
			{
				double dx = player.pos.x - mission.objectiveX;
				double dy = player.pos.y - mission.objectiveY;
				double dist = sqrt(dx * dx + dy * dy);
				Vector3 dest;
				dest.x = mission.objectiveX;
				dest.y = mission.objectiveY;
				dest.z = mission.objectiveZ;
				compassText = CompassArrow(player, dest).."  "..int(dist).." u";
				AddBlip(mission.objectiveX, mission.objectiveY, 0xFFD24A);
			}
		}

		if (player && !playerDown)
		{
			ThinkerIterator it = ThinkerIterator.Create("Actor");
			Actor mo;
			while (mo = Actor(it.Next()))
			{
				if (!mo || mo.bDestroyed || !mo.bIsMonster || mo.bFriendly || mo.health <= 0 || mo is "PlayerPawn")
				{
					continue;
				}
				if (player.Distance3D(mo) > 1024)
				{
					continue;
				}
				int tint = 0xFF4422;
				if ((level.time / 8) % 2 == 0)
				{
					tint = 0xFFAA33;
				}
				AddBlip(mo.pos.x, mo.pos.y, tint);
			}
		}
	}

	void AddBlip(double x, double y, int tint)
	{
		if (blipCount >= 32)
		{
			return;
		}
		blipX[blipCount] = x;
		blipY[blipCount] = y;
		blipColor[blipCount] = tint;
		blipCount++;
	}

	string CompassArrow(PlayerPawn player, Vector3 dest)
	{
		double worldAng = atan2(dest.y - player.pos.y, dest.x - player.pos.x) * (180.0 / 3.14159265);
		double rel = Actor.deltaangle(player.angle, worldAng);
		if (abs(rel) <= 25) return "^";
		if (abs(rel) >= 140) return "v";
		if (rel > 0) return "<";
		return ">";
	}

	override void RenderOverlay(RenderEvent e)
	{
		Font fnt = Font.GetFont("SmallFont");
		int sw = Screen.GetWidth();
		int sh = Screen.GetHeight();
		double scale = sh / 480.0;
		if (scale < 1.0) scale = 1.0;

		if (playerDown && fnt)
		{
			string msg = "TERMINATOR DOWN — PRESS USE (E/SPACE) TO RESTART OR ESC FOR MENU";
			int tw = fnt.StringWidth(msg);
			Screen.DrawText(fnt, Font.CR_RED, (sw - tw) / 2, sh / 2 + 28, msg, DTA_CleanNoMove, false);
		}
		if (!hudOn || !fnt)
		{
			return;
		}

		int bannerW = fnt.StringWidth(objectiveText);
		Screen.DrawText(fnt, Font.CR_GOLD, (sw - bannerW) / 2, int(10 * scale), objectiveText, DTA_CleanNoMove, false);
		if (compassText)
		{
			int cw = fnt.StringWidth(compassText);
			Screen.DrawText(fnt, Font.CR_YELLOW, (sw - cw) / 2, int(22 * scale), compassText, DTA_CleanNoMove, false);
		}

		int x = int(10 * scale);
		int y = int(10 * scale);
		Screen.DrawText(fnt, Font.CR_GREEN, x, y, "SQUAD  "..orderText.."   G/H/J", DTA_CleanNoMove, false);
		y += int(12 * scale);
		for (int i = 0; i < squadCount; i++)
		{
			Screen.DrawText(fnt, squadColors[i], x, y, squadLines[i], DTA_CleanNoMove, false);
			y += int(10 * scale);
		}

		if (havePlayer)
		{
			int radar = int(54 * scale);
			int cx = sw - radar - int(16 * scale);
			int cy = int(16 * scale) + radar;
			Screen.DrawLine(cx - radar, cy, cx + radar, cy, 0x224422, 160);
			Screen.DrawLine(cx, cy - radar, cx, cy + radar, 0x224422, 160);
			Screen.DrawText(fnt, Font.CR_DARKGREEN, cx - int(18 * scale), cy + radar + 2, "TRACK", DTA_CleanNoMove, false);
			for (int b = 0; b < blipCount; b++)
			{
				DrawBlip(blipX[b], blipY[b], cx, cy, radar, blipColor[b]);
			}
		}

		int fy = sh - int(48 * scale);
		for (int i = feedCount - 1; i >= 0; i--)
		{
			Screen.DrawText(fnt, feedColors[i], int(10 * scale), fy, feedLines[i], DTA_CleanNoMove, false);
			fy += int(10 * scale);
		}
	}

	ui void DrawBlip(double destX, double destY, int cx, int cy, int radar, int tint)
	{
		double dx = destX - playerX;
		double dy = destY - playerY;
		double dist = sqrt(dx * dx + dy * dy);
		if (dist > 1024)
		{
			dist = 1024;
		}
		double worldAng = atan2(dy, dx) * (180.0 / 3.14159265);
		double rel = worldAng - playerAngle;
		double scale = radar / 1024.0;
		int bx = cx + int(cos(rel) * dist * scale);
		int by = cy - int(sin(rel) * dist * scale);
		Screen.DrawLine(bx - 1, by, bx + 1, by, tint, 220);
		Screen.DrawLine(bx, by - 1, bx, by + 1, tint, 220);
	}
}
