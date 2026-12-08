extends "res://tests/case.gd"
## 30 Dias de Cerco: os controles de toque do celular
## (scripts/ui/touch_controls.gd). O overlay injeta eventos de input
## sintéticos (teclas W A S D, botões do mouse) e o jogo reage sem
## nenhuma mudança no resto do código.

const TouchControls := preload("res://scripts/ui/touch_controls.gd")


func _overlay() -> TouchControls:
	var tree := Engine.get_main_loop() as SceneTree
	var tc: TouchControls = TouchControls.new()
	tree.root.add_child(tc)
	return tc


func test_project_is_renamed() -> void:
	eq(ProjectSettings.get_setting("application/config/name"), "30 Dias de Cerco", "o nome do projeto é 30 Dias de Cerco")


func test_overlay_builds_five_buttons() -> void:
	var tc := _overlay()
	tc._layout()
	eq(tc._buttons.size(), 5, "cinco botões de ação")
	var names: Array = []
	for b in tc._buttons:
		names.append(String(b["name"]))
	for want in ["ATIRAR", "AGIR", "RECAR.", "GOLPE", "CORRER"]:
		check(names.has(want), "o botão %s existe" % want)
	tc.queue_free()


func test_stick_vector_is_clamped() -> void:
	var tc := _overlay()
	var v := tc._stick_vec(Vector2(100, 100), Vector2(400, 100), 105.0)
	near(v.x, 1.0, 0.001, "empurrado até a borda: x cheio")
	near(v.y, 0.0, 0.001, "sem componente vertical")
	var d := tc._stick_vec(Vector2(100, 100), Vector2(100, 100), 105.0)
	eq(d, Vector2.ZERO, "parado no centro")
	tc.queue_free()


func test_move_stick_maps_to_wasd_keys() -> void:
	var tc := _overlay()
	tc._move_vec = Vector2(0.0, -1.0)
	tc._apply_move()
	check(bool(tc._key_state.get(KEY_W, false)), "para cima é W")
	check(not bool(tc._key_state.get(KEY_S, false)), "para cima não é S")
	tc._move_vec = Vector2(1.0, 0.0)
	tc._apply_move()
	check(bool(tc._key_state.get(KEY_D, false)), "para a direita é D")
	check(not bool(tc._key_state.get(KEY_W, false)), "para a direita não é mais W")
	tc._move_vec = Vector2.ZERO
	tc._apply_move()
	check(tc._key_state.is_empty() or not bool(tc._key_state.get(KEY_W, false)), "parado solta as teclas")
	tc.queue_free()


func test_move_stick_edge_is_run() -> void:
	var tc := _overlay()
	tc._move_vec = Vector2(0.0, -1.0)
	tc._apply_move()
	check(bool(tc._key_state.get(KEY_X, false)), "empurrado até a borda é correr (X)")
	tc._move_vec = Vector2(0.0, -0.5)
	tc._apply_move()
	check(not bool(tc._key_state.get(KEY_X, false)), "a meio caminho não é correr")
	tc.queue_free()


func test_aim_stick_holds_right_mouse() -> void:
	var tc := _overlay()
	tc._aim_vec = Vector2(1.0, 0.0)
	tc._apply_aim()
	check(tc._mouse_right_held, "mirar segura o botão direito")
	tc._aim_vec = Vector2.ZERO
	tc._apply_aim()
	check(not tc._mouse_right_held, "soltar a mira solta o botão direito")
	tc.queue_free()


func test_release_all_clears_everything() -> void:
	var tc := _overlay()
	tc._move_vec = Vector2(0.0, -1.0)
	tc._apply_move()
	tc._aim_vec = Vector2(1.0, 0.0)
	tc._apply_aim()
	tc._release_all()
	check(not tc._mouse_right_held, "solta o botão direito")
	check(not bool(tc._key_state.get(KEY_W, false)), "solta o W")
	check(not bool(tc._key_state.get(KEY_X, false)), "solta o X")
	tc.queue_free()


func test_place_scenes_are_known() -> void:
	var tc := _overlay()
	for want in ["res://scripts/raid/raid_scene.gd", "res://scripts/prison/prison_game.gd", "res://scripts/town/town_game.gd", "res://scripts/drive/drive_scene.gd"]:
		check(want in tc.PLACE_SCRIPTS, "a cena %s é um lugar de jogo" % want)
	tc.queue_free()
