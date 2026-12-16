extends CanvasLayer

@export var foguete: Node3D

const ALTURA_POUSADO := 1.7          # y do foguete com os pés no alvo (m)
const MARGEM := 12                   # espaço entre a borda e o conteúdo (pixels)

# nome do comando: [texto, mínimo, máximo, passo, unidade]
const CONTROLES := {
	"potencia": ["Motor: potência", 0, 100, 1, "%"],
	"motor_1": ["Motor: ângulo 1", -8, 8, 0.1, "°"],
	"motor_2": ["Motor: ângulo 2", -8, 8, 0.1, "°"],
	"barbatana_1": ["Barbatanas: 1", -25, 25, 0.5, "°"],
	"barbatana_2": ["Barbatanas: 2", -25, 25, 0.5, "°"],
	"rcs": ["Giro (RCS)", -1, 1, 1, ""],
	"pernas": ["Pernas recolhidas", 0, 100, 1, "%"],
}

# nome da leitura: [texto, casas decimais, unidade]
const LEITURAS := {
	"altura": ["Altura", 2, "m"],
	"leste": ["Leste", 2, "m"],
	"norte": ["Norte", 2, "m"],
	"arfagem": ["Arfagem", 1, "°"],
	"guinada": ["Guinada", 1, "°"],
	"rolamento": ["Rolamento", 1, "°"],
}

var combustivel := 100.0             # nível do tanque (%), o Rust vai mudar depois
var comandos := {}                   # o Rust vai ler daqui depois
var barras := {}
var valores := {}                    # textos da coluna de números
var tanque := ProgressBar.new()

func _ready():
	if foguete == null:              # se o campo do Inspetor estiver vazio, acha pelo nome
		foguete = get_node_or_null("../foguete")
	var caixa := PanelContainer.new()
	add_child(caixa)
	caixa.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	caixa.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	var margem := MarginContainer.new()
	for borda in ["left", "right", "top", "bottom"]:
		margem.add_theme_constant_override("margin_" + borda, MARGEM)
	caixa.add_child(margem)
	var coluna := VBoxContainer.new()
	margem.add_child(coluna)
	var tabela_comandos := criar_tabela(coluna)
	for nome in CONTROLES:
		criar_comando(tabela_comandos, nome)
	var zerar := Button.new()
	zerar.text = "Zerar comandos"
	zerar.focus_mode = Control.FOCUS_NONE
	zerar.pressed.connect(zerar_tudo)
	coluna.add_child(zerar)
	coluna.add_child(HSeparator.new())
	var tabela_leituras := criar_tabela(coluna)
	tanque.show_percentage = false
	tanque.custom_minimum_size.y = 12
	criar_linha(tabela_leituras, "combustivel", "Combustível", tanque, "%")
	for nome in LEITURAS:
		criar_linha(tabela_leituras, nome, LEITURAS[nome][0], Control.new(), LEITURAS[nome][2])

func criar_tabela(coluna: Control) -> GridContainer:
	var tabela := GridContainer.new()
	tabela.columns = 4               # texto, barra, número e unidade
	coluna.add_child(tabela)
	return tabela

func criar_linha(tabela: Control, nome: String, titulo: String, meio: Control, sufixo: String):
	var texto := Label.new()
	texto.text = titulo
	texto.custom_minimum_size.x = 150
	meio.custom_minimum_size.x = 130
	meio.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var valor := Label.new()
	valor.custom_minimum_size.x = 70
	valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var unidade := Label.new()
	unidade.text = sufixo
	unidade.custom_minimum_size.x = 18
	for item in [texto, meio, valor, unidade]:
		tabela.add_child(item)
	valores[nome] = valor

func criar_comando(tabela: Control, nome: String):
	var dados: Array = CONTROLES[nome]
	var barra := HSlider.new()
	barra.min_value = dados[1]
	barra.max_value = dados[2]
	barra.step = dados[3]
	barra.focus_mode = Control.FOCUS_NONE
	criar_linha(tabela, nome, dados[0], barra, dados[4])
	var casas := 0 if dados[3] >= 1 else 1
	barra.value_changed.connect(func(v):
		comandos[nome] = v
		escrever(nome, v, casas))
	barra.value = 0
	barra.value_changed.emit(0.0)
	barras[nome] = barra

func escrever(nome: String, numero: float, casas: int):
	numero = snappedf(numero, pow(10.0, -casas)) + 0.0   # o + 0.0 evita aparecer "-0"
	valores[nome].text = ("%." + str(casas) + "f") % numero

func zerar_tudo():
	for nome in barras:
		barras[nome].value = 0

func _process(_delta):
	tanque.value = combustivel
	escrever("combustivel", combustivel, 0)
	if foguete == null:
		return                       # falta ligar o foguete no Inspetor
	mover_motor()
	for i in 5:
		var lado := foguete.get_node("lado%d" % (i + 1))
		mover_barbatana(lado, i)
		mover_perna(lado, i)
	mostrar_leitura()

func mover_motor():
	var a1 := deg_to_rad(comandos["motor_1"])
	var a2 := deg_to_rad(comandos["motor_2"])
	# direção do empuxo: ângulo 1 empurra para leste (+X), ângulo 2 para norte (-Z)
	var empuxo := Vector3(sin(a1) * cos(a2), cos(a1) * cos(a2), -sin(a2))
	foguete.get_node("motor").quaternion = Quaternion(Vector3.UP, empuxo)

func mover_barbatana(lado: Node, i: int):
	# divide os 2 comandos entre as 5 barbatanas, conforme o lado de cada uma
	var volta := TAU * i / 5.0
	var graus: float = comandos["barbatana_2"] * cos(volta) - comandos["barbatana_1"] * sin(volta)
	lado.get_node("barbatana").rotation.x = deg_to_rad(graus)

# Mesma conta do pernas.py: a coxa gira e a escora puxa a canela pelo joelho
const COXA := Vector2(0.9, 1.0)
const ESCORA := Vector2(0.97, 0.15)
const PE := Vector2(2.2, -1.42)
const T_COXA := 1.0819               # tamanho da coxa (m)
const T_BOLA := 1.88                 # da dobradiça de cima até a ponta da escora (m)
const GIRO_MAXIMO := 150.0           # giro da coxa para recolher (graus)

func mover_perna(lado: Node, i: int):
	# perna quebrada some
	var inteira: bool = not foguete.quebrada(i)
	for nome in ["perna_coxa", "perna_canela", "perna_pe", "escora"]:
		lado.get_node(nome).visible = inteira
	var aberta := (PE - COXA).angle()
	var bola := COXA + Vector2.from_angle(aberta) * T_BOLA
	var t_escora := ESCORA.distance_to(bola)
	var giro: float = deg_to_rad(GIRO_MAXIMO) * comandos["pernas"] / 100.0
	var joelho := COXA + Vector2.from_angle(aberta + giro) * T_COXA
	# ponto onde a escora e a canela se encontram (cruzamento de 2 círculos)
	var t_canela := T_BOLA - T_COXA
	var reta := joelho - ESCORA
	var d := reta.length()
	var a := (d * d + t_escora * t_escora - t_canela * t_canela) / (2.0 * d)
	var h := sqrt(maxf(t_escora * t_escora - a * a, 0.0))
	var ponta := ESCORA + (reta * a + Vector2(reta.y, -reta.x) * h) / d
	lado.get_node("perna_coxa").rotation.z = giro
	lado.get_node("escora").rotation.z = (ponta - ESCORA).angle() - (bola - ESCORA).angle()
	for nome in ["perna_canela", "perna_pe"]:
		var peca := lado.get_node(nome)
		peca.position = Vector3(joelho.x, joelho.y, 0)
		peca.rotation.z = (ponta - joelho).angle() - aberta
	# o peso encolhe a perna: o pé sobe por dentro da canela
	var subiu: float = foguete.encolhido(i)
	var eixo := (ponta - joelho).normalized()
	var desliza := eixo * subiu / eixo.y        # anda na linha da canela até subir isso
	lado.get_node("perna_pe").position += Vector3(desliza.x, desliza.y, 0)

func mostrar_leitura():
	var p := foguete.global_position
	var r := foguete.global_basis.orthonormalized().get_euler(EULER_ORDER_XZY)
	var lido := {
		"altura": p.y - ALTURA_POUSADO,
		"leste": p.x,
		"norte": -p.z,
		"arfagem": rad_to_deg(r.x),
		"guinada": rad_to_deg(-r.z),
		"rolamento": rad_to_deg(r.y),
	}
	for nome in lido:
		escrever(nome, lido[nome], LEITURAS[nome][1])
