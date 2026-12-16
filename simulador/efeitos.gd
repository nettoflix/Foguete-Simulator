extends Node

@onready var painel = $"../painel"   # de onde vêm os comandos

var fogo: CPUParticles3D
var luz := OmniLight3D.new()
var jatos_mais := []                 # bocais que soltam gás com RCS = +1
var jatos_menos := []                # bocais que soltam gás com RCS = -1
var soltas := [false, false, false, false, false]   # pernas que já viraram destroço

func _ready():
	criar_chao()
	criar_fogo(painel.foguete.get_node("motor"))
	for i in 4:                      # 4 blocos em volta do bico, com 2 bocais cada
		var volta := TAU * i / 4.0
		jatos_mais.append(criar_jato(volta, 1.0))
		jatos_menos.append(criar_jato(volta, -1.0))

func _process(_delta):
	var potencia: float = painel.comandos["potencia"] / 100.0
	fogo.emitting = potencia > 0.0
	# tudo cresce com a potência: comprimento, largura, cor e brilho
	fogo.initial_velocity_min = lerpf(2.5, 18.0, potencia)
	fogo.initial_velocity_max = lerpf(3.5, 22.0, potencia)
	fogo.scale_amount_min = lerpf(0.7, 1.0, potencia)
	fogo.scale_amount_max = fogo.scale_amount_min
	fogo.color = Color(1, 0.45, 0.25, 0.35).lerp(Color.WHITE, potencia)
	luz.light_energy = 6.0 * potencia
	for jato in jatos_mais:
		jato.emitting = painel.comandos["rcs"] > 0.0
	for jato in jatos_menos:
		jato.emitting = painel.comandos["rcs"] < 0.0
	for i in 5:
		if painel.foguete.quebrada(i) and not soltas[i]:
			soltas[i] = true
			soltar_perna(i)

# O chão do Godot, só para os destroços baterem (o foguete usa o chão do Rust)
func criar_chao():
	var chao := StaticBody3D.new()
	var grama := CollisionShape3D.new()
	grama.shape = WorldBoundaryShape3D.new()     # um plano sem fim, na altura 0
	chao.add_child(grama)
	var alvo := CollisionShape3D.new()
	var disco := CylinderShape3D.new()
	disco.radius = 8.0
	disco.height = 0.2
	alvo.shape = disco
	alvo.position.y = 0.1
	chao.add_child(alvo)
	add_child(chao)

# Cada peça da perna quebrada vira um objeto solto, que cai e rola sozinho
func soltar_perna(i: int):
	var lado: Node3D = painel.foguete.get_node("lado%d" % (i + 1))
	for nome in ["perna_coxa", "perna_canela", "perna_pe", "escora"]:
		var peca: Node3D = lado.get_node(nome)
		var malha: MeshInstance3D = peca.get_child(0)
		var forma := CollisionShape3D.new()
		forma.shape = malha.mesh.create_convex_shape()   # casca em volta do desenho
		forma.transform = malha.transform
		var copia: Node3D = peca.duplicate()
		copia.transform = Transform3D.IDENTITY
		copia.visible = true
		var pedaco := RigidBody3D.new()
		pedaco.mass = 20.0                       # kg
		pedaco.add_child(forma)
		pedaco.add_child(copia)
		add_child(pedaco)
		pedaco.global_transform = peca.global_transform
		pedaco.linear_velocity = painel.foguete.velocidade

func criar_fogo(motor: Node3D):
	fogo = criar_particulas(0.9, true)
	fogo.amount = 250
	fogo.lifetime = 0.25
	fogo.position = Vector3(0, -0.55, 0)         # dentro do cone do motor
	fogo.direction = Vector3.DOWN
	fogo.spread = 3.0
	fogo.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	fogo.emission_sphere_radius = 0.1
	var largura := criar_curva(0.5, 0.4)        # nasce fina, para caber no cone
	largura.add_point(Vector2(0.3, 1.0))         # abre depois que sai
	fogo.scale_amount_curve = largura
	fogo.color_ramp = criar_cores([Color(1, 0.85, 0.55, 0.5), Color(1, 0.4, 0.08, 0.35), Color(0.8, 0.1, 0, 0)])
	motor.add_child(fogo)
	luz.position = Vector3(0, -2, 0)
	luz.light_color = Color(1, 0.55, 0.2)
	luz.omni_range = 15.0
	motor.add_child(luz)

func criar_jato(volta: float, sentido: float) -> CPUParticles3D:
	var jato := criar_particulas(0.5, false)
	jato.amount = 40
	jato.lifetime = 0.4
	jato.position = Vector3(0.51, 6.83, 0.16 * sentido).rotated(Vector3.UP, volta)
	jato.direction = Vector3(0, 0, sentido).rotated(Vector3.UP, volta)
	jato.spread = 8.0
	jato.initial_velocity_min = 4.0
	jato.initial_velocity_max = 6.0
	jato.scale_amount_curve = criar_curva(0.15, 1.0)
	jato.color_ramp = criar_cores([Color(1, 1, 1, 0.6), Color(0.9, 0.95, 1, 0.25), Color(0.9, 0.95, 1, 0)])
	painel.foguete.add_child(jato)
	return jato

# Cada partícula é um quadradinho com uma bolinha borrada, sempre virado para a câmera
func criar_particulas(tamanho: float, brilha: bool) -> CPUParticles3D:
	var bolinha := GradientTexture2D.new()
	bolinha.fill = GradientTexture2D.FILL_RADIAL
	bolinha.fill_from = Vector2(0.5, 0.5)
	bolinha.fill_to = Vector2(1.0, 0.5)
	bolinha.gradient = criar_cores([Color.WHITE, Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)])
	var material := StandardMaterial3D.new()
	material.albedo_texture = bolinha
	material.vertex_color_use_as_albedo = true
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.billboard_keep_scale = true         # sem isso, o tamanho é ignorado
	if brilha:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	var quadrado := QuadMesh.new()
	quadrado.size = Vector2(tamanho, tamanho)
	quadrado.material = material
	var particulas := CPUParticles3D.new()
	particulas.mesh = quadrado
	particulas.emitting = false
	particulas.local_coords = true               # anda junto com o foguete
	particulas.gravity = Vector3.ZERO
	return particulas

func criar_cores(cores: Array) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	g.colors = PackedColorArray(cores)
	return g

func criar_curva(inicio: float, fim: float) -> Curve:
	var curva := Curve.new()
	curva.add_point(Vector2(0, inicio))
	curva.add_point(Vector2(1, fim))
	return curva
