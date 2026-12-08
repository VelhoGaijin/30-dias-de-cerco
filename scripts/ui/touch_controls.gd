## Controles de toque para celular (30 Dias de Cerco).
##
## Um joystick virtual à esquerda para andar, um joystick virtual à direita
## para mirar, e botões na tela para atirar, agir, recarregar, golpear e
## correr. O overlay só aparece em aparelhos com tela de toque (ou com o
## argumento `--touch`, para testar no computador) e só enquanto uma cena
## de jogo (raid, prisão, cidade ou direção) está na árvore.
##
## Como funciona: o jogo lê o teclado e o mouse diretamente
## (`Input.is_key_pressed`, `Input.is_mouse_button_pressed`, e os `_input`
## das cenas), sem "ações" de input. Em vez de mexer em todo esse código,
## o overlay injeta eventos de input sintéticos com
## `Input.parse_input_event` — os mesmos eventos que um teclado e um mouse
## de verdade produziriam — e o jogo reage sem nenhuma mudança. Isso foi
## verificado com o Godot 4.7: um `InputEventKey` injetado chega aos
## `_input` das cenas e faz `Input.is_key_pressed` devolver `true` no
## quadro seguinte (e o mesmo vale para o botão do mouse).
##
## Para que os toques crus não vazem para a mira do mouse, o projeto usa
## `input_devices/pointing/emulate_mouse_from_touch=false` (project.godot):
## os únicos eventos de mouse que o jogo vê são os sintéticos deste arquivo.
## Os toques fora das zonas do overlay passam direto para a interface
## (menus, botões da HUD), que responde ao toque por conta própria.
extends Control

## As cenas de jogo em que os controles valem (filhas diretas do main).
const PLACE_SCRIPTS := [
	"res://scripts/raid/raid_scene.gd",
	"res://scripts/prison/prison_game.gd",
	"res://scripts/town/town_game.gd",
	"res://scripts/drive/drive_scene.gd",
]
## Quanto o joystick precisa sair do centro para andar (0 a 1) e a partir
## de quanto empurrar até a borda é correr.
const MOVE_DEADZONE := 0.35
const MOVE_RUN := 0.92
## Quanto o joystick de mira precisa sair do centro para mirar.
const AIM_DEADZONE := 0.25
## A que distância do centro da tela o ponteiro virtual fica quando a
## mira está empurrada até o fim.
const AIM_REACH := 320.0

var _touch_capable := false
var _place_check_t := 0.0
## Teclas sintéticas pressionadas agora (Key -> true).
var _key_state := {}
## Botões do mouse sintéticos pressionados agora.
var _mouse_left_held := false
var _mouse_right_held := false
## Toques segurando cada joystick (índice do toque, -1: nenhum).
var _move_touch := -1
var _move_origin := Vector2.ZERO
var _move_vec := Vector2.ZERO
var _aim_touch := -1
var _aim_origin := Vector2.ZERO
var _aim_vec := Vector2.ZERO
## Teclas de toque (E/R/F) esperando a soltura no próximo quadro.
var _pending_release: Array = []
## Botões de ação (nome -> {pos, r, key, hold}).
var _buttons: Array = []
var _button_touch := {}  # índice do toque -> nome do botão
var _font: Font = null


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_font = ThemeDB.fallback_font
	_touch_capable = DisplayServer.is_touchscreen_available() or "--touch" in OS.get_cmdline_user_args() or OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")
	visible = false
	_layout()
	resized.connect(_layout)
	set_process(true)


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		_release_all()


## As posições e os tamanhos, conforme o tamanho da janela.
func _layout() -> void:
	var vp := get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	var s: float = clampf(minf(vp.x / 1280.0, vp.y / 800.0), 0.6, 2.0)
	_move_origin = Vector2(0.12 * vp.x, 0.82 * vp.y)
	_aim_origin = Vector2(0.76 * vp.x, 0.82 * vp.y)
	_buttons = [
		{"name": "ATIRAR", "pos": Vector2(0.95 * vp.x, 0.62 * vp.y), "r": 60.0 * s, "key": KEY_NONE, "hold": "fire"},
		{"name": "AGIR", "pos": Vector2(0.95 * vp.x, 0.82 * vp.y), "r": 40.0 * s, "key": KEY_E, "hold": ""},
		{"name": "RECAR.", "pos": Vector2(0.87 * vp.x, 0.56 * vp.y), "r": 36.0 * s, "key": KEY_R, "hold": ""},
		{"name": "GOLPE", "pos": Vector2(0.87 * vp.x, 0.74 * vp.y), "r": 38.0 * s, "key": KEY_F, "hold": ""},
		{"name": "CORRER", "pos": Vector2(0.64 * vp.x, 0.88 * vp.y), "r": 40.0 * s, "key": KEY_X, "hold": "run"},
	]
	queue_redraw()


func _process(dt: float) -> void:
	_place_check_t -= dt
	if _place_check_t <= 0.0:
		_place_check_t = 0.25
		var show := _touch_capable and _place_active() and not _menu_open() and DisplayServer.get_name() != "headless"
		if show != visible:
			visible = show
			if not visible:
				_release_all()
			queue_redraw()
	if not _pending_release.is_empty():
		for code in _pending_release:
			_send_key(code, false)
		_pending_release.clear()
	if visible:
		queue_redraw()


## Há uma cena de jogo (raid, prisão, cidade ou direção) entre as filhas
## da cena atual.
func _place_active() -> bool:
	var root: Node = get_tree().current_scene
	if root == null:
		return false
	for child in root.get_children():
		var sc: Script = child.get_script() as Script
		if sc != null and String(sc.resource_path) in PLACE_SCRIPTS:
			return true
	return false


## O menu de pausa (ou a tela de título) está aberto: os controles não
## valem enquanto ele está na frente.
func _menu_open() -> bool:
	var root: Node = get_tree().current_scene
	if root == null:
		return false
	var shell = root.get("shell")
	if shell != null and is_instance_valid(shell) and shell.has_method("is_open"):
		return bool(shell.is_open())
	return false


func _input(ev: InputEvent) -> void:
	if not visible:
		return
	if ev is InputEventScreenTouch:
		var t := ev as InputEventScreenTouch
		if t.pressed:
			_touch_down(t.index, t.position)
		else:
			_touch_up(t.index, t.position)
	elif ev is InputEventScreenDrag:
		var d := ev as InputEventScreenDrag
		_touch_drag(d.index, d.position)


func _touch_down(index: int, pos: Vector2) -> void:
	for b in _buttons:
		if pos.distance_to(b["pos"]) <= float(b["r"]):
			_button_touch[index] = String(b["name"])
			_press_button(b)
			get_viewport().set_input_as_handled()
			return
	var vp := get_viewport_rect().size
	if _move_touch < 0 and pos.x < 0.45 * vp.x and pos.y > 0.55 * vp.y:
		_move_touch = index
		_move_origin = pos
		_move_vec = Vector2.ZERO
		get_viewport().set_input_as_handled()
		return
	if _aim_touch < 0 and pos.x > 0.55 * vp.x and pos.y > 0.55 * vp.y:
		_aim_touch = index
		_aim_origin = pos
		_aim_vec = Vector2.ZERO
		get_viewport().set_input_as_handled()
		return


func _touch_drag(index: int, pos: Vector2) -> void:
	if index == _move_touch:
		_move_vec = _stick_vec(_move_origin, pos, 105.0)
		_apply_move()
		get_viewport().set_input_as_handled()
	elif index == _aim_touch:
		_aim_vec = _stick_vec(_aim_origin, pos, 95.0)
		_apply_aim()
		get_viewport().set_input_as_handled()


func _touch_up(index: int, _pos: Vector2) -> void:
	if _button_touch.has(index):
		var b: Dictionary = _button_for(String(_button_touch[index]))
		_button_touch.erase(index)
		if not b.is_empty():
			_release_button(b)
		get_viewport().set_input_as_handled()
		return
	if index == _move_touch:
		_move_touch = -1
		_move_vec = Vector2.ZERO
		_apply_move()
		get_viewport().set_input_as_handled()
	elif index == _aim_touch:
		_aim_touch = -1
		_aim_vec = Vector2.ZERO
		_apply_aim()
		get_viewport().set_input_as_handled()


## O vetor do joystick (0 a 1 em cada eixo), a partir da origem e da
## posição do dedo.
func _stick_vec(origin: Vector2, pos: Vector2, radius: float) -> Vector2:
	var v := (pos - origin) / radius
	if v.length() > 1.0:
		v = v.normalized()
	return v


func _button_for(button_name: String) -> Dictionary:
	for b in _buttons:
		if String(b["name"]) == button_name:
			return b
	return {}


## O joystick de andar vira teclas W A S D (e X para correr na borda).
func _apply_move() -> void:
	var want := {}
	if _move_vec.y < -MOVE_DEADZONE:
		want[KEY_W] = true
	elif _move_vec.y > MOVE_DEADZONE:
		want[KEY_S] = true
	if _move_vec.x < -MOVE_DEADZONE:
		want[KEY_A] = true
	elif _move_vec.x > MOVE_DEADZONE:
		want[KEY_D] = true
	if _move_vec.length() > MOVE_RUN:
		want[KEY_X] = true
	for code in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_X]:
		_send_key(code, want.has(code))


## O joystick de mira move o ponteiro virtual e segura o botão direito
## (mirar) enquanto está empurrado.
func _apply_aim() -> void:
	if _aim_vec.length() > AIM_DEADZONE:
		var center := get_viewport_rect().size * 0.5
		var target := center + _aim_vec.normalized() * AIM_REACH * minf(_aim_vec.length(), 1.0)
		_send_mouse_motion(target)
		_send_mouse_button(MOUSE_BUTTON_RIGHT, true, target)
	else:
		_send_mouse_button(MOUSE_BUTTON_RIGHT, false, get_viewport().get_mouse_position())


func _press_button(b: Dictionary) -> void:
	match String(b["hold"]):
		"fire":
			_send_mouse_button(MOUSE_BUTTON_LEFT, true, get_viewport().get_mouse_position())
		"run":
			_send_key(KEY_X, true)
		_:
			var code: Key = b["key"]
			if code != KEY_NONE:
				_send_key(code, true)
				_pending_release.append(code)


func _release_button(b: Dictionary) -> void:
	match String(b["hold"]):
		"fire":
			_send_mouse_button(MOUSE_BUTTON_LEFT, false, get_viewport().get_mouse_position())
		"run":
			_send_key(KEY_X, false)


## Solta tudo o que este overlay segurou (ao esconder ou perder o foco).
func _release_all() -> void:
	for code in _key_state.keys():
		_send_key(code, false)
	_key_state.clear()
	_pending_release.clear()
	if _mouse_left_held:
		_send_mouse_button(MOUSE_BUTTON_LEFT, false, get_viewport().get_mouse_position())
	if _mouse_right_held:
		_send_mouse_button(MOUSE_BUTTON_RIGHT, false, get_viewport().get_mouse_position())
	_move_touch = -1
	_aim_touch = -1
	_move_vec = Vector2.ZERO
	_aim_vec = Vector2.ZERO
	_button_touch.clear()


## Injeta uma tecla (só envia quando o estado muda).
func _send_key(code: Key, pressed: bool) -> void:
	if bool(_key_state.get(code, false)) == pressed:
		return
	_key_state[code] = pressed
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	ev.echo = false
	Input.parse_input_event(ev)


## Injeta um botão do mouse (só envia quando o estado muda).
func _send_mouse_button(button: MouseButton, pressed: bool, pos: Vector2) -> void:
	if button == MOUSE_BUTTON_LEFT and _mouse_left_held == pressed:
		return
	if button == MOUSE_BUTTON_RIGHT and _mouse_right_held == pressed:
		return
	if button == MOUSE_BUTTON_LEFT:
		_mouse_left_held = pressed
	else:
		_mouse_right_held = pressed
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = pressed
	ev.position = pos
	Input.parse_input_event(ev)


## Injeta um movimento do ponteiro (a mira virtual).
func _send_mouse_motion(pos: Vector2) -> void:
	var ev := InputEventMouseMotion.new()
	ev.position = pos
	Input.parse_input_event(ev)


func _draw() -> void:
	if not visible or _font == null:
		return
	_draw_stick(_move_origin, _move_vec, 105.0)
	_draw_stick(_aim_origin, _aim_vec, 95.0)
	for b in _buttons:
		var pos: Vector2 = b["pos"]
		var r: float = b["r"]
		var active := false
		for index in _button_touch:
			if String(_button_touch[index]) == String(b["name"]):
				active = true
		var fill := Color(0.9, 0.75, 0.3, 0.30 if active else 0.16)
		var edge := Color(0.9, 0.75, 0.3, 0.85 if active else 0.5)
		draw_circle(pos, r, fill)
		draw_arc(pos, r, 0.0, TAU, 48, edge, 3.0, true)
		var label: String = b["name"]
		var ts := 26.0 if label == "ATIRAR" else 20.0
		var tw := _font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, ts).x
		draw_string(_font, pos + Vector2(-tw * 0.5, ts * 0.35), label, HORIZONTAL_ALIGNMENT_LEFT, -1.0, ts, Color(1, 1, 1, 0.95))


func _draw_stick(origin: Vector2, vec: Vector2, radius: float) -> void:
	var base := Color(1, 1, 1, 0.10)
	var edge := Color(1, 1, 1, 0.35)
	draw_circle(origin, radius, base)
	draw_arc(origin, radius, 0.0, TAU, 48, edge, 3.0, true)
	var knob := origin + vec * radius * 0.55
	draw_circle(knob, radius * 0.42, Color(1, 1, 1, 0.25))
	draw_arc(knob, radius * 0.42, 0.0, TAU, 32, Color(1, 1, 1, 0.6), 2.0, true)
