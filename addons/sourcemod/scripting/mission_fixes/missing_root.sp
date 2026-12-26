// These releases end immediately after modes. Only repair a confirmed SMC
// unmatched opening with no chapter, mode or unknown subsection still open.
bool FixMissingMissionRoot(const char[] file, char[] text, int capacity)
{
	if (!StrEqual(file, "damitrm.txt", false)
		&& !StrEqual(file, "questionableethics.txt", false)
		&& !StrEqual(file, "zengchengre.txt", false))
		return false;

	int length = strlen(text);
	if (length + 3 > capacity)
		return false;

	// A final line comment must not swallow the inserted brace.
	text[length] = '\n';
	text[length + 1] = '}';
	text[length + 2] = '\0';
	return true;
}
