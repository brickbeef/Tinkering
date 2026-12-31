// Entrenched Imperial Guard / PDF Allies, Explosive Promethium Barrels & Orbital Drop Pod Reinforcements.
// Uses verified Freedoom2/Doom2 IWAD sprites (POSS, BAL1, BAR1, BEXP, PLSE) and sounds.

class SH_LasgunBolt : Actor
{
	Default
	{
		Radius 3;
		Height 5;
		Speed 64;
		DamageFunction (random(9, 15));
		Projectile;
		+BRIGHT
		Scale 0.34;
		RenderStyle "Add";
		Alpha 0.98;
		Translation "112:127=176:191", "160:167=176:191";
		SeeSound "weapons/plasmaf";
		DeathSound "imp/shotx";
		Species "Astartes";
		+DONTHARMSPECIES
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight("lasgun", DynamicLight.PointLight, 0xFF2222, 48, 36, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 2));
		A_StartSound("weapons/plasmaf", CHAN_AUTO, CHANF_DEFAULT, 0.42, ATTN_NORM, 1.65);
	}

	override void OnDestroy()
	{
		A_RemoveLight("lasgun");
		Super.OnDestroy();
	}

	States
	{
		Spawn:
			BAL1 A 2 Bright
			{
				A_SpawnParticle(0xFF3333, SPF_FULLBRIGHT, 6, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0.9, -1);
			}
			BAL1 B 2 Bright;
			Loop;
		Death:
			BAL1 CDE 2 Bright;
			Stop;
	}
}

// Entrenched Imperial Guard / PDF defender: holds a choke/strongpoint and fires crisp red Lasgun bursts.
class SH_ImperialGuard : Actor
{
	Vector3 postPos;
	bool postCaptured;

	Default
	{
		Monster;
		+FRIENDLY
		Tag "Imperial Guard";
		Health 130;
		Speed 6.5;
		Radius 13;
		Height 52;
		Mass 140;
		PainChance 90;
		Scale 0.96;
		MeleeRange 48;
		MaxTargetRange 1250;
		MinMissileChance 62;
		Species "Astartes";
		Translation "112:127=128:143", "192:207=112:127", "48:79=128:143";
		PainSound "grunt/pain";
		DeathSound "grunt/death";
		+FLOORCLIP
		+NOINFIGHTING
		+DONTHARMSPECIES
		+NOTARGET
		+QUICKTORETALIATE
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		bFriendly = true;
		bInvisible = false;
		bShadow = false;
		A_SetRenderStyle(1.0, STYLE_Normal);
		postPos = pos;
		postCaptured = true;
	}

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (damage > 0 && bFriendly)
		{
			Actor attacker = source ? source : inflictor;
			if (attacker && attacker != self)
			{
				if (attacker is "PlayerPawn" || ((attacker is "TerminatorBase" || attacker is "SH_AstartesBase" || attacker is "SH_ImperialGuard") && attacker.bFriendly))
				{
					return 0;
				}
			}
			if (inflictor && inflictor != self && inflictor.target && inflictor.target != self)
			{
				Actor owner = inflictor.target;
				if (owner is "PlayerPawn" || ((owner is "TerminatorBase" || owner is "SH_AstartesBase" || owner is "SH_ImperialGuard") && owner.bFriendly))
				{
					return 0;
				}
			}
		}
		return Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
	}

	void A_GuardHoldThink()
	{
		// Keep Guardsmen holding their entrenched perimeter (~220u leash) instead of wandering off
		if (postCaptured && (pos.xy - postPos.xy).Length() > 220.0)
		{
			double ang = atan2(postPos.y - pos.y, postPos.x - pos.x);
			angle = ang;
			Vector3 step = pos + (cos(ang) * 7.5, sin(ang) * 7.5, 0);
			TryMove(step.xy, false);
			return;
		}
		A_Chase();
	}

	States
	{
		Spawn:
			POSS AB 8 A_Look;
			Loop;
		See:
			POSS AABBCCDD 3 A_GuardHoldThink;
			Loop;
		Melee:
			POSS E 4 A_FaceTarget;
			POSS F 4 A_CustomMeleeAttack(random(8, 14), "grunt/pain", "", "Melee");
			Goto See;
		Missile:
			POSS E 4 A_FaceTarget;
			POSS F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_LasgunBolt", 34, 0, frandom(-1.5, 1.5));
			}
			POSS E 2 A_FaceTarget;
			POSS F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_LasgunBolt", 34, 0, frandom(-1.8, 1.8));
			}
			POSS E 2 A_FaceTarget;
			POSS F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_LasgunBolt", 34, 0, frandom(-2.0, 2.0));
			}
			POSS E 5;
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

// Volatile orange/amber Promethium Drum: fiery blast + dynamic light + heavy area damage & suppression.
class SH_PromethiumBarrel : Actor
{
	Default
	{
		Tag "Promethium Barrel";
		Health 25;
		Radius 12;
		Height 36;
		Mass 1000;
		Scale 1.12;
		Translation "0:255=%[0.08,0.02,0.00]:[1.00,0.52,0.08]";
		DeathSound "weapons/rocklx";
		+SOLID
		+SHOOTABLE
		+NOBLOOD
		+DONTGIB
		+OLDRADIUSDMG
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight("promglow", DynamicLight.PointLight, 0xFF7722, 54, 42, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 22));
	}

	override void OnDestroy()
	{
		A_RemoveLight("promglow");
		A_RemoveLight("promblast");
		Super.OnDestroy();
	}

	void A_PromethiumDetonate()
	{
		A_RemoveLight("promglow");
		A_AttachLight("promblast", DynamicLight.PointLight, 0xFF6611, 210, 175, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 28));
		A_StartSound("weapons/rocklx", CHAN_BODY, CHANF_DEFAULT, 1.0, ATTN_NORM, 0.86);
		A_Explode(165, 220, XF_HURTSOURCE, true, 90);
		for (int i = 0; i < 24; i++)
		{
			double ang = i * 15.0;
			double spd = frandom(2.5, 7.5);
			A_SpawnParticle(0xFF7711, SPF_FULLBRIGHT, random(18, 30), random(6, 11), ang,
				cos(ang) * 12.0, sin(ang) * 12.0, frandom(8.0, 34.0),
				cos(ang) * spd, sin(ang) * spd, frandom(1.5, 5.5), 0, 0, -0.15, 0.95, -1);
		}
		// Heavy area suppression on nearby hostiles
		ThinkerIterator it = ThinkerIterator.Create("SH_CultBase");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (!mo || mo.bDestroyed || mo.health <= 0 || mo.bFriendly) continue;
			if (Distance2D(mo) <= 280.0)
			{
				SH_CultBase cb = SH_CultBase(mo);
				if (cb) cb.AddSuppression(95.0);
			}
		}
	}

	States
	{
		Spawn:
			BAR1 AB 6;
			Loop;
		Death:
			BEXP A 3 Bright;
			BEXP B 3 Bright A_Scream;
			BEXP C 3 Bright A_PromethiumDetonate;
			BEXP D 4 Bright;
			BEXP E 5 Bright A_RemoveLight("promblast");
			Stop;
	}
}

// Orbital Drop Pod impact beacon: flash, dust burst & booming impact audio.
class SH_DropPodImpact : Actor
{
	Default
	{
		Radius 8;
		Height 8;
		+NOGRAVITY
		+NOBLOCKMAP
		+NOINTERACTION
		+BRIGHT
		RenderStyle "Add";
		Alpha 0.95;
		Scale 1.4;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight("podflash", DynamicLight.PointLight, 0xFFDD88, 240, 190, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 36));
		A_StartSound("weapons/rocklx", CHAN_AUTO, CHANF_DEFAULT, 1.0, ATTN_NORM, 0.65);
		for (int i = 0; i < 28; i++)
		{
			double ang = i * (360.0 / 28.0);
			double spd = frandom(3.0, 8.5);
			A_SpawnParticle(0xFFCC77, SPF_FULLBRIGHT, random(22, 36), random(6, 10), ang,
				cos(ang) * 18.0, sin(ang) * 18.0, 12.0,
				cos(ang) * spd, sin(ang) * spd, frandom(1.0, 4.5), 0, 0, -0.08, 0.92, -1);
		}
	}

	override void OnDestroy()
	{
		A_RemoveLight("podflash");
		Super.OnDestroy();
	}

	States
	{
		Spawn:
			PLSE ABCDE 4 Bright;
			Stop;
	}
}
