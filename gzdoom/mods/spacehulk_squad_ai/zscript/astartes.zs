// Normal Astartes Allied Squad & Playable Force Profile
// (sh_force_type: 0=Terminator Squad, 1=Astartes Strike Force, 2=Combined Arms)
// Includes SH_PerkHelper, SH_AstartesApothecary, SH_NartheciumPulse, dynamic lights & 40k pitched audio.

class SH_PerkHelper
{
	static int GetPerk()
	{
		CVar cv = CVar.FindCVar("sh_req_perk");
		if (!cv) return 0;
		return clamp(cv.GetInt(), 0, 5);
	}

	static string PerkLabel(int p = -1)
	{
		int val = (p >= 0) ? p : GetPerk();
		if (val == 1) return "REINFORCED SQUAD";
		if (val == 2) return "ORBITAL AUSPEX";
		if (val == 3) return "MASTER-CRAFTED";
		if (val == 4) return "ENHANCED NARTHECIUM";
		return "";
	}

	static double DamageMult()
	{
		return (GetPerk() == 3) ? 1.25 : 1.0;
	}

	static double SuppressionMult()
	{
		return (GetPerk() == 3) ? 1.35 : 1.0;
	}

	static double AuspexRangeMult()
	{
		return (GetPerk() == 2) ? 1.5 : 1.0;
	}
}

class SH_ForceHelper
{
	static int GetForceType()
	{
		CVar cv = CVar.FindCVar("sh_force_type");
		if (!cv) return 0;
		return clamp(cv.GetInt(), 0, 2);
	}

	static string ForceLabel(int f = -1)
	{
		int val = (f >= 0) ? f : GetForceType();
		if (val == 1) return "ASTARTES STRIKE FORCE";
		if (val == 2) return "COMBINED ARMS";
		return "TERMINATOR SQUAD";
	}

	static play void ApplyPlayerForceProfile(PlayerPawn p)
	{
		if (!p || p.bDestroyed) return;
		int f = GetForceType();
		if (f == 1)
		{
			p.Speed = 0.44;
			p.ForwardMove1 = 1.12;
			p.ForwardMove2 = 1.12;
			p.SideMove1 = 1.08;
			p.SideMove2 = 1.08;
			p.Mass = 220;
			p.MaxHealth = 115;
			if (p.health > 115) p.A_SetHealth(115);
			BasicArmor ba = BasicArmor(p.FindInventory("BasicArmor"));
			if (ba)
			{
				ba.Amount = 100;
				ba.MaxAmount = 100;
				ba.SavePercent = 0.50;
			}
		}
	}
}

class SH_ChapterHelper
{
	static int GetChapter()
	{
		CVar cv = CVar.FindCVar("sh_chapter");
		if (!cv) return 0;
		return clamp(cv.GetInt(), 0, 4);
	}

	static string ChapterLabel(int c = -1)
	{
		CVar lab = CVar.FindCVar("sh_chapter_label");
		if (c < 0 && lab && lab.GetString().Length() > 0)
		{
			return lab.GetString();
		}
		int val = (c >= 0) ? c : GetChapter();
		if (val == 1) return "BLOOD ANGELS";
		if (val == 2) return "ULTRAMARINES";
		if (val == 3) return "SPACE WOLVES";
		if (val == 4) return "BLACK TEMPLARS";
		return "DARK ANGELS";
	}

	static Name TranslationName(int c = -1)
	{
		int val = (c >= 0) ? c : GetChapter();
		if (val == 1) return 'SH_CH_BA';
		if (val == 2) return 'SH_CH_UM';
		if (val == 3) return 'SH_CH_SW';
		if (val == 4) return 'SH_CH_BT';
		return 'SH_CH_DA';
	}


	// --- Custom Chapter recolor (Armory & Visuals) ---
	// Builds a runtime palette translation from the custom armor and trim RGB CVars.

	static bool CustomChapterOn()
	{
		CVar cv = CVar.FindCVar("sh_custom_chapter");
		return cv && cv.GetBool();
	}

	static int ParseRgbPart(string s, int part, int fallback)
	{
		int start = 0;
		for (int k = 0; k < part; k++)
		{
			int c = s.IndexOf(",", start);
			if (c < 0) return fallback;
			start = c + 1;
		}
		int end = s.IndexOf(",", start);
		string piece = (end < 0) ? s.Mid(start) : s.Mid(start, end - start);
		if (piece.Length() == 0) return fallback;
		return clamp(piece.ToInt(), 0, 255);
	}

	static Color Shade(int r, int g, int b, double f)
	{
		// f < 1 darkens toward black, f > 1 lightens toward white.
		if (f <= 1.0) return Color(255, int(r * f), int(g * f), int(b * f));
		double t = f - 1.0;
		return Color(255, int(r + (255 - r) * t), int(g + (255 - g) * t), int(b + (255 - b) * t));
	}

	static void PaintRamp(out Translation tr, int start, int end, Color light, Color dark)
	{
		int span = max(1, end - start);
		for (int i = start; i <= end; i++)
		{
			double t = double(i - start) / span;
			tr.colors[i] = Color(255,
				int(light.r + (dark.r - light.r) * t),
				int(light.g + (dark.g - light.g) * t),
				int(light.b + (dark.b - light.b) * t));
		}
	}

	static TranslationID CustomTranslation()
	{
		string armor = "46,107,62";
		string trim = "212,175,55";
		CVar ca = CVar.FindCVar("sh_custom_armor_rgb");
		CVar ct = CVar.FindCVar("sh_custom_trim_rgb");
		if (ca) armor = ca.GetString();
		if (ct) trim = ct.GetString();
		string key = armor .. "|" .. trim;

		int ar = ParseRgbPart(armor, 0, 46), ag = ParseRgbPart(armor, 1, 107), ab = ParseRgbPart(armor, 2, 62);
		int tr_ = ParseRgbPart(trim, 0, 212), tg = ParseRgbPart(trim, 1, 175), tb = ParseRgbPart(trim, 2, 55);

		// Freedoom2 PLAYPAL, used as the identity base so untouched indices keep their color.
		static const int pal[] = {
			0x000000, 0x1F170B, 0x170F07, 0x4B4B4B, 0xFFFFFF, 0x1B1B1B, 0x131313, 0x0B0B0B, 0x070707, 0x2F371F, 0x232B0F, 0x171F07, 0x0F1700, 0x4F3B2B, 0x473323, 0x3F2B1B,
			0xFFB7B7, 0xF7ABAB, 0xF3A3A3, 0xEB9797, 0xE78F8F, 0xDF8787, 0xDB7B7B, 0xD37373, 0xCB6B6B, 0xC76363, 0xBF5B5B, 0xBB5757, 0xB34F4F, 0xAF4747, 0xA73F3F, 0xA33B3B,
			0x9B3333, 0x972F2F, 0x8F2B2B, 0x8B2323, 0x831F1F, 0x7F1B1B, 0x771717, 0x731313, 0x6B0F0F, 0x670B0B, 0x5F0707, 0x5B0707, 0x530707, 0x4F0000, 0x470000, 0x430000,
			0xFFEBDF, 0xFFE3D3, 0xFFDBC7, 0xFFD3BB, 0xFFCFB3, 0xFFC7A7, 0xFFBF9B, 0xFFBB93, 0xFFB383, 0xF7AB7B, 0xEFA373, 0xE79B6B, 0xDF9363, 0xD78B5B, 0xCF8353, 0xCB7F4F,
			0xBF7B4B, 0xB37347, 0xAB6F43, 0xA36B3F, 0x9B633B, 0x8F5F37, 0x875733, 0x7F532F, 0x774F2B, 0x6B4727, 0x5F4323, 0x533F1F, 0x4B371B, 0x3F2F17, 0x332B13, 0x2B230F,
			0xEFEFEF, 0xE7E7E7, 0xDFDFDF, 0xDBDBDB, 0xD3D3D3, 0xCBCBCB, 0xC7C7C7, 0xBFBFBF, 0xB7B7B7, 0xB3B3B3, 0xABABAB, 0xA7A7A7, 0x9F9F9F, 0x979797, 0x939393, 0x8B8B8B,
			0x838383, 0x7F7F7F, 0x777777, 0x6F6F6F, 0x6B6B6B, 0x636363, 0x5B5B5B, 0x575757, 0x4F4F4F, 0x474747, 0x434343, 0x3B3B3B, 0x373737, 0x2F2F2F, 0x272727, 0x232323,
			0x77FF6F, 0x6FEF67, 0x67DF5F, 0x5FCF57, 0x5BBF4F, 0x53AF47, 0x4B9F3F, 0x439337, 0x3F832F, 0x37732B, 0x2F6323, 0x27531B, 0x1F4317, 0x17330F, 0x13230B, 0x0B1707,
			0xBFA78F, 0xB79F87, 0xAF977F, 0xA78F77, 0x9F876F, 0x9B7F6B, 0x937B63, 0x8B735B, 0x836B57, 0x7B634F, 0x775F4B, 0x6F5743, 0x67533F, 0x5F4B37, 0x574333, 0x533F2F,
			0x9F8363, 0x8F7753, 0x836B4B, 0x775F3F, 0x675333, 0x5B472B, 0x4F3B23, 0x43331B, 0x7B7F63, 0x6F7357, 0x676B4F, 0x5B6347, 0x53573B, 0x474F33, 0x3F472B, 0x373F27,
			0xFFFF73, 0xEBDB57, 0xD7BB43, 0xC39B2F, 0xAF7B1F, 0x9B5B13, 0x874307, 0x732B00, 0xFFFFFF, 0xFFDBDB, 0xFFBBBB, 0xFF9B9B, 0xFF7B7B, 0xFF5F5F, 0xFF3F3F, 0xFF1F1F,
			0xFF0000, 0xEF0000, 0xE30000, 0xD70000, 0xCB0000, 0xBF0000, 0xB30000, 0xA70000, 0x9B0000, 0x8B0000, 0x7F0000, 0x730000, 0x670000, 0x5B0000, 0x4F0000, 0x430000,
			0xE7E7FF, 0xC7C7FF, 0xABABFF, 0x8F8FFF, 0x7373FF, 0x5353FF, 0x3737FF, 0x1B1BFF, 0x0000FF, 0x0000E3, 0x0000CB, 0x0000B3, 0x00009B, 0x000083, 0x00006B, 0x000053,
			0xFFFFFF, 0xFFEBDB, 0xFFD7BB, 0xFFC79B, 0xFFB37B, 0xFFA35B, 0xFF8F3B, 0xFF7F1B, 0xF37317, 0xEB6F0F, 0xDF670F, 0xD75F0B, 0xCB5707, 0xC34F00, 0xB74700, 0xAF4300,
			0xFFFFFF, 0xFFFFD7, 0xFFFFB3, 0xFFFF8F, 0xFFFF6B, 0xFFFF47, 0xFFFF23, 0xFFFF00, 0xA73F00, 0x9F3700, 0x932F00, 0x872300, 0x4F3B27, 0x432F1B, 0x372313, 0x2F1B0B,
			0x000053, 0x000047, 0x00003B, 0x00002F, 0x000023, 0x000017, 0x00000B, 0x000000, 0xFF9F43, 0xFFE74B, 0xFF7BFF, 0xFF00FF, 0xCF00CF, 0x9F009B, 0x6F006B, 0xA76B6B
		};

		Translation tr;
		for (int i = 0; i < 256; i++)
		{
			int c = pal[i];
			tr.colors[i] = Color(255, (c >> 16) & 255, (c >> 8) & 255, c & 255);
		}
		Color light = Shade(ar, ag, ab, 1.45);
		Color dark = Shade(ar, ag, ab, 0.30);
		tr.colors[4] = light;                       // pure white (bone plate highlights)
		PaintRamp(tr, 80, 111, light, dark);         // neutral greys (classic bone / grey plate)
		PaintRamp(tr, 112, 127, light, dark);        // green ramp (classic marine armor)
		PaintRamp(tr, 128, 143, light, dark);        // bone / tan ramp
		PaintRamp(tr, 3, 3, Shade(ar, ag, ab, 0.8), Shade(ar, ag, ab, 0.8));
		PaintRamp(tr, 160, 167, Shade(tr_, tg, tb, 1.35), Shade(tr_, tg, tb, 0.45)); // gold/yellow trim

		return tr.AddTranslation();
	}

	static bool ClassicChapter()
	{
		CVar cv = CVar.FindCVar("sh_chapter_classic");
		return cv && cv.GetBool();
	}

	static play void ApplyChapterArmor(Actor mate)
	{
		if (!mate || mate.bDestroyed) return;
		bool loyalist = (mate is "SH_AstartesBase") || (mate is "TerminatorBase");
		if (!loyalist) return;
		if (ClassicChapter())
		{
			mate.translation = 0;
			return;
		}
		if (CustomChapterOn())
		{
			TranslationID custom = Translation.GetID('SH_CH_CUSTOM');
			if (custom)
			{
				mate.translation = custom;
			}
			else
			{
				mate.translation = CustomTranslation();
			}
			return;
		}
		if (mate is "SH_AstartesApothecary") return; // Apothecary keeps white/crimson medicae plate
		mate.A_SetTranslation(TranslationName());
	}

	static string CallsignFor(string rosterKey, string fallbackName)
	{
		int ch = GetChapter();
		if (ch == 0) return fallbackName; // Dark Angels default names
		if (ch == 1)
		{
			// Blood Angels
			if (rosterKey == "Gideon") return "Sgt. Dante";
			if (rosterKey == "Barachiel") return "Bro. Leonatos";
			if (rosterKey == "Nahaman") return "Bro. Cloten";
			if (rosterKey == "Claudio") return "Bro. Karlaen";
			if (rosterKey == "Leon") return "Bro. Tycho";
			if (rosterKey == "Titus") return "Bro. Raphael";
			if (rosterKey == "Corvus") return "Bro. Furio";
			if (rosterKey == "Cassian") return "Bro. Antargo";
			if (rosterKey == "Lucian") return "Bro. Zephon";
			if (rosterKey == "Varro") return "Bro. Raldoron";
			if (rosterKey == "Vael") return "Bro. Donatos";
			if (rosterKey == "Decimus") return "Bro. Moriar";
			if (rosterKey == "Malakor") return "Apo. Corbulo";
		}
		else if (ch == 2)
		{
			// Ultramarines
			if (rosterKey == "Gideon") return "Sgt. Telion";
			if (rosterKey == "Barachiel") return "Bro. Pasanius";
			if (rosterKey == "Nahaman") return "Bro. Agemman";
			if (rosterKey == "Claudio") return "Bro. Cato";
			if (rosterKey == "Leon") return "Bro. Severus";
			if (rosterKey == "Titus") return "Bro. Titus";
			if (rosterKey == "Corvus") return "Bro. Ventris";
			if (rosterKey == "Cassian") return "Bro. Sidonus";
			if (rosterKey == "Lucian") return "Bro. Chairon";
			if (rosterKey == "Varro") return "Bro. Gadriel";
			if (rosterKey == "Vael") return "Bro. Invictus";
			if (rosterKey == "Decimus") return "Bro. Decimus";
			if (rosterKey == "Malakor") return "Apo. Pythol";
		}
		else if (ch == 3)
		{
			// Space Wolves
			if (rosterKey == "Gideon") return "Sgt. Ragnar";
			if (rosterKey == "Barachiel") return "Bro. Ulrik";
			if (rosterKey == "Nahaman") return "Bro. Bjorn";
			if (rosterKey == "Claudio") return "Bro. Krom";
			if (rosterKey == "Leon") return "Bro. Arjac";
			if (rosterKey == "Titus") return "Bro. Lukas";
			if (rosterKey == "Corvus") return "Bro. Haldor";
			if (rosterKey == "Cassian") return "Bro. Torvald";
			if (rosterKey == "Lucian") return "Bro. Sven";
			if (rosterKey == "Varro") return "Bro. Hakon";
			if (rosterKey == "Vael") return "Bro. Ranulf";
			if (rosterKey == "Decimus") return "Bro. Gunnar";
			if (rosterKey == "Malakor") return "Apo. Njal";
		}
		else if (ch == 4)
		{
			// Black Templars
			if (rosterKey == "Gideon") return "Sgt. Grimaldus";
			if (rosterKey == "Barachiel") return "Bro. Helbrecht";
			if (rosterKey == "Nahaman") return "Bro. Priamus";
			if (rosterKey == "Claudio") return "Bro. Bayard";
			if (rosterKey == "Leon") return "Bro. Sigismund";
			if (rosterKey == "Titus") return "Bro. Draco";
			if (rosterKey == "Corvus") return "Bro. Nerovar";
			if (rosterKey == "Cassian") return "Bro. Cador";
			if (rosterKey == "Lucian") return "Bro. Brusc";
			if (rosterKey == "Varro") return "Bro. Bastilan";
			if (rosterKey == "Vael") return "Bro. Alaric";
			if (rosterKey == "Decimus") return "Bro. Adelard";
			if (rosterKey == "Malakor") return "Apo. Tancred";
		}
		return fallbackName;
	}
}

class SH_LoadoutHelper
{
	static int GetLoadout()
	{
		CVar cv = CVar.FindCVar("sh_loadout");
		if (!cv) return 0;
		return clamp(cv.GetInt(), 0, 5);
	}

	static string LoadoutLabel(int l = -1)
	{
		int val = (l >= 0) ? l : GetLoadout();
		if (val == 1) return "HEAVY ASSAULT";
		if (val == 2) return "PURGE";
		if (val == 3) return "SPEARHEAD";
		if (val == 4) return "PLASMA";
		if (val == 5) return "MELTA";
		return "BALANCED";
	}

	static play void ApplyPlayerLoadout(PlayerPawn p)
	{
		if (!p || p.bDestroyed) return;
		int lo = GetLoadout();
		if (lo == 1)
		{
			// Heavy Assault: Assault Cannon + generous ammo box
			if (!p.FindInventory("AssaultCannon")) p.GiveInventory("AssaultCannon", 1);
			p.GiveInventory("AssaultCannonBox", 600);
			p.GiveInventory("AssaultCannonAmmo", 200);
			p.A_SelectWeapon("AssaultCannon");
		}
		else if (lo == 2)
		{
			// Purge: Heavy Flamer + fuel tank
			if (!p.FindInventory("HeavyFlamer")) p.GiveInventory("HeavyFlamer", 1);
			p.GiveInventory("LargeFlamerTank", 1200);
			p.GiveInventory("HeavyFlamerAmmo", 300);
			p.A_SelectWeapon("HeavyFlamer");
		}
		else if (lo == 3)
		{
			// Spearhead: Stormbolter + Assault Cannon secondary reserve + armor boost
			if (!p.FindInventory("Stormbolter")) p.GiveInventory("Stormbolter", 1);
			p.GiveInventory("StormbolterMag", 240);
			p.GiveInventory("StormbolterAmmo", 40);
			if (!p.FindInventory("AssaultCannon")) p.GiveInventory("AssaultCannon", 1);
			p.GiveInventory("AssaultCannonBox", 400);
			p.GiveInventory("AssaultCannonAmmo", 200);
			p.A_SelectWeapon("Stormbolter");
		}
		else if (lo == 4)
		{
			// Plasma Specialist: SH_PlasmaGun + full cell reserve
			if (!p.FindInventory("SH_PlasmaGun")) p.GiveInventory("SH_PlasmaGun", 1);
			if (p.CountInv("SH_PlasmaAmmo") < 200) p.GiveInventory("SH_PlasmaAmmo", 200 - p.CountInv("SH_PlasmaAmmo"));
			p.A_SelectWeapon("SH_PlasmaGun");
		}
		else if (lo == 5)
		{
			// Melta Breacher: SH_MeltaGun + full fuel cells
			if (!p.FindInventory("SH_MeltaGun")) p.GiveInventory("SH_MeltaGun", 1);
			if (p.CountInv("SH_MeltaAmmo") < 12) p.GiveInventory("SH_MeltaAmmo", 12 - p.CountInv("SH_MeltaAmmo"));
			p.A_SelectWeapon("SH_MeltaGun");
		}
		else if (lo == 0)
		{
			// Class Default: honor each class's signature weapon and log active class clearly.
			if (p is "SpaceHulkHeavy")
			{
				if (!p.FindInventory("AssaultCannon")) p.GiveInventory("AssaultCannon", 1);
				p.A_SelectWeapon("AssaultCannon");
			}
			else if (p is "SpaceHulkApothecary")
			{
				if (!p.FindInventory("SH_Narthecium")) p.GiveInventory("SH_Narthecium", 1);
			}
			else if (p is "SpaceHulkLibrarian")
			{
				if (!p.FindInventory("SH_ForceSword")) p.GiveInventory("SH_ForceSword", 1);
			}
			else if (p is "SpaceHulkAstartes")
			{
				if (!p.FindInventory("SH_BreacherShield")) p.GiveInventory("SH_BreacherShield", 1);
			}
			else if (p is "SpaceHulkAssaultTerm")
			{
				if (!p.FindInventory("ThunderHammer")) p.GiveInventory("ThunderHammer", 1);
				p.A_SelectWeapon("ThunderHammer");
			}
			else if (p is "SpaceHulkVanguard")
			{
				if (!p.FindInventory("LightningClaws")) p.GiveInventory("LightningClaws", 1);
				p.A_SelectWeapon("LightningClaws");
			}
		}
		Console.Printf("[Class] Active PlayerPawn=%s (Speed=%.2f HP=%d/%d)", p.GetClassName(), p.Speed, p.health, p.MaxHealth);
	}
}

class SH_VetHelper
{
	// Parses sh_vet_ranks ("Gideon:2,Titus:1,Barachiel:R")
	// Returns: -1 = Recovering, 0 = Standard, 1 = Veteran, 2 = Honored
	static int GetRankFor(string key)
	{
		if (key.Length() == 0) return 0;
		CVar cv = CVar.FindCVar("sh_vet_ranks");
		if (!cv) return 0;
		string raw = cv.GetString();
		if (raw.Length() == 0) return 0;

		Array<string> parts;
		raw.Split(parts, ",");
		for (int i = 0; i < parts.Size(); i++)
		{
			string entry = parts[i];
			int sep = entry.IndexOf(":");
			if (sep <= 0) continue;
			string k = entry.Left(sep);
			string v = entry.Mid(sep + 1);
			if (k ~== key)
			{
				if (v ~== "R") return -1;
				int iv = v.ToInt();
				return clamp(iv, 0, 2);
			}
		}
		return 0;
	}
}

class SH_NartheciumPulse : Actor
{
	int age;

	Default
	{
		Radius 4;
		Height 4;
		+NOGRAVITY
		+NOBLOCKMAP
		+NOINTERACTION
		+BRIGHT
		RenderStyle "Add";
		Alpha 0.9;
		Scale 0.65;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		age = 0;
		A_AttachLight("medpulse", DynamicLight.PointLight, 0x22FF88, 115, 90, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 24));
		A_StartSound("misc/i_pkup", CHAN_AUTO, CHANF_DEFAULT, 0.78, ATTN_NORM, 1.28);
		for (int i = 0; i < 16; i++)
		{
			double ang = i * 22.5;
			A_SpawnParticle(0x33FF99, SPF_FULLBRIGHT, 22, 5, ang,
				cos(ang) * 16.0, sin(ang) * 16.0, 20.0, cos(ang) * 1.4, sin(ang) * 1.4, 2.2, 0, 0, 0, 0.95, -1);
		}
	}

	override void OnDestroy()
	{
		A_RemoveLight("medpulse");
		Super.OnDestroy();
	}

	States
	{
		Spawn:
			PLSE ABCDE 3 Bright;
			Stop;
	}
}

class SH_AstartesBolt : Actor
{
	Default
	{
		Radius 4;
		Height 6;
		Speed 50;
		DamageFunction (int(random(14, 22) * SH_PerkHelper.DamageMult()));
		Projectile;
		+BRIGHT
		Scale 0.42;
		RenderStyle "Add";
		Alpha 0.95;
		SeeSound "stormbolter/fire";
		DeathSound "imp/shotx";
		Species "Astartes";
		+DONTHARMSPECIES
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight("bolt", DynamicLight.PointLight, 0xFFAA33, 52, 40, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 2));
		A_StartSound("stormbolter/fire", CHAN_AUTO, CHANF_DEFAULT, 0.65, ATTN_NORM, 0.90);
	}

	override void OnDestroy()
	{
		A_RemoveLight("bolt");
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

class SH_AstartesPlasma : Actor
{
	Default
	{
		Radius 6;
		Height 10;
		Speed 38;
		DamageFunction (int(random(24, 38) * SH_PerkHelper.DamageMult()));
		Projectile;
		+BRIGHT
		Scale 0.74;
		RenderStyle "Add";
		Alpha 0.96;
		SeeSound "weapons/plasmaf";
		DeathSound "weapons/plasmax";
		Species "Astartes";
		+DONTHARMSPECIES
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight("aplasma", DynamicLight.PointLight, 0x33CCFF, 96, 78, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 4));
	}

	override void OnDestroy()
	{
		A_RemoveLight("aplasma");
		Super.OnDestroy();
	}

	States
	{
		Spawn:
			PLSS AB 2 Bright
			{
				A_SpawnParticle(0x55DDFF, SPF_FULLBRIGHT, 10, 4, 0, frandom(-3, 3), frandom(-3, 3), 0, 0, 0, 0, 0, 0, 0, 0.85, -1);
			}
			Loop;
		Death:
			PLSE ABCDE 3 Bright;
			Stop;
	}
}

class SH_AstartesBase : Actor
{
	Default
	{
		Monster;
		+FRIENDLY
		Radius 14;
		Height 56;
		Mass 420;
		MaxStepHeight 32;
		MaxDropOffHeight 48;
		Scale 1.06;
		Species "Astartes";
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
	}
}

// Tactical Marine: Ultramarine cobalt armor, Bolter 3-round bursts.
class SH_AstartesTactical : SH_AstartesBase
{
	Default
	{
		Tag "Tactical Marine";
		Health 280;
		Speed 10.5;
		PainChance 40;
		MeleeRange 60;
		MaxTargetRange 1200;
		MinMissileChance 72;
		Translation "112:127=192:207";
		PainSound "grunt/pain";
		DeathSound "grunt/death";
	}

	States
	{
		Spawn:
			PLAY A 6 A_Look;
			Loop;
		See:
			PLAY AABBCCDD 2 A_Chase;
			Loop;
		Melee:
			PLAY E 3 A_FaceTarget;
			PLAY F 4 A_CustomMeleeAttack(random(18, 28), "grunt/pain", "", "Melee");
			Goto See;
		Missile:
			PLAY E 3 A_FaceTarget;
			PLAY F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_AstartesBolt", 36, 0, frandom(-1.6, 1.6));
			}
			PLAY E 2 A_FaceTarget;
			PLAY F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_AstartesBolt", 36, 0, frandom(-1.8, 1.8));
			}
			PLAY E 2 A_FaceTarget;
			PLAY F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_AstartesBolt", 36, 0, frandom(-2.0, 2.0));
			}
			PLAY E 4;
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

// Assault Marine: Crimson armor, high speed, Chainsword + Bolt Pistol.
class SH_AstartesAssault : SH_AstartesBase
{
	Default
	{
		Tag "Assault Marine";
		Health 310;
		Speed 11.5;
		PainChance 36;
		MeleeRange 72;
		MaxTargetRange 520;
		MinMissileChance 96;
		Translation "112:127=176:191";
		PainSound "grunt/pain";
		DeathSound "grunt/death";
	}

	States
	{
		Spawn:
			PLAY A 6 A_Look;
			Loop;
		See:
			PLAY AABBCCDD 2 A_Chase;
			Loop;
		Melee:
			PLAY E 3 A_FaceTarget;
			PLAY F 3
			{
				A_FaceTarget();
				A_StartSound("forcesword/hit", CHAN_WEAPON, CHANF_DEFAULT, 0.90, ATTN_NORM, 0.92);
				A_CustomMeleeAttack(int(random(28, 42) * SH_PerkHelper.DamageMult()), "forcesword/hit", "", "Melee");
			}
			PLAY E 3 A_FaceTarget;
			PLAY F 3 A_CustomMeleeAttack(int(random(24, 36) * SH_PerkHelper.DamageMult()), "forcesword/hit", "", "Melee");
			Goto See;
		Missile:
			PLAY E 3 A_FaceTarget;
			PLAY F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_AstartesBolt", 36, 0, frandom(-2.4, 2.4));
			}
			PLAY E 2 A_Chase;
			PLAY F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_AstartesBolt", 36, 0, frandom(-2.4, 2.4));
			}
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

// Devastator Marine: Gold trim, Plasma Gun sustained heavy suppression fire.
class SH_AstartesDevastator : SH_AstartesBase
{
	Default
	{
		Tag "Devastator Marine";
		Health 340;
		Speed 8.5;
		PainChance 32;
		MeleeRange 56;
		MaxTargetRange 1450;
		MinMissileChance 48;
		Translation "112:127=160:167";
		PainSound "grunt/pain";
		DeathSound "grunt/death";
	}

	States
	{
		Spawn:
			PLAY A 6 A_Look;
			Loop;
		See:
			PLAY AABBCCDD 3 A_Chase;
			Loop;
		Melee:
			PLAY E 4 A_FaceTarget;
			PLAY F 4 A_CustomMeleeAttack(random(16, 26), "grunt/pain", "", "Melee");
			Goto See;
		Missile:
			PLAY E 5 A_FaceTarget;
			PLAY F 4 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_AstartesPlasma", 36, 0, frandom(-1.2, 1.2));
			}
			PLAY E 4 A_FaceTarget;
			PLAY F 4 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_AstartesPlasma", 36, 0, frandom(-1.4, 1.4));
			}
			PLAY E 4 A_FaceTarget;
			PLAY F 4 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_AstartesPlasma", 36, 0, frandom(-1.6, 1.6));
			}
			PLAY E 6;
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

// Apothecary Marine: White/crimson armor, Bolter + active Narthecium squad healing (driven by TacticsHandler).
class SH_AstartesApothecary : SH_AstartesBase
{
	Default
	{
		Tag "Apothecary Marine";
		Health 300;
		Speed 10.5;
		PainChance 36;
		MeleeRange 60;
		MaxTargetRange 1050;
		MinMissileChance 86;
		Translation "112:127=80:95", "192:207=176:191";
		PainSound "grunt/pain";
		DeathSound "grunt/death";
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight("apomed", DynamicLight.PointLight, 0x22DD77, 48, 36, DYNAMICLIGHT.LF_ATTENUATE, (0, 0, 32));
	}

	override void OnDestroy()
	{
		A_RemoveLight("apomed");
		Super.OnDestroy();
	}

	States
	{
		Spawn:
			PLAY A 6 A_Look;
			Loop;
		See:
			PLAY AABBCCDD 2 A_Chase;
			Loop;
		Melee:
			PLAY E 3 A_FaceTarget;
			PLAY F 4 A_CustomMeleeAttack(random(16, 26), "grunt/pain", "", "Melee");
			Goto See;
		Missile:
			PLAY E 4 A_FaceTarget;
			PLAY F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_AstartesBolt", 36, 0, frandom(-1.8, 1.8));
			}
			PLAY E 3 A_FaceTarget;
			PLAY F 2 Bright
			{
				A_FaceTarget();
				A_SpawnProjectile("SH_AstartesBolt", 36, 0, frandom(-1.8, 1.8));
			}
			PLAY E 5;
			Goto See;
		Pain:
			PLAY G 3;
			PLAY G 3 A_Pain;
			Goto See;
		Death:
			PLAY H 5 A_RemoveLight("apomed");
			PLAY I 5 A_Scream;
			PLAY J 5 A_NoBlocking;
			PLAY KLM 4;
			PLAY N -1;
			Stop;
	}
}
