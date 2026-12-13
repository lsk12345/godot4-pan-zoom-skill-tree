@tool
extends EditorPlugin

const MENU := "Micky · Open Skill Tree Demo"
const GRAPH := preload("res://addons/pan_zoom_skill_tree/skill_tree_graph.gd")


func _enter_tree() -> void:
	var icon := EditorInterface.get_base_control().get_theme_icon("GraphEdit", "EditorIcons")
	add_custom_type("PanZoomSkillTree", "Control", GRAPH, icon)
	add_tool_menu_item(MENU, _open_demo)


func _exit_tree() -> void:
	remove_tool_menu_item(MENU)
	remove_custom_type("PanZoomSkillTree")


func _open_demo() -> void:
	EditorInterface.open_scene_from_path("res://addons/pan_zoom_skill_tree/demo.tscn")
