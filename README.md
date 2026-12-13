# Pan Zoom Skill Tree for Godot 4

**Micky** · Godot 4.3 · GDScript · [MIT](LICENSE) · [简体中文](README.zh-CN.md)

Build a branching upgrade map in one `Control`. Click Prism and try Quasar. The map tells you which other branch to open before those two paths meet.

![Twelve stars linked by directional arrows, with three active skills and three gold choices](docs/preview.png)

## Run the star map

1. Import [project.godot](project.godot) from a clone. For an existing project, install from AssetLib or copy [addons/pan_zoom_skill_tree](addons/pan_zoom_skill_tree/) into `addons/`. The download archive contains the add-on and license only.
2. Open [demo.tscn](addons/pan_zoom_skill_tree/demo.tscn) and press **F6**. All twelve stars, edges and status elements are drawn in code.
3. Click gold stars to collect energy. A check mark means active. Click a dim star to see every missing prerequisite. Scroll to zoom around the pointer, drag with the left or middle button to pan, press **F** to fit or **R** to restart.

Enabling **Pan Zoom Skill Tree** under **Project → Project Settings → Plugins** adds a **PanZoomSkillTree** node type and a shortcut under **Project → Tools**. The demo and [standalone script](addons/pan_zoom_skill_tree/skill_tree_graph.gd) also work with the plugin disabled.

## Connect a two-step upgrade

Attach this script to a full-rect `Control`. Click Sun, then Moon.

```gdscript
extends Control

const Graph := preload("res://addons/pan_zoom_skill_tree/skill_tree_graph.gd")
var tree := Graph.new()


func _ready() -> void:
	add_child(tree)
	tree.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var problem := tree.configure([
		{"id": "Sun", "pos": Vector2(-120, 0), "value": 1250},
		{"id": "Moon", "pos": Vector2(120, 0), "requires": ["Sun"]}
	])
	if problem != "":
		push_error(problem)
		return
	tree.skill_pressed.connect(_select)


func _select(id: String) -> void:
	if tree.unlock(id):
		print(id)
```

- Each entry needs a unique string `id` and a finite `Vector2` called `pos`. The origin is the center of the view. Optional fields are `requires` (array of IDs), `label` (string), `symbol` (integer) and `value` (number).
- `Graph.validate(rows)` checks the entire DAG in O(V + E) time with a topological sort. It returns an empty string on success. Unknown parents, duplicate edges, self-links and cycles produce an error string. A rejected `configure(rows)` preserves the current map. A successful one copies the data and clears progress.
- `skill_pressed` reports the chosen ID. Check your budget and `can_unlock(id)`, then call `unlock(id)`. Every parent must be active. A successful unlock emits `skill_unlocked` once. The demo uses values as rewards. The graph holds no wallet or save files.
- `graph_to_local` and `local_to_graph` convert positions. `zoom_at(point, steps)` takes a local cursor position. The zoom range is 0.25× to 3.5×. The BigNum display helper `Graph.format_number(1250000)` returns `1.3M`. It rounds to one decimal and uses K/M/B/T suffixes with standard floating-point precision.

## From a skill map to a playable incremental game

| Feature | Pan Zoom Skill Tree | [NodeForge · full Godot 4 source kit](https://lsk12345.itch.io/nodeforge-godot4-incremental-kit) |
| --- | --- | --- |
| Graph | 12 example nodes, one unlock each | 24 JSON upgrades, 103 ranks and 28 links |
| Progress | Click for energy and inspect prerequisites | Spend three currencies, inspect income and reforge for lasting bonuses |
| Play | Explore the map and reset | Crush crystals in 45-second rounds, combine lightning and gravity, challenge Omega |
| Files | Standalone control and F6 scene | Editable project, Web edition, four shaders and 16 sounds |
| License and price | Free under MIT | **$9.99** under a separate commercial game license |

[Play NodeForge in your browser on itch.io ↗](https://lsk12345.itch.io/nodeforge-godot4-incremental-kit) · [Compare all four kits](https://lsk12345.github.io/tools/godot-4-starter-kits.html)

### More Godot 4 projects from Micky

- [DeckForge](https://lsk12345.itch.io/deckforge-godot4-card-battler-kit) · Roguelike deckbuilding and relic triggers
- [ChronoSwarm](https://lsk12345.itch.io/chronoswarm-godot4-survivor-kit) · Timed waves and weapon evolutions
- [TacticsForge](https://lsk12345.itch.io/tacticsforge-godot4-tactical-grid-kit) · Turn-based pathfinding and knockback
