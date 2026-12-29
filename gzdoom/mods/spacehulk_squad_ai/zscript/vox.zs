class SpaceHulkVox
{
	int busyUntil;
	int lastStartTic;
	int pendingCount;
	int nextPlayTic;
	double burstPitch;
	bool pendingClickOff;

	void Reset()
	{
		busyUntil = 0;
		lastStartTic = -1000;
		pendingCount = 0;
		nextPlayTic = 0;
		burstPitch = 0.92;
		pendingClickOff = false;
	}

	double PitchForRole(string role)
	{
		if (role == "sergeant") return 0.90;
		if (role == "assault") return 0.84;
		if (role == "flamer") return 0.95;
		if (role == "apothecary") return 0.98;
		return 0.93;
	}

	void PlayBurst(string role, int syllables = 3)
	{
		CVar enabled = CVar.FindCVar("sh_squad_vox");
		if (enabled && !enabled.GetBool())
		{
			return;
		}
		if (level.maptime < busyUntil)
		{
			return;
		}
		if (level.maptime - lastStartTic < 45)
		{
			return;
		}

		int count = clamp(syllables, 2, 4);
		burstPitch = PitchForRole(role) + frandom(-0.04, 0.04);

		// Play only the radio click-on immediately; stagger syllables in Tick()
		// so OpenAL never receives a burst of overlapping UI sounds on one tic.
		S_StartSound("hulk/vox/clickon", CHAN_VOICE, CHANF_UI, 0.42, ATTN_NONE, burstPitch);
		pendingCount = count;
		pendingClickOff = true;
		nextPlayTic = level.maptime + 3;

		lastStartTic = level.maptime;
		busyUntil = level.maptime + 16 + count * 4;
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
			static const string banks[] = {
				"hulk/vox/syla",
				"hulk/vox/syle",
				"hulk/vox/syli",
				"hulk/vox/sylo",
				"hulk/vox/sylu"
			};
			int pick = random(0, 4);
			double p = burstPitch + frandom(-0.03, 0.03);
			S_StartSound(banks[pick], CHAN_VOICE, CHANF_UI, 0.54, ATTN_NONE, p);
			pendingCount--;
			nextPlayTic = level.maptime + 4;
		}
		else if (pendingClickOff)
		{
			S_StartSound("hulk/vox/clickoff", CHAN_VOICE, CHANF_UI, 0.38, ATTN_NONE, burstPitch);
			pendingClickOff = false;
		}
	}
}
