use godot::prelude::*;
use std::f32::consts::TAU;          // uma volta completa, em radianos

// mundo
const GRAVIDADE: f32 = 9.81;        // m/s²
const ALTURA_DO_ALVO: f32 = 0.2;    // m
const RAIO_DO_ALVO: f32 = 8.0;      // m, fora dele é grama, na altura 0
const ATRITO: f32 = 0.5;            // sem unidade

// começo da queda
const ALTURA_INICIAL: f32 = 10.0;    // m
const INCLINACAO_INICIAL: f32 = 5.0; // graus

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
const VELOCIDADE_QUE_QUEBRA: f32 = 2.0; // m/s, se bater no fim do curso mais rápido que isso, quebra

// corpo (valores de cada ponto)
const MOLA_CORPO: f32 = 1_000_000.0;      // N/m, o corpo é duro
const AMORTECEDOR_CORPO: f32 = 20_000.0;  // N·s/m

const PASSOS: i32 = 20;             // contas de física por quadro

struct ExtensaoFoguete;

#[gdextension]
unsafe impl ExtensionLibrary for ExtensaoFoguete {}

#[derive(GodotClass)]
#[class(init, base=Node3D)]
struct Foguete {
    base: Base<Node3D>,
    #[var]
    velocidade: Vector3,            // m/s
    giro: Vector3,                  // velocidade de giro (rad/s)
    encolhido: [f32; NUMERO_DE_PES as usize],   // quanto cada perna encolheu (m)
    quebrada: [bool; NUMERO_DE_PES as usize],   // true = essa perna quebrou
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

    // o painel chama esta função para esconder a perna quebrada
    #[func]
    fn quebrada(&self, pe: i32) -> bool {
        self.quebrada[pe as usize]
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
            if self.quebrada[i as usize] {
                continue;                   // perna quebrada não segura nada
            }
            let pe = posicao + rotacao * posicao_do_pe(i);
            let afundou = (altura_do_chao(pe) - pe.y).max(0.0);
            self.encolhido[i as usize] = afundou.min(CURSO);

            let (f, t) = self.contato(pe, centro, MOLA, AMORTECEDOR);
            forca += f;
            torque += t;
        }
        for ponto in pontos_do_corpo() {
            let ponto = posicao + rotacao * ponto;
            let (f, t) = self.contato(ponto, centro, MOLA_CORPO, AMORTECEDOR_CORPO);
            forca += f;
            torque += t;
        }

        // 2. a força muda a velocidade, e a velocidade muda a posição
        self.velocidade += forca / MASSA * dt;
        centro += self.velocidade * dt;

        // 3. o torque muda o giro, e o giro muda a rotação
        self.giro += torque / INERCIA * dt;
        let nova_rotacao = girar(rotacao, self.giro * dt);

        // 4. trava: nenhum pé passa do fim do curso
        let mut nova_posicao = centro - nova_rotacao * CENTRO_DE_MASSA;
        let mut passou = 0.0;
        for i in 0..NUMERO_DE_PES {
            if self.quebrada[i as usize] {
                continue;
            }
            let pe = nova_posicao + nova_rotacao * posicao_do_pe(i);
            let limite = altura_do_chao(pe) - CURSO;
            if pe.y >= limite {
                continue;                   // esse pé está dentro do curso
            }

            // bateu no fim do curso: rápido demais, quebra
            let velocidade_do_pe = self.velocidade + self.giro.cross(pe - centro);
            let batida = -velocidade_do_pe.y;
            if batida > VELOCIDADE_QUE_QUEBRA {
                self.quebrada[i as usize] = true;
                godot_print!("A perna {} quebrou, batendo a {:.1} m/s", i + 1, batida);
                continue;
            }
            passou = f32::max(passou, limite - pe.y);
        }
        if passou > 0.0 {
            nova_posicao.y += passou;                       // levanta o foguete de volta
            self.velocidade.y = self.velocidade.y.max(0.0); // e para de descer
        }

        // 5. grava no nó do Godot
        self.base_mut().set_basis(nova_rotacao);
        self.base_mut().set_position(nova_posicao);
    }

    // força e torque que o chão faz num ponto do foguete
    fn contato(&self, ponto: Vector3, centro: Vector3, mola: f32, amortecedor: f32) -> (Vector3, Vector3) {
        let afundou = altura_do_chao(ponto) - ponto.y;
        if afundou <= 0.0 {
            return (Vector3::ZERO, Vector3::ZERO);   // esse ponto está no ar
        }
        let braco = ponto - centro;
        let velocidade = self.velocidade + self.giro.cross(braco);
        let para_cima = (mola * afundou - amortecedor * velocidade.y).max(0.0);

        // o atrito puxa contra o escorregão
        let escorregao = Vector3::new(velocidade.x, 0.0, velocidade.z);
        let atrito = -escorregao / (escorregao.length() + 0.1) * ATRITO * para_cima;

        let forca = Vector3::UP * para_cima + atrito;
        (forca, braco.cross(forca))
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

// pontos do corpo que podem bater no chão, medidos da base (m)
fn pontos_do_corpo() -> Vec<Vector3> {
    let mut pontos = vec![Vector3::new(0.0, 9.1, 0.0)];    // ponta do bico
    let aneis = [(-0.9, 0.48), (0.3, 1.0), (6.2, 0.7)];     // (altura, raio): bocal, base e começo do bico
    for (altura, raio) in aneis {
        for k in 0..8 {
            let angulo = TAU * k as f32 / 8.0;
            pontos.push(Vector3::new(raio * angulo.cos(), altura, raio * angulo.sin()));
        }
    }
    pontos
}

// altura do chão embaixo de um ponto (m): o alvo é um degrau em cima da grama
fn altura_do_chao(ponto: Vector3) -> f32 {
    let distancia_do_centro = Vector2::new(ponto.x, ponto.z).length();
    if distancia_do_centro < RAIO_DO_ALVO {
        ALTURA_DO_ALVO
    } else {
        0.0
    }
}

// gira um pouquinho: a direção do vetor é o eixo, o tamanho é o ângulo (rad)
fn girar(rotacao: Basis, angulo: Vector3) -> Basis {
    if angulo.length() < 1e-9 {
        return rotacao;             // não está girando
    }
    let pedacinho = Basis::from_axis_angle(angulo.normalized(), angulo.length());
    (pedacinho * rotacao).orthonormalized()
}