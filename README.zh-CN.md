# Godot 4 可平移缩放的技能树

**Micky** · Godot 4.3 · GDScript · [MIT 许可](LICENSE) · [English](README.md)

用一个 `Control` 绘制可交互的升级路线。试着先点亮 Prism，再点 Quasar，界面会提示汇合处还缺哪项前置技能。

![12 节点星图，箭头指向后续技能，三颗星已点亮，另有三颗金色星可选](docs/preview.png)

## 运行星图

1. 克隆仓库后导入 [project.godot](project.godot)。已有工程可以从 AssetLib 安装，或将 [pan_zoom_skill_tree](addons/pan_zoom_skill_tree/) 目录复制到工程的 `addons/` 下。下载归档仅包含插件与许可证。
2. 打开 [demo.tscn](addons/pan_zoom_skill_tree/demo.tscn)，按 **F6**。12 个节点、连线和状态栏均由代码绘制。
3. 点击金色星收集能量。带勾的星代表已解锁，点击暗星可查看缺失的前置技能。滚轮以光标为中心平滑缩放，按住左键或中键拖拽平移。**F** 适配视图，**R** 重开演示。

在「项目 → 项目设置 → 插件」启用 **Pan Zoom Skill Tree**，即可添加 **PanZoomSkillTree** 节点，也可以从「项目 → 工具」打开演示。直接运行演示和使用[独立脚本](addons/pan_zoom_skill_tree/skill_tree_graph.gd)均无需启用插件。

## 接入两个节点

把以下脚本挂到铺满窗口的 `Control`，运行后依次点击 Sun 和 Moon。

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

- 每个节点需要唯一字符串 `id` 与有限的 `Vector2` 坐标 `pos`，视图中心为原点。可选字段有前置编号数组 `requires`、字符串 `label`、整数图案编号 `symbol` 和数值 `value`。
- `Graph.validate(rows)` 以 O(V + E) 的拓扑排序校验整张有向无环图。成功时返回空字符串，前置缺失、重复连线、自环和环路都会返回错误信息。`configure(rows)` 校验失败时保留原图，成功时复制数据并清空进度。
- 收到 `skill_pressed` 后，先检查预算和 `can_unlock(id)`，再调用 `unlock(id)`。所有前置都已解锁时才会成功，并触发一次 `skill_unlocked`。示例将数值作为奖励，货币扣除与存档由接入方管理。
- `graph_to_local` 和 `local_to_graph` 负责坐标换算。`zoom_at(point, steps)` 使用控件局部坐标，缩放范围为 0.25 至 3.5 倍。BigNum 显示函数 `Graph.format_number(1250000)` 返回 `1.3M`，使用标准浮点精度、K/M/B/T 后缀，最多保留一位小数。

## 从技能图到可玩的增量游戏

| 功能 | Pan Zoom Skill Tree | [NodeForge · 完整 Godot 4 源码模板](https://lsk12345.itch.io/nodeforge-godot4-incremental-kit) |
| --- | --- | --- |
| 技能图 | 12 个示例节点，各解锁一次 | JSON 配置 24 项升级、103 个等级、28 条连线 |
| 成长系统 | 点击获得能量，查询前置 | 三种货币、收益检查器、重铸与永久加成 |
| 玩法 | 探索星图并重置 | 45 秒一轮的晶体采集、闪电与引力联动、Omega 首领战 |
| 交付 | 独立控件和 F6 演示场景 | 可编辑工程、网页版、4 个着色器和 16 个音效 |
| 授权与价格 | MIT 免费开源 | **$9.99**，单独授权，可用于商业游戏 |

[在 itch.io 浏览器试玩 NodeForge ↗](https://lsk12345.itch.io/nodeforge-godot4-incremental-kit) · [对比四套模板](https://lsk12345.github.io/tools/godot-4-starter-kits.html)

### Micky 的其他 Godot 4 工程

- [DeckForge](https://lsk12345.itch.io/deckforge-godot4-card-battler-kit) · 卡组构筑与遗物触发
- [ChronoSwarm](https://lsk12345.itch.io/chronoswarm-godot4-survivor-kit) · 限时生存与武器进化
- [TacticsForge](https://lsk12345.itch.io/tacticsforge-godot4-tactical-grid-kit) · 回合制寻路与击退
