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
		if (Owner && !Owner.bDestroyed && Owner.health > 0 && Owner is "PlayerPawn")
		{
			// Slim collision box + higher step clearance so Terminators glide past corners/outcroppings
			if (Owner.radius > 11.0 || Owner.height > 52.0)
			{
				Owner.A_SetSize(11.0, 52.0, false);
			}
			Owner.MaxStepHeight = 28.0;

			// Infinite reserve ammo while keeping magazine reloads intact
			int bMag = Owner.CountInv("BolterMag");
			if (bMag < 200) { Owner.GiveInventory("BolterMag", 200 - bMag); }
			int aBox = Owner.CountInv("AssaultCannonBox");
			if (aBox < 800) { Owner.GiveInventory("AssaultCannonBox", 800 - aBox); }
			int fTank = Owner.CountInv("FlamerTank");
			if (fTank < 1800) { Owner.GiveInventory("FlamerTank", 1800 - fTank); }

			// Guarantee every ranged Terminator class (including takeover squadmates) gets a native Power Fist
			if (meleeCooldown > 0) { meleeCooldown--; }
			PlayerBase pb = PlayerBase(Owner);
			if (pb && pb.player && pb.player.ReadyWeapon)
			{
				Name rwCls = pb.player.ReadyWeapon.GetClassName();
				if (!pb.readySecondaryWeaponActive && rwCls != 'Thunderhammer' && rwCls != 'LightningClaws')
				{
					if (pb.CountInv("Powerfist") == 0) { pb.GiveInventory("Powerfist", 1); }
					let pfa = SecondaryWeaponActive(pb.FindInventory("PowerfistActive"));
					if (!pfa)
					{
						pb.GiveInventory("PowerfistActive", 1);
						pfa = SecondaryWeaponActive(pb.FindInventory("PowerfistActive"));
					}
					if (pfa)
					{
						pb.readySecondaryWeaponActive = pfa;
						pb.UseInventory(pfa);
					}
				}

				// Animated panic melee during Reload / NoAmmo / Fire via CustomInventory A_Overlay (zero red errors!)
				if ((pb.player.cmd.buttons & BT_ALTATTACK) && meleeCooldown <= 0
					&& rwCls != 'Thunderhammer' && rwCls != 'LightningClaws')
				{
					Weapon wp = pb.player.ReadyWeapon;
					let psp = pb.player.FindPSprite(PSP_WEAPON);
					State rdy = wp.ResolveState("Ready");
					State sel = wp.ResolveState("Select");
					State des = wp.ResolveState("Deselect");
					bool inReady = psp && psp.CurState && rdy && Owner.InStateSequence(psp.CurState, rdy);
					bool switching = psp && psp.CurState
						&& ((sel && Owner.InStateSequence(psp.CurState, sel)) || (des && Owner.InStateSequence(psp.CurState, des)));
					if (!inReady && !switching)
					{
						string panicCls = "SpaceHulkPanicPowerfist";
						int cd = 22;
						if (pb.readySecondaryWeaponActive)
						{
							Name sCls = pb.readySecondaryWeaponActive.GetClassName();
							if (sCls == 'ForceswordActive') { panicCls = "SpaceHulkPanicForcesword"; cd = 22; }
							else if (sCls == 'ChainfistActive') { panicCls = "SpaceHulkPanicChainfist"; cd = 14; }
						}
						let pi = Inventory(pb.FindInventory(panicCls));
						if (!pi)
						{
							pb.GiveInventory(panicCls, 1);
							pi = Inventory(pb.FindInventory(panicCls));
						}
						if (pi)
						{
							pb.UseInventory(pi);
							meleeCooldown = cd;
						}
					}
				}
			}
		}
		if (Owner && !Owner.bDestroyed && Owner.health > 0 && Owner is "TerminatorBase" && Owner.bFriendly)
		{
			Actor t = Owner.target;
			if (t && (t is "PlayerPawn" || t.bFriendly))
			{
				State st = Owner.CurState;
				State ms = Owner.ResolveState("Missile");
				State mw = Owner.ResolveState("MissileWalk");
				if (st && ((ms && Owner.InStateSequence(st, ms)) || (mw && Owner.InStateSequence(st, mw))))
				{
					Owner.SetStateLabel("See");
				}
			}
		}
	}

	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		if (!passive || damage <= 0 || !Owner)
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
	States
	{
		Spawn:
			AMMO A -1;
			Stop;
	}
	override bool TryPickup(in out Actor toucher)
	{
		if (!toucher) return false;
		bool gave = false;
		if (toucher.CountInv("BolterMag") < 200) { toucher.GiveInventory("BolterMag", 40); gave = true; }
		if (toucher.CountInv("AssaultCannonBox") < 800) { toucher.GiveInventory("AssaultCannonBox", 200); gave = true; }
		if (toucher.CountInv("FlamerTank") < 1800) { toucher.GiveInventory("FlamerTank", 300); gave = true; }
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
			Stop;
	}
}