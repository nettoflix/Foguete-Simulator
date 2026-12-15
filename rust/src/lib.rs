use godot::prelude::*;

struct ExtensaoFoguete;

#[gdextension]
unsafe impl ExtensionLibrary for ExtensaoFoguete {}

#[derive(GodotClass)]
#[class(init, base=Node3D)]
struct Foguete {
    base: Base<Node3D>,
}

#[godot_api]
impl INode3D for Foguete {
    fn ready(&mut self) {
        godot_print!("Olá do Rust!");
    }
}