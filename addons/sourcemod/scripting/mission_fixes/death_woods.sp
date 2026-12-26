// Part VI can be visible without the five BSPs from parts I-V.
// Never advertise a partial campaign or bypass the engine's map validation.
bool DeathWoods_IsMissingChapter(const char[] map)
{
	return StrEqual(map, "l4d2_deathwoods01_stranded")
		|| StrEqual(map, "l4d2_deathwoods02_tunnel")
		|| StrEqual(map, "l4d2_deathwoods03_bridge")
		|| StrEqual(map, "l4d2_deathwoods04_power")
		|| StrEqual(map, "l4d2_deathwoods05_airfield");
}
