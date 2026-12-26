class SpaceHulkVox : Object
{
	int busyUntil;
	int lastStartTic;

	bool Enabled()
	{
		CVar cv = CVar.FindCVar("sh_squad_vox");
		if (!cv)
		{
			return true;
		}
		return cv.GetBool();
	}

	double PitchForRole(string role)
	{
		if (role == "sergeant") return 0.82;
		if (role == "cannon") return 0.94;
		if (role == "flamer") return 1.06;
		if (role == "bolter") return 1.14;
		if (role == "hammer" || role == "claws") return 0.90;
		return 1.0;
	}

	void PlayBurst(string role, int syllables)
	{
		if (!Enabled())
		{
			return;
		}
		if (level.time < busyUntil)
		{
			return;
		}
		if (lastStartTic >= 0 && level.time - lastStartTic < 18)
		{
			return;
		}
		if (syllables < 2)
		{
			syllables = 2;
		}
		if (syllables > 5)
		{
			syllables = 5;
		}

		double pitch = PitchForRole(role);
		S_StartSound("hulk/vox/clickon", CHAN_VOICE, CHANF_UI, 0.55, ATTN_NONE, pitch);
		string banks[5];
		banks[0] = "hulk/vox/syla";
		banks[1] = "hulk/vox/syle";
		banks[2] = "hulk/vox/syli";
		banks[3] = "hulk/vox/sylo";
		banks[4] = "hulk/vox/sylu";
		for (int i = 0; i < syllables; i++)
		{
			int pick = (level.time + i * 3 + int(pitch * 10)) % 5;
			S_StartSound(banks[pick], CHAN_VOICE, CHANF_UI | CHANF_OVERLAP, 0.62, ATTN_NONE, pitch);
		}
		S_StartSound("hulk/vox/clickoff", CHAN_VOICE, CHANF_UI | CHANF_OVERLAP, 0.45, ATTN_NONE, pitch);
		lastStartTic = level.time;
		busyUntil = level.time + 10 + syllables * 3;
	}
}
