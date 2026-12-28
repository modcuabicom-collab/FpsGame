extends Camera3D

func _ready():
    overview()
    Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func overview():
    position = Vector3(0, 83, 7)
    rotation_degrees = Vector3(-86,0,0)

func _unhandled_input(e):
    if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
        rotation.y -= e.relative.x * 0.003
        rotation.x = clampf(rotation.x - e.relative.y * 0.003,-1.57,1.57)
    if e is InputEventMouseButton:
        Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
    if e is InputEventKey and e.pressed:
        match e.keycode:
            KEY_ESCAPE: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
            KEY_1: overview()
            KEY_2:
                position = Vector3(2,2,44)
                look_at(Vector3(19,2,25))
            KEY_3:
                position = Vector3(-12,1.75,0)
                look_at(Vector3(0,1,0))
            KEY_4:
                position = Vector3(-8,1,40)
                look_at(Vector3(-24,0,31))

func _process(delta):
    var vec := Vector3.ZERO
    for key in [KEY_W,KEY_A,KEY_S,KEY_D,KEY_Q,KEY_E]:
        if Input.is_key_pressed(key):
            vec += {KEY_W:Vector3.FORWARD,KEY_S:Vector3.BACK,KEY_A:Vector3.LEFT,KEY_D:Vector3.RIGHT,KEY_Q:Vector3.DOWN,KEY_E:Vector3.UP}[key]
    position += basis * vec.normalized() * delta * (26 if Input.is_key_pressed(KEY_SHIFT) else 8)
