// TerminatorBase in spacehulktest.pk3 can recurse infinitely between Spawn
// (nodelay) and See (0-tic) when Distance3D(player) > nearFriendlyDistance * 2
// and target is null/dead, because CharacterBase.FarFriendlyTargetSwitchChance
// defaults to 16/256 (93.75% chance CheckPlayerDistance returns false without
// setting target = player) and CheckPlayerDistance only checks pp.health < 0
// instead of <= 0. Setting farFriendlyTargetSwitchChance = 256 while alive and
// nearFriendlyDistance = 999999 while dead eliminates that native stack
// overflow on every Terminator without modifying spacehulktest.pk3.

class SpaceHulkSafeTerminator
{
	static play void Stabilize(Actor mate)
	{
		if (!mate || mate.bDestroyed || mate.health <= 0)
		{
			return;
		}
		PlayerPawn player = players[0].mo;
		bool playerAlive = (player && !player.bDestroyed && player.health > 0
			&& (!player.player || player.player.playerstate != PST_DEAD));

		if (mate.CountInv("SpaceHulkFriendlyFireShield") == 0) { mate.GiveInventory("SpaceHulkFriendlyFireShield", 1); }
		if (mate.radius > 13.0 || mate.height > 52.0)
		{
			mate.A_SetSize(13.0, 52.0, false);
		}
		mate.MaxStepHeight = 32.0;
		mate.MaxDropOffHeight = 48.0;
		CharacterBase cb = CharacterBase(mate);
		if (cb)
		{
			cb.farFriendlyTargetSwitchChance = 256.0;
			// Keep native leash wide (512 * 2 = 1024 units) so Terminators stay locked on Genestealers in big rooms
			cb.nearFriendlyDistance = playerAlive ? 512.0 : 999999.0;
			cb.missileChaseChance = 224;
			cb.repeatAttackChance = 200;
		}

		if (playerAlive && mate.Distance3D(player) > 512.0
			&& (!mate.target || mate.target.bDestroyed || mate.target.health <= 0))
		{
			mate.target = player;
		}
	}
}

class SpaceHulkFriendlyFireShield : Inventory
{
	int meleeCooldown;
	Default
	{
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.PERSISTENTPOWER
		Inventory.MaxAmount 1;
	}

	override void DoEffect()
	{
		Super.DoEffect();
		if (!Owner || Owner.bDestroyed || Owner.health <= 0)
		{
			return;
		}
		if (Owner is "PlayerPawn")
		{
			// Prevent friendly-fire hitscans (especially with NashGore) from spawning blinding red blood cubes in the camera.
			Owner.bNoBlood = true;
			// Slim collision box + higher step clearance so Terminators glide past corners/doorways
			if (Owner.radius > 11.0 || Owner.height > 52.0)
			{
				Owner.A_SetSize(11.0, 52.0, false);
			}
			Owner.MaxStepHeight = 28.0;
		}
		else if (Owner.bFriendly && Owner.bIsMonster && (level.time % 4) == 0)
		{
			// Gently sidestep out of the player's way in tight corridors/doorways
			PlayerPawn p = players[0].mo;
			if (p && !p.bDestroyed && p.health > 0 && Owner.Distance3D(p) < 42.0)
			{
				double away = p.AngleTo(Owner);
				double side = away + ((Owner.pos.x + Owner.pos.y) > 0 ? 55.0 : -55.0);
				Vector2 dest = Owner.pos.xy + (cos(side) * 14.0, sin(side) * 14.0);
				Owner.TryMove(dest, true);
			}
		}
	}

	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		if (damage <= 0 || !Owner)
		{
			return;
		}
		// Vampire melee lifesteal for allied melee Marines/Terminators (Hammer, Claws, Chainsword, Force Sword)
		if (!passive && Owner.bFriendly && Owner.bIsMonster && !(Owner is "PlayerPawn") && Owner.health > 0)
		{
			if (damageType == 'Melee' || damageType == 'Electric')
			{
				int maxHp = Owner.SpawnHealth();
				if (maxHp > 0 && Owner.health < maxHp)
				{
					int heal = clamp(damage / 4, 4, 18);
					Owner.health = min(maxHp, Owner.health + heal);
				}
			}
			return;
		}
		if (!passive)
		{
			return;
		}
		Actor attacker = source;
		if (!attacker && inflictor)
		{
			attacker = inflictor.target ? inflictor.target : inflictor;
		}
		if (attacker && attacker != Owner)
		{
			if ((attacker is "TerminatorBase" && attacker.bFriendly) || attacker is "PlayerPawn" || attacker.bFriendly)
			{
				newdamage = 0;
				return;
			}
		}
		if (damageType == 'Fire')
		{
			if (!attacker || attacker is "TerminatorBase" || attacker is "PlayerPawn" || attacker.bFriendly)
			{
				newdamage = 0;
				return;
			}
		}
	}
}

class SpaceHulkGenestealerClaws : Inventory
{
	int hitCooldown;

	Default
	{
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		Inventory.MaxAmount 1;
	}

	override void DoEffect()
	{
		Super.DoEffect();
		if (!Owner || Owner.bDestroyed || Owner.health <= 0 || Owner.bFriendly)
		{
			return;
		}
		if (Owner.radius > 13.0 || Owner.height > 44.0)
		{
			Owner.A_SetSize(13.0, 44.0, false);
		}
		Owner.MaxStepHeight = 32.0;
		Owner.MaxDropOffHeight = 48.0;
		if (hitCooldown > 0)
		{
			hitCooldown--;
			return;
		}
		Actor tgt = Owner.target;
		if (!tgt || tgt.bDestroyed || tgt.health <= 0 || !tgt.bShootable)
		{
			return;
		}
		State st = Owner.CurState;
		if (!st)
		{
			return;
		}
		bool inMelee = false;
		State s1 = Owner.ResolveState("Melee1");
		State s2 = Owner.ResolveState("Melee2");
		State s3 = Owner.ResolveState("Melee3");
		State s4 = Owner.ResolveState("Melee4");
		State s5 = Owner.ResolveState("MeleeLeap");
		if ((s1 && Owner.InStateSequence(st, s1))
			|| (s2 && Owner.InStateSequence(st, s2))
			|| (s3 && Owner.InStateSequence(st, s3))
			|| (s4 && Owner.InStateSequence(st, s4))
			|| (s5 && Owner.InStateSequence(st, s5)))
		{
			inMelee = true;
		}
		if (!inMelee)
		{
			return;
		}
		double dist = Owner.Distance3D(tgt);
		double reach = Owner.meleeRange + Owner.radius + tgt.radius + 16.0;
		if (dist <= reach && Owner.CheckSight(tgt))
		{
			int dmg = random(2, 4) * 6;
			tgt.DamageMobj(Owner, Owner, dmg, 'Melee');
			hitCooldown = 20;
		}
	}
}

class SpaceHulkMedicaeCharge : Inventory
{
	Default
	{
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		Inventory.MaxAmount 3;
	}
}

class SpaceHulkAmmoCache : Inventory
{
	Default
	{
		Inventory.PickupMessage "Ammo cache resupplied.";
		Inventory.PickupSound "misc/i_pkup";
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		CVar inf = CVar.FindCVar("sh_unlimited_reserve");
		if (inf && inf.GetBool())
		{
			Destroy();
			return;
		}
		// Scale down high-res AMMOA0.png override sprite so it reads as a compact floor supply box
		double s = frandom(0.22, 0.28);
		A_SetScale(s, s);
		SetOrigin((pos.x, pos.y, floorz), false);
	}
	States
	{
		Spawn:
			AMMO A -1;
			Stop;
	}
	override bool TryPickup(in out Actor toucher)
	{
		if (!toucher) return false;
		CVar inf = CVar.FindCVar("sh_unlimited_reserve");
		if (inf && inf.GetBool()) return false;
		bool gave = false;
		if (toucher.FindInventory("Stormbolter") && toucher.CountInv("StormbolterMag") < 240) { toucher.GiveInventory("StormbolterMag", 40); gave = true; }
		if (toucher.FindInventory("AssaultCannon") && toucher.CountInv("AssaultCannonBox") < 800) { toucher.GiveInventory("AssaultCannonBox", 200); gave = true; }
		if (toucher.FindInventory("HeavyFlamer") && toucher.CountInv("LargeFlamerTank") < 1800) { toucher.GiveInventory("LargeFlamerTank", 300); gave = true; }
		if (toucher.FindInventory("SH_PlasmaGun") && toucher.CountInv("SH_PlasmaAmmo") < 240) { toucher.GiveInventory("SH_PlasmaAmmo", 40); gave = true; }
		if (toucher.FindInventory("SH_MeltaGun") && toucher.CountInv("SH_MeltaAmmo") < 12) { toucher.GiveInventory("SH_MeltaAmmo", 3); gave = true; }
		if (!gave) return false;
		GoAwayAndDie();
		return true;
	}
}

class SpaceHulkMedicaePack : Inventory
{
	Default
	{
		Inventory.PickupMessage "Medicae kit acquired.";
		Inventory.PickupSound "misc/i_pkup";
	}
	States
	{
		Spawn:
			MEDI A -1;
			Stop;
	}
	override bool TryPickup(in out Actor toucher)
	{
		if (!toucher) return false;
		int maxHp = toucher.SpawnHealth();
		if (maxHp < 100) maxHp = 100;
		if (toucher.health < maxHp)
		{
			int nextHp = min(maxHp, toucher.health + 35);
			toucher.health = nextHp;
			if (toucher.player) toucher.player.health = nextHp;
			GoAwayAndDie();
			return true;
		}
		if (toucher.CountInv("SpaceHulkMedicaeCharge") < 3)
		{
			toucher.GiveInventory("SpaceHulkMedicaeCharge", 1);
			GoAwayAndDie();
			return true;
		}
		return false;
	}
}

// Class-safe armor repair pickup: restores armor up to the player's class cap
// without ever downgrading Terminator Crux plate (65%/70%) to Doom GreenArmor/BlueArmor.
class SpaceHulkArmorRepair : Inventory
{
	Default
	{
		Inventory.PickupMessage "Armor plating reinforced.";
		Inventory.PickupSound "misc/armor_pkup";
	}
	States
	{
		Spawn:
			ARM1 AB 6;
			Loop;
	}
	override bool TryPickup(in out Actor toucher)
	{
		if (!toucher) return false;
		int maxAmt = 100;
		double savePct = 0.50;
		if (toucher is "SpaceHulkHeavy") { maxAmt = 180; savePct = 0.70; }
		else if (toucher is "SpaceHulkTactical" || toucher is "SpaceHulkApothecary" || toucher is "SpaceHulkLibrarian") { maxAmt = 150; savePct = 0.65; }
		else if (toucher is "SpaceHulkAstartes") { maxAmt = 100; savePct = 0.50; }

		BasicArmor ba = BasicArmor(toucher.FindInventory("BasicArmor"));
		if (!ba)
		{
			toucher.GiveInventory("SpaceHulkPowerArmor", 1);
			ba = BasicArmor(toucher.FindInventory("BasicArmor"));
		}
		if (!ba) return false;
		if (ba.Amount >= maxAmt && ba.SavePercent >= savePct) return false;

		ba.Amount = min(maxAmt, ba.Amount + 45);
		if (ba.SavePercent < savePct) ba.SavePercent = savePct;
		if (ba.MaxAmount < maxAmt) ba.MaxAmount = maxAmt;
		GoAwayAndDie();
		return true;
	}
}


class SpaceHulkPanicPowerfist : CustomInventory
{
	Default
	{
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		Inventory.MaxAmount 1;
	}
	States
	{
		Use:
			TNT1 A 0 A_Overlay(-11, "Punch");
			Fail;
		Punch:
			TNT1 A 0
			{
				A_OverlayOffset(-11, 0, 32);
				A_OverlayFlags(-11, PSPF_ADDBOB, true);
				if (player && player.FindPSprite(-10))
				{
					A_OverlayFlags(-10, PSPF_ALPHA | PSPF_FORCEALPHA, true);
					A_OverlayAlpha(-10, 0.0);
				}
				A_StartSound("powerfist/fire", 10);
			}
			PFIA B 2;
			PFIA C 2;
			PFIA D 2;
			PFIA E 1;
			PFIA F 1;
			PFIA G 3
			{
				A_CustomPunch(45, true, CPF_NOTURN, "PowerfistPuff", 80, 0.0, 0, null, "", "");
				FTranslatedLineTarget t;
				AimLineAttack(angle, 80.0, t);
				if (t.linetarget && !t.linetarget.bFriendly && t.linetarget.health > 0)
				{
					t.linetarget.Thrust(8.0, angle);
				}
			}
			PFIA H 2;
			PFIA I 2;
			PFIA J 2;
			TNT1 A 0
			{
				if (player && player.FindPSprite(-10))
				{
					A_OverlayAlpha(-10, 1.0);
					A_OverlayFlags(-10, PSPF_ALPHA | PSPF_FORCEALPHA, false);
				}
			}
			Stop;
	}
}

class SpaceHulkPanicForcesword : CustomInventory
{
	Default
	{
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		Inventory.MaxAmount 1;
	}
	States
	{
		Use:
			TNT1 A 0 A_Overlay(-11, "Slash");
			Fail;
		Slash:
			TNT1 A 0
			{
				A_OverlayOffset(-11, 0, 32);
				A_OverlayFlags(-11, PSPF_ADDBOB, true);
				if (player && player.FindPSprite(-10))
				{
					A_OverlayFlags(-10, PSPF_ALPHA | PSPF_FORCEALPHA, true);
					A_OverlayAlpha(-10, 0.0);
				}
				A_StartSound("forcesword/fire", 10);
			}
			FSWA B 2;
			FSWA C 2;
			FSWA D 1;
			FSWA E 2;
			FSWA F 2;
			FSWA G 1;
			FSWA H 1;
			FSWA I 1;
			FSWA J 2
			{
				A_CustomPunch(60, true, CPF_NOTURN, "ForceswordPuff", 88, 0.0, 0, null, "forcesword/hit", "");
				FTranslatedLineTarget t;
				AimLineAttack(angle, 88.0, t);
				if (t.linetarget && !t.linetarget.bFriendly && t.linetarget.health > 0)
				{
					t.linetarget.Thrust(8.0, angle);
				}
			}
			FSWA K 2;
			FSWA L 2;
			FSWA M 2;
			TNT1 A 0
			{
				if (player && player.FindPSprite(-10))
				{
					A_OverlayAlpha(-10, 1.0);
					A_OverlayFlags(-10, PSPF_ALPHA | PSPF_FORCEALPHA, false);
				}
			}
			Stop;
	}
}

class SpaceHulkPanicChainfist : CustomInventory
{
	Default
	{
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		Inventory.MaxAmount 1;
	}
	States
	{
		Use:
			TNT1 A 0 A_Overlay(-11, "Saw");
			Fail;
		Saw:
			TNT1 A 0
			{
				A_OverlayOffset(-11, 0, 32);
				A_OverlayFlags(-11, PSPF_ADDBOB, true);
				if (player && player.FindPSprite(-10))
				{
					A_OverlayFlags(-10, PSPF_ALPHA | PSPF_FORCEALPHA, true);
					A_OverlayAlpha(-10, 0.0);
				}
				A_StartSound("chainfist/start", 5);
			}
			CHFA B 2;
			CHFA C 2;
			CHFA D 2;
			CHFA F 2
			{
				A_CustomPunch(35, true, CPF_NOTURN, "ChainfistPuff", 76, 0.0, 0, null, "", "");
				FTranslatedLineTarget t;
				AimLineAttack(angle, 76.0, t);
				if (t.linetarget && !t.linetarget.bFriendly && t.linetarget.health > 0)
				{
					t.linetarget.Thrust(6.0, angle);
				}
			}
			CHFA G 2;
			CHFA H 2;
			TNT1 A 0
			{
				if (player && player.FindPSprite(-10))
				{
					A_OverlayAlpha(-10, 1.0);
					A_OverlayFlags(-10, PSPF_ALPHA | PSPF_FORCEALPHA, false);
				}
			}
			Stop;
	}
}