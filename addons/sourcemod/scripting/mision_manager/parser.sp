enum MissionParserState
{
	MPS_UNKNOWN = -1,
	MPS_ROOT = 0,
	MPS_MISSION = 1,
	MPS_MODES = 2,
	MPS_GAMEMODE = 3,
	MPS_MAP = 4
};

int g_MissionParser_UnknownCurLayer;
MissionParserState g_MissionParser_UnknownPreState;
MissionParserState g_MissionParser_State;

int g_MissionParser_ModeIndex;
char g_MissionParser_MissionName[LEN_MISSION_NAME];
int g_MissionParser_CurMapID;
bool g_MissionParser_HasMap;

// SMC callbacks only populate this file's working set. A failed parse can
// therefore be retried without exposing incomplete chapters or duplicate modes.
enum struct ParsedMode
{
	ArrayList maps;
	bool invalidIndex;
}

ParsedMode g_ParsedModes[COUNT_MM_GAMEMODE];

SMCError MM_ParseDocument(SMCParser parser, const char[] text, int &line, int &col)
{
	g_MissionParser_State = MPS_ROOT;
	g_MissionParser_MissionName[0] = '\0';
	for (int i = 0; i < COUNT_MM_GAMEMODE; i++)
	{
		delete g_ParsedModes[i].maps;
		g_ParsedModes[i].invalidIndex = false;
	}

	return parser.ParseString(text, line, col);
}

public SMCResult MissionParser_NewSection(SMCParser smc, const char[] name, bool opt_quotes)
{
	switch (g_MissionParser_State)
	{
		case MPS_ROOT:
		{
			if (strcmp("mission", name, false) == 0)
			{
				g_MissionParser_State = MPS_MISSION;
			}
			else {
				g_MissionParser_UnknownPreState = g_MissionParser_State;
				g_MissionParser_UnknownCurLayer = 1;
				g_MissionParser_State = MPS_UNKNOWN;
			}
		}
		case MPS_MISSION:
		{
			if (StrEqual("modes", name, false))
			{
				g_MissionParser_State = MPS_MODES;
			}
			else {
				g_MissionParser_UnknownPreState = g_MissionParser_State;
				g_MissionParser_UnknownCurLayer = 1;
				g_MissionParser_State = MPS_UNKNOWN;
			}
		}
		case MPS_MODES:
		{
			g_MissionParser_ModeIndex = MM_InternalGamemodeToIndex(MM_InternalResolveBasicGamemode(name));
			if (g_MissionParser_ModeIndex < 0)
			{
				g_MissionParser_UnknownPreState = g_MissionParser_State;
				g_MissionParser_UnknownCurLayer = 1;
				g_MissionParser_State = MPS_UNKNOWN;
			}
			else {
				if (g_ParsedModes[g_MissionParser_ModeIndex].maps == null)
					g_ParsedModes[g_MissionParser_ModeIndex].maps = new ArrayList(ByteCountToCells(LEN_MAP_FILENAME));
				else
					g_ParsedModes[g_MissionParser_ModeIndex].invalidIndex = true;
				g_MissionParser_State = MPS_GAMEMODE;
			}
		}
		case MPS_GAMEMODE:
		{
			int mapID = StringToInt(name);
			if (mapID > 0)
			{
				g_MissionParser_State = MPS_MAP;
				g_MissionParser_CurMapID = mapID;
				g_MissionParser_HasMap = false;
			}
			else {
				g_MissionParser_UnknownPreState = g_MissionParser_State;
				g_MissionParser_UnknownCurLayer = 1;
				g_MissionParser_State = MPS_UNKNOWN;
			}
		}
		case MPS_MAP:
		{
			g_MissionParser_UnknownPreState = g_MissionParser_State;
			g_MissionParser_UnknownCurLayer = 1;
			g_MissionParser_State = MPS_UNKNOWN;
		}
		case MPS_UNKNOWN:
		{
			g_MissionParser_UnknownCurLayer++;
		}
	}

	return SMCParse_Continue;
}

public SMCResult MissionParser_KeyValue(SMCParser smc, const char[] key, const char[] value, bool key_quotes, bool value_quotes)
{
	switch (g_MissionParser_State)
	{
		case MPS_MISSION:
		{
			if (strcmp("Name", key, false) == 0)
			{
				strcopy(g_MissionParser_MissionName, LEN_MISSION_NAME, value);
			}
		}
		case MPS_MAP:
		{
			if (StrEqual("Map", key, false))
			{
				ArrayList maps = g_ParsedModes[g_MissionParser_ModeIndex].maps;
				if (g_MissionParser_CurMapID != maps.Length + 1 || value[0] == '\0' || strlen(value) >= LEN_MAP_FILENAME)
					g_ParsedModes[g_MissionParser_ModeIndex].invalidIndex = true;
				g_MissionParser_HasMap = true;

				char mapFileName[LEN_MAP_FILENAME];
				String_ToLower(value, mapFileName, sizeof(mapFileName));
				maps.PushString(mapFileName);
			}
		}
	}

	return SMCParse_Continue;
}

public SMCResult MissionParser_EndSection(SMCParser smc)
{
	switch (g_MissionParser_State)
	{
		case MPS_MISSION:
		{
			g_MissionParser_State = MPS_ROOT;
		}
		case MPS_MODES:
		{
			g_MissionParser_State = MPS_MISSION;
		}
		case MPS_GAMEMODE:
		{
			g_MissionParser_State = MPS_MODES;
		}
		case MPS_MAP:
		{
			if (!g_MissionParser_HasMap)
				g_ParsedModes[g_MissionParser_ModeIndex].invalidIndex = true;
			g_MissionParser_State = MPS_GAMEMODE;
		}
		case MPS_UNKNOWN:
		{
			g_MissionParser_UnknownCurLayer--;
			if (g_MissionParser_UnknownCurLayer == 0)
			{
				g_MissionParser_State = g_MissionParser_UnknownPreState;
			}
		}
	}

	return SMCParse_Continue;
}

Action MM_ValidateMode(MissionCatalog catalog, const char[] file, int index, bool &valid)
{
	ArrayList maps = g_ParsedModes[index].maps;
	int mode = g_MMInternalGamemodes[index].mode;
	char modeName[LEN_GAMEMODE_NAME];
	MM_InternalGamemodeToString(mode, modeName, sizeof(modeName));

	Action result = Plugin_Continue;
	if (g_fwdModeValidate.FunctionCount > 0)
	{
		Call_StartForward(g_fwdModeValidate);
		Call_PushString(file);
		Call_PushString(modeName);
		Call_PushCell(maps);
		Call_Finish(result);
		if (result >= Plugin_Handled)
			return result;
	}

	if (g_ParsedModes[index].invalidIndex)
	{
		valid = false;
		LogToFile(g_sLogPath, "Invalid chapter sequence in missions/%s (%s)", file, modeName);
		return Plugin_Handled;
	}

	char map[LEN_MAP_FILENAME];
	for (int i = 0; i < maps.Length; i++)
	{
		maps.GetString(i, map, sizeof(map));
		if (catalog.IsMapAvailable(map)
			|| MM_HasScopedMapKey(g_smCustomMaps, map, g_MissionParser_MissionName, mode))
			continue;

		if (MM_ShouldIgnoreInvalidMap(map, g_MissionParser_MissionName, mode))
		{
			maps.Erase(i);
			i--;
			continue;
		}

		if (g_fwdMapValidate.FunctionCount > 0)
		{
			char replacement[LEN_MAP_FILENAME];
			strcopy(replacement, sizeof(replacement), map);
			Call_StartForward(g_fwdMapValidate);
			Call_PushString(file);
			Call_PushString(modeName);
			Call_PushStringEx(replacement, sizeof(replacement), SM_PARAM_STRING_COPY, SM_PARAM_COPYBACK);
			Call_PushCell(sizeof(replacement));
			Call_Finish(result);
			if (result >= Plugin_Handled)
				return result;

			if (result == Plugin_Changed && catalog.IsMapAvailable(replacement))
			{
				String_ToLower(replacement, map, sizeof(map));
				maps.SetString(i, map);
				continue;
			}
		}

		LogToFile(g_sLogPath, "Invalid map \"%s\" in missions/%s (%s)", map, file, modeName);
		valid = false;
		return Plugin_Handled;
	}
	return Plugin_Continue;
}

bool MM_AddMission(MissionCatalog catalog, const char[] file)
{
	if (g_MissionParser_MissionName[0] == '\0')
		return false;

	bool valid = true;
	for (int i = 0; i < COUNT_MM_GAMEMODE; i++)
	{
		if (g_ParsedModes[i].maps == null)
			continue;

		Action result = MM_ValidateMode(catalog, file, i, valid);
		if (result == Plugin_Stop)
		{
			MM_Debug(MM_Debug_Parse, "Skipping unavailable mission file=%s", file);
			return true;
		}
		if (result == Plugin_Handled)
			delete g_ParsedModes[i].maps;
	}

	// A listener may reject the whole campaign while validating its last mode.
	char map[LEN_MAP_FILENAME];
	for (int i = 0; i < COUNT_MM_GAMEMODE; i++)
	{
		ArrayList maps = g_ParsedModes[i].maps;
		if (maps == null || maps.Length == 0)
			continue;

		for (int j = 0; j < maps.Length; j++)
		{
			maps.GetString(j, map, sizeof(map));
			catalog.maps[i].PushString(map);
		}
		catalog.entries[i].Push(catalog.maps[i].Length);
		catalog.names[i].PushString(g_MissionParser_MissionName);
	}
	return valid;
}

bool MM_NextManifest(DirectoryListing directory, StringMap seen, char[] file, int length)
{
	FileType type;
	while (directory.GetNext(file, length, type))
	{
		if (type == FileType_File && !StrEqual(file, "credits.txt", false) && seen.SetValue(file, true, false))
			return true;
	}
	return false;
}

bool MM_AvailabilityChanged()
{
	DirectoryListing directory = OpenDirectory("missions", true, NULL_STRING);
	if (directory == null)
	{
		LogToFile(g_sLogPath, "Cannot check mission availability, keeping previous catalog");
		return false;
	}

	// ValveFS may enumerate the same names in a different order.
	StringMap seen = new StringMap();
	char file[PLATFORM_MAX_PATH];
	bool changed = false;
	while (MM_NextManifest(directory, seen, file, sizeof(file)))
	{
		if (!g_Catalog.manifests.ContainsKey(file))
		{
			changed = true;
			break;
		}
	}
	changed = changed || seen.Size != g_Catalog.manifests.Size;
	delete directory;
	delete seen;
	if (changed)
	{
		MM_Debug(MM_Debug_Parse, "Mounted mission files changed");
		return true;
	}

	// A multipart campaign can retain its manifest while losing its BSPs.
	StringMapSnapshot keys = g_Catalog.mapAvailability.Snapshot();
	char map[LEN_MAP_FILENAME];
	for (int i = 0; i < keys.Length; i++)
	{
		keys.GetKey(i, map, sizeof(map));
		bool previous;
		g_Catalog.mapAvailability.GetValue(map, previous);
		if (IsMapValid(map) != previous)
		{
			MM_Debug(MM_Debug_Parse, "Map availability changed map=%s previous=%d", map, previous);
			changed = true;
			break;
		}
	}
	delete keys;
	return changed;
}

bool ParseMissions()
{
	DirectoryListing dirList = OpenDirectory("missions", true, NULL_STRING);
	if (dirList == null)
		return false;

	MissionCatalog next;
	next.Init();
	SMCParser parser = new SMCParser();
	parser.OnEnterSection = MissionParser_NewSection;
	parser.OnLeaveSection = MissionParser_EndSection;
	parser.OnKeyValue = MissionParser_KeyValue;

	char path[PLATFORM_MAX_PATH], file[PLATFORM_MAX_PATH];
	while (MM_NextManifest(dirList, next.manifests, file, sizeof(file)))
	{
		FormatEx(path, sizeof(path), "missions/%s", file);
		int line = 0, col = 0;
		SMCError err = MM_ParseValveFsFile(parser, path, file, line, col);
		if (err != SMCError_Okay)
		{
			LogToFile(g_sLogPath, "Error parsing %s, code:%d, line:%d, col:%d", path, err, line, col);
			next.invalid.PushString(path);
		}
		else if (!MM_AddMission(next, file))
		{
			next.invalid.PushString(path);
		}
	}

	for (int i = 0; i < COUNT_MM_GAMEMODE; i++)
		delete g_ParsedModes[i].maps;
	delete parser;
	delete dirList;

	if (next.IsEmpty())
	{
		next.Close();
		return false;
	}

	g_Catalog.Close();
	g_Catalog = next;
	return true;
}
