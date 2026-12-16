extends CanvasLayer

@onready var painel = $"../painel"   # de onde vêm o foguete e os comandos

const JANELA := 30.0                 # segundos mostrados no gráfico
const PASSOS := 3                    # guarda 1 ponto a cada 3 passos da física (20 por segundo)
const LARGURA := 290
const LATITUDE_ALVO := -2.373        # graus: troque pelo lugar do seu pouso
const LONGITUDE_ALVO := -44.396      # graus

# nome: [texto, unidade, casas decimais, menor altura da escala]
const VARIAVEIS := {
	"altura": ["Altura", "m", 1, 2.0],
	"leste": ["Posição leste", "m", 1, 2.0],
	"norte": ["Posição norte", "m", 1, 2.0],
	"latitude": ["Latitude", "°", 6, 0.00002],
	"longitude": ["Longitude", "°", 6, 0.00002],
	"v_vertical": ["Velocidade vertical", "m/s", 1, 2.0],
	"v_leste": ["Velocidade leste", "m/s", 1, 2.0],
	"v_norte": ["Velocidade norte", "m/s", 1, 2.0],
	"v_total": ["Velocidade total", "m/s", 1, 2.0],
	"a_vertical": ["Aceleração vertical", "m/s²", 1, 2.0],
	"a_leste": ["Aceleração leste", "m/s²", 1, 2.0],
	"a_norte": ["Aceleração norte", "m/s²", 1, 2.0],
	"arfagem": ["Arfagem", "°", 1, 2.0],
	"guinada": ["Guinada", "°", 1, 2.0],
	"rolamento": ["Rolamento", "°", 1, 2.0],
	"w_arfagem": ["Giro em arfagem", "°/s", 1, 2.0],
	"w_guinada": ["Giro em guinada", "°/s", 1, 2.0],
	"w_rolamento": ["Giro em rolamento", "°/s", 1, 2.0],
	"combustivel": ["Combustível", "%", 1, 2.0],
	"potencia": ["Motor: potência", "%", 0, 2.0],
	"motor_1": ["Motor: ângulo 1", "°", 1, 2.0],
	"motor_2": ["Motor: ângulo 2", "°", 1, 2.0],
	"barbatana_1": ["Barbatanas: 1", "°", 1, 2.0],
	"barbatana_2": ["Barbatanas: 2", "°", 1, 2.0],
	"rcs": ["Giro (RCS)", "", 0, 2.0],
	"pernas": ["Pernas recolhidas", "%", 0, 2.0],
}
const ABERTOS_NO_INICIO := ["altura", "v_vertical", "a_vertical", "combustivel"]

var graficos := {}
var rolagem := ScrollContainer.new()
var lista: PopupMenu
var pausado := false
var contador := 0
var pos_antes := Vector3.ZERO
var vel_antes := Vector3.ZERO
var giro_antes := Quaternion.IDENTITY
var leituras := 0                    # as 2 primeiras não têm velocidade nem aceleração

func _ready():
	var coluna := VBoxContainer.new()
	coluna.position = Vector2(16, 16)
	add_child(coluna)
	var barra := HBoxContainer.new()
	coluna.add_child(barra)
	var abrir := criar_botao(barra, "Gráficos")
	abrir.toggle_mode = true
	abrir.button_pressed = true
	var escolher := MenuButton.new()
	escolher.text = "Escolher"
	escolher.flat = false
	barra.add_child(escolher)
	var pausar := criar_botao(barra, "Pausar")
	pausar.toggle_mode = true
	pausar.toggled.connect(func(ligado): pausado = ligado)
	var limpar := criar_botao(barra, "Limpar")
	limpar.pressed.connect(limpar_tudo)
	abrir.toggled.connect(func(ligado):
		for item in [rolagem, escolher, pausar, limpar]:
			item.visible = ligado)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	coluna.add_child(rolagem)
	var pilha := VBoxContainer.new()
	rolagem.add_child(pilha)
	lista = escolher.get_popup()
	lista.hide_on_checkable_item_selection = false
	lista.index_pressed.connect(trocar)
	for nome in VARIAVEIS:
		var grafico := Grafico.new(VARIAVEIS[nome], int(JANELA * 60.0 / PASSOS))
		grafico.custom_minimum_size = Vector2(LARGURA, 72)
		grafico.visible = nome in ABERTOS_NO_INICIO
		pilha.add_child(grafico)
		graficos[nome] = grafico
		lista.add_check_item(VARIAVEIS[nome][0])
		lista.set_item_checked(lista.item_count - 1, grafico.visible)
	get_viewport().size_changed.connect(ajustar_tamanho)
	ajustar_tamanho()

func criar_botao(barra: Control, texto: String) -> Button:
	var botao := Button.new()
	botao.text = texto
	botao.focus_mode = Control.FOCUS_NONE
	barra.add_child(botao)
	return botao

func trocar(indice: int):
	var grafico: Control = graficos.values()[indice]
	grafico.visible = not grafico.visible
	lista.set_item_checked(indice, grafico.visible)
	ajustar_tamanho()

func ajustar_tamanho():
	# cresce com a quantidade de gráficos; se não couber na tela, aparece a rolagem
	var abertos := graficos.values().filter(func(g): return g.visible).size()
	var cabe := get_viewport().get_visible_rect().size.y - 70.0
	rolagem.custom_minimum_size = Vector2(LARGURA + 12, minf(abertos * 76.0, cabe))
	rolagem.size.y = 0

func limpar_tudo():
	for grafico in graficos.values():
		grafico.limpar()
	leituras = 0

func _physics_process(delta):
	contador += 1
	if painel.foguete == null or contador % PASSOS != 0:
		return
	medir(delta * PASSOS)

func medir(dt: float):
	var foguete: Node3D = painel.foguete
	var pos := foguete.global_position
	var base := foguete.global_basis.orthonormalized()
	var giro := base.get_rotation_quaternion()
	var vel := (pos - pos_antes) / dt if leituras >= 1 else Vector3.ZERO
	var acel := (vel - vel_antes) / dt if leituras >= 2 else Vector3.ZERO
	var w := Vector3.ZERO            # velocidade de giro, nos eixos do foguete
	if leituras >= 1:
		var q := giro_antes.inverse() * giro
		if q.w < 0.0:
			q = -q
		w = q.get_axis() * rad_to_deg(q.get_angle()) / dt if q.get_angle() > 0.00001 else Vector3.ZERO
	pos_antes = pos
	vel_antes = vel
	giro_antes = giro
	leituras += 1
	if pausado:
		return
	var ang := base.get_euler(EULER_ORDER_XZY)
	var valores := {
		"altura": pos.y - painel.ALTURA_POUSADO, "leste": pos.x, "norte": -pos.z,
		# 1 grau de latitude tem uns 111,32 km
		"latitude": LATITUDE_ALVO - pos.z / 111320.0,
		"longitude": LONGITUDE_ALVO + pos.x / (111320.0 * cos(deg_to_rad(LATITUDE_ALVO))),
		"v_vertical": vel.y, "v_leste": vel.x, "v_norte": -vel.z, "v_total": vel.length(),
		"a_vertical": acel.y, "a_leste": acel.x, "a_norte": -acel.z,
		"arfagem": rad_to_deg(ang.x), "guinada": rad_to_deg(-ang.z), "rolamento": rad_to_deg(ang.y),
		"w_arfagem": w.x, "w_guinada": -w.z, "w_rolamento": w.y,
		"combustivel": painel.combustivel,
	}
	valores.merge(painel.comandos)
	for nome in graficos:
		graficos[nome].guardar(valores[nome])

# Um quadro com um gráfico só
class Grafico extends Control:
	var dados: Array
	var maximo_pontos: int
	var pontos := PackedFloat64Array()

	func _init(descricao: Array, quantos: int):
		dados = descricao
		maximo_pontos = quantos
		mouse_filter = Control.MOUSE_FILTER_PASS

	func guardar(valor: float):
		pontos.append(valor)
		if pontos.size() > maximo_pontos:
			pontos.remove_at(0)
		queue_redraw()

	func limpar():
		pontos.clear()
		queue_redraw()

	func escrever(valor: float) -> String:
		valor = snappedf(valor, pow(10.0, -dados[2])) + 0.0
		return ("%." + str(dados[2]) + "f") % valor

	func _draw():
		var fonte := get_theme_default_font()
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.1, 0.1, 0.75))
		draw_string(fonte, Vector2(8, 16), dados[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 13)
		if pontos.is_empty():
			return
		var atual: String = escrever(pontos[-1]) + " " + dados[1]
		draw_string(fonte, Vector2(8, 16), atual, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 16, 13, Color(1, 0.8, 0.3))
		# escala automática, com uma altura mínima para não ampliar tremidinhas
		var menor := pontos[0]
		var maior := pontos[0]
		for v in pontos:
			menor = minf(menor, v)
			maior = maxf(maior, v)
		var folga := maxf((dados[3] - (maior - menor)) / 2.0, 0.0)
		var baixo := menor - folga
		var alto := maior + folga
		var area := Rect2(8, 24, size.x - 80, size.y - 32)
		var cinza := Color(1, 1, 1, 0.2)
		draw_line(area.position, Vector2(area.end.x, area.position.y), cinza)
		draw_line(Vector2(area.position.x, area.end.y), area.end, cinza)
		if baixo < 0.0 and alto > 0.0:
			var zero := area.end.y - area.size.y * (0.0 - baixo) / (alto - baixo)
			draw_line(Vector2(area.position.x, zero), Vector2(area.end.x, zero), Color(1, 1, 1, 0.35))
		draw_string(fonte, Vector2(area.end.x + 6, area.position.y + 5), escrever(alto), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.7))
		draw_string(fonte, Vector2(area.end.x + 6, area.end.y + 3), escrever(baixo), HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(1, 1, 1, 0.7))
		if pontos.size() < 2:
			return
		var linha := PackedVector2Array()
		for i in pontos.size():
			var x := area.end.x - area.size.x * (pontos.size() - 1 - i) / float(maximo_pontos - 1)
			var y := area.end.y - area.size.y * (pontos[i] - baixo) / (alto - baixo)
			linha.append(Vector2(x, y))
		draw_polyline(linha, Color(0.35, 0.8, 1), 1.5, true)
