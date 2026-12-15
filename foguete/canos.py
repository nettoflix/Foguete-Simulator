# Traca os 5 canos e grava as linhas no corpo.sculta (entre as marcas "# CANOS" e "# FIM CANOS").
# Para mudar um cano, edite a tabela e rode:  python canos.py  e depois  sh gerar.sh
import math, os

RAIO = 0.03    # raio do cano (m)
FOLGA = 0.02   # espaco entre o cano e o corpo (m)
CURVA = 0.07   # tamanho do arredondado de cada dobra (m)
Z_INICIO = 0.35
AZUL = 'mat("azul_escuro", color=(0.03,0.17,0.75), metallic=0.75, roughness=0.28)'
CROMO = 'mat("cromado", color=(0.8,0.81,0.83), metallic=1, roughness=0.16)'

# angulo inicial (graus, a partir do meio entre dois farois), dobras [(altura, novo angulo)], altura da chegada
CANOS = [
    (-9, [(1.80, 6)], 3.90),
    (-8, [(3.80, 8)], 5.30),
    (9, [(1.90, 0), (4.30, -9)], 5.90),
    (8, [(3.60, -6)], 4.60),
    (-9, [(3.50, 8), (5.00, -3)], 6.80),
]
D = RAIO + FOLGA
# raio do eixo do cano nas alturas em que o corpo muda de grossura
PERFIL = [(2.748, 0.75 + D), (3.198, 0.60 + D), (6.108, 0.60 + D), (6.558, 0.45 + D)]

def raio(z):
    if z <= PERFIL[0][0]: return PERFIL[0][1]
    for (z0, r0), (z1, r1) in zip(PERFIL, PERFIL[1:]):
        if z <= z1: return r0 + (r1 - r0) * (z - z0) / (z1 - z0)
    return PERFIL[-1][1]

def ponto(ang, r, z):
    a = math.radians(ang)
    return (r * math.cos(a), r * math.sin(a), z)

def arredondar(pts):
    saida = [pts[0]]
    for a, b, c in zip(pts, pts[1:], pts[2:]):
        def rumo(p):
            d = math.dist(b, p); t = min(CURVA, d * 0.45) / d
            return tuple(b[i] + (p[i] - b[i]) * t for i in range(3))
        e, s = rumo(a), rumo(c)
        for k in range(7):
            t = k / 6
            saida.append(tuple((1-t)**2 * e[i] + 2*t*(1-t) * b[i] + t*t * s[i] for i in range(3)))
    return saida + [pts[-1]]

def texto(pts): return "[" + ",".join("(%.4f,%.4f,%.4f)" % p for p in pts) + "]"

linhas, nomes = [], []
for k, (ang, dobras, z_fim) in enumerate(CANOS):
    base = 36 + 72 * k
    a = base + ang
    eixo = [(a, Z_INICIO)]
    for z, novo in dobras:
        sobe = raio(z) * math.radians(abs(base + novo - a))  # dobra de 45 graus
        eixo += [(a, z), (base + novo, z + sobe)]
        a = base + novo
    eixo.append((a, z_fim))
    for z, _ in PERFIL:
        if Z_INICIO < z < z_fim:
            i = next(i for i, e in enumerate(eixo) if e[1] > z)
            eixo.insert(i, (eixo[i-1][0], z))
    pts = [ponto(eixo[0][0], raio(Z_INICIO) - D - 0.05, Z_INICIO)]
    pts += [ponto(g, raio(z), z) for g, z in eixo]
    pts.append(ponto(a, raio(z_fim) - D - 0.05, z_fim))
    tubo = "tube(%s, r=%g) | smooth() | %s" % (texto(arredondar(pts)), RAIO, AZUL)
    partes = []
    for (g0, z0), (g1, z1) in zip(eixo, eixo[1:]):  # bracadeiras nos trechos retos
        if g0 != g1 or abs(raio(z0) - raio(z1)) > 1e-6: continue
        n = int((z1 - z0) / 0.6)
        for q in range(1, n + 1):
            z = z0 + (z1 - z0) * q / (n + 1)
            partes.append("tube(%s, r=0.044)" % texto([ponto(g0, raio(z), z - 0.03), ponto(g0, raio(z), z + 0.03)]))
    for g, z in (eixo[0], eixo[-1]):  # flange (colar) onde o cano entra no corpo
        r = raio(z) - D
        partes.append("tube(%s, r=0.07)" % texto([ponto(g, r - 0.04, z), ponto(g, r + 0.012, z)]))
    metal = " | ".join([partes[0]] + ["add(%s)" % p for p in partes[1:]])
    linhas.append("_metal%d = %s | smooth() | %s" % (k + 1, metal, CROMO))
    linhas.append("_cano%d = %s | add(_metal%d)" % (k + 1, tubo, k + 1))
    nomes.append("_cano%d" % (k + 1))
linhas.append("canos = %s | %s" % (nomes[0], " | ".join("add(%s)" % n for n in nomes[1:])))

arq = os.path.join(os.path.dirname(os.path.abspath(__file__)), "corpo.sculta")
s = open(arq, encoding="utf-8").read()
ini, fim = "# CANOS (gerado por canos.py)\n", "# FIM CANOS\n"
bloco = ini + "\n".join(linhas) + "\n" + fim
if ini in s:
    s = s[:s.index(ini)] + bloco + s[s.index(fim) + len(fim):]
else:
    s = s.replace("corpo = _casco", bloco + "\ncorpo = _casco", 1)
open(arq, "w", encoding="utf-8", newline="\n").write(s)
