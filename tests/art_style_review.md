# Richard visual consistency pass

Reference points: original road forest layers (bg2, bg3), the castle stone
atlas, original TX village props, the castle torch scene and the title-menu
theme. New art uses nearest-neighbor and preserves the original player sprite
sheets. This pass does not move collision surfaces, change inputs, replace the
campaign, or rebalance bosses.

| Area | How it was brought closer to the original |
| --- | --- |
| Training yard | Original gate and props kept; warm sky and stone courses aligned to the castle atlas. |
| Black Pine | Five parallax layers kept; original road canopy used in the nearest layer, quieter colors and particles, earth, bridge and timber remain readable. |
| Sawmill | Original wood, masonry, props and animated torch; the three axe cuts still mark the real beam and the scroll route is unchanged. |
| Griffin Pass | Layered rocky horizon, atlas-textured ledges, original banners and woodland props; the approach and arena retain their layout. |
| Watchtower | Original castle masonry, arches and torch sprites. Two distinct foreground rocks mark the two existing safe places during the wyvern's fire phase. |
| Ending | Original menu illustration, font and button theme instead of a flat placeholder. |
| Actors | Same Richard, knight and warrior sheets. Wolf, forest spider and Queen colors/poses aligned with the legacy art. Griffin and wyvern have separately authored pixel pieces and per-phase poses. Telegraphs and hitboxes are still controlled by combat code. |

Run the asset test:

    godot --headless --path . --fixed-fps 60 --script res://tests/art_style_smoke.gd

This checks resource wiring, the animated torches, and distinct boss art. Its
marker is ART_STYLE_OK; it is not a screenshot comparison. Also run the
combat, sawmill, and both campaign smoke scenarios. For visual QA in the
editor, use F6 on the axe_yard, black_pine, sawmill, griffin_pass, and
watchtower scenes under tests, then check the ending through the campaign.
Check scenery in motion, legibility of enemies in the darker areas, and
cover during the wyvern's fire sweep.

## Graphical review

Ran the branch in a real Godot 4.2.2 rendering window in Linux (OpenGL
software rendering). Captured camera motion and boss poses as well as the
tower fire sweep, including the safe pocket behind the stones. Fixed atlas
seams in the masonry, the cropped wheel and the moving wing joints, then
rechecked the affected scenes. Windows performance and sound were not tested.
