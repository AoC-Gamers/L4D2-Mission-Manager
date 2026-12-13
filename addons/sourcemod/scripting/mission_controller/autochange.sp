#if defined _l4d2_mission_controller_autochange_included
	#endinput
#endif
#define _l4d2_mission_controller_autochange_included

public void MC_EventRoundStart(Event event, const char[] name, bool dontBroadcast)
{
	MC_Lifecycle_HandleSignal(name, MC_Lifecycle_SignalFromEventName(name));
}

public void MC_EventRoundEnd(Event event, const char[] name, bool dontBroadcast)
{
	if (StrEqual(name, "round_end"))
		MC_StopFinaleVote();
	MC_CaptureRoundEndContext(name, event);
	MC_Lifecycle_HandleSignal(name, MC_Lifecycle_SignalFromEventName(name));
}

public void MC_EventMapTransition(Event event, const char[] name, bool dontBroadcast)
{
	MC_Lifecycle_HandleSignal(name, MC_Lifecycle_SignalFromEventName(name));
}

public void MC_EventFinalWin(Event event, const char[] name, bool dontBroadcast)
{
	MC_Lifecycle_HandleSignal(name, MC_Lifecycle_SignalFromEventName(name));
}

public void MC_EventMissionLost(Event event, const char[] name, bool dontBroadcast)
{
	MC_Lifecycle_HandleSignal(name, MC_Lifecycle_SignalFromEventName(name));
}

public void MC_EventScavengeMatchFinished(Event event, const char[] name, bool dontBroadcast)
{
	MC_Lifecycle_HandleSignal(name, MC_Lifecycle_SignalFromEventName(name));
}

void MC_InitializeAutoChangeState()
{
	KeyValues settings = new KeyValues("MissionControllerSettings");
	if (settings == null)
		SetFailState("Unable to allocate KeyValues for Mission Controller settings.");

	if (!FileExists(g_sSettingsPath))
		SetFailState("data/l4d2_mission_controller.txt does not exist.");

	if (!settings.ImportFromFile(g_sSettingsPath))
		SetFailState("Unable to load mission controller settings.");

	MC_ValidateSettingsOrFail(settings);
	char previousTarget[LEN_MAP_FILENAME];
	strcopy(previousTarget, sizeof(previousTarget), g_sNextMap);
	char customPath[PLATFORM_MAX_PATH];
	BuildPath(Path_SM, customPath, sizeof(customPath), "data/l4d2_mission_manager_custom_maps.txt");
	KeyValues custom = null;
	if (FileExists(customPath))
	{
		custom = new KeyValues("MissionManagerCustomMaps");
		if (!custom.ImportFromFile(customPath))
			SetFailState("Unable to load custom mission settings.");
		if (custom.JumpToKey("maps"))
		{
			custom.Rewind();
			MC_ValidateSettingsOrFail(custom);
		}
	}
	MC_ResolveAutoChangeState(settings, custom);
	delete custom;
	if (g_bChangeMapScheduled && (g_iScheduledMode != g_iMode || !StrEqual(previousTarget, g_sNextMap, false)))
		MC_ClearChangeMapTimer();
	delete settings;
	if (!MC_IsFinaleVoteContext())
		MC_StopFinaleVote();
	else
		MC_RemindFinalePlayers();
}

void MC_ResolveAutoChangeState(KeyValues settings, KeyValues custom)
{
	g_bCampaignRotation = false;
	MC_ClearAutoChangeState();
	GetCurrentMap(g_sCurrentMap, sizeof(g_sCurrentMap));
	strcopy(g_MC_LifecycleState.currentMap, sizeof(g_MC_LifecycleState.currentMap), g_sCurrentMap);

	MC_UpdateCompetitiveFinaleOverrideState();
	MC_UpdateVoteOverrideState();
	MC_RefreshEffectiveFinalState();
	MC_Lifecycle_SyncState();

	if (!MC_IsModeEnabled(g_iMode))
	{
		return;
	}

	char ruleMap[LEN_MAP_FILENAME];
	strcopy(ruleMap, sizeof(ruleMap), g_sCurrentMap);
	if (MC_IsCurrentMapSyntheticCompetitiveFinale())
	{
		int lastChapter = L4D2MM_GetNumberOfMaps(g_iMode, g_iCurrentMissionIndex) - 1;
		if (L4D2MM_GetMapName(g_iMode, g_iCurrentMissionIndex, lastChapter, ruleMap, sizeof(ruleMap)) < 0)
			return;
	}

	bool hasTarget = MC_ResolveConfiguredNextTarget(settings, ruleMap);
	if (!hasTarget && custom != null)
		hasTarget = MC_ResolveConfiguredNextTarget(custom, ruleMap);

	g_bCampaignRotation = hasTarget && g_bEffectiveFinalMap && g_iCurrentMissionIndex >= 0
		&& (g_iMode == GAMEMODE_COOP || g_iMode == GAMEMODE_VERSUS)
		&& StrEqual(g_MC_LifecycleState.configuredTargetScope, "campaign", false);
	if (g_bCampaignRotation)
		hasTarget = MC_ResolveCampaignRotation();

	if (!hasTarget)
	{
		MC_Debug(MC_Debug_Core, "resolve_state_missing_target current=%s mode=%d", g_sCurrentMap, g_iMode);
		return;
	}

	MC_Debug(
		MC_Debug_Core,
		"resolved_state current=%s mode=%d final=%d effective=%d mapnum=%d configured_campaign_final=%d disabled=%d next=%s configured=%s override=%d",
		g_sCurrentMap,
		g_iMode,
		g_bFinalMap,
		g_bEffectiveFinalMap,
		g_iCurrentMapIndex + 1,
		MC_IsCompetitiveFinaleEnabled() ? MC_COMPETITIVE_FINALE_MAP_NUMBER : -1,
		g_bCompetitiveFinaleDisabled,
		g_sNextMap,
		g_sConfiguredNextMap,
		g_bHasVoteOverride
	);
	MC_Lifecycle_SyncState();
	MC_NotifyNextMapChanged();
}
