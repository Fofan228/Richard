# Combat perks

In Godot 4.2.2, open the game with F5. Defeat enemies until level 2, press **K**,
raise the required base attribute to 2, then spend the first skill point on one
of the following perks. They share the same points with Circular Strike.

| Perk | Requirement | Input |
| --- | --- | --- |
| Double Strike | Agility 2 | From the ground, press attack (LMB or Z), release, then press again while the first swing is playing. Holding attack does not chain. |
| Heavy Strike | Strength 2 | Hold R on the ground for at least 0.36 s, then release. It auto-releases after about 0.72 s. A quick tap does not attack. |
| Backstep | Agility 2 | Press F on the ground. Richard steps away without turning. This moves the hurtbox rather than granting invulnerability. |

Run `godot --headless --path . --fixed-fps 60 tests/combat_perks.tscn`
(or open that scene and press F6) for the automated input/collision test.
It verifies the shared skill-point pool, attack direction, damage and repeat
protection, interruption, wall collision, and saving/loading the unlocked skills.
Expected marker: `COMBAT_PERKS_OK`. The scene writes to a separate test save.
