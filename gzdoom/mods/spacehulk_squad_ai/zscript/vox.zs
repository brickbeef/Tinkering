class SpaceHulkVox
{
	int busyUntil;
	int lastStartTic;
	int pendingCount;
	int totalCount;
	int nextPlayTic;
	int cadenceTics;
	int activeBank;
	double burstPitch;
	bool pendingClickOff;

	const BANK_DEFAULT = 0;
	const BANK_HEAVY = 1;
	const BANK_TACT = 2;
	const BANK_PSYCH = 3;

	void Reset()
	{
		busyUntil = 0;
		lastStartTic = -1000;
		pendingCount = 0;
		totalCount = 0;
		nextPlayTic = 0;
		cadenceTics = 4;
		activeBank = BANK_DEFAULT;
		burstPitch = 0.86;
		pendingClickOff = false;
	}

	int BankForRole(string role)
	{
		if (role == "cannon" || role == "assault" || role == "hammer" || role == "claws") return BANK_HEAVY;
		if (role == "sergeant" || role == "flamer") return BANK_TACT;
		if (role == "librarian" || role == "apothecary") return BANK_PSYCH;
		return BANK_DEFAULT;
	}

	double PitchForRole(string role)
	{
		// Keep pitches closer to 1.0 now that each role group has its own distinct formant bank.
		if (role == "cannon" || role == "assault") return 0.88;
		if (role == "hammer" || role == "claws") return 0.96;
		if (role == "sergeant") return 0.90;
		if (role == "flamer") return 1.04;
		if (role == "librarian") return 0.96;
		if (role == "apothecary") return 1.08;
		return 0.98;
	}

	int CadenceForRole(string role)
	{
		if (role == "cannon" || role == "assault" || role == "sergeant" || role == "librarian") return 5;
		if (role == "flamer" || role == "apothecary") return 3;
		return 4;
	}

	void PlayBurst(string role, int syllables = 3, bool urgent = false)
	{
		CVar enabled = CVar.FindCVar("sh_squad_vox");
		if (enabled && !enabled.GetBool())
		{
			return;
		}
		if (!urgent)
		{
			if (level.maptime < busyUntil)
			{
				return;
			}
			if (level.maptime - lastStartTic < 45)
			{
				return;
			}
		}

		int count = clamp(syllables, 2, 6);
		activeBank = BankForRole(role);
		burstPitch = PitchForRole(role) + frandom(-0.04, 0.04);
		cadenceTics = CadenceForRole(role);

		double clickPitch = (activeBank == BANK_HEAVY) ? 0.86 : (activeBank == BANK_PSYCH ? 1.12 : 1.0);
		S_StartSound("hulk/vox/clickon", CHAN_VOICE, CHANF_UI, 0.56, ATTN_NONE, clickPitch);
		pendingCount = count;
		totalCount = count;
		pendingClickOff = true;
		nextPlayTic = level.maptime + 3;

		lastStartTic = level.maptime;
		busyUntil = level.maptime + 14 + count * cadenceTics;
	}

	void Tick()
	{
		if (pendingCount <= 0 && !pendingClickOff)
		{
			return;
		}
		if (level.maptime < nextPlayTic)
		{
			return;
		}

		if (pendingCount > 0)
		{
			static const string defBanks[] = { "hulk/vox/syla", "hulk/vox/syle", "hulk/vox/syli", "hulk/vox/sylo", "hulk/vox/sylu" };
			static const string hvBanks[]  = { "hulk/vox/hva",  "hulk/vox/hve",  "hulk/vox/hvi",  "hulk/vox/hvo",  "hulk/vox/hvu" };
			static const string tcBanks[]  = { "hulk/vox/tca",  "hulk/vox/tce",  "hulk/vox/tci",  "hulk/vox/tco",  "hulk/vox/tcu" };
			static const string psBanks[]  = { "hulk/vox/psa",  "hulk/vox/pse",  "hulk/vox/psi",  "hulk/vox/pso",  "hulk/vox/psu" };

			int pick = random(0, 4);
			string snd = defBanks[pick];
			if (activeBank == BANK_HEAVY) snd = hvBanks[pick];
			else if (activeBank == BANK_TACT) snd = tcBanks[pick];
			else if (activeBank == BANK_PSYCH) snd = psBanks[pick];

			// Natural speech prosody: rise on opening syllable, settle mid, drop on close.
			double idx = double(totalCount - pendingCount);
			double frac = (totalCount > 1) ? (idx / double(totalCount - 1)) : 0.0;
			double contour = 0.08 * (1.0 - frac * 2.0);
			double p = clamp(burstPitch + contour + frandom(-0.03, 0.03), 0.72, 1.32);
			S_StartSound(snd, CHAN_VOICE, CHANF_UI, 0.86, ATTN_NONE, p);
			pendingCount--;
			nextPlayTic = level.maptime + cadenceTics;
		}
		else if (pendingClickOff)
		{
			double clickPitch = (activeBank == BANK_HEAVY) ? 0.84 : (activeBank == BANK_PSYCH ? 1.10 : 0.98);
			S_StartSound("hulk/vox/clickoff", CHAN_VOICE, CHANF_UI, 0.50, ATTN_NONE, clickPitch);
			pendingClickOff = false;
		}
	}
}
