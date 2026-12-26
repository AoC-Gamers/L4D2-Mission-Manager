#pragma semicolon 1
#pragma newdecls required
#pragma dynamic 16384

#include <sourcemod>
#include <l4d2_mission_manager>

#include "mission_fixes/blight_path.sp"
#include "mission_fixes/death_woods.sp"
#include "mission_fixes/missing_root.sp"
#include "mission_fixes/precinct_84.sp"

public Plugin myinfo =
{
	name        = "L4D2 Mission Fixes",
	author      = "lechuga",
	description = "Optional campaign corrections for the Mission Manager catalog",
	version     = "1.0.0",
	url         = "https://github.com/AoC-Gamers/L4D2-Mission-Manager"
};

enum struct PluginRuntimeState
{
	bool lateLoad;
}

PluginRuntimeState g_Runtime;

public APLRes AskPluginLoad2(Handle myself, bool late, char[] error, int errMax)
{
	g_Runtime.lateLoad = late;
	return APLRes_Success;
}

public void OnAllPluginsLoaded()
{
	if (g_Runtime.lateLoad)
		L4D2MM_RequestCatalogRefresh();
}

public void OnPluginPauseChange(bool paused)
{
	L4D2MM_RequestCatalogRefresh();
}

public void OnPluginEnd()
{
	// The manager defers the rebuild until our forwards have been detached.
	L4D2MM_RequestCatalogRefresh();
}

public Action L4D2MM_OnMissionPreParse(const char[] file, char[] contents, int maxLength)
{
	if (StrEqual(file, "bpmissfile.txt", false) && BlightPath_ClearEmptyScavengeKeys(contents))
		return Plugin_Changed;

	return Plugin_Continue;
}

public Action L4D2MM_OnMissionParseError(const char[] file, SMCError error, bool rootOnly, char[] contents, int maxLength)
{
	if (error == SMCError_InvalidSection5 && rootOnly && FixMissingMissionRoot(file, contents, maxLength))
		return Plugin_Changed;

	return Plugin_Continue;
}

public Action L4D2MM_OnMissionModeValidate(const char[] file, const char[] mode, ArrayList maps)
{
	if (StrEqual(file, "bpmissfile.txt", false) && BlightPath_IsPlaceholderMode(mode, maps))
		return Plugin_Handled;

	return Plugin_Continue;
}

public Action L4D2MM_OnMapValidate(const char[] file, const char[] mode, char[] map, int maxLength)
{
	if (StrEqual(file, "precinct84.txt", false) && Precinct84_ReplaceMissingMap(mode, map, maxLength))
		return Plugin_Changed;

	if (StrEqual(file, "deathwoods.txt", false) && DeathWoods_IsMissingChapter(map))
		return Plugin_Stop;

	return Plugin_Continue;
}
