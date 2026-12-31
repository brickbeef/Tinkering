// Apex Xenos Boss Encounters: SH_Broodlord (Space Hulk / Mixed) & SH_CultPatriarch (Cult Uprising / Warfront)
// Uses verified Doom II / Freedoom2 IWAD sprites (BOSS, BOS2, PLSS, PLSE, BAL7) with rich palette translations,
// dynamic point lights, particle trails, and pitched IWAD/PK3 audio cues.

class SH_PsychicLance : Actor
{
	Default
	{
		Radius 7;
		Height 12;
		Speed 34;
		DamageFunction (random(16, 26));
		Projectile;
		+BRIGHT
		Scale 0.85;
		RenderStyle "Add";
		Alpha 0.96;
		Translation "112:127=176:191", "192:207=250:254";
		SeeSound "baron/attack";
		DeathSound "imp/shotx";
		Species "Brood";
		+DONTHARMSPECIES
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight("psylance", DynamicLight.PointLight, 0xFF2266, 110, 88, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 6));
	}

	override void OnDestroy()
	{
		A_RemoveLight("psylance");
		Super.OnDestroy();
	}

	States
	{
		Spawn:
			PLSS AB 2 Bright
			{
				A_SpawnParticle(0xFF3377, SPF_FULLBRIGHT, 12, 5, 0, frandom(-4, 4), frandom(-4, 4), frandom(-2, 2), 0, 0, 0, 0, 0, 0, 0.9, -1);
			}
			Loop;
		Death:
			PLSE ABCDE 3 Bright;
			Stop;
	}
}

class SH_WarpStormBolt : Actor
{
	Default
	{
		Radius 8;
		Height 12;
		Speed 26;
		DamageFunction (random(14, 22));
		Projectile;
		+BRIGHT
		Scale 0.95;
		RenderStyle "Add";
		Alpha 0.96;
		Translation "112:127=250:254", "192:207=250:254";
		SeeSound "imp/attack";
		DeathSound "imp/shotx";
		Species "Brood";
		+DONTHARMSPECIES
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight("warpstorm", DynamicLight.PointLight, 0xCC33FF, 120, 96, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 6));
	}

	override void OnDestroy()
	{
		A_RemoveLight("warpstorm");
		Super.OnDestroy();
	}

	States
	{
		Spawn:
			BAL7 AB 3 Bright
			{
				A_SpawnParticle(0xD844FF, SPF_FULLBRIGHT, 14, 6, 0, frandom(-5, 5), frandom(-5, 5), frandom(-3, 3), 0, 0, 0, 0, 0, 0, 0.92, -1);
			}
			Loop;
		Death:
			BAL7 CDE 3 Bright;
			Stop;
	}
}

class SH_ApexBossBase : Actor
{
	string bossTitle;
	int auraLightColor;

	Default
	{
		Monster;
		Radius 24;
		Height 76;
		Mass 1400;
		MaxStepHeight 36;
		MaxDropOffHeight 64;
		Species "Brood";
		+BOSS
		+FLOORCLIP
		+NOINFIGHTING
		+DONTHARMSPECIES
		+NORADIUSDMG
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		bInvisible = false;
		bShadow = false;
		A_SetRenderStyle(1.0, STYLE_Normal);
		if (SH_FactionHelper.GetEnemyFaction() == 5)
		{
			bNoInfighting = false;
		}
		if (auraLightColor != 0)
		{
			A_AttachLight("bossaura", DynamicLight.PointLight, auraLightColor, 140, 110, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 38));
		}
	}

	override void OnDestroy()
	{
		A_RemoveLight("bossaura");
		Super.OnDestroy();
	}

	void A_BossRallyBrood(double range, int healAmt)
	{
		A_StartSound("baron/sight", CHAN_VOICE, CHANF_DEFAULT, 0.95, ATTN_NORM, 0.72);
		for (int p = 0; p < 18; p++)
		{
			double ang = p * 20.0;
			A_SpawnParticle(auraLightColor != 0 ? auraLightColor : 0xCC33FF, SPF_FULLBRIGHT, 22, 6, ang,
				cos(ang) * 28.0, sin(ang) * 28.0, 36, cos(ang) * 4.5, sin(ang) * 4.5, 0.5, 0, 0, 0, 0.9, -1);
		}
		ThinkerIterator it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!mo || mo.bDestroyed || mo == self || !mo.bIsMonster || mo.bFriendly || mo.health <= 0) continue;
			if (Distance2D(mo) > range) continue;
			SH_CultBase cb = SH_CultBase(mo);
			if (cb)
			{
				cb.ClearSuppression();
				if (healAmt > 0)
				{
					cb.health = min(cb.SpawnHealth(), cb.health + healAmt);
				}
			}
		}
		// Also clear Genestealer suppression via TacticsHandler
		SpaceHulkTacticsHandler th = SpaceHulkTacticsHandler(EventHandler.Find("SpaceHulkTacticsHandler"));
		if (th)
		{
			th.ClearSuppressionInRadius(self.pos, range);
		}
	}
}

// Space Hulk Apex Hunter: fast stalking melee predator + crimson psychic lance.
class SH_Broodlord : SH_ApexBossBase
{
	int leapReadyTic;

	Default
	{
		Tag "Broodlord";
		Health 1800;
		Speed 15;
		PainChance 24;
		Scale 1.38;
		MeleeRange 76;
		MaxTargetRange 1200;
		MinMissileChance 96;
		Translation "16:47=176:191", "112:127=250:254", "48:79=96:111";
		SeeSound "hulk/xenos/screech";
		PainSound "hulk/xenos/pain";
		DeathSound "hulk/xenos/death";
		ActiveSound "hulk/xenos/active";
	}

	override void PostBeginPlay()
	{
		bossTitle = "APEX BROODLORD";
		auraLightColor = 0xCC1144;
		Super.PostBeginPlay();
		leapReadyTic = level.time + 70;
	}

	void A_BroodlordStalk()
	{
		A_Chase();
		if (target && !target.bDestroyed && target.health > 0 && level.time >= leapReadyTic)
		{
			double d = Distance2D(target);
			if (d > 140.0 && d < 420.0 && CheckSight(target))
			{
				leapReadyTic = level.time + random(90, 145);
				A_FaceTarget();
				double ang = AngleTo(target);
				vel.x += cos(ang) * 14.0;
				vel.y += sin(ang) * 14.0;
				vel.z += 5.5;
				A_StartSound("baron/sight", CHAN_VOICE, CHANF_DEFAULT, 0.85, ATTN_NORM, 1.18);
			}
		}
	}

	States
	{
		Spawn:
			BOSS AB 8 A_Look;
			Loop;
		See:
			BOSS AABBCCDD 2 A_BroodlordStalk;
			Loop;
		Melee:
			BOSS E 4 A_FaceTarget;
			BOSS F 4 A_FaceTarget;
			BOSS G 5
			{
				A_FaceTarget();
				A_StartSound("baron/melee", CHAN_WEAPON, CHANF_DEFAULT, 0.95, ATTN_NORM, 0.82);
				A_CustomMeleeAttack(random(34, 52), "baron/melee", "", "Melee");
			}
			BOSS E 3 A_FaceTarget;
			BOSS G 4 A_CustomMeleeAttack(random(24, 38), "baron/melee", "", "Melee");
			Goto See;
		Missile:
			BOSS E 6 A_FaceTarget;
			BOSS F 5 Bright
			{
				A_FaceTarget();
				A_StartSound("baron/attack", CHAN_WEAPON, CHANF_DEFAULT, 0.9, ATTN_NORM, 1.15);
				A_SpawnProjectile("SH_PsychicLance", 52, 0, 0);
				A_SpawnProjectile("SH_PsychicLance", 52, 0, -5.5);
				A_SpawnProjectile("SH_PsychicLance", 52, 0, 5.5);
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
			BOSS L 6 A_NoBlocking;
			BOSS MN 6;
			BOSS O -1;
			Stop;
	}
}

// Warfront / Cult Uprising Overlord: towering psychic Patriarch with Warp-Storm volley & 520u rally aura.
class SH_CultPatriarch : SH_ApexBossBase
{
	int nextRallyTic;

	Default
	{
		Tag "Cult Patriarch";
		Health 2200;
		Speed 12;
		PainChance 18;
		Scale 1.52;
		MeleeRange 82;
		MaxTargetRange 1400;
		MinMissileChance 72;
		Translation "16:47=250:254", "112:127=160:167", "48:79=192:207";
		SeeSound "hulk/xenos/screech";
		PainSound "hulk/xenos/pain";
		DeathSound "hulk/xenos/death";
		ActiveSound "hulk/xenos/active";
	}

	override void PostBeginPlay()
	{
		bossTitle = "GENESTEALER PATRIARCH";
		auraLightColor = 0x9922FF;
		Super.PostBeginPlay();
		nextRallyTic = level.time + 140;
	}

	void A_PatriarchThink()
	{
		A_Chase();
		if (level.time >= nextRallyTic)
		{
			nextRallyTic = level.time + 210;
			A_BossRallyBrood(520.0, 25);
		}
	}

	States
	{
		Spawn:
			BOS2 AB 8 A_Look;
			Loop;
		See:
			BOS2 AABBCCDD 3 A_PatriarchThink;
			Loop;
		Melee:
			BOS2 E 4 A_FaceTarget;
			BOS2 F 4 A_FaceTarget;
			BOS2 G 5
			{
				A_FaceTarget();
				A_StartSound("baron/melee", CHAN_WEAPON, CHANF_DEFAULT, 1.0, ATTN_NORM, 0.70);
				A_CustomMeleeAttack(random(38, 58), "baron/melee", "", "Melee");
			}
			Goto See;
		Missile:
			BOS2 E 6 A_FaceTarget;
			BOS2 F 5 Bright
			{
				A_FaceTarget();
				A_StartSound("imp/attack", CHAN_WEAPON, CHANF_DEFAULT, 0.95, ATTN_NORM, 0.68);
				A_SpawnProjectile("SH_WarpStormBolt", 56, 0, -9.0);
				A_SpawnProjectile("SH_WarpStormBolt", 56, 0, 0.0);
				A_SpawnProjectile("SH_WarpStormBolt", 56, 0, 9.0);
			}
			BOS2 G 6 A_FaceTarget;
			BOS2 F 5 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_WarpStormBolt", 56, 0, -4.0);
				A_SpawnProjectile("SH_WarpStormBolt", 56, 0, 4.0);
			}
			BOS2 G 8;
			Goto See;
		Pain:
			BOS2 H 3;
			BOS2 H 3 A_Pain;
			Goto See;
		Death:
			BOS2 I 6 A_RemoveLight("bossaura");
			BOS2 J 6 A_Scream;
			BOS2 K 6;
			BOS2 L 6 A_NoBlocking;
			BOS2 MN 6;
			BOS2 O -1;
			Stop;
	}
}
