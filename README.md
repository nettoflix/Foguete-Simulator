# Simulador de Foguete

Simulador de pouso de foguete feito em Godot, com extensão em Rust.

<p align="center">
  <img src="foguete/foguete.png" alt="Foguete pousado, com as pernas abertas e os faróis acesos" width="480">
</p>

## Pastas

| Pasta | Conteúdo |
|---|---|
| [`simulador/`](simulador) | Projeto do Godot |
| [`rust/`](rust) | Extensão em Rust |
| [`docs/modelo/`](docs/modelo/README.md) | Base teórica e modelo matemático |
| [`foguete/`](foguete) | Modelo 3D do foguete |

## Modelo 3D

O foguete tem 10,6 m de altura com as pernas abertas. Ele é dividido em peças separadas, para que cada uma possa se mover no jogo.

| Peça | Quantidade | Distância do centro (m) | Altura Y (m) | Movimento |
|---|---|---|---|---|
| `corpo.glb` | 1 | 0 | 0 | Fixo |
| `motor.glb` | 1 | 0 | 0 | Inclina até ±15° em X e Z |
| `perna.glb` | 5 | 0,86 | 0,12 | Gira em Z: 0° aberta, 135° recolhida |
| `perna_pe.glb` | 5 | 0 (filho da perna) | 0 | Desliza até 0,35 m para amortecer o pouso |
| `barbatana.glb` | 5 | 0,60 | 4,85 | Gira em X: até ±30° |
| `farol.glb` | 5 | 0,6221 | 3,1236 | Gira em Z: 0° fechado, 45° aberto |
| `farol_cima.glb` | 3 | 0,4721 | 6,4836 | Gira em Z: 0° fechado, 45° aberto |

As medidas usam os eixos do Godot (Y para cima). A origem fica na base do corpo, no ponto onde o motor gira.

### Montagem

As peças repetidas são distribuídas em círculo ao redor do corpo. Exemplo com as pernas:

```gdscript
var a = i * TAU / 5  # i de 0 a 4; nos faróis de cima, TAU / 3 e i de 0 a 2
perna.position = Vector3(0.86 * cos(a), 0.12, -0.86 * sin(a))
perna.rotation.y = a
perna.rotation.z = deg_to_rad(135) * recolhida  # 0 = aberta, 1 = recolhida
```

O pé é filho da perna e desliza para dentro dela:

```gdscript
# compressao em metros, de 0 (esticada) a 0.35 (toda comprimida)
pe.position = Vector3(-0.6613, 0.7501, 0) * compressao
```

### Editar as peças

Cada `.glb` é gerado a partir do arquivo `.sculta` de mesmo nome, com o [Sculta](https://github.com/wrong-nebula/sculta).
