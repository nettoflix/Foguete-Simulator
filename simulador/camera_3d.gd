extends Camera3D

@export var foguete: Node3D          # vazio por enquanto

const VISOES := ["Horizontal", "Vertical", "Isométrica", "Foguete", "Livre"]
const CENTRO_PADRAO := Vector3(0, 5, 0)
const VELOCIDADE := 15.0             # m/s no modo livre

var modo := ""
var texto_zoom := Label.new()
var barra_zoom := HSlider.new()
var centro := CENTRO_PADRAO          # ponto para onde a câmera olha
var distancia := 20.0                # metros até esse ponto
var giro := 0.0                      # para os lados (radianos)
var inclinacao := 0.0                # para cima e para baixo (radianos)

func _ready():
	criar_botoes()
	escolher("Isométrica")

func criar_botoes():
	var tela := CanvasLayer.new()
	add_child(tela)
	var coluna := VBoxContainer.new()    # fica preso no canto inferior direito
	coluna.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	coluna.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	coluna.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tela.add_child(coluna)
	var linha_zoom := HBoxContainer.new()
	coluna.add_child(linha_zoom)
	var linha_botoes := HBoxContainer.new()
	coluna.add_child(linha_botoes)
	var grupo := ButtonGroup.new()   # só um botão aceso por vez
	for nome in VISOES:
		var botao := Button.new()
		botao.text = nome
		botao.toggle_mode = true
		botao.button_group = grupo
		botao.button_pressed = nome == "Isométrica"
		botao.focus_mode = Control.FOCUS_NONE
		botao.pressed.connect(escolher.bind(nome))
		linha_botoes.add_child(botao)
	barra_zoom.min_value = 5.0
	barra_zoom.max_value = 300.0
	barra_zoom.exp_edit = true       # mais precisão de perto
	barra_zoom.scrollable = false
	barra_zoom.focus_mode = Control.FOCUS_NONE
	barra_zoom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra_zoom.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	barra_zoom.value_changed.connect(mudar_zoom)
	texto_zoom.custom_minimum_size.x = 130
	linha_zoom.add_child(texto_zoom)
	linha_zoom.add_child(barra_zoom)

func mudar_zoom(metros: float):
	distancia = clampf(metros, 5.0, 300.0)
	barra_zoom.set_value_no_signal(distancia)
	texto_zoom.text = "Distância: %d m" % roundi(distancia)

func escolher(nome: String):
	modo = nome
	texto_zoom.visible = modo != "Livre"
	barra_zoom.visible = modo != "Livre"
	if modo == "Livre":
		return                       # continua de onde estava
	centro = CENTRO_PADRAO
	mudar_zoom(20.0)
	match modo:
		"Horizontal":
			giro = 0.0
			inclinacao = 0.0
		"Vertical":
			giro = 0.0
			inclinacao = -PI / 2
		"Isométrica":
			giro = PI / 4
			inclinacao = deg_to_rad(-35)

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		var direito: bool = event.button_mask & MOUSE_BUTTON_MASK_RIGHT
		var esquerdo: bool = event.button_mask & MOUSE_BUTTON_MASK_LEFT
		if modo == "Livre" or modo == "Foguete":
			if direito:
				girar(event.relative)
			elif esquerdo and modo == "Livre":
				position += basis * Vector3(-event.relative.x, event.relative.y, 0) * 0.03
		elif direito or esquerdo:
			arrastar_plano(event.relative)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			rodar_roda(-1)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			rodar_roda(1)

func arrastar_plano(arrasto: Vector2):
	# quantos metros vale 1 pixel nessa distância
	var altura_tela := get_viewport().get_visible_rect().size.y
	var escala := 2.0 * distancia * tan(deg_to_rad(fov) / 2.0) / altura_tela
	var cima := basis.y
	if modo == "Isométrica":         # anda rente ao chão, sem subir nem descer
		cima.y = 0.0
		cima /= cima.length_squared()
	centro += (cima * arrasto.y - basis.x * arrasto.x) * escala
	centro.y = maxf(centro.y, 0.5)   # não entra embaixo do chão

func girar(arrasto: Vector2):
	if modo != "Livre" and modo != "Foguete":
		return                       # visões prontas ficam travadas
	var limite := PI / 2 if modo == "Livre" else 0.0
	giro -= arrasto.x * 0.005
	inclinacao = clampf(inclinacao - arrasto.y * 0.005, -PI / 2, limite)

func rodar_roda(sentido: int):
	if modo == "Livre":
		position += basis.z * sentido * 2.0
	else:
		mudar_zoom(distancia * (1.1 if sentido > 0 else 0.9))

func _process(delta):
	rotation = Vector3(inclinacao, giro, 0)
	if modo == "Livre":
		position += basis * ler_teclas() * VELOCIDADE * delta
		position.y = maxf(position.y, 0.5)
		return
	if modo == "Foguete" and foguete:
		centro = foguete.global_position + Vector3(0, 3, 0)
	position = centro + basis.z * distancia

func ler_teclas() -> Vector3:
	var d := Vector3.ZERO
	if Input.is_physical_key_pressed(KEY_W): d.z -= 1
	if Input.is_physical_key_pressed(KEY_S): d.z += 1
	if Input.is_physical_key_pressed(KEY_A): d.x -= 1
	if Input.is_physical_key_pressed(KEY_D): d.x += 1
	if Input.is_physical_key_pressed(KEY_E): d.y += 1
	if Input.is_physical_key_pressed(KEY_Q): d.y -= 1
	return d.normalized()
