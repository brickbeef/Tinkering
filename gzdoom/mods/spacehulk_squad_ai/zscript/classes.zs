// 6 Playable Space Marine Classes:
//   - Tactical Terminator, Heavy Terminator, Apothecary Terminator, Librarian Terminator
//   - Standard Astartes (Power Armor profile)
// Inherits directly from spacehulktest.pk3 PlayerTMA/PlayerTMC/PlayerTME/PlayerTSD
// so all portraits, TerminatorTorch flashlights, footsteps, and base weapons stay intact.

class SpaceHulkTerminatorArmor : BasicArmorPickup
{
	Default
	{
		Armor.SavePercent 65.0;
		Armor.SaveAmount 150;
		Inventory.PickupMessage "Terminator Crux plate reinforced.";
	}
}

class SpaceHulkHeavyArmor : BasicArmorPickup
{
	Default
	{
		Armor.SavePercent 70.0;
		Armor.SaveAmount 180;
		Inventory.PickupMessage "Heavy Terminator plate reinforced.";
	}
}

class SpaceHulkPowerArmor : BasicArmorPickup
{
	Default
	{
		Armor.SavePercent 50.0;
		Armor.SaveAmount 100;
		Inventory.PickupMessage "Mark X Power Armor integrity restored.";
	}
}

class SpaceHulkPlasmaArmor : BasicArmorPickup
{
	Default
	{
		Armor.SavePercent 55.0;
		Armor.SaveAmount 110;
		Inventory.PickupMessage "Reinforced Plasma Specialist plate restored.";
	}
}

class SpaceHulkTactical : PlayerTMA
{
	Default
	{
		Player.DisplayName "Tactical Terminator";
		Player.Portrait "TMAAB1";
		Health 150;
		Player.MaxHealth 150;
		Mass 400;
		Speed 0.30;
		Player.ForwardMove 0.94, 0.94;
		Player.SideMove 0.90, 0.90;
		Player.StartItem "Stormbolter";
		Player.StartItem "StormbolterMag", 200;
		Player.StartItem "StormbolterAmmo", 40;
		Player.StartItem "SpaceHulkTerminatorArmor", 1;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		stepSound = "terminator/step";
		stepSoundVolume = 0.65;
	}
}

class SpaceHulkHeavy : PlayerTMC
{
	Default
	{
		Player.DisplayName "Heavy Terminator";
		Player.Portrait "TMCAB1";
		Health 175;
		Player.MaxHealth 175;
		Mass 520;
		Speed 0.28;
		Player.ForwardMove 0.90, 0.90;
		Player.SideMove 0.86, 0.86;
		Player.StartItem "AssaultCannon";
		Player.StartItem "HeavyFlamer";
		Player.StartItem "AssaultCannonBox", 800;
		Player.StartItem "AssaultCannonAmmo", 200;
		Player.StartItem "LargeFlamerTank", 1800;
		Player.StartItem "HeavyFlamerAmmo", 300;
		Player.StartItem "SpaceHulkHeavyArmor", 1;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		stepSound = "terminator/step";
		stepSoundVolume = 0.72;
	}
}

class SpaceHulkApothecary : PlayerTME
{
	Default
	{
		Player.DisplayName "Apothecary Terminator";
		Player.Portrait "TMAAB1";
		Health 150;
		Player.MaxHealth 150;
		Mass 400;
		Speed 0.32;
		Player.ForwardMove 0.97, 0.97;
		Player.SideMove 0.93, 0.93;
		Player.StartItem "Stormbolter";
		Player.StartItem "StormbolterMag", 200;
		Player.StartItem "StormbolterAmmo", 40;
		Player.StartItem "SH_Narthecium";
		Player.StartItem "SpaceHulkTerminatorArmor", 1;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		stepSound = "terminator/step";
		stepSoundVolume = 0.64;
	}
}

class SpaceHulkLibrarian : PlayerTSD
{
	Default
	{
		Player.DisplayName "Librarian Terminator";
		Player.Portrait "TSDAB1";
		Health 140;
		Player.MaxHealth 140;
		Mass 380;
		Speed 0.32;
		Player.ForwardMove 0.97, 0.97;
		Player.SideMove 0.93, 0.93;
		Player.StartItem "Stormbolter";
		Player.StartItem "StormbolterMag", 200;
		Player.StartItem "StormbolterAmmo", 40;
		Player.StartItem "SH_ForceSword";
		Player.StartItem "SpaceHulkTerminatorArmor", 1;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		stepSound = "terminator/step";
		stepSoundVolume = 0.62;
	}
}

class SpaceHulkAstartes : PlayerTMA
{
	Default
	{
		Player.DisplayName "Standard Astartes";
		Player.Portrait "TMAAB1";
		Health 115;
		Player.MaxHealth 115;
		Mass 220;
		Speed 0.44;
		Player.ForwardMove 1.12, 1.12;
		Player.SideMove 1.08, 1.08;
		Player.StartItem "Stormbolter";
		Player.StartItem "StormbolterMag", 240;
		Player.StartItem "StormbolterAmmo", 40;
		Player.StartItem "SH_BreacherShield";
		Player.StartItem "SpaceHulkPowerArmor", 1;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		stepSound = "terminator/step";
		stepSoundVolume = 0.42;
	}

	// Passive Breacher Shield mitigation (20%) when not already holding SH_BreacherShield
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (damage > 0 && player && !(player.ReadyWeapon is "SH_BreacherShield"))
		{
			damage = max(1, int(damage * 0.80));
		}
		return Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
	}
}

class SpaceHulkChaplain : PlayerTMA
{
	Default
	{
		Player.DisplayName "Chaplain Terminator";
		Player.Portrait "TMAAB1";
		Health 155;
		Player.MaxHealth 155;
		Mass 420;
		Speed 0.31;
		Player.ForwardMove 0.96, 0.96;
		Player.SideMove 0.92, 0.92;
		Player.StartItem "Stormbolter";
		Player.StartItem "StormbolterMag", 200;
		Player.StartItem "StormbolterAmmo", 40;
		Player.StartItem "SpaceHulkTerminatorArmor", 1;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		stepSound = "terminator/step";
		stepSoundVolume = 0.66;
	}
}

class SpaceHulkAssaultTerm : PlayerTMA
{
	Default
	{
		Player.DisplayName "Assault Terminator";
		Player.Portrait "TMAAB1";
		Health 165;
		Player.MaxHealth 165;
		Mass 460;
		Speed 0.33;
		Player.ForwardMove 0.99, 0.99;
		Player.SideMove 0.95, 0.95;
		Player.StartItem "Stormbolter";
		Player.StartItem "StormbolterMag", 160;
		Player.StartItem "StormbolterAmmo", 40;
		Player.StartItem "ThunderHammer";
		Player.StartItem "LightningClaws";
		Player.StartItem "SpaceHulkTerminatorArmor", 1;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		stepSound = "terminator/step";
		stepSoundVolume = 0.68;
	}
}

class SpaceHulkVanguard : PlayerTMA
{
	Default
	{
		Player.DisplayName "Assault Vanguard";
		Player.Portrait "TMAAB1";
		Health 120;
		Player.MaxHealth 120;
		Mass 210;
		Speed 0.48;
		Player.ForwardMove 1.18, 1.18;
		Player.SideMove 1.14, 1.14;
		Player.StartItem "Stormbolter";
		Player.StartItem "StormbolterMag", 200;
		Player.StartItem "StormbolterAmmo", 40;
		Player.StartItem "LightningClaws";
		Player.StartItem "SpaceHulkPowerArmor", 1;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		stepSound = "terminator/step";
		stepSoundVolume = 0.40;
	}
}