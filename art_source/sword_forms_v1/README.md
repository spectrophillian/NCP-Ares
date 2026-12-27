# The first sword forms (backup, 27 December 2026)

The three-cut jian and dao combos as they were before the sword forms were remade: Jian_Cross, Jian_Rise, Jian_Pierce,
Dao_Sweep, Dao_Lift, Dao_Cleave. The files are named `.txt` so the game does not load them.

The same state is the git tag `sword-forms-v1`. To bring the old forms back:

    git checkout sword-forms-v1 -- scripts/actors/blade_forms.gd scripts/fx/blade_trail.gd tools/blade_test.gd

then, in `scripts/actors/player.gd`, put back the `COMBO` and `COMBO_DAO` tables and `strike()`, and in
`scripts/actors/rig.gd` put back `blade_strike()`, all from the copies here.
