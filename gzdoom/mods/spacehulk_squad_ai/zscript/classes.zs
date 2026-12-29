// 4 Terminator Player Classes + Terminator Plate Armor + Heavy Terminator Feel.
// Inherits directly from spacehulktest.pk3 PlayerTMA/PlayerTMC/PlayerTME/PlayerTSD
// so all sprites, portraits, TerminatorTorch flashlights, footsteps, and weapons stay 100% intact.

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
		stepSoundVolume = 0.65;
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
		stepSoundVolume = 0.62;
	}
}
