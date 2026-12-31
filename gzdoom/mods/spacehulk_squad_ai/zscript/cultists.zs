// Enemy Factions (sh_enemy_faction: 0=Pure Genestealers, 1=Cult Uprising, 2=Mixed Brood, 3=Chaos Warband, 4=Ork Boarding Party, 5=Exterminatus)
// Includes true Suppression state, smart Neophyte cover-peek AI, Magus psychic rally, dynamic lights & pitched audio.

class SH_FactionHelper
{
	static int GetEnemyFaction()
	{
		CVar cv = CVar.FindCVar("sh_enemy_faction");
		if (!cv) return 0;
		return clamp(cv.GetInt(), 0, 5);
	}

	static string FactionLabel(int f = -1)
	{
		int val = (f >= 0) ? f : GetEnemyFaction();
		if (val == 1) return "CULT UPRISING";
		if (val == 2) return "MIXED BROOD";
		if (val == 3) return "CHAOS WARBAND";
		if (val == 4) return "ORK BOARDING PARTY";
		if (val == 5) return "EXTERMINATUS";
		return "PURE GENESTEALERS";
	}

	static int GetMutator()
	{
		CVar cv = CVar.FindCVar("sh_mutator");
		if (!cv) return 0;
		return clamp(cv.GetInt(), 0, 4);
	}

	static string MutatorLabel(int m = -1)
	{
		int val = (m >= 0) ? m : GetMutator();
		if (val == 1) return "LIGHTS OUT";
		if (val == 2) return "HUNTING GROUNDS";
		if (val == 3) return "ELITE VANGUARD";
		if (val == 4) return "IRONMAN (NO REGEN)";
		return "NONE";
	}

	static Name PickLeaderClass()
	{
		int fac = GetEnemyFaction();
		if (fac == 3) return 'SH_TraitorMarine';
		if (fac == 4) return 'SH_OrkNob';
		if (fac == 5)
		{
			int r = random(0, 2);
			if (r == 0) return 'SH_TraitorMarine';
			if (r == 1) return 'SH_OrkNob';
			return 'SH_CultMagus';
		}
		if (fac == 1 || fac == 2) return 'SH_CultMagus';
		return 'Genestealer1';
	}

	static Name PickBossClass(int missionMode = 0)
	{
		int fac = GetEnemyFaction();
		if (fac == 3) return 'SH_ChaosLord';
		if (fac == 4) return 'SH_OrkWarboss';
		if (fac == 5)
		{
			int r = random(0, 3);
			if (r == 0) return 'SH_ChaosLord';
			if (r == 1) return 'SH_OrkWarboss';
			if (r == 2) return 'SH_CultPatriarch';
			return 'SH_Broodlord';
		}
		if (fac == 1 || (fac == 2 && missionMode >= 5 && random(0, 1) == 0))
		{
			return 'SH_CultPatriarch';
		}
		return 'SH_Broodlord';
	}

	static Name PickHostileClass(bool preferRanged = false, bool allowLeader = false)
	{
		int fac = GetEnemyFaction();
		// Elite Vanguard mutator: elites show up far more often in every faction.
		bool vanguard = (GetMutator() == 3);
		if (vanguard) allowLeader = true;
		if (fac <= 0)
		{
			// Pure Genestealers have no elite caste; a Cult Magus leads the vanguard.
			if (vanguard && random(0, 99) < 20) return 'SH_CultMagus';
			return 'Genestealer1';
		}

		int roll = random(0, 99);
		if (fac == 5)
		{
			// Exterminatus: all-out mix of Chaos Warband (~34%), Orks (~33%), and Mixed Brood (~33%).
			int bucket = random(0, 2);
			if (bucket == 0)
			{
				if (allowLeader && roll < (vanguard ? 34 : 18)) return 'SH_TraitorMarine';
				if (roll < (preferRanged ? 28 : 22)) return 'SH_TraitorMarine';
				return 'SH_ChaosCultist';
			}
			if (bucket == 1)
			{
				if (allowLeader && roll < (vanguard ? 45 : 22)) return 'SH_OrkNob';
				if (roll < (preferRanged ? 32 : 24)) return 'SH_OrkNob';
				return 'SH_OrkBoy';
			}
			if (allowLeader && roll < (vanguard ? 22 : 8)) return 'SH_CultMagus';
			if (preferRanged)
			{
				if (roll < 42) return 'SH_CultNeophyte';
				if (roll < 56) return 'SH_CultAcolyte';
				return 'Genestealer1';
			}
			if (roll < 50) return 'Genestealer1';
			if (roll < 78) return 'SH_CultNeophyte';
			return 'SH_CultAcolyte';
		}

		if (fac == 3)
		{
			// Chaos Warband: Traitor Marines (elite) + Chaos Cultists (bulk)
			if (allowLeader && roll < (vanguard ? 34 : 18)) return 'SH_TraitorMarine';
			if (preferRanged)
			{
				if (roll < 28) return 'SH_TraitorMarine';
				return 'SH_ChaosCultist';
			}
			if (roll < 22) return 'SH_TraitorMarine';
			return 'SH_ChaosCultist';
		}

		if (fac == 4)
		{
			// Ork Boarding Party: Ork Boyz + Ork Nobz
			if (allowLeader && roll < (vanguard ? 45 : 22)) return 'SH_OrkNob';
			if (preferRanged)
			{
				if (roll < 32) return 'SH_OrkNob';
				return 'SH_OrkBoy';
			}
			if (roll < 24) return 'SH_OrkNob';
			return 'SH_OrkBoy';
		}

		if (fac == 1)
		{
			if (allowLeader && roll < (vanguard ? 24 : 8)) return 'SH_CultMagus';
			if (preferRanged)
			{
				if (roll < 68) return 'SH_CultNeophyte';
				if (roll < 88) return 'SH_CultAcolyte';
				return 'Genestealer1';
			}
			if (roll < 52) return 'SH_CultNeophyte';
			if (roll < 82) return 'SH_CultAcolyte';
			return 'Genestealer1';
		}

		if (allowLeader && roll < (vanguard ? 22 : 6)) return 'SH_CultMagus';
		if (preferRanged)
		{
			if (roll < 42) return 'SH_CultNeophyte';
			if (roll < 56) return 'SH_CultAcolyte';
			return 'Genestealer1';
		}
		if (roll < 50) return 'Genestealer1';
		if (roll < 78) return 'SH_CultNeophyte';
		return 'SH_CultAcolyte';
	}

	static bool IsCultist(Actor mo)
	{
		return mo && (mo is "SH_CultBase");
	}
}

class SH_CultAutogunTracer : Actor
{
	Default
	{
		Radius 3;
		Height 6;
		Speed 40;
		DamageFunction (random(3, 6));
		Projectile;
		+BRIGHT
		Scale 0.36;
		RenderStyle "Add";
		Alpha 0.94;
		SeeSound "grunt/attack";
		DeathSound "imp/shotx";
		Species "Brood";
		+DONTHARMSPECIES
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight("autogun", DynamicLight.PointLight, 0xFF8833, 44, 34, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 2));
	}

	override void OnDestroy()
	{
		A_RemoveLight("autogun");
		Super.OnDestroy();
	}

	States
	{
		Spawn:
			BAL1 A 2 Bright;
			BAL1 B 2 Bright;
			Loop;
		Death:
			BAL1 CDE 2 Bright;
			Stop;
	}
}

class SH_CultWarpBolt : Actor
{
	Default
	{
		Radius 6;
		Height 10;
		Speed 24;
		DamageFunction (random(9, 15));
		Projectile;
		+BRIGHT
		Scale 0.72;
		RenderStyle "Add";
		Alpha 0.95;
		Translation "112:127=250:254", "192:207=250:254";
		SeeSound "imp/attack";
		DeathSound "imp/shotx";
		Species "Brood";
		+DONTHARMSPECIES
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight("warpbolt", DynamicLight.PointLight, 0xB844FF, 92, 74, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 4));
	}

	override void OnDestroy()
	{
		A_RemoveLight("warpbolt");
		Super.OnDestroy();
	}

	States
	{
		Spawn:
			PLSS AB 3 Bright
			{
				A_SpawnParticle(0xC855FF, SPF_FULLBRIGHT, 10, 4, 0, frandom(-3, 3), frandom(-3, 3), 0, 0, 0, 0, 0, 0, 0, 0.85, -1);
			}
			Loop;
		Death:
			PLSE ABCDE 3 Bright;
			Stop;
	}
}

class SH_CultBase : Actor
{
	double suppression;
	int suppressedUntil;
	double baseMoveSpeed;
	int lastSuppressParticleTic;

	Default
	{
		Monster;
		Radius 13;
		Height 52;
		Mass 120;
		MaxStepHeight 32;
		MaxDropOffHeight 48;
		Species "Brood";
		+FLOORCLIP
		+NOINFIGHTING
		+DONTHARMSPECIES
		+AVOIDMELEE
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		bInvisible = false;
		bShadow = false;
		A_SetRenderStyle(1.0, STYLE_Normal);
		baseMoveSpeed = Speed;
		suppression = 0.0;
		suppressedUntil = 0;
		lastSuppressParticleTic = 0;
		if (SH_FactionHelper.GetEnemyFaction() == 5)
		{
			bNoInfighting = false;
		}
	}

	bool IsSuppressed()
	{
		return (suppressedUntil > level.time || suppression >= 100.0);
	}

	// Returns true when this hit newly pins the cultist
	virtual bool AddSuppression(double amt)
	{
		if (health <= 0 || bDestroyed) return false;
		bool wasPinned = IsSuppressed();
		suppression = clamp(suppression + amt, 0.0, 150.0);
		if (suppression >= 100.0)
		{
			suppressedUntil = max(suppressedUntil, level.time + 95);
			Speed = max(2.5, baseMoveSpeed * 0.45);
		}
		return (!wasPinned && IsSuppressed());
	}

	void ClearSuppression()
	{
		suppression = 0.0;
		suppressedUntil = 0;
		if (baseMoveSpeed > 0.0) Speed = baseMoveSpeed;
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || health <= 0) return;

		if (suppression > 0.0)
		{
			double decay = (suppressedUntil > level.time) ? 0.35 : 0.65;
			suppression = max(0.0, suppression - decay);
		}

		if (IsSuppressed())
		{
			Speed = max(2.5, baseMoveSpeed * 0.45);
			if (level.time - lastSuppressParticleTic >= 10)
			{
				lastSuppressParticleTic = level.time;
				A_SpawnParticle(0xFFAA22, SPF_FULLBRIGHT, 12, 4, 0,
					frandom(-10, 10), frandom(-10, 10), Height + 6, 0, 0, 0.8, 0, 0, 0, 0.85, -1);
			}
		}
		else if (baseMoveSpeed > 0.0 && Speed < baseMoveSpeed)
		{
			Speed = baseMoveSpeed;
		}

		// Exterminatus: actively pick rival-species enemies (even across nearby rooms/doorways) so factions clash.
		if (!isFrozen() && !bFriendly && SH_FactionHelper.GetEnemyFaction() == 5 && ((level.time + GetAge()) % 18) == 0)
		{
			bNoInfighting = false;
			Name mySpec = GetSpecies();
			bool needRival = (!target || target.bDestroyed || target.health <= 0 || target.GetSpecies() == mySpec || (target is "PlayerPawn"));
			if (needRival)
			{
				Actor best = null;
				double bestDist = 1024.0;
				BlockThingsIterator it = BlockThingsIterator.Create(self, 1024.0);
				while (it.Next())
				{
					Actor mo = it.thing;
					if (!mo || mo == self || mo.bDestroyed || !mo.bIsMonster || mo.health <= 0 || mo.bFriendly) continue;
					Name oSpec = mo.GetSpecies();
					if (oSpec == mySpec) continue;
					double d = Distance2D(mo);
					if (d > bestDist) continue;
					if (CheckSight(mo) || d <= 480.0)
					{
						best = mo;
						bestDist = d;
					}
				}
				if (best)
				{
					target = best;
					State stSee = FindState("See");
					if (stSee && CurState && InStateSequence(CurState, FindState("Spawn")))
					{
						SetState(stSee);
					}
				}
			}
		}
	}
}

// Neophyte Hybrid: ranged skirmisher with smart cover-peek AI and true suppression reaction.
class SH_CultNeophyte : SH_CultBase
{
	int strafeSide;
	int peekCounter;

	Default
	{
		Tag "Neophyte Hybrid";
		Health 95;
		Speed 7.5;
		PainChance 140;
		Scale 0.96;
		MaxTargetRange 1024;
		MinMissileChance 88;
		Translation "112:127=192:207", "48:79=176:191";
		SeeSound "grunt/sight";
		AttackSound "grunt/attack";
		PainSound "grunt/pain";
		DeathSound "grunt/death";
		ActiveSound "grunt/active";
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		strafeSide = random(0, 1) == 0 ? 1 : -1;
		peekCounter = 0;
	}

	void A_CultCoverStep(double stepDist)
	{
		if (!target || target.bDestroyed) return;
		double baseAng = AngleTo(target);
		// When suppressed, duck laterally AND step back out of the firing lane
		double ang = IsSuppressed() ? (baseAng + 125.0 * strafeSide) : (baseAng + 90.0 * strafeSide);
		if (!TryMove(pos.xy + (cos(ang) * stepDist, sin(ang) * stepDist), true))
		{
			strafeSide = -strafeSide;
			ang = IsSuppressed() ? (baseAng + 125.0 * strafeSide) : (baseAng + 90.0 * strafeSide);
			if (!TryMove(pos.xy + (cos(ang) * stepDist, sin(ang) * stepDist), true))
			{
				// Fall back straight away from firing lane
				double backAng = baseAng + 180.0;
				TryMove(pos.xy + (cos(backAng) * (stepDist * 0.8), sin(backAng) * (stepDist * 0.8)), true);
			}
		}
	}

	void A_CultFireBurst()
	{
		if (!target || target.bDestroyed) return;
		A_FaceTarget();
		bool pinned = IsSuppressed();
		double spread = pinned ? 11.5 : 3.2;
		double d = Distance2D(target);

		if (pinned && random(0, 99) < 52)
		{
			// Too pinned to return accurate fire - duck and scramble laterally!
			A_CultCoverStep(18.0);
			return;
		}

		if (d < 220.0)
		{
			// Close-range shotgun blast
			A_StartSound("shotguy/attack", CHAN_WEAPON, CHANF_DEFAULT, 0.85, ATTN_NORM, pinned ? 1.15 : 1.05);
			for (int k = 0; k < 3; k++)
			{
				A_SpawnProjectile("SH_CultAutogunTracer", 34, 0, frandom(-spread - 3.0, spread + 3.0));
			}
		}
		else
		{
			A_StartSound("grunt/attack", CHAN_WEAPON, CHANF_DEFAULT, 0.82, ATTN_NORM, 1.22);
			A_SpawnProjectile("SH_CultAutogunTracer", 34, 0, frandom(-spread, spread));
		}
		A_SpawnParticle(0xFFAA44, SPF_FULLBRIGHT, 5, 6, 0, cos(angle) * 14, sin(angle) * 14, 34, 0, 0, 0, 0, 0, 0, 0.9, -1);
	}

	States
	{
		Spawn:
			POSS AB 8 A_Look;
			Loop;
		See:
			POSS AABBCCDD 3 A_Chase;
			Loop;
		Missile:
			POSS E 5 A_FaceTarget;
			POSS F 3 Bright A_CultFireBurst();
			POSS E 3 A_FaceTarget;
			POSS F 3 Bright A_CultFireBurst();
			POSS E 4
			{
				peekCounter++;
				if (peekCounter >= 2 || IsSuppressed())
				{
					peekCounter = 0;
					A_CultCoverStep(IsSuppressed() ? 22.0 : 14.0);
				}
			}
			POSS A 4 A_CultCoverStep(10.0);
			Goto See;
		Pain:
			POSS G 3;
			POSS G 3
			{
				A_Pain();
				A_CultCoverStep(16.0);
			}
			Goto See;
		Death:
			POSS H 5;
			POSS I 5 A_Scream;
			POSS J 5 A_NoBlocking;
			POSS K 5;
			POSS L -1;
			Stop;
	}
}

// Acolyte Hybrid: fast mining-claw shock troops; slowed/staggered when suppressed.
class SH_CultAcolyte : SH_CultBase
{
	Default
	{
		Tag "Acolyte Hybrid";
		Health 135;
		Speed 12;
		PainChance 96;
		Scale 1.04;
		MeleeRange 64;
		MaxTargetRange 420;
		MinMissileChance 150;
		Translation "112:127=250:254", "48:79=192:207";
		SeeSound "shotguy/sight";
		PainSound "shotguy/pain";
		DeathSound "shotguy/death";
		ActiveSound "shotguy/active";
	}

	States
	{
		Spawn:
			SPOS AB 8 A_Look;
			Loop;
		See:
			SPOS AABBCCDD 2 A_Chase;
			Loop;
		Melee:
			SPOS E 3 A_FaceTarget;
			SPOS F 4
			{
				A_FaceTarget();
				A_StartSound("imp/melee", CHAN_WEAPON, CHANF_DEFAULT, 0.85, ATTN_NORM, 0.92);
				A_CustomMeleeAttack(IsSuppressed() ? random(10, 16) : random(18, 28), "imp/melee", "", "Melee");
			}
			SPOS E 3 A_FaceTarget;
			SPOS F 4 A_CustomMeleeAttack(IsSuppressed() ? random(8, 14) : random(14, 22), "imp/melee", "", "Melee");
			Goto See;
		Missile:
			SPOS E 4 A_FaceTarget;
			SPOS F 4 Bright
			{
				A_FaceTarget();
				double sp = IsSuppressed() ? 10.0 : 4.0;
				A_StartSound("grunt/attack", CHAN_WEAPON, CHANF_DEFAULT, 0.78, ATTN_NORM, 1.30);
				A_SpawnProjectile("SH_CultAutogunTracer", 34, 0, frandom(-sp, sp));
			}
			Goto See;
		Pain:
			SPOS G 3;
			SPOS G 3 A_Pain;
			Goto See;
		Death:
			SPOS H 5;
			SPOS I 5 A_Scream;
			SPOS J 5 A_NoBlocking;
			SPOS K 5;
			SPOS L -1;
			Stop;
	}
}

// Cult Magus: psychic leader with warp-bolt volleys and a 420u rally/heal aura that clears suppression!
class SH_CultMagus : SH_CultBase
{
	int nextRallyTic;

	Default
	{
		Tag "Cult Magus";
		Health 290;
		Speed 7.5;
		PainChance 54;
		Scale 1.12;
		MaxTargetRange 1150;
		MinMissileChance 76;
		Translation "112:127=250:254", "16:47=176:191", "48:79=250:254";
		SeeSound "chainguy/sight";
		PainSound "chainguy/pain";
		DeathSound "chainguy/death";
		ActiveSound "chainguy/active";
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		nextRallyTic = level.time + 105;
		A_AttachLight("magusaura", DynamicLight.PointLight, 0x9933FF, 96, 76, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 32));
	}

	override void OnDestroy()
	{
		A_RemoveLight("magusaura");
		Super.OnDestroy();
	}

	void A_MagusPsychicRally()
	{
		A_Chase();
		if (level.time < nextRallyTic) return;
		nextRallyTic = level.time + 175;

		A_StartSound("imp/attack", CHAN_VOICE, CHANF_DEFAULT, 0.72, ATTN_NORM, 0.74);
		for (int p = 0; p < 12; p++)
		{
			double ang = p * 30.0;
			A_SpawnParticle(0xC855FF, SPF_FULLBRIGHT, 18, 5, ang,
				cos(ang) * 20.0, sin(ang) * 20.0, 32, cos(ang) * 3.0, sin(ang) * 3.0, 0.4, 0, 0, 0, 0.85, -1);
		}
		ThinkerIterator it = ThinkerIterator.Create("SH_CultBase");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!mo || mo.bDestroyed || mo == self || mo.health <= 0) continue;
			if (Distance2D(mo) > 420.0) continue;
			SH_CultBase cb = SH_CultBase(mo);
			if (cb)
			{
				cb.ClearSuppression();
				cb.health = min(cb.SpawnHealth(), cb.health + 18);
			}
		}
	}

	States
	{
		Spawn:
			CPOS AB 8 A_Look;
			Loop;
		See:
			CPOS AABBCCDD 3 A_MagusPsychicRally;
			Loop;
		Missile:
			CPOS E 6 A_FaceTarget;
			CPOS F 4 Bright
			{
				A_FaceTarget();
				A_StartSound("imp/attack", CHAN_WEAPON, CHANF_DEFAULT, 0.88, ATTN_NORM, 0.78);
				A_SpawnProjectile("SH_CultWarpBolt", 38, 0, -4.5);
				A_SpawnProjectile("SH_CultWarpBolt", 38, 0, 4.5);
			}
			CPOS E 5 A_FaceTarget;
			CPOS F 4 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_CultWarpBolt", 38, 0, 0);
			}
			CPOS E 7;
			Goto See;
		Pain:
			CPOS G 3;
			CPOS G 3 A_Pain;
			Goto See;
		Death:
			CPOS H 5 A_RemoveLight("magusaura");
			CPOS I 5 A_Scream;
			CPOS J 5 A_NoBlocking;
			CPOS KLM 4;
			CPOS N -1;
			Stop;
	}
}
