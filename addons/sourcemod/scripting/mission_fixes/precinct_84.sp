// Precinct 84 (2018) retains the older chapter names outside Coop.
// The manager only requests aliases for unknown maps and validates the result.
bool Precinct84_ReplaceMissingMap(const char[] mode, char[] map, int maxLength)
{
	bool versus = StrEqual(mode, "versus");
	if ((versus || StrEqual(mode, "survival")) && StrEqual(map, "p84m1_apartments"))
		strcopy(map, maxLength, "p84m1_apartment");
	else if (versus && StrEqual(map, "p84m2_slums"))
		strcopy(map, maxLength, "p84m2_eltrain");
	else
		return false;

	return true;
}
