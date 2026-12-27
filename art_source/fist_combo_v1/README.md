# The first bare-handed combo (backup, 27 December 2026)

Jab, cross and roundhouse kick (`Punch_Jab`, `Punch_Cross`, `Kick_Round`) as they were before bare hands got their
Shaolin form. The clips themselves are still in the game's animation library. The files are named `.txt` so the game
does not load them.

The same state is the git tag `fist-combo-v1`. To bring the old combo back, put back the `COMBO_FIST` table,
`combo_list()`, `aspd()` and `strike()` in `scripts/actors/player.gd` from the copy here.
