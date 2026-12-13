#if defined _l4d2_mission_controller_finale_vote_included
	#endinput
#endif
#define _l4d2_mission_controller_finale_vote_included

Handle g_hFinaleVoteTimer;
int g_iFinaleVoteRetries;

bool MC_IsFinaleVoteContext()
{
	return g_ServerRuntime.mapReady && g_ServerRuntime.hasReadyUp
		&& g_bCampaignRotation && !g_bPublishedMatchEnd && !g_bChangeMapScheduled
		&& MC_IsModeEnabled(g_iMode) && MC_IsCurrentMapSyntheticCompetitiveFinale()
		&& g_sNextMap[0] != '\0';
}

void MC_StopFinaleVote()
{
	delete g_hFinaleVoteTimer;
	if (g_bAutomaticFinaleVote && g_hVote != null)
	{
		g_bAutomaticFinaleVote = false;
		g_iVoteType = VOTE_TYPE_NONE;
		if (BuiltinVote_IsVoteInProgress())
			CancelBuiltinVote();
	}
}

bool MC_IsLiveFinaleSecondHalf()
{
	return MC_IsFinaleVoteContext() && !g_bHasRoundEnd
		&& GameRules_GetProp("m_bInSecondHalfOfRound") != 0 && !IsInReady();
}

public void OnReadyUpInitiate()
{
	MC_StopFinaleVote();
	MC_RemindFinalePlayers();
}

void MC_RemindFinalePlayers()
{
	if (!g_cvAnnounce.BoolValue || !MC_IsFinaleVoteContext() || !IsInReady())
		return;

	for (int client = 1; client <= MaxClients; client++)
	{
		if (MC_IsValidHumanClient(client))
			MC_AnnounceNextToClient(client);
	}
}

public void OnRoundIsLive()
{
	if (!MC_IsLiveFinaleSecondHalf() || g_bFinaleVoteShown || g_hFinaleVoteTimer != null)
		return;

	g_iFinaleVoteRetries = 0;
	g_hFinaleVoteTimer = CreateTimer(2.0, MC_TimerFinaleVote, _, TIMER_FLAG_NO_MAPCHANGE | TIMER_REPEAT);
}

public Action MC_TimerFinaleVote(Handle timer)
{
	if (!MC_IsLiveFinaleSecondHalf() || g_bFinaleVoteShown)
	{
		g_hFinaleVoteTimer = null;
		return Plugin_Stop;
	}

	if (g_hVote != null || IsVoteInProgress() || IsBuiltinVoteInProgress() || CheckBuiltinVoteDelay() > 0)
	{
		if (++g_iFinaleVoteRetries < 10)
			return Plugin_Continue;

		g_hFinaleVoteTimer = null;
		return Plugin_Stop;
	}

	g_hFinaleVoteTimer = null;
	for (int client = 1; client <= MaxClients; client++)
	{
		if (MC_IsValidHumanClient(client) && GetClientTeam(client) > 1)
		{
			MC_StartExtendMatchVote(0);
			break;
		}
	}
	return Plugin_Stop;
}
