// Brothers in Arms One-Button Context Command System (C key: sh_context_cmd)
// + True Suppression Buildup & Master-Crafted Weapons Damage Bonus

class SH_OrderMarker : Actor
{
	int markerMode; // 1=HOLD (cyan), 2=SUPPRESS (crimson), 3=BREACH (gold)
	Actor followTarget;
	int lightColor;

	Default
	{
		Radius 8;
		Height 16;
		+NOGRAVITY
		+NOBLOCKMAP
		+NOINTERACTION
		+BRIGHT
		RenderStyle "Add";
		Alpha 0.88;
		Scale 0.65;
	}

	void Configure(int mode, Actor tgt = null)
	{
		markerMode = mode;
		followTarget = tgt;
		if (mode == 2)
		{
			lightColor = 0xFF3322;
			A_SetTranslation("112:127=176:191");
		}
		else if (mode == 3)
		{
			lightColor = 0xFFBB22;
			A_SetTranslation("112:127=160:167");
		}
		else
		{
			lightColor = 0x33DDFF;
			A_SetTranslation("112:127=192:207");
		}
		A_AttachLight("ordermark", DynamicLight.PointLight, lightColor, 96, 76, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 12));
	}

	override void OnDestroy()
	{
		A_RemoveLight("ordermark");
		Super.OnDestroy();
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (followTarget)
		{
			if (followTarget.bDestroyed || followTarget.health <= 0)
			{
				Destroy();
				return;
			}
			SetOrigin((followTarget.pos.x, followTarget.pos.y, followTarget.pos.z + followTarget.Height + 18.0), true);
		}
		if ((level.time % 6) == 0)
		{
			A_SpawnParticle(lightColor != 0 ? lightColor : 0x33DDFF, SPF_FULLBRIGHT, 16, 4, 0,
				frandom(-10, 10), frandom(-10, 10), 4, 0, 0, 1.4, 0, 0, 0, 0.85, -1);
		}
	}

	States
	{
		Spawn:
			PLSS AB 5 Bright;
			Loop;
	}
}

class SpaceHulkCommandHandler : EventHandler
{
	const CMD_FOLLOW = 0;
	const CMD_HOLD = 1;
	const CMD_SUPPRESS = 2;
	const CMD_BREACH = 3;

	int activeCmd;
	string activeCmdLabel;
	int lastPressTic;
	Vector3 orderPos;
	Actor focusTarget;
	SH_OrderMarker marker;
	int lastSuppressVoxTic;

	override void WorldLoaded(WorldEvent e)
	{
		activeCmd = CMD_FOLLOW;
		activeCmdLabel = "FOLLOW";
		lastPressTic = -100;
		orderPos = (0, 0, 0);
		focusTarget = null;
		marker = null;
		lastSuppressVoxTic = -400;
		Console.Printf("[Commands] BiA Context Command handler active (default bind: C)");
	}

	PlayerPawn LivePlayer()
	{
		PlayerPawn p = players[0].mo;
		if (!p || p.bDestroyed || p.health <= 0) return null;
		if (players[0].playerstate == PST_DEAD) return null;
		return p;
	}

	bool IsLiveHostile(Actor mo)
	{
		if (!mo || mo.bDestroyed || !mo.bIsMonster || mo.bFriendly || mo.health <= 0) return false;
		if (mo is "PlayerPawn") return false;
		return true;
	}

	void ClearMarker()
	{
		if (marker && !marker.bDestroyed)
		{
			marker.Destroy();
		}
		marker = null;
	}

	void SpawnOrderMarker(Vector3 pt, int mode, Actor tgt = null)
	{
		ClearMarker();
		Vector3 spawnPt = pt;
		if (tgt)
		{
			spawnPt = (tgt.pos.x, tgt.pos.y, tgt.pos.z + tgt.Height + 18.0);
		}
		else
		{
			spawnPt.z += 16.0;
		}
		Actor m = Actor.Spawn("SH_OrderMarker", spawnPt, ALLOW_REPLACE);
		SH_OrderMarker om = SH_OrderMarker(m);
		if (om)
		{
			om.Configure(mode, tgt);
			marker = om;
		}
	}

	void IssueFollow(SpaceHulkSquadHandler sq)
	{
		activeCmd = CMD_FOLLOW;
		activeCmdLabel = "FOLLOW";
		focusTarget = null;
		ClearMarker();
		if (sq)
		{
			sq.squadOrder = sq.ORDER_FOLLOW;
			sq.BarkCategory(sq.CAT_ORDER, "[Order] Forming up on your position, Brother!");
		}
		S_StartSound("hulk/auspex/ping", CHAN_AUTO, CHANF_UI, 0.50, ATTN_NONE, 1.05);
	}

	void IssueHold(SpaceHulkSquadHandler sq, Vector3 pt)
	{
		activeCmd = CMD_HOLD;
		activeCmdLabel = "HOLD LANE";
		orderPos = pt;
		focusTarget = null;
		SpawnOrderMarker(pt, CMD_HOLD, null);
		if (sq)
		{
			sq.squadOrder = sq.ORDER_HOLD;
			for (int i = 0; i < sq.tracked.Size(); i++)
			{
				if (sq.tracked[i]) sq.tracked[i].holdPos = pt;
			}
			sq.BarkCategory(sq.CAT_ORDER, "[Order] Locking down choke point and covering lane!");
		}
		S_StartSound("hulk/auspex/ping", CHAN_AUTO, CHANF_UI, 0.55, ATTN_NONE, 1.25);
	}

	void IssueSuppress(SpaceHulkSquadHandler sq, Actor foe)
	{
		activeCmd = CMD_SUPPRESS;
		activeCmdLabel = "SUPPRESS";
		focusTarget = foe;
		orderPos = foe.pos;
		SpawnOrderMarker(foe.pos, CMD_SUPPRESS, foe);
		if (sq)
		{
			sq.squadOrder = sq.ORDER_FOLLOW;
			for (int i = 0; i < sq.tracked.Size(); i++)
			{
				Actor mate = sq.tracked[i] ? sq.tracked[i].mate : null;
				if (mate && !mate.bDestroyed && mate.health > 0)
				{
					mate.target = foe;
				}
			}
			sq.BarkCategory(sq.CAT_ORDER, "[Order] Suppressing target! Assault elements flank!");
		}
		S_StartSound("hulk/auspex/ping", CHAN_AUTO, CHANF_UI, 0.62, ATTN_NONE, 1.48);
	}

	void IssueBreach(SpaceHulkSquadHandler sq, Vector3 pt)
	{
		activeCmd = CMD_BREACH;
		activeCmdLabel = "BREACH";
		orderPos = pt;
		focusTarget = null;
		SpawnOrderMarker(pt, CMD_BREACH, null);
		if (sq)
		{
			sq.squadOrder = sq.ORDER_FOLLOW;
			sq.BarkCategory(sq.CAT_ORDER, "[Order] Breaching objective! Push forward!");
		}
		S_StartSound("hulk/auspex/ping", CHAN_AUTO, CHANF_UI, 0.62, ATTN_NONE, 1.35);
	}

	Actor FindHostileNear(Vector3 pt, double radius)
	{
		Actor best = null;
		double bestDist = radius;
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!IsLiveHostile(mo)) continue;
			double d = (mo.pos.xy - pt.xy).Length();
			if (d < bestDist)
			{
				bestDist = d;
				best = mo;
			}
		}
		return best;
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Name != "sh_context_cmd") return;
		PlayerPawn player = LivePlayer();
		if (!player) return;
		SpaceHulkSquadHandler sq = SpaceHulkSquadHandler(EventHandler.Find("SpaceHulkSquadHandler"));

		// Double-tap within 16 tics -> instant Form Up / Follow Me
		if (level.time - lastPressTic <= 16)
		{
			lastPressTic = -100;
			IssueFollow(sq);
			return;
		}
		lastPressTic = level.time;

		FLineTraceData tr;
		bool hit = player.LineTrace(player.angle, 2048.0, player.pitch, TRF_ALLACTORS, player.height * 0.82, 0.0, 0.0, tr);
		if (!hit || tr.HitType == TRACE_HitNone || tr.HitType == TRACE_HasHitSky)
		{
			IssueFollow(sq);
			return;
		}

		// 1) Direct hit on a live hostile OR hostile within 96u of hit point -> SUPPRESS & FOCUS FIRE
		if (tr.HitType == TRACE_HitActor && IsLiveHostile(tr.HitActor))
		{
			IssueSuppress(sq, tr.HitActor);
			return;
		}
		Actor nearFoe = FindHostileNear(tr.HitLocation, 96.0);
		if (nearFoe)
		{
			IssueSuppress(sq, nearFoe);
			return;
		}

		// 2) Aiming near active Mission Objective / Strongpoint (within 192u) -> BREACH & ASSAULT
		SpaceHulkMissionHandler mh = SpaceHulkMissionHandler(EventHandler.Find("SpaceHulkMissionHandler"));
		if (mh && mh.haveObjective)
		{
			Vector2 objPt = (mh.objectiveX, mh.objectiveY);
			if ((tr.HitLocation.xy - objPt).Length() <= 192.0)
			{
				IssueBreach(sq, (mh.objectiveX, mh.objectiveY, tr.HitLocation.z));
				return;
			}
		}

		// 3) Floor / doorway / wall surface -> HOLD & COVER LANE
		if (tr.HitType == TRACE_HitFloor || tr.HitType == TRACE_HitWall || tr.HitType == TRACE_HitCeiling)
		{
			IssueHold(sq, tr.HitLocation);
			return;
		}

		IssueFollow(sq);
	}

	override void WorldTick()
	{
		if (activeCmd == CMD_SUPPRESS)
		{
			if (!focusTarget || focusTarget.bDestroyed || focusTarget.health <= 0)
			{
				SpaceHulkSquadHandler sq = SpaceHulkSquadHandler(EventHandler.Find("SpaceHulkSquadHandler"));
				activeCmd = CMD_FOLLOW;
				activeCmdLabel = "FOLLOW";
				focusTarget = null;
				ClearMarker();
				if (sq)
				{
					sq.squadOrder = sq.ORDER_FOLLOW;
					sq.BarkCategory(sq.CAT_ORDER, "[Order] Priority target neutralized. Reforming.");
				}
			}
			else
			{
				orderPos = focusTarget.pos;
			}
		}
	}

	// True Suppression buildup on hits + near-miss splash suppression + Master-Crafted bonus for player/Terminator fire
	override void WorldThingDamaged(WorldEvent e)
	{
		Actor victim = e.Thing;
		Actor src = e.DamageSource;
		if (!victim || victim.bDestroyed || !IsLiveHostile(victim)) return;
		if (!src || src.bDestroyed) return;

		bool fromFriendly = (src is "PlayerPawn") || (src.bFriendly && src.bIsMonster);
		if (!fromFriendly) return;

		// Master-Crafted Weapons bonus (+25% extra damage for Player / Terminator hits; Astartes projectiles already scale)
		if (SH_PerkHelper.GetPerk() == 3 && e.Damage > 0 && !(e.Inflictor is "SH_AstartesBolt") && !(e.Inflictor is "SH_AstartesPlasma"))
		{
			int bonus = max(1, e.Damage / 4);
			if (victim.health > bonus)
			{
				victim.health -= bonus;
			}
		}

		double supMult = SH_PerkHelper.SuppressionMult();
		double baseSup = clamp(double(e.Damage) * 2.1, 18.0, 68.0) * supMult;
		if (src is "SH_AstartesDevastator" || src is "Terminator3")
		{
			baseSup *= 1.45; // Heavy suppression fire from Devastators / Assault Cannons
		}
		if (activeCmd == CMD_SUPPRESS && victim == focusTarget)
		{
			baseSup *= 1.35;
		}

		bool newlyPinned = ApplySuppressionToActor(victim, baseSup);

		// Splash near-miss suppression to nearby hostiles within 144u so sustained fire pins whole packs
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!IsLiveHostile(mo) || mo == victim) continue;
			if (victim.Distance2D(mo) > 144.0) continue;
			if (ApplySuppressionToActor(mo, baseSup * 0.55))
			{
				newlyPinned = true;
			}
		}

		if (newlyPinned && (level.time - lastSuppressVoxTic >= 210))
		{
			lastSuppressVoxTic = level.time;
			SpaceHulkSquadHandler sq = SpaceHulkSquadHandler(EventHandler.Find("SpaceHulkSquadHandler"));
			if (sq)
			{
				sq.BarkCategory(sq.CAT_FLANK, "[Tactical] TARGET PINNED - FLANKING!");
			}
		}
	}

	bool ApplySuppressionToActor(Actor mo, double amt)
	{
		if (mo is "SH_ApexBossBase") return false; // Apex bosses shrug off suppression
		SH_CultBase cb = SH_CultBase(mo);
		if (cb)
		{
			return cb.AddSuppression(amt);
		}
		SpaceHulkTacticsHandler th = SpaceHulkTacticsHandler(EventHandler.Find("SpaceHulkTacticsHandler"));
		if (th && (mo is "GenestealerBase"))
		{
			return th.AddGenestealerSuppression(mo, amt * 0.72);
		}
		return false;
	}
}
