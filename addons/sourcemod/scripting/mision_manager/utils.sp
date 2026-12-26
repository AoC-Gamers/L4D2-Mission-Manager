SMCError MM_ParseValveFsFile(SMCParser parser, const char[] path, const char[] name, int &line, int &col)
{
	File file = OpenFile(path, "rt", true);
	if (file == null)
	{
		return SMCError_StreamOpen;
	}

	int fileSize = file.Size();
	if (fileSize < 0)
	{
		delete file;
		return SMCError_StreamError;
	}

	if (fileSize >= MM_MAX_MISSION_FILE_SIZE)
	{
		MM_Debug(MM_Debug_Parse, "ParseValveFsFile path=%s rejected size=%d max=%d", path, fileSize, MM_MAX_MISSION_FILE_SIZE - 1);
		delete file;
		return SMCError_StreamError;
	}

	char fileContents[MM_MAX_MISSION_FILE_SIZE + 2];
	int bytesRead = file.ReadString(fileContents, sizeof(fileContents), fileSize);
	delete file;

	if (bytesRead < 0)
	{
		return SMCError_StreamError;
	}

	fileContents[bytesRead] = '\0';
	if (g_fwdPreParse.FunctionCount > 0)
		MM_EditDocument(name, fileContents, sizeof(fileContents), SMCError_Okay);

	// Valid SMC must pass through untouched, including commented braces and
	// inline sections. Only malformed legacy documents need sanitation.
	SMCError err = MM_ParseDocument(parser, fileContents, line, col);
	if (err == SMCError_Okay)
		return err;

	if (g_fwdParseError.FunctionCount > 0 && MM_EditDocument(name, fileContents, sizeof(fileContents), err))
		return MM_ParseDocument(parser, fileContents, line, col);

	if (err == SMCError_InvalidSection5)
		return err;

	int length = strlen(fileContents);
	int cleaned = MM_SanitizeMissionContents(fileContents, length);
	if (cleaned == length)
		return err;

	fileContents[cleaned] = '\0';
	return MM_ParseDocument(parser, fileContents, line, col);
}

bool MM_EditDocument(const char[] name, char[] text, int capacity, SMCError error)
{
	char edited[MM_MAX_MISSION_FILE_SIZE + 2];
	strcopy(edited, capacity, text);
	Call_StartForward(error == SMCError_Okay ? g_fwdPreParse : g_fwdParseError);
	Call_PushString(name);
	if (error != SMCError_Okay)
	{
		Call_PushCell(error);
		Call_PushCell(g_MissionParser_State == MPS_MISSION);
	}
	Call_PushStringEx(edited, capacity, SM_PARAM_STRING_COPY, SM_PARAM_COPYBACK);
	Call_PushCell(capacity);
	Action result;
	Call_Finish(result);
	if (result != Plugin_Changed)
		return false;

	strcopy(text, capacity, edited);
	MM_Debug(MM_Debug_Parse, "Edited mission file=%s error=%d", name, error);
	return true;
}

bool MM_TryGetLocalizedPhrase(const char[] phrase, int client, char[] output, int length)
{
	if (MM_TryResolveManagedLocalization(phrase, client, output, length))
	{
		MM_Debug(MM_Debug_Localization, "localized_phrase_resolved phrase=%s client=%d output=%s", phrase, client, output);
		return true;
	}

	strcopy(output, length, phrase);
	MM_Debug(MM_Debug_Localization, "localized_phrase_fallback phrase=%s client=%d", phrase, client);
	return false;
}

bool MM_TryResolveManagedLocalization(const char[] phrase, int client, char[] output, int length)
{
	if (g_hMissionManagerLocalizer == null || !g_hMissionManagerLocalizer.IsReady())
	{
		MM_Debug(MM_Debug_Localization, "localizer_unavailable phrase=%s client=%d", phrase, client);
		return false;
	}

	char mapCode[MAX_MAP_CODE_LENGTH];
	if (Campaign_ExtractMapCode(phrase, mapCode, sizeof(mapCode)))
	{
		return Chapter_GetLocalizedName(phrase, client, output, length, g_hMissionManagerLocalizer);
	}

	if (Campaign_GetLocalizedNameFromMapCode(phrase, client, output, length, g_hMissionManagerLocalizer))
	{
		return true;
	}

	return false;
}

int MM_FindNextSignificantLineStart(const char[] buffer, int position, int length)
{
	while (position < length)
	{
		int lineEnd = position;
		while (lineEnd < length && buffer[lineEnd] != '\n')
		{
			lineEnd++;
		}

		int firstNonWhitespace = position;
		while (firstNonWhitespace < lineEnd
			&& (buffer[firstNonWhitespace] == ' ' || buffer[firstNonWhitespace] == '\t' || buffer[firstNonWhitespace] == '\r'))
		{
			firstNonWhitespace++;
		}

		if (firstNonWhitespace < lineEnd)
		{
			if (!(buffer[firstNonWhitespace] == '/' && firstNonWhitespace + 1 < lineEnd && buffer[firstNonWhitespace + 1] == '/'))
			{
				return firstNonWhitespace;
			}
		}

		position = (lineEnd < length && buffer[lineEnd] == '\n') ? lineEnd + 1 : lineEnd;
	}

	return -1;
}

bool MM_IsQuotedSectionNameOnlyLine(const char[] buffer, int lineStart, int lineEnd)
{
	int firstNonWhitespace = lineStart;
	while (firstNonWhitespace < lineEnd
		&& (buffer[firstNonWhitespace] == ' ' || buffer[firstNonWhitespace] == '\t' || buffer[firstNonWhitespace] == '\r'))
	{
		firstNonWhitespace++;
	}

	if (firstNonWhitespace >= lineEnd || buffer[firstNonWhitespace] != '"')
	{
		return false;
	}

	int readPos = firstNonWhitespace + 1;
	while (readPos < lineEnd)
	{
		if (buffer[readPos] == '"' && buffer[readPos - 1] != '\\')
		{
			readPos++;
			break;
		}

		readPos++;
	}

	if (readPos > lineEnd)
	{
		return false;
	}

	while (readPos < lineEnd)
	{
		if (buffer[readPos] == ' ' || buffer[readPos] == '\t' || buffer[readPos] == '\r')
		{
			readPos++;
			continue;
		}

		if (buffer[readPos] == '/' && readPos + 1 < lineEnd && buffer[readPos + 1] == '/')
		{
			return true;
		}

		return false;
	}

	return true;
}

int MM_SanitizeMissionContents(char[] buffer, int length)
{
	int writePos = 0;
	int lineStart = 0;

	while (lineStart < length)
	{
		int lineEnd = lineStart;
		while (lineEnd < length && buffer[lineEnd] != '\n')
		{
			lineEnd++;
		}

		bool hasNewLine = lineEnd < length && buffer[lineEnd] == '\n';
		int firstNonWhitespace = lineStart;
		while (firstNonWhitespace < lineEnd
			&& (buffer[firstNonWhitespace] == ' ' || buffer[firstNonWhitespace] == '\t' || buffer[firstNonWhitespace] == '\r'))
		{
			firstNonWhitespace++;
		}

		if (MM_IsQuotedSectionNameOnlyLine(buffer, lineStart, lineEnd))
		{
			int nextSignificantLineStart = MM_FindNextSignificantLineStart(buffer, hasNewLine ? lineEnd + 1 : lineEnd, length);
			if (nextSignificantLineStart == -1 || buffer[nextSignificantLineStart] == '}')
			{
				MM_Debug(MM_Debug_Parse, "SanitizeMissionContents dropped dangling section header before closing brace at offset=%d", lineStart);
				lineStart = hasNewLine ? lineEnd + 1 : lineEnd;
				continue;
			}
		}

		bool inQuotes = false;
		int closingBracePos = -1;
		for (int readPos = lineStart; readPos < lineEnd; readPos++)
		{
			char ch = buffer[readPos];
			if (ch == '"' && (readPos == lineStart || buffer[readPos - 1] != '\\'))
			{
				inQuotes = !inQuotes;
				continue;
			}

			if (!inQuotes && ch == '/' && readPos + 1 < lineEnd && buffer[readPos + 1] == '/')
				break;

			if (!inQuotes && ch == '}')
			{
				closingBracePos = readPos;
				break;
			}
		}

		if (closingBracePos != -1)
		{
			for (int readPos = lineStart; readPos < firstNonWhitespace; readPos++)
			{
				buffer[writePos++] = buffer[readPos];
			}

			buffer[writePos++] = '}';
			if (hasNewLine)
			{
				buffer[writePos++] = '\n';
			}

			lineStart = hasNewLine ? lineEnd + 1 : lineEnd;
			continue;
		}

		inQuotes = false;
		for (int readPos = lineStart; readPos < lineEnd; readPos++)
		{
			char ch = buffer[readPos];
			if (ch == '"' && (readPos == lineStart || buffer[readPos - 1] != '\\'))
			{
				inQuotes = !inQuotes;
			}

			if (!inQuotes && ch == '/' && readPos + 1 < lineEnd && buffer[readPos + 1] == '/')
			{
				break;
			}

			buffer[writePos++] = ch;
		}

		if (hasNewLine)
		{
			buffer[writePos++] = '\n';
		}

		lineStart = hasNewLine ? lineEnd + 1 : lineEnd;
	}

	return writePos;
}

int String_ToLower(const char[] input, char[] output, int size)
{
	size--;
	int x = 0;
	while (input[x] != '\0' && x < size)
	{
		output[x] = CharToLower(input[x]);
		x++;
	}
	output[x] = '\0';

	return x + 1;
}
