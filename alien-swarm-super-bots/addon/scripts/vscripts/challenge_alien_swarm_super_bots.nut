// Alien Swarm Super Bots
// Clean-room challenge VScript. Bindings, classnames, and convars were checked
// against ReactiveDrop/reactivedrop_public_src.

SB_TICK <- 0.25;
SB_ORDER_RANGE <- 720.0;
SB_HACK_RANGE <- 700.0;
SB_WELD_RANGE <- 96.0;
SB_STUCK_SECONDS <- 4.0;
SB_TELEPORT_SECONDS <- 10.0;
SB_VOICE_GAP <- 3.5;
SB_SUPPORT_GAP <- 8.0;
SB_HAZARD_RANGE <- 180.0;

SB_OBJECTIVE_CLASSES <- [
	"asw_mission_objective",
	"asw_objective_countdown",
	"asw_objective_dummy",
	"asw_objective_escape",
	"asw_objective_kill_aliens",
	"asw_objective_kill_eggs",
	"asw_objective_destroy_goo",
	"asw_objective_kill_queen",
	"asw_objective_survive",
	"asw_objective_triggered"
];

SB_ALIEN_CLASSES <- [
	"asw_drone",
	"asw_drone_jumper",
	"asw_drone_uber",
	"asw_drone_antlion",
	"asw_simple_drone",
	"asw_shieldbug",
	"asw_parasite",
	"asw_buzzer",
	"asw_ranger",
	"asw_mortarbug",
	"asw_boomer",
	"asw_queen"
];

SB_HAZARD_CLASSES <- [
	"asw_mine",
	"asw_gas_grenade_projectile",
	"asw_mortarbug_shell",
	"asw_mortar_round",
	"asw_boomer_blob",
	"asw_ranger",
	"asw_radiation_volume"
];

SB_state <- {
	mode = "auto",
	hack = true,
	form = true,
	support = true,
	turrets = true,
	hazards = true,
	voice = true,
	teleport = true,
	started = false,
	loadouts = false,
	lastThink = 0.0,
	lastVoice = 0.0,
	lastSupport = 0.0,
	lastTask = "",
	stuck = {},
	defaults = {}
};

function SB_Now()
{
	return Time();
}

function SB_Say(text)
{
	ClientPrint(null, HUD_PRINTTALK, "[Super Bots] " + text);
}

function SB_Dist(a, b)
{
	if (a == null || b == null)
	{
		return 999999.0;
	}
	local dx = a.x - b.x;
	local dy = a.y - b.y;
	local dz = a.z - b.z;
	return sqrt(dx * dx + dy * dy + dz * dz);
}

function SB_Offset(origin, dx, dy, dz)
{
	return Vector(origin.x + dx, origin.y + dy, origin.z + dz);
}

function SB_Alive(ent)
{
	return ent != null && ent.GetHealth() > 0;
}

function SB_IsBot(marine)
{
	return marine != null && marine.GetClassname() == "asw_marine" && !marine.IsInhabited();
}

function SB_KnockedOut(marine)
{
	if (marine == null)
	{
		return false;
	}
	if (NetProps.HasProp(marine, "m_bKnockedOut"))
	{
		return NetProps.GetPropBool(marine, "m_bKnockedOut");
	}
	return false;
}

function SB_Each(classname, fn)
{
	local ent = null;
	while ((ent = Entities.FindByClassname(ent, classname)) != null)
	{
		fn(ent);
	}
}

function SB_CollectMarines()
{
	local list = [];
	SB_Each("asw_marine", function(marine) {
		if (SB_Alive(marine) && !SB_KnockedOut(marine))
		{
			list.append(marine);
		}
	});
	return list;
}

function SB_CollectBots()
{
	local list = [];
	local marines = SB_CollectMarines();
	foreach (marine in marines)
	{
		if (SB_IsBot(marine))
		{
			list.append(marine);
		}
	}
	return list;
}

function SB_HumanMarine()
{
	local marines = SB_CollectMarines();
	foreach (marine in marines)
	{
		if (marine.IsInhabited())
		{
			return marine;
		}
	}
	return null;
}

function SB_LeaderMarine()
{
	local human = SB_HumanMarine();
	if (human != null)
	{
		return human;
	}
	local bots = SB_CollectBots();
	if (bots.len() > 0)
	{
		return bots[0];
	}
	return null;
}

function SB_Inventory(marine)
{
	local table = {};
	if (marine != null)
	{
		marine.GetInventoryTable(table);
	}
	return table;
}

function SB_FindSlot(marine, classname)
{
	local inv = SB_Inventory(marine);
	local slots = ["slot0", "slot1", "slot2"];
	foreach (slotName in slots)
	{
		if (slotName in inv && inv[slotName] != null && inv[slotName].GetClassname() == classname)
		{
			if (slotName == "slot0") return 0;
			if (slotName == "slot1") return 1;
			return 2;
		}
	}
	return -1;
}

function SB_HasWeapon(marine, classname)
{
	return SB_FindSlot(marine, classname) >= 0;
}

function SB_Speak(marine, concept)
{
	if (!SB_state.voice || marine == null)
	{
		return;
	}
	local now = SB_Now();
	if (now < SB_state.lastVoice + SB_VOICE_GAP)
	{
		return;
	}
	SB_state.lastVoice = now;
	marine.Speak(concept, 0.0, "");
}

function SB_Radio(marine, concept, text)
{
	SB_Speak(marine, concept);
	if (SB_state.voice)
	{
		SB_Say(text);
	}
}

function SB_SaveDefaults()
{
	local names = [
		"rd_add_bots",
		"asw_marine_auto_hack",
		"asw_ai_button_hacking_scale",
		"asw_ai_computer_hacking_scale",
		"asw_follow_use_hints",
		"asw_follow_hint_max_range",
		"asw_follow_threshold",
		"rd_stuck_bot_teleport",
		"rd_bots_avoid_bombs",
		"rd_bots_avoid_gas",
		"rd_bots_avoid_fire"
	];
	foreach (name in names)
	{
		SB_state.defaults[name] <- Convars.GetStr(name);
	}
}

function SB_ApplyToggles()
{
	Convars.SetValue("asw_marine_auto_hack", SB_state.hack ? 1 : 0);
	Convars.SetValue("asw_follow_use_hints", SB_state.form ? 0 : 2);
	Convars.SetValue("asw_follow_hint_max_range", SB_state.form ? 180 : 300);
	Convars.SetValue("asw_follow_threshold", SB_state.form ? 24 : 40);
	Convars.SetValue("rd_stuck_bot_teleport", SB_state.teleport ? 1 : 0);
	Convars.SetValue("rd_bots_avoid_bombs", SB_state.hazards ? 1 : 0);
	Convars.SetValue("rd_bots_avoid_gas", SB_state.hazards ? 1 : 0);
	Convars.SetValue("rd_bots_avoid_fire", SB_state.hazards ? 1 : 0);
	if (SB_state.hack)
	{
		Convars.SetValue("asw_ai_button_hacking_scale", 1.0);
		Convars.SetValue("asw_ai_computer_hacking_scale", 0.8);
	}
	else
	{
		Convars.SetValue("asw_ai_button_hacking_scale", 0.3);
		Convars.SetValue("asw_ai_computer_hacking_scale", 0.2);
	}
}

function SB_RestoreDefaults()
{
	foreach (name, value in SB_state.defaults)
	{
		if (value != null)
		{
			Convars.SetValueString(name, value);
		}
	}
	SB_state.mode = "auto";
	SB_state.hack = true;
	SB_state.form = true;
	SB_state.support = true;
	SB_state.turrets = true;
	SB_state.hazards = true;
	SB_state.voice = true;
	SB_state.teleport = true;
	SB_ApplyToggles();
}

function SB_GiveBotLoadouts()
{
	if (SB_state.loadouts)
	{
		return;
	}
	local bots = SB_CollectBots();
	if (bots.len() == 0)
	{
		return;
	}
	foreach (marine in bots)
	{
		local profile = marine.GetMarineProfile();
		if (profile == 0 || profile == 4)
		{
			if (!SB_HasWeapon(marine, "asw_weapon_grenade_launcher"))
			{
				marine.GiveWeapon("asw_weapon_grenade_launcher", 1);
			}
			if (!SB_HasWeapon(marine, "asw_weapon_electrified_armor") && !SB_HasWeapon(marine, "asw_weapon_mines"))
			{
				marine.GiveWeapon("asw_weapon_mines", 2);
			}
		}
		else if (profile == 1 || profile == 5)
		{
			if (!SB_HasWeapon(marine, "asw_weapon_grenade_launcher"))
			{
				marine.GiveWeapon("asw_weapon_grenade_launcher", 1);
			}
			if (SB_state.turrets && !SB_HasWeapon(marine, "asw_weapon_sentry"))
			{
				marine.GiveWeapon("asw_weapon_sentry", 2);
			}
		}
		else if (profile == 2 || profile == 6)
		{
			if (!SB_HasWeapon(marine, "asw_weapon_heal_grenade"))
			{
				marine.GiveWeapon("asw_weapon_heal_grenade", 1);
			}
			if (!SB_HasWeapon(marine, "asw_weapon_freeze_grenades"))
			{
				marine.GiveWeapon("asw_weapon_freeze_grenades", 2);
			}
		}
		else if (profile == 3 || profile == 7)
		{
			if (!SB_HasWeapon(marine, "asw_weapon_ammo_satchel"))
			{
				marine.GiveWeapon("asw_weapon_ammo_satchel", 1);
			}
			if (!SB_HasWeapon(marine, "asw_weapon_welder"))
			{
				marine.GiveWeapon("asw_weapon_welder", 2);
			}
		}
	}
	SB_state.loadouts = true;
}

function SB_ObjectiveDone(objective)
{
	if (objective == null)
	{
		return true;
	}
	if (NetProps.HasProp(objective, "m_bDummy") && NetProps.GetPropBool(objective, "m_bDummy"))
	{
		return true;
	}
	if (NetProps.HasProp(objective, "m_bComplete") && NetProps.GetPropBool(objective, "m_bComplete"))
	{
		return true;
	}
	if (NetProps.HasProp(objective, "m_bFailed") && NetProps.GetPropBool(objective, "m_bFailed"))
	{
		return true;
	}
	return false;
}

function SB_ObjectiveOptional(objective)
{
	if (objective == null)
	{
		return true;
	}
	if (NetProps.HasProp(objective, "m_bOptional"))
	{
		return NetProps.GetPropBool(objective, "m_bOptional");
	}
	return false;
}

function SB_FindObjectives()
{
	local list = [];
	foreach (classname in SB_OBJECTIVE_CLASSES)
	{
		SB_Each(classname, function(objective) {
			list.append(objective);
		});
	}
	return list;
}

function SB_Nearest(origin, classname, maxDist)
{
	local best = null;
	local bestDist = maxDist;
	SB_Each(classname, function(ent) {
		if (ent != null && SB_Alive(ent))
		{
			local dist = SB_Dist(origin, ent.GetOrigin());
			if (dist < bestDist)
			{
				bestDist = dist;
				best = ent;
			}
		}
	});
	return best;
}

function SB_NearestAnyHealth(origin, classname, maxDist)
{
	local best = null;
	local bestDist = maxDist;
	SB_Each(classname, function(ent) {
		if (ent != null)
		{
			local dist = SB_Dist(origin, ent.GetOrigin());
			if (dist < bestDist)
			{
				bestDist = dist;
				best = ent;
			}
		}
	});
	return best;
}

function SB_LockedHackTarget(origin)
{
	local best = null;
	local bestDist = 4000.0;
	SB_Each("trigger_asw_button_area", function(area) {
		if (area != null && NetProps.HasProp(area, "m_bIsLocked") && NetProps.GetPropBool(area, "m_bIsLocked"))
		{
			if (!NetProps.HasProp(area, "m_bNoPower") || !NetProps.GetPropBool(area, "m_bNoPower"))
			{
				local dist = SB_Dist(origin, area.GetOrigin());
				if (dist < bestDist)
				{
					bestDist = dist;
					best = area;
				}
			}
		}
	});
	SB_Each("trigger_asw_computer_area", function(area) {
		if (area == null)
		{
			return;
		}
		local locked = NetProps.HasProp(area, "m_bIsLocked") && NetProps.GetPropBool(area, "m_bIsLocked");
		local download = NetProps.HasProp(area, "m_fDownloadProgress") && NetProps.GetPropFloat(area, "m_fDownloadProgress") < 1.0;
		if (locked || download)
		{
			local dist = SB_Dist(origin, area.GetOrigin());
			if (dist < bestDist)
			{
				bestDist = dist;
				best = area;
			}
		}
	});
	return best;
}

function SB_DoorSeal(door)
{
	if (door == null)
	{
		return 0.0;
	}
	if (!NetProps.HasProp(door, "m_flTotalSealTime") || !NetProps.HasProp(door, "m_flCurrentSealTime"))
	{
		return 0.0;
	}
	local total = NetProps.GetPropFloat(door, "m_flTotalSealTime");
	if (total <= 0.0)
	{
		return 0.0;
	}
	return NetProps.GetPropFloat(door, "m_flCurrentSealTime") / total;
}

function SB_FindWeldDoor(origin, wantSealed)
{
	local best = null;
	local bestDist = 2500.0;
	SB_Each("asw_door", function(door) {
		if (door == null)
		{
			return;
		}
		local recommended = NetProps.HasProp(door, "m_bRecommendedSeal") && NetProps.GetPropBool(door, "m_bRecommendedSeal");
		local seal = SB_DoorSeal(door);
		local match = false;
		if (wantSealed && recommended && seal < 0.95)
		{
			match = true;
		}
		if (!wantSealed && seal >= 0.5)
		{
			match = true;
		}
		if (match)
		{
			local dist = SB_Dist(origin, door.GetOrigin());
			if (dist < bestDist)
			{
				bestDist = dist;
				best = door;
			}
		}
	});
	return best;
}

function SB_EscapeTrigger(escape)
{
	if (escape == null)
	{
		return null;
	}
	local data = {};
	NetProps.GetTable(escape, 1, data);
	if ("m_hTrigger" in data && data.m_hTrigger != null)
	{
		return data.m_hTrigger;
	}
	return null;
}

function SB_OtherObjectivesComplete()
{
	local objectives = SB_FindObjectives();
	foreach (objective in objectives)
	{
		if (objective.GetClassname() == "asw_objective_escape")
		{
			continue;
		}
		if (!SB_ObjectiveOptional(objective) && !SB_ObjectiveDone(objective))
		{
			return false;
		}
	}
	return true;
}

function SB_CurrentTask()
{
	local leader = SB_LeaderMarine();
	local origin = leader != null ? leader.GetOrigin() : Vector(0, 0, 0);
	local task = {
		kind = "hold",
		target = null,
		pos = origin,
		label = "Holding position"
	};

	local gooObjective = false;
	local eggObjective = false;
	local queenObjective = false;
	local alienObjective = false;
	local escape = null;
	local objectives = SB_FindObjectives();
	foreach (objective in objectives)
	{
		if (SB_ObjectiveDone(objective) || SB_ObjectiveOptional(objective))
		{
			if (objective.GetClassname() == "asw_objective_escape" && !SB_ObjectiveDone(objective))
			{
				escape = objective;
			}
			continue;
		}
		local classname = objective.GetClassname();
		if (classname == "asw_objective_destroy_goo") gooObjective = true;
		if (classname == "asw_objective_kill_eggs") eggObjective = true;
		if (classname == "asw_objective_kill_queen") queenObjective = true;
		if (classname == "asw_objective_kill_aliens") alienObjective = true;
		if (classname == "asw_objective_escape") escape = objective;
	}

	if (SB_OtherObjectivesComplete() && escape != null && !SB_ObjectiveDone(escape))
	{
		local trigger = SB_EscapeTrigger(escape);
		task.kind = "escape";
		task.target = trigger != null ? trigger : escape;
		task.pos = task.target.GetOrigin();
		task.label = "Moving to extraction";
		return task;
	}

	if (queenObjective)
	{
		local queen = SB_Nearest(origin, "asw_queen", 999999.0);
		if (queen != null)
		{
			task.kind = "kill";
			task.target = queen;
			task.pos = queen.GetOrigin();
			task.label = "Engaging the queen";
			return task;
		}
	}

	if (gooObjective)
	{
		local goo = SB_Nearest(origin, "asw_alien_goo", 999999.0);
		if (goo == null)
		{
			goo = SB_Nearest(origin, "asw_grub_sac", 999999.0);
		}
		if (goo != null)
		{
			task.kind = "kill";
			task.target = goo;
			task.pos = goo.GetOrigin();
			task.label = "Clearing biomass";
			return task;
		}
	}

	if (eggObjective)
	{
		local egg = SB_Nearest(origin, "asw_egg", 999999.0);
		if (egg != null)
		{
			task.kind = "kill";
			task.target = egg;
			task.pos = egg.GetOrigin();
			task.label = "Destroying eggs";
			return task;
		}
	}

	local hack = SB_LockedHackTarget(origin);
	if (hack != null && SB_state.hack)
	{
		task.kind = "hack";
		task.target = hack;
		task.pos = hack.GetOrigin();
		task.label = "Hacking a locked panel";
		return task;
	}

	local sealed = SB_FindWeldDoor(origin, false);
	if (sealed != null)
	{
		task.kind = "unweld";
		task.target = sealed;
		task.pos = sealed.GetOrigin();
		task.label = "Cutting a welded door";
		return task;
	}

	local weld = SB_FindWeldDoor(origin, true);
	if (weld != null)
	{
		task.kind = "weld";
		task.target = weld;
		task.pos = weld.GetOrigin();
		task.label = "Welding a door";
		return task;
	}

	if (alienObjective)
	{
		foreach (classname in SB_ALIEN_CLASSES)
		{
			local alien = SB_Nearest(origin, classname, 999999.0);
			if (alien != null)
			{
				task.kind = "kill";
				task.target = alien;
				task.pos = alien.GetOrigin();
				task.label = "Clearing aliens";
				return task;
			}
		}
	}

	local button = SB_NearestAnyHealth(origin, "trigger_asw_button_area", 4000.0);
	if (button != null)
	{
		task.kind = "move";
		task.target = button;
		task.pos = button.GetOrigin();
		task.label = "Moving to the next panel";
		return task;
	}

	task.kind = "follow";
	task.label = "Staying with the squad";
	return task;
}

function SB_TechBot(bots)
{
	foreach (marine in bots)
	{
		local profile = marine.GetMarineProfile();
		if (profile == 3 || profile == 7)
		{
			return marine;
		}
	}
	if (bots.len() > 0)
	{
		return bots[0];
	}
	return null;
}

function SB_WelderBot(bots)
{
	foreach (marine in bots)
	{
		if (SB_HasWeapon(marine, "asw_weapon_welder"))
		{
			return marine;
		}
	}
	return SB_TechBot(bots);
}

function SB_MedicBot(bots)
{
	foreach (marine in bots)
	{
		local profile = marine.GetMarineProfile();
		if (profile == 2 || profile == 6)
		{
			return marine;
		}
	}
	return null;
}

function SB_FormationSpot(anchor, index)
{
	local spots = [
		[-70, -50, 0],
		[-70, 50, 0],
		[-130, 0, 0],
		[-40, -110, 0]
	];
	local spot = spots[index % spots.len()];
	return SB_Offset(anchor, spot[0], spot[1], spot[2]);
}

function SB_OrderMove(marine, pos)
{
	if (marine == null || pos == null)
	{
		return;
	}
	marine.OrderMoveTo(-1, pos);
}

function SB_HandleStuck(marine, dest)
{
	local key = marine.entindex();
	local now = SB_Now();
	local origin = marine.GetOrigin();
	if (!(key in SB_state.stuck))
	{
		SB_state.stuck[key] <- { pos = origin, since = now };
		return;
	}
	local rec = SB_state.stuck[key];
	if (SB_Dist(origin, rec.pos) > 24.0)
	{
		rec.pos = origin;
		rec.since = now;
		return;
	}
	if (now - rec.since >= SB_STUCK_SECONDS)
	{
		local hop = SB_Offset(origin, RandomHQUniformFloatDistribution(-80.0, 80.0), RandomHQUniformFloatDistribution(-80.0, 80.0), 0);
		SB_OrderMove(marine, hop);
	}
	if (SB_state.teleport && dest != null && now - rec.since >= SB_TELEPORT_SECONDS)
	{
		marine.SetAbsOrigin(SB_Offset(dest, RandomHQUniformFloatDistribution(-40.0, 40.0), RandomHQUniformFloatDistribution(-40.0, 40.0), 8));
		rec.pos = marine.GetOrigin();
		rec.since = now;
		SB_Radio(marine, "CHATTER_WATCH_OUT", marine.GetMarineName() + " regrouped after getting stuck.");
	}
}

function SB_AvoidHazards(marine)
{
	if (!SB_state.hazards || marine == null)
	{
		return false;
	}
	local origin = marine.GetOrigin();
	foreach (classname in SB_HAZARD_CLASSES)
	{
		local hazard = SB_NearestAnyHealth(origin, classname, SB_HAZARD_RANGE);
		if (hazard != null)
		{
			local away = SB_Offset(origin, origin.x - hazard.GetOrigin().x, origin.y - hazard.GetOrigin().y, 0);
			SB_OrderMove(marine, away);
			SB_Speak(marine, "CHATTER_WATCH_OUT");
			return true;
		}
	}
	return false;
}

function SB_ReloadIfNeeded(marine)
{
	local inv = SB_Inventory(marine);
	if (!("slot0" in inv) || inv.slot0 == null)
	{
		return;
	}
	local clip = inv.slot0.Clip1();
	local maxClip = inv.slot0.GetMaxClip1();
	if (maxClip > 0 && clip <= 0 && ("slot1" in inv) && inv.slot1 != null)
	{
		marine.SwitchWeapon(1);
		SB_Speak(marine, "CHATTER_RELOADING");
	}
	else if (maxClip > 0 && clip > (maxClip / 3) && ("slot0" in inv))
	{
		marine.SwitchWeapon(0);
	}
}

function SB_SwapForCrowd(marine)
{
	local aliens = Director.GetAlienCount();
	if (aliens >= 8 && SB_HasWeapon(marine, "asw_weapon_grenade_launcher"))
	{
		marine.SwitchWeapon(SB_FindSlot(marine, "asw_weapon_grenade_launcher"));
	}
}

function SB_InfestationSave(marine)
{
	if (marine == null || !marine.IsInfested())
	{
		return;
	}
	local freeze = SB_FindSlot(marine, "asw_weapon_freeze_grenades");
	if (freeze >= 0)
	{
		marine.OrderUseItem(freeze, marine.GetOrigin());
		SB_Radio(marine, "CHATTER_INFESTED", marine.GetMarineName() + " is freezing off parasites.");
		return;
	}
	local armor = SB_FindSlot(marine, "asw_weapon_electrified_armor");
	if (armor >= 0 && !marine.IsElectrifiedArmorActive())
	{
		marine.OrderUseItem(armor, marine.GetOrigin());
		SB_Radio(marine, "CHATTER_INFESTED", marine.GetMarineName() + " lit electric armor.");
	}
}

function SB_ShareArmor(bots)
{
	local infested = null;
	local marines = SB_CollectMarines();
	foreach (marine in marines)
	{
		if (marine.IsInfested())
		{
			infested = marine;
			break;
		}
	}
	if (infested == null)
	{
		return;
	}
	foreach (bot in bots)
	{
		local armor = SB_FindSlot(bot, "asw_weapon_electrified_armor");
		if (armor >= 0 && SB_Dist(bot.GetOrigin(), infested.GetOrigin()) < 160.0 && !bot.IsElectrifiedArmorActive())
		{
			bot.OrderUseItem(armor, infested.GetOrigin());
			SB_Radio(bot, "CHATTER_INFESTED", bot.GetMarineName() + " covering an infested teammate.");
			return;
		}
	}
}

function SB_Support(bots)
{
	if (!SB_state.support)
	{
		return;
	}
	local now = SB_Now();
	if (now < SB_state.lastSupport + SB_SUPPORT_GAP)
	{
		return;
	}
	local marines = SB_CollectMarines();
	local wounded = null;
	foreach (marine in marines)
	{
		if (marine.GetHealth() < marine.GetMaxHealth() * 0.55)
		{
			wounded = marine;
			break;
		}
	}
	local medic = SB_MedicBot(bots);
	if (wounded != null && medic != null)
	{
		local beacon = SB_FindSlot(medic, "asw_weapon_heal_grenade");
		if (beacon >= 0)
		{
			medic.OrderUseItem(beacon, wounded.GetOrigin());
			SB_state.lastSupport = now;
			SB_Radio(medic, "CHATTER_HEALING", medic.GetMarineName() + " putting a heal beacon down.");
			return;
		}
		local medkit = SB_FindSlot(medic, "asw_weapon_medkit");
		if (medkit >= 0)
		{
			medic.OrderUseItem(medkit, wounded.GetOrigin());
			SB_state.lastSupport = now;
			SB_Radio(medic, "CHATTER_MEDKIT", medic.GetMarineName() + " healing " + wounded.GetMarineName() + ".");
			return;
		}
	}

	foreach (bot in bots)
	{
		local ammo = SB_FindSlot(bot, "asw_weapon_ammo_satchel");
		if (ammo >= 0)
		{
			local inv = SB_Inventory(bot);
			if (("slot0" in inv) && inv.slot0 != null && inv.slot0.Clip1() <= 0)
			{
				bot.OrderUseItem(ammo, bot.GetOrigin());
				SB_state.lastSupport = now;
				SB_Radio(bot, "CHATTER_AMMO", bot.GetMarineName() + " dropping ammo.");
				return;
			}
		}
	}

	if (SB_state.turrets && Director.GetAlienCount() >= 6)
	{
		foreach (bot in bots)
		{
			local sentry = SB_FindSlot(bot, "asw_weapon_sentry");
			if (sentry >= 0)
			{
				bot.OrderUseItem(sentry, bot.GetOrigin());
				SB_state.lastSupport = now;
				SB_Radio(bot, "CHATTER_SENTRY", bot.GetMarineName() + " deploying a sentry.");
				return;
			}
		}
	}

	foreach (bot in bots)
	{
		local flares = SB_FindSlot(bot, "asw_weapon_flares");
		if (flares >= 0 && Director.GetMaxIntensity() > 0.6)
		{
			bot.OrderUseItem(flares, bot.GetOrigin());
			SB_state.lastSupport = now;
			SB_Say(bot.GetMarineName() + " throwing a flare.");
			return;
		}
	}
}

function SB_RunFollow()
{
	local bots = SB_CollectBots();
	local human = SB_HumanMarine();
	foreach (bot in bots)
	{
		if (SB_AvoidHazards(bot))
		{
			continue;
		}
		SB_InfestationSave(bot);
		SB_ReloadIfNeeded(bot);
		if (human != null)
		{
			bot.OrderFollowSquadLeader();
		}
		else
		{
			local leader = SB_LeaderMarine();
			if (leader != null && leader != bot)
			{
				SB_OrderMove(bot, leader.GetOrigin());
			}
		}
	}
	SB_ShareArmor(bots);
	SB_Support(bots);
}

function SB_RunAuto()
{
	local bots = SB_CollectBots();
	if (bots.len() == 0)
	{
		return;
	}
	local task = SB_CurrentTask();
	if (task.label != SB_state.lastTask)
	{
		SB_state.lastTask = task.label;
		local speaker = bots[0];
		if (task.kind == "hack")
		{
			SB_Radio(speaker, "CHATTER_HACK_STARTED", task.label + ".");
		}
		else if (task.kind == "weld")
		{
			SB_Radio(speaker, "CHATTER_SEALING_DOOR", task.label + ".");
		}
		else if (task.kind == "unweld")
		{
			SB_Radio(speaker, "CHATTER_CUTTING_DOOR", task.label + ".");
		}
		else if (task.kind == "escape")
		{
			SB_Radio(speaker, "CHATTER_TIME_TO_LEAVE", "Objectives complete. Moving to extraction.");
		}
		else if (task.kind == "kill" && task.label == "Clearing biomass")
		{
			SB_Radio(speaker, "CHATTER_BIOMASS", task.label + ".");
		}
		else if (task.kind == "kill" && task.label == "Destroying eggs")
		{
			SB_Radio(speaker, "CHATTER_EGGS", task.label + ".");
		}
		else
		{
			SB_Radio(speaker, "CHATTER_FOLLOW_ME", task.label + ".");
		}
	}

	local tech = SB_TechBot(bots);
	local welder = SB_WelderBot(bots);
	local index = 0;
	foreach (bot in bots)
	{
		if (SB_AvoidHazards(bot))
		{
			index = index + 1;
			continue;
		}
		SB_InfestationSave(bot);
		SB_ReloadIfNeeded(bot);
		SB_SwapForCrowd(bot);

		if (task.kind == "hack" && bot == tech && task.target != null)
		{
			if (SB_Dist(bot.GetOrigin(), task.pos) > SB_HACK_RANGE)
			{
				SB_OrderMove(bot, task.pos);
			}
			else
			{
				bot.OrderHackArea(task.target);
			}
		}
		else if ((task.kind == "weld" || task.kind == "unweld") && bot == welder && task.target != null)
		{
			if (SB_Dist(bot.GetOrigin(), task.pos) > SB_WELD_RANGE)
			{
				SB_OrderMove(bot, task.pos);
			}
			else
			{
				local slot = SB_FindSlot(bot, "asw_weapon_welder");
				if (slot >= 0)
				{
					bot.OrderUseItem(slot, task.pos);
				}
			}
		}
		else
		{
			local dest = SB_FormationSpot(task.pos, index);
			if (SB_Dist(bot.GetOrigin(), dest) > 48.0)
			{
				SB_OrderMove(bot, dest);
			}
			else if (task.kind == "follow")
			{
				bot.OrderFollowSquadLeader();
			}
		}
		SB_HandleStuck(bot, task.pos);
		index = index + 1;
	}
	SB_ShareArmor(bots);
	SB_Support(bots);
}

function SB_Status()
{
	local bots = SB_CollectBots();
	SB_Say("mode=" + SB_state.mode + " bots=" + bots.len() + " hack=" + SB_state.hack + " form=" + SB_state.form + " support=" + SB_state.support + " turrets=" + SB_state.turrets + " hazards=" + SB_state.hazards + " voice=" + SB_state.voice + " teleport=" + SB_state.teleport);
	SB_Say("task: " + SB_state.lastTask);
}

function SB_Help()
{
	SB_Say("!auto  bots run objectives.  !follow  bots stay with you.");
	SB_Say("!hack !form !support !turrets !hazards !voice  toggle those systems.");
	SB_Say("!status  current settings.  !default  restore challenge defaults.  !help  this list.");
}

function SB_Toggle(flagName, label)
{
	SB_state[flagName] = !SB_state[flagName];
	SB_ApplyToggles();
	SB_Say(label + " is now " + (SB_state[flagName] ? "on" : "off") + ".");
}

function SB_HandleCommand(text)
{
	if (text == null)
	{
		return;
	}
	local cmd = text.tolower();
	if (cmd == "!auto")
	{
		SB_state.mode = "auto";
		SB_Say("Bots will run the mission.");
	}
	else if (cmd == "!follow")
	{
		SB_state.mode = "follow";
		SB_Say("Bots will follow you.");
	}
	else if (cmd == "!hack")
	{
		SB_Toggle("hack", "Fast auto-hack");
	}
	else if (cmd == "!form")
	{
		SB_Toggle("form", "Tight formation");
	}
	else if (cmd == "!support")
	{
		SB_Toggle("support", "Support gear");
	}
	else if (cmd == "!turrets")
	{
		SB_Toggle("turrets", "Sentry deploys");
	}
	else if (cmd == "!hazards")
	{
		SB_Toggle("hazards", "Hazard avoidance");
	}
	else if (cmd == "!voice")
	{
		SB_Toggle("voice", "Voice callouts");
	}
	else if (cmd == "!status")
	{
		SB_Status();
	}
	else if (cmd == "!default")
	{
		SB_RestoreDefaults();
		SB_Say("Challenge defaults restored.");
	}
	else if (cmd == "!help")
	{
		SB_Help();
	}
}

function SB_CommanderAllowed(player)
{
	if (player == null)
	{
		return false;
	}
	local resource = Entities.FindByClassname(null, "asw_game_resource");
	if (resource == null || !NetProps.HasProp(resource, "m_Leader"))
	{
		return true;
	}
	local leader = NetProps.GetPropEntity(resource, "m_Leader");
	if (leader == null)
	{
		return true;
	}
	return leader == player;
}

function OnMissionStart()
{
	SB_SaveDefaults();
	SB_ApplyToggles();
}

function OnGameplayStart()
{
	SB_state.started = true;
	SB_GiveBotLoadouts();
	SB_ApplyToggles();
	SB_Help();
	local bots = SB_CollectBots();
	if (bots.len() > 0)
	{
		SB_Radio(bots[0], "CHATTER_SELECTION", "Squad ready. Type !help for orders.");
	}
}

function Update()
{
	local now = SB_Now();
	if (now < SB_state.lastThink + SB_TICK)
	{
		return;
	}
	SB_state.lastThink = now;
	if (!SB_state.started)
	{
		return;
	}
	if (!SB_state.loadouts)
	{
		SB_GiveBotLoadouts();
	}
	if (SB_state.mode == "follow")
	{
		SB_RunFollow();
	}
	else
	{
		SB_RunAuto();
	}
}

function OnGameEvent_player_say(params)
{
	if (params == null || !("text" in params) || !("userid" in params))
	{
		return;
	}
	local player = GetPlayerFromUserID(params.userid);
	if (!SB_CommanderAllowed(player))
	{
		return;
	}
	SB_HandleCommand(params.text);
}

function OnGameEvent_marine_infested(params)
{
	local bots = SB_CollectBots();
	SB_ShareArmor(bots);
	foreach (bot in bots)
	{
		SB_InfestationSave(bot);
	}
}

function OnGameEvent_fast_hack_success(params)
{
	local bots = SB_CollectBots();
	if (bots.len() > 0)
	{
		SB_Speak(bots[0], "CHATTER_HACK_FINISHED");
	}
}

function OnGameEvent_door_welded(params)
{
	local bots = SB_CollectBots();
	if (bots.len() > 0)
	{
		SB_Speak(bots[0], "CHATTER_SEALING_DOOR");
	}
}

function OnGameEvent_sentry_complete(params)
{
	local bots = SB_CollectBots();
	if (bots.len() > 0)
	{
		SB_Speak(bots[0], "CHATTER_SENTRY");
	}
}

function OnGameEvent_marine_healed(params)
{
	local medic = SB_MedicBot(SB_CollectBots());
	if (medic != null)
	{
		SB_Speak(medic, "CHATTER_THANKS");
	}
}
