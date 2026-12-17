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

## Animation review

- **Double Strike:** the queued input briefly glints, then the second swing
  uses its own wind-up, contact pose and recovery. The cool blade trail and
  swing sound start on the same animation key as the hitbox. Contact adds
  sparks; a miss does not.
- **Heavy Strike:** crouched wind-up, gathering embers, and one gold flash when
  release is ready. An amber arc and swing sound play at contact-frame time;
  impact sparks only appear if something was hit. Cancelling leaves the
  sprite in its neutral pose, without an active hitbox.
- **Backstep:** a reverse footwork sequence and brief sprite afterimage mark the
  push-off. Dust marks the stop, including when a wall stops the move early.

For visual review, compare each swing on a miss and a real hit, cancel the
charge by taking damage, and try the backstep facing both ways near a wall.
The smoke test also checks the exact animation keys and that interruption
clears pose offsets and prevents deferred swing cues.
