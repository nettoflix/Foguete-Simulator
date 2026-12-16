use godot::prelude::*;

// constnates 
const GRAVIDADE: f32 = 9.81;        // m/s²
const ALTURA_INICIAL: f32 = 20.0;   // m
const ALTURA_POUSADO: f32 = 1.7;    // y do foguete com os pés no alvo (m)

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

        // a gravidade muda a velocidade, e a velocidade muda a posição
        self.velocidade.y -= GRAVIDADE * dt;
        posicao += self.velocidade * dt;

        // chegou no chão: para
        if posicao.y < ALTURA_POUSADO {
            posicao.y = ALTURA_POUSADO;
            self.velocidade = Vector3::ZERO;
        }

        self.base_mut().set_position(posicao);
    }
}