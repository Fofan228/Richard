# Progression iteration

In Godot 4.2.2, run `tests/sawmill_smoke.tscn` with F6 or run
`godot --headless --path . --fixed-fps 60 tests/sawmill_smoke.tscn`.
The progress checks are part of the sawmill route and use a separate test save.
Expected marker: `SAWMILL_SMOKE_OK`.

For manual play start from the main menu (F5). Defeat two enemies of the same kind
and check their separate rewards in **K**. The first level-up is at 100 total XP;
levels 2, 3 and 4 award one attribute point each, with skill points only at 2 and
4. Strength adds sword damage, Agility reduces the attack cooldown, and Vitality
increases maximum health. Save and reload, then check the panel and health.
The current Circular Strike requirements (scroll, Strength 2, Agility 2, one
unspent skill point) are unchanged except that skill points now come from levels.
These numbers are initial balance values, not the final perk tree.
