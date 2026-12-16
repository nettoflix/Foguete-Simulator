use godot::prelude::*;
use std::f32::consts::TAU;          // uma volta completa, em radianos

// mundo
const GRAVIDADE: f32 = 9.81;        // m/s²
const ALTURA_DO_CHAO: f32 = 0.2;    // topo do alvo (m)
const ATRITO: f32 = 0.5;            // sem unidade

// começo da queda
const ALTURA_INICIAL: f32 = 10.0;    // m
const INCLINACAO_INICIAL: f32 = 0.0; // graus

// foguete
const MASSA: f32 = 1800.0;          // kg
const INERCIA: f32 = 12_000.0;      // kg·m², resistência a girar
const CENTRO_DE_MASSA: Vector3 = Vector3::new(0.0, 4.0, 0.0);   // medido da base (m)

// pernas (valores de cada uma)
const NUMERO_DE_PES: i32 = 5;
const RAIO_DOS_PES: f32 = 2.2;      // distância do pé até o eixo (m)
const ALTURA_DOS_PES: f32 = -1.5;   // medida da base (m)
const MOLA: f32 = 40_000.0;         // N/m
const AMORTECEDOR: f32 = 4_000.0;   // N·s/m
const CURSO: f32 = 0.3;             // quanto a perna pode encolher (m)
const BATENTE: f32 = 1_000_000.0;   // N/m, depois do fim do curso ela bate seco

const PASSOS: i32 = 20;             // contas de física por quadro

struct ExtensaoFoguete;

#[gdextension]
unsafe impl ExtensionLibrary for ExtensaoFoguete {}

#[derive(GodotClass)]
#[class(init, base=Node3D)]
struct Foguete {
    base: Base<Node3D>,
    velocidade: Vector3,            // m/s
    giro: Vector3,                  // velocidade de giro (rad/s)
    encolhido: [f32; NUMERO_DE_PES as usize],   // quanto cada perna encolheu (m)
}

#[godot_api]
impl INode3D for Foguete {
    // funcao q o godot chama ao iniciar "ready"
    fn ready(&mut self) {
        let mut posicao = self.base().get_position();
        posicao.y = ALTURA_INICIAL;
        self.base_mut().set_position(posicao);

        let inclinacao = Vector3::new(0.0, 0.0, INCLINACAO_INICIAL);
        self.base_mut().set_rotation_degrees(inclinacao);
    }

    // roda 60 vezes por segundo
    fn physics_process(&mut self, delta: f64) {
        let dt = delta as f32 / PASSOS as f32;
        for _ in 0..PASSOS {
            self.passo(dt);
        }
    }
}

#[godot_api]
impl Foguete {
    // o painel chama esta função para desenhar a perna encolhida
    #[func]
    fn encolhido(&self, pe: i32) -> f32 {
        self.encolhido[pe as usize]
    }

    // avança a física um pedacinho de tempo
    fn passo(&mut self, dt: f32) {
        let posicao = self.base().get_position();
        let rotacao = self.base().get_basis();
        let mut centro = posicao + rotacao * CENTRO_DE_MASSA;

        // 1. soma as forças (N) e os torques (N·m)
        let mut forca = Vector3::DOWN * MASSA * GRAVIDADE;
        let mut torque = Vector3::ZERO;
        for i in 0..NUMERO_DE_PES {
            let pe = posicao + rotacao * posicao_do_pe(i);
            let braco = pe - centro;
            let velocidade_do_pe = self.velocidade + self.giro.cross(braco);
            let afundou = (ALTURA_DO_CHAO - pe.y).max(0.0);
            self.encolhido[i as usize] = afundou.min(CURSO);
            let empurrao = forca_do_chao(afundou, velocidade_do_pe);
            forca += empurrao;
            torque += braco.cross(empurrao);
        }

        // 2. a força muda a velocidade, e a velocidade muda a posição
        self.velocidade += forca / MASSA * dt;
        centro += self.velocidade * dt;

        // 3. o torque muda o giro, e o giro muda a rotação
        self.giro += torque / INERCIA * dt;
        let nova_rotacao = girar(rotacao, self.giro * dt);

        // 4. grava no nó do Godot
        self.base_mut().set_basis(nova_rotacao);
        self.base_mut().set_position(centro - nova_rotacao * CENTRO_DE_MASSA);
    }
}

// onde fica o pé número i, medido da base do foguete (m)
fn posicao_do_pe(i: i32) -> Vector3 {
    let angulo = TAU * i as f32 / NUMERO_DE_PES as f32;
    Vector3::new(
        RAIO_DOS_PES * angulo.cos(),
        ALTURA_DOS_PES,
        -RAIO_DOS_PES * angulo.sin(),
    )
}

fn forca_do_chao(afundou: f32, velocidade: Vector3) -> Vector3 {
    if afundou <= 0.0 {
        return Vector3::ZERO;       // esse pé está no ar
    }
    let mut para_cima = MOLA * afundou - AMORTECEDOR * velocidade.y;
    if afundou > CURSO {
        para_cima += BATENTE * (afundou - CURSO);   // chegou no fim: bate seco
    }
    let para_cima = para_cima.max(0.0);             // o chão empurra, mas nunca puxa

    // o atrito puxa contra o escorregão
    let escorregao = Vector3::new(velocidade.x, 0.0, velocidade.z);
    let atrito = -escorregao / (escorregao.length() + 0.1) * ATRITO * para_cima;

    Vector3::UP * para_cima + atrito
}

// gira um pouquinho: a direção do vetor é o eixo, o tamanho é o ângulo (rad)
fn girar(rotacao: Basis, angulo: Vector3) -> Basis {
    if angulo.length() < 1e-9 {
        return rotacao;             // não está girando
    }
    let pedacinho = Basis::from_axis_angle(angulo.normalized(), angulo.length());
    (pedacinho * rotacao).orthonormalized()
}