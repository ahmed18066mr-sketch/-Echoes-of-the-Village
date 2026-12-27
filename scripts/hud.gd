extends Control

signal fire_pressed
signal reload_pressed
signal aim_changed(value: bool)
signal sprint_changed(value: bool)
signal interact_pressed
signal joystick_changed(value: Vector2)
signal look_dragged(value: Vector2)
signal save_pressed
signal load_pressed

var health := 100
var ammo := 12
var reserve := 48
var objective := ""
var message_text := ""
var message_time := 0.0
var end_state := ""
var joystick_id := -1
var joystick_center := Vector2(125, 0)
var joystick_vector := Vector2.ZERO
var aim_active := false
var sprint_active := false
var touch_roles := {}
var button_rects := {}

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_STOP
    set_process(true)
    queue_redraw()

func _process(delta: float) -> void:
    message_time = maxf(0.0, message_time - delta)
    queue_redraw()

func _draw() -> void:
    var size := get_viewport_rect().size
    # top status panel
    draw_rect(Rect2(18, 16, 360, 92), Color(0.015, 0.02, 0.025, 0.72), true)
    draw_string(ThemeDB.fallback_font, Vector2(34, 43), "HEALTH", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.88,0.9,0.86))
    draw_rect(Rect2(34, 54, 230, 16), Color(0.18,0.12,0.12,0.95), true)
    draw_rect(Rect2(34, 54, 230.0 * float(health) / 100.0, 16), Color(0.65,0.17,0.13), true)
    draw_string(ThemeDB.fallback_font, Vector2(280, 68), "%d / 100" % health, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE)
    draw_string(ThemeDB.fallback_font, Vector2(34, 92), "AMMO  %02d / %02d" % [ammo, reserve], HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(0.95,0.85,0.62))
    draw_rect(Rect2(size.x * 0.5 - 220, 16, 440, 52), Color(0.015,0.02,0.025,0.66), true)
    draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.5 - 205, 48), objective, HORIZONTAL_ALIGNMENT_LEFT, 410, 15, Color(0.9,0.9,0.84))
    # compact checkpoint controls
    _draw_button("SAVE", Rect2(size.x - 238, 18, 94, 42), Color(0.16,0.25,0.20,0.78), 14)
    _draw_button("LOAD", Rect2(size.x - 136, 18, 94, 42), Color(0.18,0.21,0.27,0.78), 14)
    # crosshair
    var center := size * 0.5
    draw_line(center + Vector2(-8,0), center + Vector2(8,0), Color(0.92,0.92,0.86,0.8), 2)
    draw_line(center + Vector2(0,-8), center + Vector2(0,8), Color(0.92,0.92,0.86,0.8), 2)
    # left virtual stick
    var stick_center := Vector2(126, size.y - 128)
    draw_circle(stick_center, 74, Color(0.06,0.07,0.08,0.32))
    draw_arc(stick_center, 74, 0, TAU, 48, Color(0.8,0.82,0.82,0.48), 3)
    draw_circle(stick_center + joystick_vector * 46.0, 30, Color(0.72,0.75,0.76,0.35))
    # right buttons
    _draw_button("FIRE", Rect2(size.x - 158, size.y - 154, 126, 112), Color(0.55,0.12,0.10,0.72), 21)
    _draw_button("AIM", Rect2(size.x - 292, size.y - 144, 105, 78), Color(0.14,0.23,0.29,0.72), 17)
    _draw_button("RELOAD", Rect2(size.x - 168, size.y - 258, 112, 72), Color(0.22,0.24,0.25,0.75), 15)
    _draw_button("RUN", Rect2(size.x - 300, size.y - 252, 94, 70), Color(0.18,0.28,0.19,0.75), 16)
    _draw_button("USE", Rect2(size.x - 160, size.y - 365, 104, 66), Color(0.30,0.26,0.15,0.76), 16)
    if message_time > 0.0 and message_text != "":
        var w := minf(size.x - 40.0, 540.0)
        draw_rect(Rect2(size.x * 0.5 - w * 0.5, size.y - 80, w, 42), Color(0.01,0.015,0.02,0.82), true)
        draw_string(ThemeDB.fallback_font, Vector2(size.x * 0.5 - w * 0.5 + 14, size.y - 53), message_text, HORIZONTAL_ALIGNMENT_LEFT, w - 24, 17, Color.WHITE)
    if end_state != "":
        draw_rect(Rect2(Vector2.ZERO, size), Color(0.0,0.0,0.0,0.78), true)
        draw_string(ThemeDB.fallback_font, Vector2(size.x*0.5-180,size.y*0.5), end_state, HORIZONTAL_ALIGNMENT_CENTER, 360, 32, Color.WHITE)
        draw_string(ThemeDB.fallback_font, Vector2(size.x*0.5-150,size.y*0.5+48), "Close and restart to play again", HORIZONTAL_ALIGNMENT_CENTER, 300, 17, Color(0.8,0.8,0.8))

func _draw_button(label: String, rect: Rect2, color: Color, font_size: int) -> void:
    draw_rect(rect, color, true)
    draw_rect(rect, Color(0.9,0.9,0.9,0.42), false, 2.0)
    draw_string(ThemeDB.fallback_font, rect.position + Vector2(0, rect.size.y*0.5 + font_size*0.35), label, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, font_size, Color.WHITE)

func _gui_input(event: InputEvent) -> void:
    var size := get_viewport_rect().size
    if event is InputEventScreenTouch:
        if event.pressed:
            var p := event.position
            if _hit(p, Rect2(size.x - 238, 18, 94, 42)):
                save_pressed.emit()
                touch_roles[event.index] = "save"
            elif _hit(p, Rect2(size.x - 136, 18, 94, 42)):
                load_pressed.emit()
                touch_roles[event.index] = "load"
            elif p.x < size.x * 0.38 and p.y > size.y * 0.48:
                joystick_id = event.index
                _update_stick(p, size)
                touch_roles[event.index] = "stick"
            elif _hit(p, Rect2(size.x - 158, size.y - 154, 126, 112)):
                fire_pressed.emit()
                touch_roles[event.index] = "fire"
            elif _hit(p, Rect2(size.x - 292, size.y - 144, 105, 78)):
                aim_active = not aim_active
                aim_changed.emit(aim_active)
                touch_roles[event.index] = "aim"
            elif _hit(p, Rect2(size.x - 168, size.y - 258, 112, 72)):
                reload_pressed.emit()
                touch_roles[event.index] = "reload"
            elif _hit(p, Rect2(size.x - 300, size.y - 252, 94, 70)):
                sprint_active = true
                sprint_changed.emit(true)
                touch_roles[event.index] = "run"
            elif _hit(p, Rect2(size.x - 160, size.y - 365, 104, 66)):
                interact_pressed.emit()
                touch_roles[event.index] = "use"
            elif p.x > size.x * 0.42:
                touch_roles[event.index] = "look"
        else:
            var role: String = touch_roles.get(event.index, "")
            if role == "stick":
                joystick_id = -1
                joystick_vector = Vector2.ZERO
                joystick_changed.emit(Vector2.ZERO)
            elif role == "run":
                sprint_active = false
                sprint_changed.emit(false)
            touch_roles.erase(event.index)
    elif event is InputEventScreenDrag:
        var role: String = touch_roles.get(event.index, "")
        if role == "stick":
            _update_stick(event.position, size)
        elif role == "look":
            look_dragged.emit(event.relative)
    elif event is InputEventKey and event.pressed and not event.echo:
        if event.keycode == KEY_F5:
            save_pressed.emit()
        elif event.keycode == KEY_F9:
            load_pressed.emit()
    elif event is InputEventMouseButton and event.pressed:
        if event.button_index == MOUSE_BUTTON_LEFT:
            fire_pressed.emit()
        elif event.button_index == MOUSE_BUTTON_RIGHT:
            aim_active = true
            aim_changed.emit(true)
    elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
        look_dragged.emit(event.relative)

func _hit(point: Vector2, rect: Rect2) -> bool:
    return rect.has_point(point)

func _update_stick(point: Vector2, size: Vector2) -> void:
    var center := Vector2(126, size.y - 128)
    joystick_vector = ((point - center) / 74.0).limit_length(1.0)
    joystick_changed.emit(Vector2(joystick_vector.x, -joystick_vector.y))

func update_status(h: int, a: int, r: int, obj: String) -> void:
    health = h
    ammo = a
    reserve = r
    objective = obj
    queue_redraw()

func update_health(value: int) -> void:
    health = value
    queue_redraw()

func update_ammo(current: int, stock: int) -> void:
    ammo = current
    reserve = stock
    queue_redraw()

func update_objective(value: String) -> void:
    objective = value
    queue_redraw()

func show_message(value: String) -> void:
    message_text = value
    message_time = 2.8
    queue_redraw()

func show_game_over() -> void:
    end_state = "MISSION FAILED"
    queue_redraw()

func show_end_screen() -> void:
    end_state = "CHAPTER COMPLETE"
    queue_redraw()
