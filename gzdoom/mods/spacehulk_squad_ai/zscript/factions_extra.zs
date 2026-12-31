// Extra 40k Enemy Factions:
//   sh_enemy_faction == 3: Chaos Warband (SH_ChaosCultist, SH_TraitorMarine, SH_ChaosLord)
//   sh_enemy_faction == 4: Ork Boarding Party (SH_OrkBoy, SH_OrkNob, SH_OrkWarboss)
// Uses verified Freedoom2/Doom2 IWAD sprites & sounds with distinct palette translations & dynamic lights.

// ============================================================================
// CHAOS WARBAND PROJECTILES & TROOPS
// ============================================================================

class SH_ChaosBolt : Actor
{
	Default
	{
		Radius 4;
		Height 6;
		Speed 44;
		DamageFunction (random(4, 7));
		Projectile;
		+BRIGHT
		Scale 0.44;
		RenderStyle "Add";
		Alpha 0.96;
		Translation "112:127=176:191", "160:167=176:191";
		SeeSound "stormbolter/fire";
		DeathSound "imp/shotx";
		Species "Chaos";
		+DONTHARMSPECIES
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight("cbolt", DynamicLight.PointLight, 0xFF3322, 56, 42, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 2));
		A_StartSound("stormbolter/fire", CHAN_AUTO, CHANF_DEFAULT, 0.62, ATTN_NORM, 0.78);
	}

	override void OnDestroy()
	{
		A_RemoveLight("cbolt");
		Super.OnDestroy();
	}

	override int DoSpecialDamage(Actor target, int damage, Name damagetype)
	{
		if (target && !target.bDestroyed)
		{
			// Suppressing Traitor Bolter rounds rattle player aim slightly and slow allied Marines briefly
			if (target is "PlayerPawn")
			{
				target.A_SetPitch(clamp(target.pitch + frandom(-0.45, 0.45), -85.0, 85.0), SPF_INTERPOLATE);
				target.A_SetAngle(target.angle + frandom(-0.30, 0.30), SPF_INTERPOLATE);
			}
			else if ((target is "TerminatorBase" || target is "SH_AstartesBase") && target.bFriendly)
			{
				target.vel.x *= 0.78;
				target.vel.y *= 0.78;
			}
		}
		return Super.DoSpecialDamage(target, damage, damagetype);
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

class SH_ChaosPlasma : Actor
{
	Default
	{
		Radius 7;
		Height 12;
		Speed 32;
		DamageFunction (random(16, 26));
		Projectile;
		+BRIGHT
		Scale 0.86;
		RenderStyle "Add";
		Alpha 0.96;
		Translation "192:207=176:191", "112:127=160:167";
		SeeSound "weapons/plasmaf";
		DeathSound "weapons/plasmax";
		Species "Chaos";
		+DONTHARMSPECIES
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight("cplasma", DynamicLight.PointLight, 0xFF2233, 112, 90, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 5));
	}

	override void OnDestroy()
	{
		A_RemoveLight("cplasma");
		Super.OnDestroy();
	}

	States
	{
		Spawn:
			PLSS AB 2 Bright
			{
				A_SpawnParticle(0xFF4422, SPF_FULLBRIGHT, 12, 5, 0, frandom(-4, 4), frandom(-4, 4), 0, 0, 0, 0, 0, 0, 0, 0.9, -1);
			}
			Loop;
		Death:
			PLSE ABCDE 3 Bright;
			Stop;
	}
}

// Fanatical Chaos Cultist: crimson/black robes, erratic bursts, uses full suppression & cover-peek AI.
class SH_ChaosCultist : SH_CultBase
{
	int strafeSide;

	Default
	{
		Tag "Chaos Cultist";
		Species "Chaos";
		Health 75;
		Speed 9.5;
		PainChance 130;
		Scale 0.96;
		MeleeRange 52;
		MaxTargetRange 1050;
		MinMissileChance 72;
		Translation "112:127=176:191", "48:79=96:111", "128:143=176:191";
		SeeSound "hulk/chaos/sight";
		PainSound "hulk/chaos/pain";
		DeathSound "hulk/chaos/death";
		ActiveSound "hulk/chaos/active";
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		strafeSide = (random(0, 1) == 0) ? 1 : -1;
	}

	void A_ChaosCultStep(double dist)
	{
		if (!target) return;
		A_FaceTarget();
		if (random(0, 3) == 0) strafeSide = -strafeSide;
		double ang = angle + strafeSide * 90.0;
		Vector3 dest = pos + (cos(ang) * dist, sin(ang) * dist, 0);
		TryMove(dest.xy, false);
	}

	States
	{
		Spawn:
			POSS AB 8 A_Look;
			Loop;
		See:
			POSS AABBCCDD 3
			{
				if (IsSuppressed())
				{
					// Sidestep lightly instead of locking sideways forever, and return blind/suppressive fire on sight
					A_ChaosCultStep(7.0);
					if (target && CheckSight(target) && random(0, 99) < 28)
					{
						return ResolveState("Missile");
					}
				}
				else
				{
					A_Chase();
				}
				return ResolveState(null);
			}
			Loop;
		Missile:
			POSS E 5 A_FaceTarget;
			POSS F 3 Bright
			{
				A_FaceTarget();
				double sp = IsSuppressed() ? 10.5 : 3.2;
				A_SpawnProjectile("SH_CultAutogunTracer", 34, 0, frandom(-sp, sp));
			}
			POSS E 3 A_ChaosCultStep(8.0);
			POSS F 3 Bright
			{
				A_FaceTarget();
				double sp = IsSuppressed() ? 11.0 : 3.6;
				A_SpawnProjectile("SH_CultAutogunTracer", 34, 0, frandom(-sp, sp));
			}
			POSS E 3
			{
				if (!IsSuppressed() && random(0, 1) == 0)
				{
					A_FaceTarget();
					A_SpawnProjectile("SH_CultAutogunTracer", 34, 0, frandom(-4.0, 4.0));
				}
			}
			Goto See;
		Pain:
			POSS G 3;
			POSS G 3 A_Pain;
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

// Heavy Traitor Marine: gunmetal/crimson/gold plate, 260 HP, suppressing Bolter bursts + tactical lateral peek.
class SH_TraitorMarine : SH_CultBase
{
	int strafeSide;

	Default
	{
		Tag "Traitor Marine";
		Species "Chaos";
		Health 160;
		Speed 8.5;
		Mass 360;
		PainChance 70;
		Scale 1.08;
		MeleeRange 64;
		MaxTargetRange 1150;
		MinMissileChance 88;
		Translation "112:127=176:191", "192:207=96:111", "48:79=160:167";
		SeeSound "hulk/chaos/sight";
		PainSound "hulk/chaos/pain";
		DeathSound "hulk/chaos/death";
		ActiveSound "hulk/chaos/active";
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		strafeSide = (random(0, 1) == 0) ? 1 : -1;
	}

	override bool AddSuppression(double amt)
	{
		// Power-armored Traitor Marines resist suppression better than cultists
		return Super.AddSuppression(amt * 0.72);
	}

	void A_TraitorPeek(double dist)
	{
		if (!target) return;
		A_FaceTarget();
		if (random(0, 2) == 0) strafeSide = -strafeSide;
		double ang = angle + strafeSide * 84.0;
		Vector3 dest = pos + (cos(ang) * dist, sin(ang) * dist, 0);
		TryMove(dest.xy, false);
	}

	States
	{
		Spawn:
			PLAY A 6 A_Look;
			Loop;
		See:
			PLAY AABBCCDD 3
			{
				if (IsSuppressed())
				{
					// Power-armored Traitors hold line and aggressively return suppressing bolter fire
					A_TraitorPeek(8.0);
					if (target && CheckSight(target) && random(0, 99) < 42)
					{
						return ResolveState("Missile");
					}
				}
				else
				{
					A_Chase();
				}
				return ResolveState(null);
			}
			Loop;
		Melee:
			PLAY E 4 A_FaceTarget;
			PLAY F 5 A_CustomMeleeAttack(random(20, 32), "baron/melee", "", "Melee");
			Goto See;
		Missile:
			PLAY E 4 A_FaceTarget;
			PLAY F 3 Bright
			{
				A_FaceTarget();
				double sp = IsSuppressed() ? 6.5 : 1.8;
				A_SpawnProjectile("SH_ChaosBolt", 38, 0, frandom(-sp, sp));
			}
			PLAY E 3 A_FaceTarget;
			PLAY F 3 Bright
			{
				A_FaceTarget();
				double sp = IsSuppressed() ? 7.0 : 2.1;
				A_SpawnProjectile("SH_ChaosBolt", 38, 0, frandom(-sp, sp));
			}
			PLAY E 3 A_TraitorPeek(10.0);
			PLAY F 3 Bright
			{
				A_FaceTarget();
				double sp = IsSuppressed() ? 7.5 : 2.4;
				A_SpawnProjectile("SH_ChaosBolt", 38, 0, frandom(-sp, sp));
			}
			PLAY E 5;
			Goto See;
		Pain:
			PLAY G 3;
			PLAY G 3 A_Pain;
			Goto See;
		Death:
			PLAY H 5;
			PLAY I 5 A_Scream;
			PLAY J 5 A_NoBlocking;
			PLAY KLM 4;
			PLAY N -1;
			Stop;
	}
}

// Chaos Warband Apex Boss: 2300 HP Champion with Chaos Plasma volleys, Power Maul melee & Dark-Oath rally aura.
class SH_ChaosLord : SH_ApexBossBase
{
	int nextOathTic;

	Default
	{
		Tag "Chaos Lord";
		Species "Chaos";
		Health 2300;
		Speed 12.5;
		PainChance 18;
		Scale 1.38;
		MeleeRange 82;
		MaxTargetRange 1450;
		MinMissileChance 72;
		Translation "16:47=176:191", "48:79=96:111", "112:127=160:167";
		SeeSound "hulk/chaos/sight";
		PainSound "hulk/chaos/pain";
		DeathSound "hulk/chaos/death";
		ActiveSound "hulk/chaos/active";
	}

	override void PostBeginPlay()
	{
		bossTitle = "CHAOS LORD";
		auraLightColor = 0xFF2222;
		Super.PostBeginPlay();
		nextOathTic = level.time + 150;
	}

	void A_ChaosLordThink()
	{
		A_Chase();
		if (level.time >= nextOathTic)
		{
			nextOathTic = level.time + 220;
			A_StartSound("hulk/chaos/sight", CHAN_VOICE, CHANF_DEFAULT, 0.95, ATTN_NORM, 0.72);
			A_BossRallyBrood(520.0, 20);
		}
	}

	States
	{
		Spawn:
			BOSS AB 8 A_Look;
			Loop;
		See:
			BOSS AABBCCDD 3 A_ChaosLordThink;
			Loop;
		Melee:
			BOSS E 4 A_FaceTarget;
			BOSS F 4 A_FaceTarget;
			BOSS G 5
			{
				A_FaceTarget();
				A_StartSound("baron/melee", CHAN_WEAPON, CHANF_DEFAULT, 1.0, ATTN_NORM, 0.68);
				A_CustomMeleeAttack(random(40, 62), "baron/melee", "", "Melee");
			}
			Goto See;
		Missile:
			BOSS E 5 A_FaceTarget;
			BOSS F 4 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_ChaosPlasma", 54, 0, -7.0);
				A_SpawnProjectile("SH_ChaosPlasma", 54, 0, 0.0);
				A_SpawnProjectile("SH_ChaosPlasma", 54, 0, 7.0);
			}
			BOSS G 5 A_FaceTarget;
			BOSS F 4 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_ChaosBolt", 54, 0, -3.5);
				A_SpawnProjectile("SH_ChaosBolt", 54, 0, 3.5);
			}
			BOSS G 7;
			Goto See;
		Pain:
			BOSS H 3;
			BOSS H 3 A_Pain;
			Goto See;
		Death:
			BOSS I 6 A_RemoveLight("bossaura");
			BOSS J 6 A_Scream;
			BOSS K 6;
			BOSS L 6 A_NoBlocking;
			BOSS MN 6;
			BOSS O -1;
			Stop;
	}
}

// ============================================================================
// ORK BOARDING PARTY PROJECTILES & TROOPS
// ============================================================================

class SH_OrkDakkaSlug : Actor
{
	Default
	{
		Radius 4;
		Height 6;
		Speed 38;
		DamageFunction (random(4, 8));
		Projectile;
		+BRIGHT
		Scale 0.42;
		RenderStyle "Add";
		Alpha 0.94;
		SeeSound "shotguy/attack";
		DeathSound "imp/shotx";
		Species "Orks";
		+DONTHARMSPECIES
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight("dakka", DynamicLight.PointLight, 0xFFBB22, 50, 38, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 2));
		A_StartSound("grunt/attack", CHAN_AUTO, CHANF_DEFAULT, 0.55, ATTN_NORM, 0.72);
	}

	override void OnDestroy()
	{
		A_RemoveLight("dakka");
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

// Ork Boy: green-skinned dakka/choppa rusher, resists light suppression, fires loud inaccurate bursts while charging.
class SH_OrkBoy : SH_CultBase
{
	Default
	{
		Tag "Ork Boy";
		Species "Orks";
		Health 115;
		Speed 11.5;
		Mass 180;
		PainChance 90;
		Scale 1.04;
		MeleeRange 64;
		MaxTargetRange 920;
		MinMissileChance 96;
		-AVOIDMELEE
		Translation "16:47=112:127", "48:79=128:143", "80:111=112:127";
		SeeSound "hulk/ork/sight";
		PainSound "hulk/ork/pain";
		DeathSound "hulk/ork/death";
		ActiveSound "hulk/ork/active";
	}

	override bool AddSuppression(double amt)
	{
		// Orks are too stubborn to pin easily
		return Super.AddSuppression(amt * 0.55);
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
			SPOS E 4 A_FaceTarget;
			SPOS F 4
			{
				A_FaceTarget();
				A_StartSound("demon/melee", CHAN_WEAPON, CHANF_DEFAULT, 0.85, ATTN_NORM, 0.92);
				A_CustomMeleeAttack(random(14, 24), "demon/melee", "", "Melee");
			}
			Goto See;
		Missile:
			SPOS E 3 A_FaceTarget;
			SPOS F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_OrkDakkaSlug", 34, 0, frandom(-7.5, 7.5));
			}
			SPOS E 2 A_Chase;
			SPOS F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_OrkDakkaSlug", 34, 0, frandom(-8.5, 8.5));
			}
			SPOS E 2 A_Chase;
			SPOS F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_OrkDakkaSlug", 34, 0, frandom(-9.0, 9.0));
			}
			SPOS E 3;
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

// Ork Nob: towering armored bruiser (340 HP), heavy Big Shoota burst + brutal Choppa melee.
class SH_OrkNob : SH_CultBase
{
	Default
	{
		Tag "Ork Nob";
		Species "Orks";
		Health 220;
		Speed 9.5;
		Mass 460;
		PainChance 68;
		Scale 1.18;
		MeleeRange 72;
		MaxTargetRange 1080;
		MinMissileChance 74;
		-AVOIDMELEE
		Translation "16:47=112:127", "48:79=176:191", "80:111=112:127";
		SeeSound "hulk/ork/sight";
		PainSound "hulk/ork/pain";
		DeathSound "hulk/ork/death";
		ActiveSound "hulk/ork/active";
	}

	override bool AddSuppression(double amt)
	{
		return Super.AddSuppression(amt * 0.45);
	}

	States
	{
		Spawn:
			CPOS AB 8 A_Look;
			Loop;
		See:
			CPOS AABBCCDD 3 A_Chase;
			Loop;
		Melee:
			CPOS E 4 A_FaceTarget;
			CPOS F 5
			{
				A_FaceTarget();
				A_StartSound("baron/melee", CHAN_WEAPON, CHANF_DEFAULT, 0.92, ATTN_NORM, 0.85);
				A_CustomMeleeAttack(random(24, 38), "baron/melee", "", "Melee");
			}
			Goto See;
		Missile:
			CPOS E 4 A_FaceTarget;
			CPOS F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_OrkDakkaSlug", 38, 0, frandom(-6.0, 6.0));
			}
			CPOS E 2 A_FaceTarget;
			CPOS F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_OrkDakkaSlug", 38, 0, frandom(-6.5, 6.5));
			}
			CPOS E 2 A_FaceTarget;
			CPOS F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_OrkDakkaSlug", 38, 0, frandom(-7.0, 7.0));
			}
			CPOS E 2 A_FaceTarget;
			CPOS F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_OrkDakkaSlug", 38, 0, frandom(-7.5, 7.5));
			}
			CPOS E 5;
			Goto See;
		Pain:
			CPOS G 3;
			CPOS G 3 A_Pain;
			Goto See;
		Death:
			CPOS H 5;
			CPOS I 5 A_Scream;
			CPOS J 5 A_NoBlocking;
			CPOS K 5;
			CPOS L -1;
			Stop;
	}
}

// Ork Boarding Party Apex Boss: 2400 HP Warboss with Kustom Shoota barrage, Power Klaw & 560u WAAAGH! roar.
class SH_OrkWarboss : SH_ApexBossBase
{
	int nextWaaaghTic;

	Default
	{
		Tag "Ork Warboss";
		Species "Orks";
		Health 2400;
		Speed 13.0;
		PainChance 16;
		Scale 1.50;
		MeleeRange 86;
		MaxTargetRange 1350;
		MinMissileChance 70;
		Translation "16:47=112:127", "48:79=176:191", "112:127=112:127";
		SeeSound "hulk/ork/sight";
		PainSound "hulk/ork/pain";
		DeathSound "hulk/ork/death";
		ActiveSound "hulk/ork/active";
	}

	override void PostBeginPlay()
	{
		bossTitle = "ORK WARBOSS";
		auraLightColor = 0x33FF44;
		Super.PostBeginPlay();
		nextWaaaghTic = level.time + 140;
	}

	void A_WarbossWaaagh()
	{
		A_StartSound("hulk/ork/sight", CHAN_VOICE, CHANF_DEFAULT, 1.0, ATTN_NORM, 0.78);
		A_BossRallyBrood(560.0, 25);
		// Boost nearby Orks' speed for a WAAAGH! surge
		ThinkerIterator it = ThinkerIterator.Create("SH_CultBase");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!mo || mo.bDestroyed || mo.health <= 0 || mo.bFriendly) continue;
			if (Distance2D(mo) > 560.0) continue;
			if (mo is "SH_OrkBoy" || mo is "SH_OrkNob")
			{
				SH_CultBase cb = SH_CultBase(mo);
				if (cb)
				{
					cb.Speed = min(cb.baseMoveSpeed * 1.28, 16.0);
				}
			}
		}
	}

	void A_WarbossThink()
	{
		A_Chase();
		if (level.time >= nextWaaaghTic)
		{
			nextWaaaghTic = level.time + 210;
			A_WarbossWaaagh();
		}
	}

	States
	{
		Spawn:
			BOSS AB 8 A_Look;
			Loop;
		See:
			BOSS AABBCCDD 3 A_WarbossThink;
			Loop;
		Melee:
			BOSS E 4 A_FaceTarget;
			BOSS F 4 A_FaceTarget;
			BOSS G 5
			{
				A_FaceTarget();
				A_StartSound("baron/melee", CHAN_WEAPON, CHANF_DEFAULT, 1.0, ATTN_NORM, 0.62);
				A_CustomMeleeAttack(random(42, 66), "baron/melee", "", "Melee");
			}
			Goto See;
		Missile:
			BOSS E 5 A_FaceTarget;
			BOSS F 3 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_OrkDakkaSlug", 56, 0, -10.0);
				A_SpawnProjectile("SH_OrkDakkaSlug", 56, 0, -4.0);
				A_SpawnProjectile("SH_OrkDakkaSlug", 56, 0, 2.0);
				A_SpawnProjectile("SH_OrkDakkaSlug", 56, 0, 8.0);
			}
			BOSS G 3 A_FaceTarget;
			BOSS F 3 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_OrkDakkaSlug", 56, 0, -6.0);
				A_SpawnProjectile("SH_OrkDakkaSlug", 56, 0, 0.0);
				A_SpawnProjectile("SH_OrkDakkaSlug", 56, 0, 6.0);
			}
			BOSS G 6;
			Goto See;
		Pain:
			BOSS H 3;
			BOSS H 3 A_Pain;
			Goto See;
		Death:
			BOSS I 6 A_RemoveLight("bossaura");
			BOSS J 6 A_Scream;
			BOSS K 6;
			BOSS L -1 A_NoBlocking;
			Stop;
	}
}
