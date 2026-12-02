#if defined _l4d2_mission_controller_limits_included
	#endinput
#endif
#define _l4d2_mission_controller_limits_included

void MC_HandleCoopRoundStartEvent()
{
	int roundLimit = g_bEffectiveFinalMap ? g_cvRoundCounterCoopFinal.IntValue : g_cvRoundCounterCoop.IntValue;
	if (roundLimit < 1 || g_iRoundEndCounter < 1)
		return;

	int left = roundLimit - g_iRoundEndCounter;
	MC_PrintRemainingTries(g_bEffectiveFinalMap ? "FinaleTriesLeft" : "TriesLeft", left);
}

void MC_HandleSurvivalRoundStartEvent()
{
	int roundLimit = g_cvRoundCounterSurvival.IntValue;
	if (roundLimit < 1 || g_iRoundEndCounter < 1)
		return;

	int left = roundLimit - g_iRoundEndCounter;
	MC_PrintRemainingTries("TriesLeft", left);
}

bool g_bPublishedMatchEnd;

void MC_HandleVersusRoundEndEvent()
{
	if (g_bEffectiveFinalMap && g_MC_EventState.isSecondHalf && !MC_IsCurrentMapSyntheticCompetitiveFinale())
		MC_QueueChangeMap(g_fVersusDelay);
}

public void L4D2_OnEndVersusModeRound_Post()
{
	if (!g_bCampaignRotation || g_bPublishedMatchEnd || !MC_IsCurrentMapSyntheticCompetitiveFinale()
		|| !GameRules_GetProp("m_bInSecondHalfOfRound"))
		return;

	char targetMap[LEN_MAP_FILENAME], targetMission[LEN_MISSION_NAME];
	strcopy(targetMap, sizeof(targetMap), g_sNextMap);
	int mission = -1;
	if (!IsMapValid(targetMap) || L4D2MM_FindMapIndexByName(g_iMode, mission, targetMap) != 0
		|| mission == g_iCurrentMissionIndex || L4D2MM_GetMissionName(g_iMode, mission, targetMission, sizeof(targetMission)) < 0)
		return;

	int scoreA = L4D2Direct_GetVSCampaignScore(0);
	int scoreB = L4D2Direct_GetVSCampaignScore(1);
	int winners;
	if (scoreA > scoreB)
		winners = 1;
	else if (scoreB > scoreA)
		winners = 2;

	Event finished = CreateEvent("versus_match_finished", true);
	if (finished == null)
		return;
	g_bPublishedMatchEnd = true;
	finished.SetInt("winners", winners);
	finished.Fire();

	Call_StartForward(g_fwdOnCompetitiveMatchFinished);
	Call_PushString(targetMission);
	Call_PushString(targetMap);
	Call_Finish();
	MC_ForceRoundEndMessage();
	MC_Policy_ChangeToTarget(targetMap);
}

void MC_HandleSurvivalRoundEndEvent()
{
	int roundLimit = g_cvRoundCounterSurvival.IntValue;
	g_iRoundEndCounter++;

	if (roundLimit < 1 || g_iRoundEndCounter < roundLimit)
		return;

	if (g_fSurvivalDelay <= 0.0)
		return;

	CPrintToChatAll("%t", "ForcePassMapNoTriesLeft", roundLimit);
	MC_QueueChangeMap(g_fSurvivalDelay);
}

void MC_HandleCoopMissionLostEvent()
{
	g_iRoundEndCounter++;

	int roundLimit = g_bEffectiveFinalMap ? g_cvRoundCounterCoopFinal.IntValue : g_cvRoundCounterCoop.IntValue;
	if (roundLimit < 1 || g_iRoundEndCounter < roundLimit)
		return;

	if (g_bEffectiveFinalMap)
		CPrintToChatAll("%t", "ForcePassCampaignNoTriesLeft", g_cvRoundCounterCoopFinal.IntValue);
	else
		CPrintToChatAll("%t", "ForcePassMapNoTriesLeft", g_cvRoundCounterCoop.IntValue);

	MC_QueueChangeMap(6.0);
}
