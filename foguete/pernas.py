# Calcula a perna que dobra no joelho e grava perna_coxa, perna_canela, perna_pe e escora (.sculta).
# Para mudar as medidas, edite as constantes e rode:  python pernas.py  e depois  sh gerar.sh
# O movimento: a coxa gira; a escora (comprimento fixo) puxa a canela, que dobra no joelho.
import math, json, os
A = (0.90, 1.00)      # dobradica de cima (raio, altura)
C = (0.97, 0.15)      # dobradica da escora
PE = (2.20, -1.42)    # centro do pe com a perna aberta
BOLA = 1.88           # distancia da dobradica de cima ate a bola onde a escora prende
GIRO = 150            # quanto a coxa gira para recolher (graus)
PE_RECOLHIDO = 1.22   # raio do pe com a perna recolhida
TOTAL = math.dist(A, PE)
ux, uz = (PE[0]-A[0])/TOTAL, (PE[1]-A[1])/TOTAL
D0 = (A[0]+BOLA*ux, A[1]+BOLA*uz)
L = math.dist(C, D0)
def pose(g, k):
    f = math.atan2(uz, ux) + math.radians(g)
    K = (A[0]+k*math.cos(f), A[1]+k*math.sin(f))
    dx, dz = K[0]-C[0], K[1]-C[1]; d = math.hypot(dx, dz)
    a = (d*d + L*L - (BOLA-k)**2) / (2*d); h2 = L*L - a*a
    if h2 < 0: return None
    h = math.sqrt(h2); D = (C[0]+(a*dx+h*dz)/d, C[1]+(a*dz-h*dx)/d)
    s = math.atan2(D[1]-K[1], D[0]-K[0])
    return dict(coxa=f, joelho=K, canela=s, escora=math.atan2(D[1]-C[1], D[0]-C[0]), pe=K[0]+(TOTAL-k)*math.cos(s), pez=K[1]+(TOTAL-k)*math.sin(s))
# tamanho da coxa que deixa o pe no raio pedido
lo, hi = 0.9, 1.3
for _ in range(60):
    m = (lo+hi)/2; p = pose(GIRO, m)
    if p and p["pe"] > PE_RECOLHIDO: lo = m
    else: hi = m
COXA = round(lo, 4)
GRAF = 'mat("grafite", color=(0.1,0.105,0.12), metallic=0.8, roughness=0.45)'
PRATA = 'mat("prata", color=(0.74,0.75,0.77), metallic=0.75, roughness=0.36)'
CROMO = 'mat("cromado", color=(0.8,0.81,0.83), metallic=1, roughness=0.16)'
def p(s, y=0): return "(%.4f,%.4f,%.4f)" % (s*ux, y, s*uz)
def tubo(a, b, r): return "tube([%s,%s], r=%g, segs=24)" % (a, b, r)
def eixo(y, r, s=0): return "cyl(%g, %g, segs=24, axis=y, at=%s)" % (r, y, p(s))
def grava(nome, txt): open(nome + ".sculta", "w", encoding="utf-8", newline="\n").write(txt)
if __name__ == "__main__":
    os.chdir(os.path.dirname(os.path.abspath(__file__)))
    av = "Gerado por pernas.py. Perna aberta, virada para +X. Metros, eixo Z para cima.\n"
    Y = 0.145
    grava("perna_coxa", f"""# COXA: duas barras entre a dobradica de cima e o joelho. {av}# A origem e a dobradica de cima. No corpo: raio {A[0]}, z={A[1]}. Comprimento {COXA} m.
_barras = {tubo(p(0,Y), p(COXA,Y), 0.045)} | add({tubo(p(0,-Y), p(COXA,-Y), 0.045)}) | add({tubo(p(0.2,-Y), p(0.2,Y), 0.03)}) | smooth(angle=50) | {PRATA}
_eixos = {eixo(0.42, 0.035)} | add({eixo(0.42, 0.04, COXA)}) | smooth(angle=50) | {CROMO}
_juntas = {" | add(".join("cyl(0.065, 0.1, segs=24, axis=y, at=%s)%s" % (p(s, q*Y), ")" if i else "") for i, (s, q) in enumerate([(0,1),(0,-1),(COXA,1),(COXA,-1)]))} | smooth(angle=50) | {GRAF}
perna_coxa = _barras | add(_eixos) | add(_juntas)
""")
    q = lambda s: s - COXA
    grava("perna_canela", f"""# CANELA: tubo entre o joelho e o pe. {av}# A origem e o joelho (ponta da coxa).
_tubo = {tubo(p(0), p(q(2.03)), 0.07)} | smooth(angle=50) | {PRATA}
_juntas = {eixo(0.18, 0.09)} | add(sphere(0.115, segs=32, at={p(q(BOLA))})) | add({tubo(p(q(2.01)), p(q(2.12)), 0.088)}) | smooth(angle=50) | {GRAF}
perna_canela = _tubo | add(_juntas)
""")
    F = q(TOTAL)
    grava("perna_pe", f"""# PE: haste que desliza para dentro da canela (amortecedor). {av}# A origem e o joelho, igual a canela. Para amortecer, deslizar ate 0.35 m na direcao ({-ux:.4f}, 0, {-uz:.4f}).
_haste = {tubo(p(q(1.7)), p(F), 0.05)} | smooth(angle=50) | {CROMO}
_prato = revolve([(0,-0.08),(0.2,-0.08),(0.32,-0.015),(0.32,0.015),(0.19,-0.03),(0.1,-0.03),(0,-0.03)], segs=40) | add(sphere(0.085, segs=24)) | move({F*ux:.4f},0,{F*uz:.4f}) | smooth(angle=40) | {GRAF}
perna_pe = _haste | add(_prato)
""")
    ex, ez = D0[0]-C[0], D0[1]-C[1]
    e = lambda t, y: "(%.4f,%.4f,%.4f)" % (ex*t, y, ez*t)
    B, T = 0.38, 0.1
    grava("escora", f"""# ESCORA: as duas barras de apoio (um V) entre o corpo e a canela. {av}# A origem e a dobradica de baixo. No corpo: raio {C[0]}, z={C[1]}. Comprimento {L:.4f} m.
_barras = {tubo(e(0,B), e(1,T), 0.04)} | add({tubo(e(0,-B), e(1,-T), 0.04)}) | add(cyl(0.035, 0.84, segs=24, axis=y)) | add(cyl(0.03, 0.28, segs=24, axis=y, at={e(1,0)})) | smooth(angle=50) | {CROMO}
_juntas = sphere(0.06, segs=16, at=(0,{B},0)) | add(sphere(0.06, segs=16, at=(0,-{B},0))) | smooth() | {GRAF}
escora = _barras | add(_juntas)
""")
    f = pose(GIRO, COXA)
    print("coxa", COXA, "escora", round(L,4), {a: (b if isinstance(b, tuple) else round(math.degrees(b),1) if a in ("coxa","canela","escora") else round(b,3)) for a, b in f.items()})
