// Match only the unfinished Scavenge template. Blank its three valueless
// keys in place so that SMC keeps original line and column positions.
bool BlightPath_ClearEmptyScavengeKeys(char[] text)
{
	static const char tokens[][] = {
		"\"scavenge\"", "{", "\"1\"", "{", "\"Map\"", "\"DisplayName\"", "\"Image\"", "}", "}"
	};

	// The manifest also lists "scavenge" in a comment above the modes.
	int pos = 0;
	while (text[pos] != '\0')
	{
		while (IsCharSpace(text[pos]))
			pos++;
		if (strncmp(text[pos], tokens[0], strlen(tokens[0]), false) == 0)
			break;
		while (text[pos] != '\0' && text[pos] != '\n')
			pos++;
	}

	int start, end;
	for (int i = 0; i < sizeof(tokens); i++)
	{
		while (IsCharSpace(text[pos]))
			pos++;
		if (i == 4)
			start = pos;
		if (i == 7)
			end = pos;

		int length = strlen(tokens[i]);
		if (strncmp(text[pos], tokens[i], length, false) != 0)
			return false;
		pos += length;
	}

	for (int i = start; i < end; i++)
	{
		if (!IsCharSpace(text[i]))
			text[i] = ' ';
	}
	return true;
}

bool BlightPath_IsPlaceholderMode(const char[] mode, ArrayList maps)
{
	bool scavenge = StrEqual(mode, "scavenge");
	if (maps.Length == 0)
		return scavenge;
	if (maps.Length != 1)
		return false;

	char map[LEN_MAP_FILENAME];
	maps.GetString(0, map, sizeof(map));
	if (scavenge)
		return map[0] == '\0';

	return (StrEqual(mode, "versus") || StrEqual(mode, "survival")) && StrEqual(map, "none");
}
