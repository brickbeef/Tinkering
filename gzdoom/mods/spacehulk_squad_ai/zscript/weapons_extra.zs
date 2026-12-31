// Playable custom 40k weapons for Armory, new Astartes classes, and Asset Picker swaps.
// SH_PlasmaGun uses embedded SHPLA0/SHPLB0 sprites (scaled from RPLS in SH_DerelictBreach_Sprites_v3.pk3)
// so it renders a real first-person Plasma Gun instead of the ARCB powerfist spark.
// All 4 custom weapons read live Weapon Lab tuning CVars (sh_wpn_dmg_*, sh_wpn_rof_*, sh_wpn_mag_*).

class SH_WeaponTuneHelper
{
	static int GetDmg(string cvarName, int fallback)
	{
		CVar cv = CVar.FindCVar(cvarName);
		if (!cv) return fallback;
		int v = cv.GetInt();
		return (v > 0) ? clamp(v, 1, 500) : fallback;
	}

	static int ScaleTics(int baseTics, string rofCvar)
	{
		CVar cv = CVar.FindCVar(rofCvar);
		double r = cv ? cv.GetFloat() : 1.0;
		if (r <= 0.1) r = 1.0;
		return max(1, int(round(double(baseTics) / r)));
	}

	static int GetMag(string cvarName, int fallback)
	{
		CVar cv = CVar.FindCVar(cvarName);
		if (!cv) return fallback;
		int v = cv.GetInt();
		return (v > 0) ? clamp(v, 1, 1000) : fallback;
	}
}

class SH_PlasmaAmmo : Ammo
{
	Default
	{
		Inventory.Amount 16;
		Inventory.MaxAmount 64;
		Ammo.BackpackAmount 16;
		Ammo.BackpackMaxAmount 96;
		Inventory.Icon "CELLA0";
		Inventory.PickupMessage "Picked up a plasma cell.";
	}
	States
	{
	Spawn:
		SHPL A -1 Bright;
		Stop;
	}
}

class SH_PlayerPlasmaBolt : Actor
{
	Default
	{
		Radius 8;
		Height 10;
		Speed 38;
		FastSpeed 44;
		DamageFunction (SH_WeaponTuneHelper.GetDmg("sh_wpn_dmg_plasma", 65));
		Projectile;
		+FORCEXYBILLBOARD
		+BRIGHT
		RenderStyle "Add";
		Translation "0:255=%[0.0,0.0,0.0]:[0.18,0.72,1.0]";
		Alpha 0.94;
		Scale 0.85;
		DeathSound "weapons/plasmax";
		Obituary "%o was vaporized by plasma.";
	}
	States
	{
	Spawn:
		BAL1 AB 2 Bright A_SpawnItemEx("SH_PlasmaTrail", 0, 0, 0, 0, 0, 0, 0, SXF_NOCHECKPOSITION);
		Loop;
	Death:
		BAL1 C 2 Bright A_Explode(SH_WeaponTuneHelper.GetDmg("sh_wpn_dmg_plasma", 65), 76, 0);
		BAL1 DE 3 Bright;
		Stop;
	}
}

class SH_PlasmaTrail : Actor
{
	Default
	{
		+NOINTERACTION
		+FORCEXYBILLBOARD
		+BRIGHT
		RenderStyle "Add";
		Translation "0:255=%[0.0,0.0,0.0]:[0.15,0.68,1.0]";
		Alpha 0.42;
		Scale 0.48;
	}
	States
	{
	Spawn:
		BAL1 A 1 Bright A_FadeOut(0.16);
		Wait;
	}
}

class SH_PlayerSmiteBolt : Actor
{
	Default
	{
		Radius 10;
		Height 12;
		Speed 34;
		DamageFunction (SH_WeaponTuneHelper.GetDmg("sh_wpn_dmg_forcesword", 70));
		Projectile;
		+FORCEXYBILLBOARD
		+BRIGHT
		RenderStyle "Add";
		Translation "0:255=%[0.0,0.0,0.0]:[0.35,0.78,1.0]";
		Alpha 0.95;
		Scale 0.90;
		DeathSound "weapons/plasmax";
		Obituary "%o was undone by psychic smite.";
	}
	States
	{
	Spawn:
		BAL1 AB 2 Bright;
		Loop;
	Death:
		BAL1 C 2 Bright
		{
			A_StartSound("forcesword/hit", CHAN_AUTO, CHANF_OVERLAP, 0.72, ATTN_NORM, 0.92);
			A_Explode(max(40, SH_WeaponTuneHelper.GetDmg("sh_wpn_dmg_forcesword", 70)), 96, 0);
		}
		BAL1 DE 3 Bright;
		Stop;
	}
}

class SH_PlayerPlasmaMidBolt : SH_PlayerPlasmaBolt
{
	Default
	{
		Radius 10;
		Height 12;
		Speed 36;
		FastSpeed 42;
		DamageFunction (max(1, int(SH_WeaponTuneHelper.GetDmg("sh_wpn_dmg_plasma", 65) * 2.0)));
		Translation "0:255=%[0.0,0.0,0.0]:[0.24,0.82,1.0]";
		Scale 1.15;
	}
	States
	{
	Death:
		BAL1 C 2 Bright
		{
			A_StartSound("thunderhammer/hit", CHAN_AUTO, CHANF_OVERLAP, 0.65, ATTN_NORM, 1.15);
			A_Explode(max(1, int(SH_WeaponTuneHelper.GetDmg("sh_wpn_dmg_plasma", 65) * 2.0)), 116, 0);
		}
		BAL1 DE 3 Bright;
		Stop;
	}
}

class SH_PlayerPlasmaOverchargeBolt : SH_PlayerPlasmaBolt
{
	Default
	{
		Radius 12;
		Height 14;
		Speed 34;
		FastSpeed 40;
		DamageFunction (max(1, int(SH_WeaponTuneHelper.GetDmg("sh_wpn_dmg_plasma", 65) * 3.4)));
		Translation "0:255=%[0.0,0.0,0.0]:[0.42,0.92,1.0]";
		Alpha 1.0;
		Scale 1.5;
		Obituary "%o was incinerated by overcharged plasma.";
	}
	States
	{
	Spawn:
		BAL1 AB 2 Bright
		{
			A_SpawnItemEx("SH_PlasmaTrail", 0, 0, 0, 0, 0, 0, 0, SXF_NOCHECKPOSITION);
			A_SpawnParticle(0x66EEFF, SPF_FULLBRIGHT, 10, 5, frandom(0, 360), frandom(-6, 6), frandom(-6, 6), frandom(-4, 4), frandom(-1, 1), frandom(-1, 1), frandom(-1, 1), 0, 0, 0, 0.9, -1);
		}
		Loop;
	Death:
		BAL1 C 3 Bright
		{
			A_StartSound("weapons/rocklx", CHAN_AUTO, CHANF_OVERLAP, 0.95, ATTN_NORM, 0.82);
			A_StartSound("thunderhammer/hit", CHAN_AUTO, CHANF_OVERLAP, 0.95, ATTN_NORM, 0.75);
			int dmg = max(1, int(SH_WeaponTuneHelper.GetDmg("sh_wpn_dmg_plasma", 65) * 3.4));
			A_Explode(dmg, 176, 0);
			for (int i = 0; i < 18; i++)
			{
				double a = i * 20.0;
				A_SpawnParticle(0x77F0FF, SPF_FULLBRIGHT, 16, 6, a, cos(a) * 6, sin(a) * 6, 4, cos(a) * 5.5, sin(a) * 5.5, frandom(-1.5, 4.0), 0, 0, -0.1, 0.95, -1);
			}
		}
		BAL1 DE 4 Bright;
		Stop;
	}
}

class SH_PlasmaGun : Weapon
{
	bool magApplied;
	int chargeTics;
	int firedTier;

	Default
	{
		Weapon.SlotNumber 3;
		Weapon.SelectionOrder 450;
		Weapon.AmmoType "SH_PlasmaAmmo";
		Weapon.AmmoUse 0;
		Weapon.AmmoGive 64;
		Inventory.PickupMessage "Plasma Gun acquired.";
		Tag "Plasma Gun";
		+WEAPON.NOALERT
		+WEAPON.AMMO_OPTIONAL
	}

	override void DoEffect()
	{
		Super.DoEffect();
		if (!magApplied && owner)
		{
			magApplied = true;
			int maxM = SH_WeaponTuneHelper.GetMag("sh_wpn_mag_plasma", 64);
			Inventory a = owner.FindInventory("SH_PlasmaAmmo");
			if (a)
			{
				a.MaxAmount = maxM;
				if (a.Amount > maxM) a.Amount = maxM;
			}
		}
	}

	States
	{
	Ready:
		SHPL A 1 Offset(96, 54) A_WeaponReady;
		Loop;
	Deselect:
		SHPL A 1
		{
			invoker.chargeTics = 0;
			A_Lower(12);
		}
		Loop;
	Select:
		SHPL A 1
		{
			invoker.chargeTics = 0;
			A_Raise(12);
			if (player && player.mo is "PlayerBase" && PlayerBase(player.mo).readySecondaryWeaponActive == null)
			{
				PlayerBase(player.mo).CycleSecondaryWeapon();
			}
		}
		Loop;
	Fire:
		TNT1 A 0
		{
			invoker.chargeTics = 0;
			invoker.firedTier = 0;
			if (!invoker.owner || invoker.owner.CountInv("SH_PlasmaAmmo") < 1)
			{
				A_StartSound("noammo", CHAN_WEAPON, CHANF_DEFAULT, 0.75);
				return ResolveState("Ready");
			}
			return ResolveState("ChargeHold");
		}
	ChargeHold:
		SHPL A 1
		{
			int ammo = invoker.owner ? invoker.owner.CountInv("SH_PlasmaAmmo") : 0;
			bool holding = player && ((player.cmd.buttons & BT_ATTACK) != 0);
			if (holding && ammo >= 1)
			{
				if (invoker.chargeTics < 36)
				{
					invoker.chargeTics++;
					if (invoker.chargeTics == 12 && ammo >= 4)
					{
						A_StartSound("assaultcannon/enginestart", CHAN_WEAPON, CHANF_OVERLAP, 0.55, ATTN_NORM, 1.25);
						if (invoker.owner) invoker.owner.A_Log("\c[Cyan]Plasma coil: CHARGED (4 ammo)");
					}
					else if (invoker.chargeTics == 28 && ammo >= 8)
					{
						A_StartSound("weapons/plasmaf", CHAN_WEAPON, CHANF_OVERLAP, 0.75, ATTN_NORM, 1.65);
						A_StartSound("assaultcannon/enginestart", CHAN_WEAPON, CHANF_OVERLAP, 0.65, ATTN_NORM, 1.55);
						if (invoker.owner) invoker.owner.A_Log("\c[LightBlue]Plasma coil: OVERCHARGED (8 ammo)");
					}
				}
				double jx = (invoker.chargeTics >= 28 && ammo >= 8) ? frandom(-2.0, 2.0) : ((invoker.chargeTics >= 12 && ammo >= 4) ? frandom(-1.0, 1.0) : 0.0);
				double jy = (invoker.chargeTics >= 28 && ammo >= 8) ? frandom(-2.0, 2.0) : ((invoker.chargeTics >= 12 && ammo >= 4) ? frandom(-1.0, 1.0) : 0.0);
				A_WeaponOffset(96.0 + jx, 54.0 + jy);
				return ResolveState(null);
			}
			return ResolveState("ReleaseFire");
		}
		Loop;
	ReleaseFire:
		SHPL B 2 Bright Offset(102, 52)
		{
			int ammo = invoker.owner ? invoker.owner.CountInv("SH_PlasmaAmmo") : 0;
			int t = invoker.chargeTics;
			invoker.chargeTics = 0;
			if (ammo < 1)
			{
				A_StartSound("noammo", CHAN_WEAPON, CHANF_DEFAULT, 0.75);
				invoker.firedTier = 0;
				return ResolveState("Ready");
			}
			if (t >= 28 && ammo >= 8)
			{
				invoker.firedTier = 2;
				invoker.owner.TakeInventory("SH_PlasmaAmmo", 8);
				A_StartSound("weapons/plasmaf", CHAN_WEAPON, CHANF_OVERLAP, 1.0, ATTN_NORM, 0.62);
				A_StartSound("weapons/rocklx", CHAN_AUTO, CHANF_OVERLAP, 0.88, ATTN_NORM, 0.85);
				A_StartSound("thunderhammer/hit", CHAN_AUTO, CHANF_OVERLAP, 0.90, ATTN_NORM, 0.80);
				A_FireProjectile("SH_PlayerPlasmaOverchargeBolt", 0, false, 4, 2);
				A_AlertMonsters(960);
				A_SetTics(SH_WeaponTuneHelper.ScaleTics(4, "sh_wpn_rof_plasma"));
			}
			else if (t >= 12 && ammo >= 4)
			{
				invoker.firedTier = 1;
				invoker.owner.TakeInventory("SH_PlasmaAmmo", 4);
				A_StartSound("weapons/plasmaf", CHAN_WEAPON, CHANF_OVERLAP, 1.0, ATTN_NORM, 0.78);
				A_StartSound("thunderhammer/hit", CHAN_AUTO, CHANF_OVERLAP, 0.72, ATTN_NORM, 1.05);
				A_FireProjectile("SH_PlayerPlasmaMidBolt", 0, false, 4, 2);
				A_AlertMonsters(800);
				A_SetTics(SH_WeaponTuneHelper.ScaleTics(3, "sh_wpn_rof_plasma"));
			}
			else
			{
				invoker.firedTier = 0;
				invoker.owner.TakeInventory("SH_PlasmaAmmo", 1);
				A_StartSound("weapons/plasmaf", CHAN_WEAPON, CHANF_OVERLAP, 1.0, ATTN_NORM, 0.95);
				A_StartSound("thunderhammer/hit", CHAN_AUTO, CHANF_OVERLAP, 0.40, ATTN_NORM, 1.35);
				A_FireProjectile("SH_PlayerPlasmaBolt", 0, false, 4, 2);
				A_AlertMonsters(640);
				A_SetTics(SH_WeaponTuneHelper.ScaleTics(2, "sh_wpn_rof_plasma"));
			}
			return ResolveState(null);
		}
		SHPL C 4 Bright Offset(99, 56)
		{
			int baseRec = (invoker.firedTier == 2) ? 7 : ((invoker.firedTier == 1) ? 5 : 3);
			A_SetTics(SH_WeaponTuneHelper.ScaleTics(baseRec, "sh_wpn_rof_plasma"));
		}
		SHPL A 2 Offset(96, 54)
		{
			int baseCool = (invoker.firedTier == 2) ? 6 : ((invoker.firedTier == 1) ? 4 : 2);
			A_SetTics(SH_WeaponTuneHelper.ScaleTics(baseCool, "sh_wpn_rof_plasma"));
		}
		Goto Ready;
	Spawn:
		SHPL A -1 Bright;
		Stop;
	}
}

class SH_Narthecium : Weapon
{
	int healCooldown;

	Default
	{
		Weapon.SlotNumber 6;
		Weapon.SelectionOrder 900;
		Weapon.Kickback 60;
		Inventory.PickupMessage "Narthecium Medicae Drill ready.";
		Tag "Narthecium Drill";
		+WEAPON.MELEEWEAPON
	}

	override void DoEffect()
	{
		Super.DoEffect();
		if (healCooldown > 0) healCooldown--;
	}

	States
	{
	Ready:
		NLDA A 1 A_WeaponReady;
		Loop;
	Deselect:
		NLDA A 1 A_Lower(12);
		Loop;
	Select:
		NLDA A 1 A_Raise(12);
		Loop;
	Fire:
		NLDA A 2
		{
			int dmg = SH_WeaponTuneHelper.GetDmg("sh_wpn_dmg_narthecium", 40);
			A_StartSound("chainfist/start", CHAN_WEAPON, CHANF_OVERLAP, 0.70, ATTN_NORM, 1.15);
			A_CustomPunch(dmg, true, 0, "BulletPuff", 88);
			A_SetTics(SH_WeaponTuneHelper.ScaleTics(2, "sh_wpn_rof_narthecium"));
		}
		NLDA B 3
		{
			A_SetTics(SH_WeaponTuneHelper.ScaleTics(3, "sh_wpn_rof_narthecium"));
		}
		NLDA C 3
		{
			A_SetTics(SH_WeaponTuneHelper.ScaleTics(3, "sh_wpn_rof_narthecium"));
		}
		NLDA A 2 A_ReFire;
		Goto Ready;
	AltFire:
		NLDA B 4 Bright
		{
			if (invoker.healCooldown <= 0 && invoker.owner)
			{
				invoker.healCooldown = 35 * 4;
				Actor p = invoker.owner;
				p.GiveBody(25, p.SpawnHealth());
				A_StartSound("misc/i_pkup", CHAN_ITEM, CHANF_DEFAULT, 0.85, ATTN_NORM, 1.10);
				int healed = 0;
				ThinkerIterator it = ThinkerIterator.Create("Actor");
				Actor mo;
				while (mo = Actor(it.Next()))
				{
					if (!mo || mo.bDestroyed || mo == p || !mo.bFriendly || mo.health <= 0) continue;
					if (p.Distance3D(mo) <= 260.0 && mo.health < mo.SpawnHealth())
					{
						mo.GiveBody(35, mo.SpawnHealth());
						healed++;
					}
				}
				if (p.player)
				{
					if (healed > 0)
						p.A_Log("\c[Green]Narthecium pulse: +25 HP (healed " .. healed .. " allies)");
					else
						p.A_Log("\c[Green]Narthecium pulse: +25 HP");
				}
			}
			else if (invoker.owner && invoker.owner.player)
			{
				invoker.owner.A_Log("\c[Yellow]Narthecium recharging (" .. int(ceil(invoker.healCooldown / 35.0)) .. "s)");
			}
		}
		NLDA C 4 Bright;
		NLDA A 6;
		Goto Ready;
	Spawn:
		NLDA A -1;
		Stop;
	}
}

class SH_ForceSword : Weapon
{
	int smiteCd;

	Default
	{
		Weapon.SlotNumber 1;
		Weapon.SelectionOrder 1200;
		Weapon.Kickback 110;
		Inventory.PickupMessage "Force Sword attuned.";
		Tag "Force Sword";
		+WEAPON.MELEEWEAPON
	}

	override void DoEffect()
	{
		Super.DoEffect();
		if (smiteCd > 0) smiteCd--;
	}

	States
	{
	Ready:
		FSWA A 1 A_WeaponReady;
		Loop;
	Deselect:
		FSWA A 1 A_Lower(12);
		Loop;
	Select:
		FSWA A 1 A_Raise(12);
		Loop;
	Fire:
		FSWA A 2
		{
			int dmg = SH_WeaponTuneHelper.GetDmg("sh_wpn_dmg_forcesword", 70);
			A_StartSound("forcesword/fire", CHAN_WEAPON, CHANF_OVERLAP, 0.85);
			A_CustomPunch(dmg, true, 0, "BulletPuff", 104);
			A_SetTics(SH_WeaponTuneHelper.ScaleTics(2, "sh_wpn_rof_forcesword"));
		}
		FSWA B 2 Bright
		{
			A_SetTics(SH_WeaponTuneHelper.ScaleTics(2, "sh_wpn_rof_forcesword"));
		}
		FSWA C 2;
		FSWA D 3;
		FSWA A 3 A_ReFire;
		Goto Ready;
	AltFire:
		FSWA B 4 Bright
		{
			if (invoker.smiteCd <= 0)
			{
				invoker.smiteCd = 35 * 2;
				A_StartSound("weapons/plasmaf", CHAN_WEAPON, CHANF_OVERLAP, 0.88, ATTN_NORM, 1.25);
				A_FireProjectile("SH_PlayerSmiteBolt", 0, false, 0, 2);
			}
			else if (invoker.owner && invoker.owner.player)
			{
				invoker.owner.A_Log("\c[Cyan]Psychic focus recharging (" .. int(ceil(invoker.smiteCd / 35.0)) .. "s)");
			}
		}
		FSWA C 6;
		Goto Ready;
	Spawn:
		FSWA A -1;
		Stop;
	}
}

class SH_BreacherShield : Weapon
{
	Default
	{
		Weapon.SlotNumber 7;
		Weapon.SelectionOrder 2500;
		Weapon.Kickback 280;
		Inventory.PickupMessage "Breacher Stormshield raised.";
		Tag "Breacher Shield";
		+WEAPON.MELEEWEAPON
	}

	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		if (passive && owner && owner.player && owner.player.ReadyWeapon == self && damage > 0)
		{
			newdamage = max(1, int(damage * 0.65));
		}
	}

	States
	{
	Ready:
		SSHA A 1 A_WeaponReady;
		Loop;
	Deselect:
		SSHA A 1 A_Lower(10);
		Loop;
	Select:
		SSHA A 1 A_Raise(10);
		Loop;
	Fire:
		SSHA B 2
		{
			A_SetTics(SH_WeaponTuneHelper.ScaleTics(2, "sh_wpn_rof_shield"));
		}
		SSHA C 3
		{
			int dmg = SH_WeaponTuneHelper.GetDmg("sh_wpn_dmg_shield", 52);
			A_StartSound("powerfist/hitgs", CHAN_WEAPON, CHANF_OVERLAP, 0.85, ATTN_NORM, 0.82);
			A_CustomPunch(dmg, true, 0, "BulletPuff", 96);
			A_SetTics(SH_WeaponTuneHelper.ScaleTics(3, "sh_wpn_rof_shield"));
		}
		SSHA D 4
		{
			A_SetTics(SH_WeaponTuneHelper.ScaleTics(4, "sh_wpn_rof_shield"));
		}
		SSHA B 2
		{
			A_SetTics(SH_WeaponTuneHelper.ScaleTics(2, "sh_wpn_rof_shield"));
		}
		SSHA A 2 A_ReFire;
		Goto Ready;
	Spawn:
		SSHA A -1;
		Stop;
	}
}

class SH_MeltaAmmo : Ammo
{
	Default
	{
		Inventory.Amount 4;
		Inventory.MaxAmount 12;
		Ammo.BackpackAmount 4;
		Ammo.BackpackMaxAmount 20;
		Inventory.Icon "CELLA0";
		Inventory.PickupMessage "Picked up a melta fuel cell.";
	}
	States
	{
	Spawn:
		SHPL A -1 Bright;
		Stop;
	}
}

class SH_MeltaBolt : Actor
{
	Default
	{
		Radius 10;
		Height 12;
		Speed 46;
		FastSpeed 52;
		DamageFunction (SH_WeaponTuneHelper.GetDmg("sh_wpn_dmg_melta", 120));
		Projectile;
		+FORCEXYBILLBOARD
		+BRIGHT
		RenderStyle "Add";
		Alpha 0.95;
		Scale 0.85;
		DeathSound "weapons/rocklx";
		Obituary "%o was reduced to slag by a melta beam.";
	}
	States
	{
	Spawn:
		BAL1 AB 1 Bright A_SpawnParticle(0xFF7711, SPF_FULLBRIGHT, 10, 6, 0, 0, 0, 0, frandom(-1,1), frandom(-1,1), frandom(-1,1), 0, 0, 0, 0.9, -1);
		Loop;
	Death:
		MISL B 2 Bright
		{
			A_StartSound("thunderhammer/hit", CHAN_AUTO, CHANF_OVERLAP, 0.85, ATTN_NORM, 0.75);
			A_Explode(SH_WeaponTuneHelper.GetDmg("sh_wpn_dmg_melta", 120), 96, 0, true, 48);
			for (int i = 0; i < 16; i++)
			{
				double a = i * 22.5;
				A_SpawnParticle(0xFF8822, SPF_FULLBRIGHT, 16, 7, a, cos(a)*6, sin(a)*6, 4, cos(a)*5, sin(a)*5, frandom(-1,4), 0, 0, -0.1, 0.95, -1);
			}
			SpaceHulkToolsHandler tools = SpaceHulkToolsHandler(EventHandler.Find("SpaceHulkToolsHandler"));
			if (tools)
			{
				for (int i = 0; i < tools.weldedDoors.Size(); i++)
				{
					SpaceHulkWeldedDoor wd = tools.weldedDoors[i];
					if (!wd || !wd.active || !wd.sec) continue;
					if ((pos - wd.center).Length() <= 110.0)
					{
						wd.active = false;
						wd.hp = 0;
						double curZ = wd.sec.ceilingplane.ZatPoint(wd.center.xy);
						double openDelta = max(128.0, abs(wd.openZ - curZ));
						wd.sec.MoveCeiling(openDelta, wd.openZ, 0, 1, false);
						tools.SpawnWeldSparks(wd.center, 26, 0xFF6622);
					}
				}
			}
		}
		MISL CD 3 Bright;
		Stop;
	}
}

class SH_MeltaGun : Weapon
{
	Default
	{
		Weapon.SlotNumber 4;
		Weapon.SelectionOrder 380;
		Weapon.AmmoType "SH_MeltaAmmo";
		Weapon.AmmoUse 1;
		Weapon.AmmoGive 12;
		Inventory.PickupMessage "Melta Gun acquired.";
		Tag "Melta Gun";
		+WEAPON.NOALERT
	}
	States
	{
	Ready:
		SHMG A 1 Offset(96, 54) A_WeaponReady;
		Loop;
	Deselect:
		SHMG A 1 A_Lower(12);
		Loop;
	Select:
		SHMG A 1
		{
			A_Raise(12);
			if (player && player.mo is "PlayerBase" && PlayerBase(player.mo).readySecondaryWeaponActive == null)
			{
				PlayerBase(player.mo).CycleSecondaryWeapon();
			}
		}
		Loop;
	Fire:
		SHMG B 4 Bright Offset(104, 52)
		{
			A_StartSound("weapons/rocklx", CHAN_WEAPON, CHANF_OVERLAP, 0.72, ATTN_NORM, 1.35);
			A_FireProjectile("SH_MeltaBolt", 0, true, 4, 2);
			A_AlertMonsters(720);
			A_SetTics(SH_WeaponTuneHelper.ScaleTics(4, "sh_wpn_rof_melta"));
		}
		SHMG C 8 Bright Offset(100, 56)
		{
			A_SetTics(SH_WeaponTuneHelper.ScaleTics(8, "sh_wpn_rof_melta"));
		}
		SHMG A 10 Offset(96, 54)
		{
			A_SetTics(SH_WeaponTuneHelper.ScaleTics(10, "sh_wpn_rof_melta"));
		}
		SHMG A 4 Offset(96, 54)
		{
			A_SetTics(SH_WeaponTuneHelper.ScaleTics(4, "sh_wpn_rof_melta"));
			A_ReFire();
		}
		Goto Ready;
	Spawn:
		SHMG A -1 Bright;
		Stop;
	}
}