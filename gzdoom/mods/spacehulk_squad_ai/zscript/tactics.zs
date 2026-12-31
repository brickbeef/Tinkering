// Deep Tactical Roles, Context-Command Execution, True Suppression & Active Apothecary Healing.
// Runs as its own event handler alongside SpaceHulkSquadHandler and SpaceHulkCommandHandler.

class SpaceHulkTacticMate : Object
{
	Actor mate;
	int strafeDir;
	int nextStrafeFlipTic;
	int nextHealTic;
	bool holdAnchored;   // settled in firing stance on a Hold slot
	bool formSettled;    // settled in follow formation slot
	bool assaultSet;     // planted at assault engagement range
	double formAngle;    // stable formation heading (lags player turning)
	bool formAngleInit;
	int lastOrderMode;
	bool stanceLocked;   // bStandStill held while planted so ChaseSmooth cannot pace
}

class SpaceHulkTacticFoe : Object
{
	Actor foe;
	double flankBias;     // -1 left / +1 right, stable per actor so packs fan out
	int weavePhaseTic;
	int lungeUntil;
	int lungeReadyTic;
	double baseSpeed;
	bool lunging;
	double suppression;
	int suppressedUntil;
}

class SpaceHulkTacticsHandler : EventHandler
{
	Array<SpaceHulkTacticMate> mates;
	Array<SpaceHulkTacticFoe> foes;
	int dbgTic;
	int nextAutoStimmTic;

	override void WorldLoaded(WorldEvent e)
	{
		mates.Clear();
		foes.Clear();
		dbgTic = 0;
		nextAutoStimmTic = 0;
	}

	SpaceHulkSquadHandler Squad()
	{
		return SpaceHulkSquadHandler(EventHandler.Find("SpaceHulkSquadHandler"));
	}

	SpaceHulkCommandHandler Commands()
	{
		return SpaceHulkCommandHandler(EventHandler.Find("SpaceHulkCommandHandler"));
	}

	PlayerPawn LivePlayer()
	{
		PlayerPawn p = players[0].mo;
		if (!p || p.bDestroyed || p.health <= 0) return null;
		if (players[0].playerstate == PST_DEAD) return null;
		return p;
	}

	SpaceHulkTacticMate MateState(Actor m)
	{
		for (int i = 0; i < mates.Size(); i++)
		{
			if (mates[i] && mates[i].mate == m) return mates[i];
		}
		SpaceHulkTacticMate st = new("SpaceHulkTacticMate");
		st.mate = m;
		st.strafeDir = random(0, 1) == 0 ? -1 : 1;
		st.nextStrafeFlipTic = level.time + random(50, 110);
		st.nextHealTic = level.time + 70;
		mates.Push(st);
		return st;
	}

	SpaceHulkTacticFoe FoeState(Actor f)
	{
		for (int i = 0; i < foes.Size(); i++)
		{
			if (foes[i] && foes[i].foe == f) return foes[i];
		}
		SpaceHulkTacticFoe st = new("SpaceHulkTacticFoe");
		st.foe = f;
		st.flankBias = random(0, 1) == 0 ? -1.0 : 1.0;
		st.weavePhaseTic = level.time + random(0, 40);
		st.baseSpeed = f.Speed;
		st.suppression = 0.0;
		st.suppressedUntil = 0;
		foes.Push(st);
		return st;
	}

	bool AddGenestealerSuppression(Actor f, double amt)
	{
		if (!f || f.bDestroyed || f.health <= 0) return false;
		SpaceHulkTacticFoe st = FoeState(f);
		bool wasPinned = (st.suppressedUntil > level.time || st.suppression >= 100.0);
		st.suppression = clamp(st.suppression + amt, 0.0, 150.0);
		if (st.suppression >= 100.0)
		{
			st.suppressedUntil = max(st.suppressedUntil, level.time + 65);
			st.lunging = false;
			if (st.baseSpeed > 0.0) f.Speed = max(3.5, st.baseSpeed * 0.62);
		}
		return (!wasPinned && st.suppressedUntil > level.time);
	}

	void ClearSuppressionInRadius(Vector3 origin, double radius)
	{
		for (int i = 0; i < foes.Size(); i++)
		{
			SpaceHulkTacticFoe st = foes[i];
			if (!st || !st.foe || st.foe.bDestroyed) continue;
			if ((st.foe.pos.xy - origin.xy).Length() <= radius)
			{
				st.suppression = 0.0;
				st.suppressedUntil = 0;
				if (st.baseSpeed > 0.0) st.foe.Speed = st.baseSpeed;
			}
		}
	}

	override void WorldTick()
	{
		SpaceHulkSquadHandler sq = Squad();
		PlayerPawn player = LivePlayer();
		if (!sq || !player) return;

		// Enhanced Narthecium perk: automatic emergency stimm when player drops below 35% HP
		if (SH_PerkHelper.GetPerk() == 4 && level.time >= nextAutoStimmTic)
		{
			int maxHp = max(100, player.SpawnHealth());
			if (player.health > 0 && player.health * 100 < maxHp * 35)
			{
				nextAutoStimmTic = level.time + 35 * 28;
				player.health = min(maxHp, player.health + 30);
				Actor.Spawn("SH_NartheciumPulse", player.pos, ALLOW_REPLACE);
				sq.BarkCategory(sq.CAT_REGEN, "[Narthecium] Auto-stimm injected (+30 HP).");
			}
		}

		// Squadmates
		Array<Actor> live;
		for (int i = 0; i < sq.tracked.Size(); i++)
		{
			if (sq.tracked[i] && sq.tracked[i].mate && sq.tracked[i].mate.health > 0)
			{
				live.Push(sq.tracked[i].mate);
			}
		}
		// Collect living Imperial Guard allies alongside Astartes/Terminators for unified anti-bunching & tactics
		Array<Actor> guards;
		ThinkerIterator git = ThinkerIterator.Create("SH_ImperialGuard");
		Actor gmo;
		while (gmo = Actor(git.Next()))
		{
			if (gmo && !gmo.bDestroyed && gmo.health > 0) guards.Push(gmo);
		}

		Array<Actor> allAllies;
		for (int i = 0; i < live.Size(); i++) allAllies.Push(live[i]);
		for (int i = 0; i < guards.Size(); i++) allAllies.Push(guards[i]);

		int stance = GetSquadStance();
		for (int i = 0; i < live.Size(); i++)
		{
			ApplyAllySeparation(live[i], allAllies, player);
			UpdateSquadTactics(sq, live[i], i, player, stance);
			UpdateSquadFacing(sq, live[i], player);
		}
		for (int i = 0; i < guards.Size(); i++)
		{
			ApplyAllySeparation(guards[i], allAllies, player);
			UpdateGuardTactics(sq, guards[i], i, player, stance);
		}

		// Enemy AI maneuver + faction-distinct tactics
		CVar cv = CVar.FindCVar("sh_enemy_ai");
		if (!cv || cv.GetBool())
		{
			bool factionTick = ((level.time % 8) == 0);
			Array<Actor> orkLeaders;
			Array<Actor> stealers;
			if (factionTick)
			{
				ThinkerIterator lit = ThinkerIterator.Create("Actor");
				Actor lmo;
				while (lmo = Actor(lit.Next()))
				{
					if (!lmo || lmo.bDestroyed || !lmo.bIsMonster || lmo.bFriendly || lmo.health <= 0) continue;
					if (lmo is "SH_OrkNob" || lmo is "SH_OrkWarboss") orkLeaders.Push(lmo);
					else if (lmo is "GenestealerBase") stealers.Push(lmo);
				}
			}

			ThinkerIterator it = ThinkerIterator.Create("Actor");
			Actor mo;
			while (mo = Actor(it.Next()))
			{
				if (!mo || mo.bDestroyed || !mo.bIsMonster || mo.bFriendly || mo.health <= 0) continue;
				if (mo is "PlayerPawn") continue;
				if (mo is "GenestealerBase")
				{
					UpdateEnemyManeuver(sq, mo, player);
					if (factionTick)
					{
						UpdateStealerPackFlank(sq, mo, stealers);
						UnstickCornerQueue(sq, mo);
					}
				}
				else if (factionTick)
				{
					if (mo is "SH_TraitorMarine") UpdateTraitorStrafe(sq, mo);
					else if (mo is "SH_OrkBoy") { UpdateOrkWaaagh(sq, mo, orkLeaders); UnstickCornerQueue(sq, mo); }
					else if (mo is "SH_OrkNob" || mo is "SH_CultAcolyte" || mo is "SH_CultNeophyte") UnstickCornerQueue(sq, mo);
					else if (mo is "SH_CultMagus") UpdateMagusScreen(sq, mo, player);
				}
			}
		}

		if (level.time - dbgTic >= 350)
		{
			dbgTic = level.time;
			Console.Printf("[Tactics] t=%d squad=%d tracked-states=%d foe-states=%d perk=%d",
				level.time, live.Size(), mates.Size(), foes.Size(), SH_PerkHelper.GetPerk());
		}
	}

	Vector2 FormationPoint(int slot, PlayerPawn player, string role = "")
	{
		double side;
		double fwd;
		if (role == "apothecary")
		{
			side = (slot % 2 == 0) ? -42.0 : 42.0;
			fwd = -90.0;
		}
		else
		{
			int s = slot % 3;
			if (s == 0) { side = -88.0; fwd = 20.0; }
			else if (s == 1) { side = 88.0; fwd = 20.0; }
			else { side = 0.0; fwd = -100.0; }
			if (slot >= 3)
			{
				side *= 1.3;
				fwd -= 45.0;
			}
		}
		double rad = player.angle; // degrees
		double fx = cos(rad);
		double fy = sin(rad);
		double rx = fy;
		double ry = -fx;
		return player.pos.xy + (fx * fwd + rx * side, fy * fwd + ry * side);
	}

	Vector3 HoldAnchorFor(SpaceHulkSquadHandler sq, Actor mate)
	{
		for (int i = 0; i < sq.tracked.Size(); i++)
		{
			if (sq.tracked[i] && sq.tracked[i].mate == mate) return sq.tracked[i].holdPos;
		}
		return mate.pos;
	}

	// Formation slots follow a heading that lags the player's turning, so looking
	// around does not swing every brother's slot around the player.
	Vector2 StableFormationPoint(int slot, PlayerPawn player, SpaceHulkTacticMate rec, string role = "")
	{
		if (!rec.formAngleInit)
		{
			rec.formAngle = player.angle;
			rec.formAngleInit = true;
		}
		bool moving = player.vel.xy.Length() > 1.0;
		double diff = Actor.deltaangle(rec.formAngle, player.angle);
		if (moving || abs(diff) > 100.0)
		{
			rec.formAngle = rec.formAngle + diff * 0.06;
		}
		double side;
		double fwd;
		if (role == "apothecary")
		{
			side = (slot % 2 == 0) ? -42.0 : 42.0;
			fwd = -90.0;
		}
		else
		{
			int s = slot % 3;
			if (s == 0) { side = -88.0; fwd = 20.0; }
			else if (s == 1) { side = 88.0; fwd = 20.0; }
			else { side = 0.0; fwd = -100.0; }
			if (slot >= 3)
			{
				side *= 1.3;
				fwd -= 45.0;
			}
		}
		double rad = rec.formAngle;
		double fx = cos(rad);
		double fy = sin(rad);
		double rx = fy;
		double ry = -fx;
		return player.pos.xy + (fx * fwd + rx * side, fy * fwd + ry * side);
	}

	Vector2 HoldSlotPoint(int slot, Vector3 anchor, string role)
	{
		double ring = (role == "cannon" || role == "astartes_dev") ? 160.0 : 110.0;
		double ang = slot * 58.0; // degrees
		return anchor.xy + (cos(ang) * ring, sin(ang) * ring);
	}

	bool StepToward(Actor mo, Vector2 dest, double step)
	{
		Vector2 d = dest - mo.pos.xy;
		double len = d.Length();
		if (len < 1.0) return false;
		if (step > len) step = len;
		Vector2 np = mo.pos.xy + d * (step / len);
		if (mo.TryMove(np, true)) return true;
		double ang = atan2(d.y, d.x);
		for (int k = 0; k < 2; k++)
		{
			double a = ang + (k == 0 ? 60.0 : -60.0);
			if (mo.TryMove(mo.pos.xy + (cos(a) * step, sin(a) * step), true)) return true;
		}
		return false;
	}

	void StrafeStep(Actor mo, Actor around, int dir, double step)
	{
		double ang = mo.AngleTo(around) + 90.0 * dir;
		if (!mo.TryMove(mo.pos.xy + (cos(ang) * step, sin(ang) * step), true))
		{
			ang -= 180.0 * dir;
			mo.TryMove(mo.pos.xy + (cos(ang) * step, sin(ang) * step), true);
		}
	}

	bool TeammateInLine(SpaceHulkSquadHandler sq, Actor mate, PlayerPawn player)
	{
		if (!mate.target) return false;
		double dt = mate.Distance2D(mate.target);
		for (int i = 0; i < sq.tracked.Size(); i++)
		{
			Actor other = sq.tracked[i] ? sq.tracked[i].mate : null;
			if (!other || other == mate || other.health <= 0) continue;
			double d = mate.Distance2D(other);
			if (d > dt || d > 220.0) continue;
			double delta = abs(Actor.DeltaAngle(mate.AngleTo(mate.target), mate.AngleTo(other)));
			if (delta < 14.0) return true;
		}
		double dp = mate.Distance2D(player);
		if (dp < dt && dp < 640.0)
		{
			double cone = (dp < 160.0) ? 24.0 : 14.0;
			double da = abs(Actor.DeltaAngle(mate.AngleTo(mate.target), mate.AngleTo(player)));
			if (da < cone) return true;
		}
		return false;
	}

	Actor FindInjuredAlly(SpaceHulkSquadHandler sq, Actor mate, PlayerPawn player, double maxDistFromPlayer = 260.0)
	{
		Actor best = null;
		double bestFrac = 0.72;
		int cap = player.SpawnHealth();
		if (cap <= 0) cap = 100;
		double pf = double(player.health) / double(cap);
		if (pf < 0.68 && pf < bestFrac) { bestFrac = pf; best = player; }
		for (int i = 0; i < sq.tracked.Size(); i++)
		{
			Actor other = sq.tracked[i] ? sq.tracked[i].mate : null;
			if (!other || other == mate || other.health <= 0) continue;
			if (maxDistFromPlayer > 0.0 && other.Distance2D(player) > maxDistFromPlayer) continue;
			int c = other.SpawnHealth();
			if (c <= 0) c = 100;
			double f = double(other.health) / double(c);
			if (f < bestFrac) { bestFrac = f; best = other; }
		}
		return best;
	}

	Actor FindSuppressedCultist(Actor mate, double maxDist)
	{
		Actor best = null;
		double bestD = maxDist;
		ThinkerIterator it = ThinkerIterator.Create("SH_CultBase");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			SH_CultBase cb = SH_CultBase(mo);
			if (!cb || cb.bDestroyed || cb.health <= 0 || !cb.IsSuppressed()) continue;
			double d = mate.Distance2D(cb);
			if (d < bestD && mate.CheckSight(cb))
			{
				bestD = d;
				best = cb;
			}
		}
		return best;
	}

	Actor FindPriorityHeavyTarget(Actor mate, double maxDist)
	{
		Actor best = null;
		int bestScore = -1;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!mo || mo.bDestroyed || !mo.bIsMonster || mo.bFriendly || mo.health <= 0) continue;
			if (mo is "PlayerPawn") continue;
			double d = mate.Distance2D(mo);
			if (d > maxDist || !mate.CheckSight(mo)) continue;
			int sc = 10;
			if (mo is "SH_ApexBossBase") sc = 100;
			else if (mo is "SH_CultMagus") sc = 75;
			else if (mo is "SH_CultNeophyte") sc = 45;
			if (sc > bestScore)
			{
				bestScore = sc;
				best = mo;
			}
		}
		return best;
	}

	string RoleOf(SpaceHulkSquadHandler sq, Actor mate)
	{
		for (int i = 0; i < sq.tracked.Size(); i++)
		{
			if (sq.tracked[i] && sq.tracked[i].mate == mate) return sq.tracked[i].role;
		}
		return "";
	}

	double SquadLeashFor(string role, int stance)
	{
		if (role == "apothecary")
		{
			if (stance == 1) return 220.0;
			if (stance == 2) return 145.0;
			return 175.0;
		}
		if (role == "hammer" || role == "claws" || role == "astartes_assault")
		{
			if (stance == 1) return 340.0;
			if (stance == 2) return 190.0;
			return 260.0;
		}
		if (stance == 1) return 340.0;
		if (stance == 2) return 200.0;
		return 260.0;
	}

	void TickApothecaryHeal(SpaceHulkSquadHandler sq, Actor mate, SpaceHulkTacticMate rec, PlayerPawn player)
	{
		int stance = GetSquadStance();
		double apothLeash = SquadLeashFor("apothecary", stance);
		// Only treat allies inside the squad perimeter so the medic never sprints out alone.
		Actor patient = FindInjuredAlly(sq, mate, player, apothLeash + 85.0);
		if (!patient) return;

		double d = mate.Distance2D(patient);
		double pd = patient.Distance2D(player);
		double md = mate.Distance2D(player);
		if (d > 200.0 && d < 360.0 && pd <= apothLeash + 60.0 && md <= apothLeash + 40.0)
		{
			SetStanceLock(mate, rec, false);
			StepDeliberate(mate, patient.pos.xy, 6.0);
			return;
		}
		if (d <= 220.0 && level.time >= rec.nextHealTic)
		{
			int cd = (SH_PerkHelper.GetPerk() == 4) ? 210 : 350; // 6s with Enhanced Narthecium, 10s standard
			rec.nextHealTic = level.time + cd;
			int maxHp = max(100, patient.SpawnHealth());
			int amt = (patient is "PlayerPawn") ? 35 : 65;
			patient.health = min(maxHp, patient.health + amt);
			Actor.Spawn("SH_NartheciumPulse", patient.pos, ALLOW_REPLACE);
			sq.BarkCategory(sq.CAT_REGEN, "[Apothecary] Narthecium applied, brother.");
		}
	}

	int GetSquadStance()
	{
		CVar cv = CVar.FindCVar("sh_squad_stance");
		return cv ? clamp(cv.GetInt(), 0, 2) : 0;
	}

	Actor PickPriorityHostile(Actor ally, double maxRange, PlayerPawn player = null, bool bodyguard = false)
	{
		if (!ally || ally.bDestroyed) return null;
		Actor best = null;
		int bestScore = -1;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!mo || mo.bDestroyed || !mo.bIsMonster || mo.bFriendly || mo.health <= 0) continue;
			if (mo is "PlayerPawn") continue;
			double d = ally.Distance2D(mo);
			if (d > maxRange || !ally.CheckSight(mo)) continue;

			int baseSc = 40;
			Name cn = mo.GetClassName();
			if (mo is "SH_ApexBossBase") baseSc = 120;
			else if (d < 240.0) baseSc = 95;
			else if (mo is "SH_TraitorMarine" || mo is "SH_OrkNob" || mo is "SH_CultMagus" || cn == 'SH_BroodNest' || cn == 'SpaceHulkBroodNest') baseSc = 75;

			if (player)
			{
				double dp = mo.Distance2D(player);
				if (dp < 260.0) baseSc += (bodyguard ? 35 : 18);
				else if (bodyguard && dp < 340.0) baseSc += 25;
				else if (dp > 620.0) baseSc -= 15;
			}
			int sc = baseSc + int(max(0.0, (maxRange - d) / 40.0));
			if (sc > bestScore)
			{
				bestScore = sc;
				best = mo;
			}
		}
		return best;
	}

	bool IsHoldAnchored(Actor ally)
	{
		for (int i = 0; i < mates.Size(); i++)
		{
			if (mates[i] && mates[i].mate == ally) return mates[i].holdAnchored;
		}
		return false;
	}

	void ApplyAllySeparation(Actor ally, Array<Actor> allies, PlayerPawn player)
	{
		if (!ally || ally.bDestroyed || ally.health <= 0) return;
		// Anchored Hold brothers keep their firing stance unless badly overlapped (< 44u handled in hold logic).
		if (IsHoldAnchored(ally)) return;
		Vector2 push = (0.0, 0.0);
		for (int i = 0; i < allies.Size(); i++)
		{
			Actor other = allies[i];
			if (!other || other == ally || other.bDestroyed || other.health <= 0) continue;
			Vector2 diff = ally.pos.xy - other.pos.xy;
			double d = diff.Length();
			if (d > 1.0 && d < 46.0)
			{
				push += (diff / d) * (0.55 * (46.0 - d) / 46.0 + 0.15);
			}
		}
		if (player && !player.bDestroyed && player.health > 0)
		{
			Vector2 dp = ally.pos.xy - player.pos.xy;
			double dpl = dp.Length();
			if (dpl > 1.0 && dpl < 46.0)
			{
				push += (dp / dpl) * (0.55 * (46.0 - dpl) / 46.0 + 0.15);
			}
		}
		double plen = push.Length();
		if (plen > 0.05)
		{
			if (plen > 1.1) push = push * (1.1 / plen);
			// Damped nudge: bleed existing sideways drift instead of stacking velocity.
			ally.vel.x = ally.vel.x * 0.85 + push.x;
			ally.vel.y = ally.vel.y * 0.85 + push.y;
		}
	}

	void UpdateGuardTactics(SpaceHulkSquadHandler sq, Actor g, int slot, PlayerPawn player, int stance)
	{
		if (!g || g.bDestroyed || g.health <= 0) return;
		SpaceHulkTacticMate rec = MateState(g);
		if (level.time >= rec.nextStrafeFlipTic)
		{
			rec.strafeDir = -rec.strafeDir;
			rec.nextStrafeFlipTic = level.time + random(50, 100);
		}
		if ((level.time % 14) == ((slot * 3 + 1) % 14))
		{
			double rng = (stance == 1) ? 1200.0 : (stance == 2 ? 850.0 : 1020.0);
			Actor pri = PickPriorityHostile(g, rng, player, stance == 2);
			if (pri) g.target = pri;
		}
		Actor tgt = g.target;
		if (tgt && !tgt.bDestroyed && tgt.health > 0 && tgt.bIsMonster && !tgt.bFriendly)
		{
			double d = g.Distance2D(tgt);
			if (d < 140.0 && g.CheckSight(tgt))
			{
				double backAng = tgt.AngleTo(g) + 28.0 * rec.strafeDir;
				StepToward(g, g.pos.xy + (cos(backAng) * 7.5, sin(backAng) * 7.5), 7.5);
			}
		}
		else if (stance == 2 && g.Distance2D(player) > 320.0 && g.Distance2D(player) < 950.0)
		{
			StepToward(g, player.pos.xy, 6.0);
		}
	}

	void UpdateStealerPackFlank(SpaceHulkSquadHandler sq, Actor foe, Array<Actor> stealers)
	{
		Actor tgt = foe.target;
		if (!tgt || tgt.bDestroyed || tgt.health <= 0 || !sq.IsSquadThreat(tgt)) return;
		double d = foe.Distance2D(tgt);
		if (d < 90.0 || d > 680.0) return;
		int packNear = 0;
		for (int i = 0; i < stealers.Size(); i++)
		{
			Actor o = stealers[i];
			if (!o || o == foe || o.bDestroyed || o.health <= 0) continue;
			if (foe.Distance2D(o) <= 300.0) { packNear++; break; }
		}
		if (packNear > 0)
		{
			SpaceHulkTacticFoe rec = FoeState(foe);
			double fang = foe.AngleTo(tgt) + 75.0 * rec.flankBias;
			foe.vel.x += cos(fang) * 2.2;
			foe.vel.y += sin(fang) * 2.2;
		}
	}

	// Break up enemy conga-lines around corners by physically sidestepping with TryMove
	// when a hostile lacks LOS to its target or is crowding another cornered enemy.
	void UnstickCornerQueue(SpaceHulkSquadHandler sq, Actor foe)
	{
		Actor tgt = foe.target;
		if (!tgt || tgt.bDestroyed || tgt.health <= 0 || !sq.IsSquadThreat(tgt)) return;
		double d = foe.Distance2D(tgt);
		if (d < 64.0 || d > 760.0) return;
		if (foe.CheckSight(tgt) && foe.vel.xy.Length() > 2.2) return;
		SpaceHulkTacticFoe rec = FoeState(foe);
		double ang = foe.AngleTo(tgt) + 65.0 * rec.flankBias;
		double step = (foe is "GenestealerBase") ? 11.0 : 8.5;
		Vector2 np = foe.pos.xy + (cos(ang) * step, sin(ang) * step);
		if (!foe.TryMove(np, true))
		{
			rec.flankBias = -rec.flankBias;
			double alt = foe.AngleTo(tgt) + 65.0 * rec.flankBias;
			foe.TryMove(foe.pos.xy + (cos(alt) * step, sin(alt) * step), true);
		}
	}

	void UpdateTraitorStrafe(SpaceHulkSquadHandler sq, Actor foe)
	{
		Actor tgt = foe.target;
		if (!tgt || tgt.bDestroyed || tgt.health <= 0 || !sq.IsSquadThreat(tgt)) return;
		double d = foe.Distance2D(tgt);
		if (d < 220.0 || d > 650.0 || !foe.CheckSight(tgt)) return;
		SpaceHulkTacticFoe rec = FoeState(foe);
		if (((level.time - rec.weavePhaseTic) % 72) < 8) rec.flankBias = -rec.flankBias;
		double sang = foe.AngleTo(tgt) + 90.0 * rec.flankBias;
		foe.vel.x += cos(sang) * 3.0;
		foe.vel.y += sin(sang) * 3.0;
	}

	void UpdateOrkWaaagh(SpaceHulkSquadHandler sq, Actor foe, Array<Actor> leaders)
	{
		Actor tgt = foe.target;
		if (!tgt || tgt.bDestroyed || tgt.health <= 0 || !sq.IsSquadThreat(tgt)) return;
		bool nearBoss = false;
		for (int i = 0; i < leaders.Size(); i++)
		{
			Actor ldr = leaders[i];
			if (ldr && !ldr.bDestroyed && ldr.health > 0 && foe.Distance2D(ldr) <= 450.0)
			{
				nearBoss = true;
				break;
			}
		}
		if (nearBoss && foe.Distance2D(tgt) > 75.0)
		{
			double oang = foe.AngleTo(tgt);
			foe.vel.x += cos(oang) * 2.8;
			foe.vel.y += sin(oang) * 2.8;
		}
	}

	void UpdateMagusScreen(SpaceHulkSquadHandler sq, Actor foe, PlayerPawn player)
	{
		Actor threat = foe.target;
		if (!threat || threat.bDestroyed || threat.health <= 0) threat = player;
		if (!threat || threat.bDestroyed) return;
		double d = foe.Distance2D(threat);
		if (d < 240.0)
		{
			SpaceHulkTacticFoe rec = FoeState(foe);
			double bang = threat.AngleTo(foe) + 22.0 * rec.flankBias;
			foe.TryMove(foe.pos.xy + (cos(bang) * 8.0, sin(bang) * 8.0), true);
		}
	}

	// ChaseSmooth moves actors directly, so damping velocity alone does not stop pacing.
	// bStandStill keeps a planted brother in place while still letting him fire.
	void SetStanceLock(Actor mate, SpaceHulkTacticMate rec, bool locked)
	{
		if (locked)
		{
			mate.bStandStill = true;
			rec.stanceLocked = true;
		}
		else if (rec.stanceLocked)
		{
			mate.bStandStill = false;
			rec.stanceLocked = false;
		}
	}

	void TurnTowardCapped(Actor mate, double want, double maxStep)
	{
		double d = Actor.deltaangle(mate.angle, want);
		if (d > maxStep) d = maxStep;
		else if (d < -maxStep) d = -maxStep;
		mate.angle = mate.angle + d;
	}

	bool IsLiveFoe(Actor mo)
	{
		if (!mo || mo.bDestroyed || !mo.bIsMonster || mo.bFriendly || mo.health <= 0) return false;
		if (mo is "PlayerPawn") return false;
		return true;
	}

	Actor NearestVisibleFoe(Actor mate, double range)
	{
		Actor best = null;
		double bestD = range;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!IsLiveFoe(mo)) continue;
			double d = mate.Distance2D(mo);
			if (d < bestD && mate.CheckSight(mo))
			{
				bestD = d;
				best = mo;
			}
		}
		return best;
	}

	Actor NearestFoeWithin(Actor mate, double range)
	{
		Actor best = null;
		double bestD = range;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!IsLiveFoe(mo)) continue;
			double d = mate.Distance2D(mo);
			if (d < bestD)
			{
				bestD = d;
				best = mo;
			}
		}
		return best;
	}

	bool AllyOverlapsWithin(SpaceHulkSquadHandler sq, Actor mate, PlayerPawn player, double radius)
	{
		if (player && mate.Distance2D(player) < radius) return true;
		for (int i = 0; i < sq.tracked.Size(); i++)
		{
			Actor other = sq.tracked[i] ? sq.tracked[i].mate : null;
			if (!other || other == mate || other.bDestroyed || other.health <= 0) continue;
			if (mate.Distance2D(other) < radius) return true;
		}
		return false;
	}

	// Deliberate step: smaller stride, capped so we never overshoot the slot.
	void StepDeliberate(Actor mate, Vector2 dest, double step)
	{
		double len = (dest - mate.pos.xy).Length();
		if (len < 2.0) return;
		StepToward(mate, dest, min(step, len));
	}

	// HOLD / GUARD: walk to slot, then anchor in a firing stance with arrival hysteresis.
	void DoHoldOrder(SpaceHulkSquadHandler sq, Actor mate, SpaceHulkTacticMate rec, int slot, Vector3 anchor, string role, PlayerPawn player)
	{
		Vector2 holdPt = HoldSlotPoint(slot, anchor, role);
		double hd = (holdPt - mate.pos.xy).Length();
		Actor rusher = NearestFoeWithin(mate, 110.0);
		bool overlap = AllyOverlapsWithin(sq, mate, player, 44.0);

		if (rec.holdAnchored && (hd > 140.0 || rusher || overlap))
		{
			rec.holdAnchored = false;
		}
		else if (!rec.holdAnchored && hd <= 84.0 && !rusher)
		{
			rec.holdAnchored = true;
		}

		if (rec.holdAnchored)
		{
			SetStanceLock(mate, rec, true);
			mate.vel.x *= 0.6;
			mate.vel.y *= 0.6;
			Actor foe = NearestVisibleFoe(mate, 1400.0);
			if (foe)
			{
				if (mate.target != foe && (!mate.target || mate.target.bDestroyed || mate.target.health <= 0 || !mate.CheckSight(mate.target)))
				{
					mate.target = foe;
				}
				TurnTowardCapped(mate, mate.AngleTo(foe), 10.0);
			}
			else
			{
				// Face outward from the hold anchor to cover the lane.
				Vector2 outv = mate.pos.xy - anchor.xy;
				if (outv.Length() > 8.0) TurnTowardCapped(mate, atan2(outv.y, outv.x), 8.0);
			}
			return;
		}

		if (rusher && hd <= 140.0)
		{
			// Melee rusher inside 110u: give ground deliberately while facing it.
			double backAng = rusher.AngleTo(mate);
			StepDeliberate(mate, mate.pos.xy + (cos(backAng) * 40.0, sin(backAng) * 40.0), 4.5);
			TurnTowardCapped(mate, mate.AngleTo(rusher), 12.0);
			return;
		}
		if (overlap && hd <= 84.0)
		{
			StepDeliberate(mate, holdPt, 3.0);
			return;
		}
		if (hd > 24.0)
		{
			StepDeliberate(mate, holdPt, 6.0);
		}
	}

	// ASSAULT / SUPPRESS: lock onto the focus target, close to engagement range, then plant and fire.
	void DoAssaultOrder(Actor mate, SpaceHulkTacticMate rec, Actor foe, string role)
	{
		if (mate.Distance2D(foe) < 1500.0)
		{
			mate.target = foe;
		}
		bool meleeRole = (role == "hammer" || role == "claws" || role == "astartes_assault");
		double d = mate.Distance2D(foe);
		bool sees = mate.CheckSight(foe);
		double nearEdge = meleeRole ? 64.0 : 240.0;
		double farEdge = meleeRole ? 120.0 : 520.0;

		if (rec.assaultSet && (d > farEdge + 120.0 || (!sees && d > nearEdge) || (!meleeRole && d < nearEdge - 90.0)))
		{
			rec.assaultSet = false;
		}
		else if (!rec.assaultSet && sees && d >= nearEdge && d <= farEdge)
		{
			rec.assaultSet = true;
		}

		if (rec.assaultSet || (meleeRole && d <= nearEdge))
		{
			SetStanceLock(mate, rec, true);
			mate.vel.x *= 0.55;
			mate.vel.y *= 0.55;
			TurnTowardCapped(mate, mate.AngleTo(foe), 12.0);
			return;
		}
		if (!meleeRole && sees && d < nearEdge - 90.0)
		{
			double away = mate.AngleTo(foe) + 180.0;
			StepDeliberate(mate, mate.pos.xy + (cos(away) * 48.0, sin(away) * 48.0), 4.5);
			TurnTowardCapped(mate, mate.AngleTo(foe), 12.0);
			return;
		}
		// Advance deliberately toward a point at engagement range, not onto the enemy.
		double want = meleeRole ? 72.0 : (nearEdge + farEdge) * 0.5;
		if (d > want)
		{
			double ang = foe.AngleTo(mate);
			Vector2 dest = foe.pos.xy + (cos(ang) * want, sin(ang) * want);
			StepDeliberate(mate, dest, 6.0);
		}
	}

	void UpdateSquadTactics(SpaceHulkSquadHandler sq, Actor mate, int slot, PlayerPawn player, int stance)
	{
		SpaceHulkTacticMate rec = MateState(mate);
		if (level.time >= rec.nextStrafeFlipTic)
		{
			rec.strafeDir = -rec.strafeDir;
			rec.nextStrafeFlipTic = level.time + random(50, 110);
		}

		string role = RoleOf(sq, mate);
		SetStanceLock(mate, rec, false);
		SpaceHulkCommandHandler cmd = Commands();
		int cMode = cmd ? cmd.activeCmd : 0;
		int orderKey = cMode * 4 + sq.squadOrder;
		if (rec.lastOrderMode != orderKey)
		{
			rec.lastOrderMode = orderKey;
			rec.holdAnchored = false;
			rec.formSettled = false;
			rec.assaultSet = false;
		}
		if (cMode != 1 && sq.squadOrder != sq.ORDER_HOLD) rec.holdAnchored = false;

		// Active Apothecary Medic (dedicated SH_AstartesApothecary or Terminator flamer medic fallback)
		if (role == "apothecary" || role == "flamer")
		{
			TickApothecaryHeal(sq, mate, rec, player);
		}

		// Context Command: SUPPRESS & FOCUS FIRE (Assault)
		if (cMode == 2 && cmd && cmd.focusTarget && !cmd.focusTarget.bDestroyed && cmd.focusTarget.health > 0)
		{
			DoAssaultOrder(mate, rec, cmd.focusTarget, role);
			return;
		}

		// Context Command: HOLD & COVER LANE (or the legacy Hold order key)
		if ((cMode == 1 && cmd) || (cMode == 0 && sq.squadOrder == sq.ORDER_HOLD))
		{
			Vector3 anchor = (cMode == 1) ? cmd.orderPos : HoldAnchorFor(sq, mate);
			DoHoldOrder(sq, mate, rec, slot, anchor, role, player);
			return;
		}

		// Context Command: BREACH & ASSAULT - push to the objective slots, then hold and fire.
		if (cMode == 3 && cmd)
		{
			Actor nearFoe = NearestVisibleFoe(mate, 900.0);
			Vector2 breachPt = HoldSlotPoint(slot, cmd.orderPos, role);
			if ((breachPt - mate.pos.xy).Length() > 84.0 && (!nearFoe || (breachPt - mate.pos.xy).Length() > 220.0))
			{
				StepDeliberate(mate, breachPt, 6.5);
				return;
			}
			DoHoldOrder(sq, mate, rec, slot, cmd.orderPos, role, player);
			return;
		}

		bool combat = sq.HasCombatTarget(mate);

		double leash = SquadLeashFor(role, stance);
		bool isMelee = (role == "astartes_assault" || role == "hammer" || role == "claws");

		// Priority target focusing (Bosses -> close rushers -> Elites -> nearest) every ~14 tics
		if (cMode != 2 && (level.time % 14) == (slot * 3) % 14)
		{
			double acquireRange = (stance == 1) ? 1350.0 : (stance == 2 ? 950.0 : 1150.0);
			if (isMelee)
			{
				Actor pinned = FindSuppressedCultist(mate, min(leash + 60.0, 380.0));
				if (pinned && pinned.Distance2D(player) <= leash + 90.0) mate.target = pinned;
				else
				{
					Actor pri = PickPriorityHostile(mate, min(acquireRange, leash + 180.0), player, stance == 2);
					if (pri && pri.Distance2D(player) <= leash + 140.0) mate.target = pri;
				}
			}
			else
			{
				Actor pri = PickPriorityHostile(mate, acquireRange, player, stance == 2);
				if (pri) mate.target = pri;
			}
		}

		if (!combat)
		{
			if (cMode != 0 || sq.squadOrder != 0) return;
			double distP = mate.Distance2D(player);
			if (distP > 260.0 || !mate.CheckSight(player)) return;

			Actor anchor = player;
			if (role == "apothecary" || role == "flamer")
			{
				Actor hurt = FindInjuredAlly(sq, mate, player, leash + 65.0);
				if (hurt && hurt != player && hurt.Distance2D(player) <= leash + 65.0) anchor = hurt;
			}
			Vector2 fp = StableFormationPoint(slot, player, rec, role);
			if (anchor != player)
			{
				fp = anchor.pos.xy + (fp - player.pos.xy) * 0.55;
			}
			if (mate is "SH_AstartesBase")
			{
				SpaceHulkMissionHandler mh = SpaceHulkMissionHandler(EventHandler.Find("SpaceHulkMissionHandler"));
				if (mh && mh.missionMode == 5 && mh.haveObjective)
				{
					Vector2 objPt = (mh.objectiveX, mh.objectiveY);
					double dObj = (objPt - player.pos.xy).Length();
					if (dObj > 80.0 && dObj < 950.0)
					{
						Vector2 dirObj = (objPt - player.pos.xy) / dObj;
						fp = fp + dirObj * min(130.0, dObj * 0.45);
					}
				}
			}
			double fd = (fp - mate.pos.xy).Length();
			bool lostLos = !mate.CheckSight(player);
			if (rec.formSettled && (fd > 156.0 || lostLos)) rec.formSettled = false;
			else if (!rec.formSettled && fd <= 88.0) rec.formSettled = true;
			if (rec.formSettled)
			{
				SetStanceLock(mate, rec, true);
				mate.vel.x *= 0.6;
				mate.vel.y *= 0.6;
			}
			else if (fd > 40.0)
			{
				StepDeliberate(mate, fp, 6.0);
			}
			return;
		}

		Actor tgt = mate.target;
		if (!tgt || tgt.bDestroyed) return;
		double d = mate.Distance2D(tgt);
		bool sees = mate.CheckSight(tgt);

		double minRange = 210.0;
		double maxRange = 560.0;
		bool meleeRole = false;
		if (role == "cannon" || role == "astartes_dev") { minRange = 300.0; maxRange = 780.0; }
		else if (role == "apothecary") { minRange = 300.0; maxRange = 640.0; }
		else if (role == "sergeant") { minRange = 260.0; maxRange = 620.0; }
		else if (role == "astartes_tac") { minRange = 220.0; maxRange = 640.0; }
		else if (role == "flamer") { minRange = 110.0; maxRange = 260.0; }
		else if (role == "hammer" || role == "claws" || role == "astartes_assault") { minRange = 0.0; maxRange = 260.0; meleeRole = true; }

		double dpMate = mate.Distance2D(player);
		double dpTgt = tgt.Distance2D(player);
		bool seesPlayer = mate.CheckSight(player);

		// Squad stance tuning: 1=Aggressive pushes up, 2=Defensive hugs player/anchor
		if (stance == 1)
		{
			maxRange += 150.0;
			minRange = max(80.0, minRange - 30.0);
		}
		else if (stance == 2)
		{
			maxRange = max(240.0, maxRange - 100.0);
		}

		// Unified Squad Cohesion Leash (active in normal follow mode).
		// Keeps Apothecary tucked inside the group and stops brothers from chasing far out of sight.
		if (cMode == 0 && sq.squadOrder == 0)
		{
			bool overHardLeash = dpMate > (leash + 95.0);
			bool driftedNoLos = (!seesPlayer && dpMate > leash);
			if (overHardLeash || driftedNoLos)
			{
				SetStanceLock(mate, rec, false);
				if (dpTgt > leash + 110.0 || meleeRole || role == "apothecary")
				{
					mate.target = player;
				}
				StepDeliberate(mate, StableFormationPoint(slot, player, rec, role), 7.5);
				return;
			}
		}

		// Ranged fallback: non-melee allies retreat toward the squad core instead of kiting away from the group.
		double backDist = (role == "apothecary") ? 220.0 : ((role == "sergeant") ? 180.0 : 140.0);
		if (!meleeRole && sees && d < backDist)
		{
			if (role == "apothecary" && dpMate > 110.0)
			{
				StepDeliberate(mate, StableFormationPoint(slot, player, rec, role), 7.5);
				return;
			}
			double backAng = tgt.AngleTo(mate) + 26.0 * rec.strafeDir;
			Vector2 np = mate.pos.xy + (cos(backAng) * 9.0, sin(backAng) * 9.0);
			if ((np - player.pos.xy).Length() <= leash + 40.0)
			{
				StepToward(mate, np, 9.0);
			}
			else
			{
				StepDeliberate(mate, StableFormationPoint(slot, player, rec, role), 7.0);
			}
			return;
		}

		if (meleeRole)
		{
			// Low-HP melee fallback: redirect target to player so A_Chase stops dragging him back into the pack.
			int maxHp = mate.SpawnHealth();
			if (maxHp > 0 && mate.health < int(maxHp * 0.45) && dpMate > 96.0)
			{
				SetStanceLock(mate, rec, false);
				if (d > 110.0) mate.target = player;
				StepDeliberate(mate, player.pos.xy, 8.0);
				return;
			}

			// Interceptor rule: only rush targets inside the squad's engagement envelope.
			// Far enemies are left to ranged fire while the melee bro screens the player's flank.
			bool inEnvelope = (cMode != 0) || (dpTgt <= leash + 90.0 && dpMate <= leash + 30.0);
			if (!inEnvelope)
			{
				Vector2 fp = StableFormationPoint(slot, player, rec, role);
				if ((fp - mate.pos.xy).Length() > 56.0)
				{
					SetStanceLock(mate, rec, false);
					if (dpTgt > leash + 160.0) mate.target = player;
					StepDeliberate(mate, fp, 6.5);
				}
				else
				{
					SetStanceLock(mate, rec, true);
					TurnTowardCapped(mate, mate.AngleTo(tgt), 10.0);
				}
				return;
			}

			// Close and flank suppressed or close-quarters hostiles within the leash.
			bool tgtSuppressed = (tgt is "SH_CultBase") && SH_CultBase(tgt).IsSuppressed();
			double step = tgtSuppressed ? 8.0 : 6.0;
			if (sees && d > 72.0 && d <= leash + 120.0)
			{
				StepToward(mate, tgt.pos.xy, step);
			}
			else if (sees && d > 110.0 && (level.time % 14) < 7)
			{
				StrafeStep(mate, tgt, rec.strafeDir, 5.5);
			}
			return;
		}

		// Planted firing stance: inside the engagement band with LOS, hold and deliver fire.
		if (sees && d >= minRange && d <= maxRange && !TeammateInLine(sq, mate, player))
		{
			SetStanceLock(mate, rec, true);
			mate.vel.x *= 0.6;
			mate.vel.y *= 0.6;
			return;
		}

		// Ranged roles: backpedal / kite when melee enemies close inside the firing lane (staying inside leash).
		if (d < minRange)
		{
			double away = mate.AngleTo(tgt) + 180.0;
			Vector2 back = mate.pos.xy + (cos(away) * 8.0, sin(away) * 8.0);
			double maxBack = (role == "apothecary") ? (leash + 30.0) : (leash + 65.0);
			if ((back - player.pos.xy).Length() < maxBack && mate.TryMove(back, true))
			{
				return;
			}
			if (dpMate > leash)
			{
				StepDeliberate(mate, StableFormationPoint(slot, player, rec, role), 6.5);
				return;
			}
			StrafeStep(mate, tgt, rec.strafeDir, 7.0);
			return;
		}

		if (!sees || TeammateInLine(sq, mate, player))
		{
			StrafeStep(mate, tgt, rec.strafeDir, 7.0);
			return;
		}

		if ((level.time % 24) == (slot * 5) % 24 && d < maxRange)
		{
			Vector2 fp = FormationPoint(slot, player, role);
			if ((fp - mate.pos.xy).Length() > 110.0 && (fp - tgt.pos.xy).Length() > minRange)
			{
				StepToward(mate, fp, 5.0);
			}
		}
	}

	void UpdateEnemyManeuver(SpaceHulkSquadHandler sq, Actor foe, PlayerPawn player)
	{
		if (foe is "SH_CultNeophyte" || foe is "SH_CultMagus" || foe is "SH_ChaosCultist" || foe is "SH_TraitorMarine") return;
		SpaceHulkTacticFoe rec = FoeState(foe);

		if (rec.suppression > 0.0)
		{
			rec.suppression = max(0.0, rec.suppression - 0.55);
		}
		bool suppressed = (rec.suppressedUntil > level.time || rec.suppression >= 100.0);
		if (suppressed)
		{
			rec.lunging = false;
			if (rec.baseSpeed > 0.0) foe.Speed = max(3.5, rec.baseSpeed * 0.62);
			return; // Suppressed Genestealers cannot sprint-lunge or weave!
		}
		else if (!rec.lunging && rec.baseSpeed > 0.0 && foe.Speed < rec.baseSpeed)
		{
			foe.Speed = rec.baseSpeed;
		}

		if (rec.lunging && level.time >= rec.lungeUntil)
		{
			rec.lunging = false;
			if (rec.baseSpeed > 0) foe.Speed = rec.baseSpeed;
		}
		Actor tgt = foe.target;
		if (!tgt || tgt.bDestroyed || tgt.health <= 0 || !sq.IsSquadThreat(tgt)) return;

		double d = foe.Distance2D(tgt);
		if (d < 70.0 || d > 1100.0) return;

		bool sees = foe.CheckSight(tgt);
		if (d > 150.0)
		{
			int period = 60;
			int phase = ((level.time - rec.weavePhaseTic) / period) % 2;
			if (phase < 0) phase = -phase;
			double dir = rec.flankBias * (phase == 0 ? 1.0 : -0.6);
			double ang = foe.AngleTo(tgt) + (55.0 * dir);
			double step = sees ? 6.0 : 3.5;
			foe.TryMove(foe.pos.xy + (cos(ang) * step, sin(ang) * step), true);
		}
		else if (sees)
		{
			double sideAng = tgt.angle + 90.0 * rec.flankBias;
			Vector2 flankPt = tgt.pos.xy + (cos(sideAng) * 60.0, sin(sideAng) * 60.0);
			Vector2 dd = flankPt - foe.pos.xy;
			double len = dd.Length();
			if (len > 24.0)
			{
				foe.TryMove(foe.pos.xy + dd * (5.0 / len), true);
			}
		}

		if (!rec.lunging && level.time >= rec.lungeReadyTic && sees && d > 90.0 && d < 330.0)
		{
			double off = abs(Actor.DeltaAngle(tgt.angle, tgt.AngleTo(foe)));
			bool fromSide = off > 60.0;
			if (d < 230.0 || fromSide)
			{
				rec.lunging = true;
				rec.lungeUntil = level.time + 18;
				rec.lungeReadyTic = level.time + random(70, 120);
				if (rec.baseSpeed > 0) foe.Speed = rec.baseSpeed * 1.6;
				double ang = foe.AngleTo(tgt);
				foe.vel.x += cos(ang) * 6.0;
				foe.vel.y += sin(ang) * 6.0;
			}
		}
	}

	void UpdateSquadFacing(SpaceHulkSquadHandler sq, Actor mate, PlayerPawn player)
	{
		if (!mate || mate.bDestroyed || mate.health <= 0) return;
		if (IsHoldAnchored(mate)) return; // hold logic owns facing while anchored
		if (sq.HasCombatTarget(mate) && mate.target && !mate.target.bDestroyed && mate.target.health > 0)
		{
			TurnTowardCapped(mate, mate.AngleTo(mate.target), 16.0);
			return;
		}
		Vector2 v = mate.vel.xy;
		if (v.Length() > 1.5)
		{
			TurnTowardCapped(mate, atan2(v.y, v.x), 10.0);
			return;
		}
		if (mate.Distance2D(player) < 320.0 && mate.CheckSight(player))
		{
			TurnTowardCapped(mate, player.angle, 6.0);
		}
	}
}
