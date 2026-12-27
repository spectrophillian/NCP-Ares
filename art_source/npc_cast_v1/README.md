# The first cast (backup, 27 December 2026)

The ten MakeHuman characters every foe, villager, disciple and master was made of before the cast was remade in the
style of the heroes: alchemist, archivist, bandit, boss, demon, disciple_f, disciple_m, disciple_m2, elder, keeper.
`mh/` holds the models with their textures, `scripts/` the code that dressed them (`.txt`, so the game does not load it).

The same state is the git tag `npc-cast-v1`. To bring the old cast back, whole:

    git checkout npc-cast-v1 -- assets/chars/mh scripts/actors scripts/core/main.gd scripts/world/outlands.gd scripts/world/long_wall.gd
