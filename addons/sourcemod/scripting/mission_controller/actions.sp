#if defined _l4d2_mission_controller_actions_included
	#endinput
#endif
#define _l4d2_mission_controller_actions_included

int g_iScheduledMode;

void MC_ChangeMap(const char[] map)
{
	if (g_ServerRuntime.hasChangeLevel)
		L4D2_ChangeLevel(map);
	else if (g_ServerRuntime.hasChangeLevelFix)
		ForceChangeLevel(map, "Mission Controller");
	else
		ServerCommand("changelevel %s", map);
}

void MC_ClearChangeMapTimer()
{
	if (g_hChangeMapTimer != null)
	{
		delete g_hChangeMapTimer;
		g_hChangeMapTimer = null;
	}

	g_bChangeMapScheduled = false;
}

void MC_QueueChangeMap(float delay)
{
	if (delay <= 0.0 || g_sNextMap[0] == '\0' || g_bChangeMapScheduled)
		return;

	g_bChangeMapScheduled = true;
	g_iScheduledMode = g_iMode;
	g_hChangeMapTimer = CreateTimer(delay, MC_TimerChangeMap, _, TIMER_FLAG_NO_MAPCHANGE);
	MC_Debug(MC_Debug_Action, "queue_change_map delay=%.1f next=%s", delay, g_sNextMap);
}

public Action MC_TimerChangeMap(Handle timer)
{
	g_hChangeMapTimer = null;
	g_bChangeMapScheduled = false;

	MC_Debug(MC_Debug_Action, "timer_change_map next=%s ext=%d", g_sNextMap, g_ServerRuntime.hasChangeLevel);
	MC_ChangeMap(g_sNextMap);

	return Plugin_Stop;
}
