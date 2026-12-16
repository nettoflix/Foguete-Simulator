use godot::prelude::*;

// constnates 
const GRAVIDADE: f32 = 9.81;        // m/s²
const ALTURA_INICIAL: f32 = 3.0;    // m
const ALTURA_POUSADO: f32 = 1.7;    // y do foguete com os pés no alvo (m)
const MASSA: f32 = 1800.0;          // kg
const MOLA: f32 = 1_000_000.0;      // N/m, as 5 pernas juntas
const AMORTECEDOR: f32 = 25_000.0;  // N·s/m, as 5 pernas juntas

struct ExtensaoFoguete;

#[gdextension]
unsafe impl ExtensionLibrary for ExtensaoFoguete {}

#[derive(GodotClass)]
#[class(init, base=Node3D)]
struct Foguete {
    base: Base<Node3D>,
    velocidade: Vector3,            // m/s
}

#[godot_api]
impl INode3D for Foguete {
    // funcao q o godot chama ao iniciar "ready"
    fn ready(&mut self) {
        let mut posicao = self.base().get_position();   // inicia na base
        posicao.y = ALTURA_INICIAL;                     // vai cair 20m
        self.base_mut().set_position(posicao);          // seta a posicao do foguete na posicao duurrr
    }

    // roda 60 vezes por segundo
    fn physics_process(&mut self, delta: f64) {
        let dt = delta as f32;
        let mut posicao = self.base().get_position();

        // 1. soma as forças (N)
        let peso = -MASSA * GRAVIDADE;
        let forca = peso + self.forca_do_chao(posicao.y);

        // 2. a força muda a velocidade, e a velocidade muda a posição
        let aceleracao = forca / MASSA;
        self.velocidade.y += aceleracao * dt;
        posicao += self.velocidade * dt;

        self.base_mut().set_position(posicao);
    }
}

impl Foguete {
    // força que o chão faz para cima (N)
    fn forca_do_chao(&self, altura: f32) -> f32 {
        let afundou = ALTURA_POUSADO - altura;
        if afundou <= 0.0 {
            return 0.0;             // está no ar
        }
        let mola = MOLA * afundou;
        let amortecedor = -AMORTECEDOR * self.velocidade.y;
        (mola + amortecedor).max(0.0)   // o chão empurra, mas nunca puxa
    }
}