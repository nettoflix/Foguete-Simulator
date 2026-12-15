# Pouso propulsivo de foguete: base teórica e modelo matemático

Modelo 6-DoF (corpo rígido de massa variável) para a fase final de um primeiro estágio reutilizável, tipo Falcon 9: planeio aerodinâmico com grid fins seguido da queima de pouso. A estrutura das equações segue Szmuk & Açıkmeşe (2018). O ambiente realista segue De Oliveira & Lavagna (2023).

## Sumário

1. [Escopo](#1-escopo)
2. [Artigos de referência](#2-artigos-de-referência)
   - [Nomenclatura](#nomenclatura)
3. [Referenciais, convenções e hipóteses](#3-referenciais-convenções-e-hipóteses)
4. [Translação com massa variável e propulsão](#4-translação-com-massa-variável-e-propulsão)
5. [Gravidade variável e rotação da Terra](#5-gravidade-variável-e-rotação-da-terra)
6. [Atmosfera e aerodinâmica](#6-atmosfera-e-aerodinâmica)
7. [Atitude: quatérnios, rotação, inércia e CG variáveis](#7-atitude-quatérnios-rotação-inércia-e-cg-variáveis)
8. [Atuadores: TVC, grid fins e RCS](#8-atuadores-tvc-grid-fins-e-rcs)
9. [Modelo completo e restrições do pouso](#9-modelo-completo-e-restrições-do-pouso)
10. [Formulação do problema de guiagem ótima](#10-formulação-do-problema-de-guiagem-ótima)
11. [Extensões do modelo (simplificações atuais)](#11-extensões-do-modelo-simplificações-atuais)
12. [Parâmetros típicos](#12-parâmetros-típicos)
13. [Bibliografia](#13-bibliografia)

---

## 1. Escopo

O modelo inclui:

- perda de massa pela propulsão, com CG e inércia variando conforme o propelente é consumido;
- gravidade dependente da posição (inverso do quadrado + J2) e os termos de Coriolis e centrífugo da rotação da Terra;
- empuxo dependente da pressão ambiente;
- atmosfera US Standard 1976, vento e aerodinâmica com força axial e normal;
- atuadores: gimbal do motor (TVC) e grid fins, ambos de 1ª ordem com limites, e propulsores de manobra (RCS) liga/desliga para o rolamento;
- contato das pernas com o solo: mola, amortecedor e atrito em cada pé;
- restrições do pouso e a formulação do problema de guiagem ótima.

Ficam de fora o slosh do propelente, a flexibilidade da estrutura e o jet damping. A seção 11 descreve como incluir cada um.

## 2. Artigos de referência

| # | Artigo | Acesso | O que usar no modelo |
|---|---|---|---|
| 1 | Szmuk & Açıkmeşe, [*Successive Convexification for 6-DoF Mars Rocket Powered Landing with Free-Final-Time*](https://arxiv.org/abs/1802.03827), AIAA SciTech 2018 | arXiv | Equações 6-DoF de referência: massa, translação, quatérnio, Euler, braço do gimbal e restrições do pouso |
| 2 | Szmuk, Reynolds & Açıkmeşe, [*Successive Convexification for Real-Time 6-DoF Powered Descent Guidance with State-Triggered Constraints*](https://arxiv.org/abs/1811.10803), JGCD 2020 | arXiv | Extensão com forças aerodinâmicas, ignição livre e restrições condicionais |
| 3 | Açıkmeşe & Ploen, *Convex Programming Approach to Powered Descent Guidance for Mars Landing*, JGCD 30(5), 2007 | Pago | Modelo 3-DoF de massa variável e a convexificação sem perdas da restrição de empuxo |
| 4 | Blackmore, Açıkmeşe & Scharf, [*Minimum-Landing-Error Powered-Descent Guidance for Mars Landing Using Convex Optimization*](https://ece.uwaterloo.ca/~ece602/Projects/2016/Papers/paper9.pdf), JGCD 33(4), 2010 | Pago (cópia de curso no link) | Mínimo erro de pouso quando não há trajetória viável |
| 5 | Malyuta et al., [*Advances in Trajectory Optimization for Space Vehicle Control*](https://arxiv.org/abs/2108.02335), Annual Reviews in Control, 2021 | arXiv | Revisão didática da teoria de guiagem por otimização convexa |
| 6 | De Oliveira & Lavagna, [*Development of a Controlled Dynamics Simulator for Reusable Launcher Descent and Precise Landing*](https://www.mdpi.com/2226-4310/10/12/993), Aerospace 10(12):993, 2023 | Aberto | Modelo realista na Terra: gravidade inverso do quadrado, US76, vento e rajada, vazão com contrapressão, CG e inércia variáveis, aerodinâmica tabelada |
| 7 | Jung et al., [*Model Predictive Guidance for Fuel-Optimal Landing of Reusable Launch Vehicles*](https://arxiv.org/abs/2405.01264), 2024 | arXiv | Vazão com perda por contrapressão, arrasto e sustentação do estágio, atuadores de 1ª ordem |
| 8 | Briese, Acquatella & Schnepper, [*Multidisciplinary modeling and simulation framework for launch vehicle system dynamics and control*](https://elib.dlr.de/134285/1/AA_2018_1899_Manuskript_elib.pdf), Acta Astronautica 170, 2020 | Manuscrito aberto | Modelagem completa de lançador (3-DoF e 6-DoF) |

Ordem de leitura sugerida: o 1 para a estrutura das equações, o 6 para o ambiente terrestre e o 5 para a teoria de guiagem.

## Nomenclatura

Vetores em negrito ($\mathbf r$, $\mathbf v$, $\mathbf T$…); o índice $B$ indica componentes no referencial do corpo, e $I$ ou $L$ no referencial local.

Algumas letras mudam de significado pelo índice: $T$ é empuxo e $T_{atm}$ é temperatura; $\alpha$ é ângulo de ataque e $\alpha_{\dot m}$ é o coeficiente de consumo; $\mathbf R$ (vetor) é a posição geocêntrica, $R$ é o raio do foguete e $R_{ar}$ é a constante do ar.

### Estado, referenciais e atitude

| Símbolo | Significado | Unidade |
|---|---|---|
| $L$ | Referencial local fixo à Terra, origem no pad: x para cima, y leste, z norte | — |
| $B$ | Referencial do corpo: origem no CG, $x_B$ ao longo do eixo (da base para o topo) | — |
| ECEF | Referencial geocêntrico fixo à Terra | — |
| $\mathbf r = (r_x, r_y, r_z)$ | Posição do CG em relação ao pad, em L ($r_x$ é a altitude) | m |
| $h$ | Altitude acima do pad ($h = r_x$) | m |
| $\mathbf v = (v_x, v_y, v_z)$ | Velocidade em relação à Terra, em L | m/s |
| $v_h$ | Velocidade horizontal, $(v_y, v_z)$ | m/s |
| $\mathbf R$ | Posição geocêntrica (do centro da Terra ao veículo) | m |
| $\mathbf R_{pad}$, $h_{pad}$ | Posição geocêntrica do pad e sua altitude | m |
| $\phi$ | Latitude do pad | rad |
| $\hat{\mathbf u}(\phi)$ | Vetor unitário vertical local no pad | — |
| $\mathbf q = [q_0\ q_1\ q_2\ q_3]$ | Quatérnio de atitude $\mathbf q_{B/I}$, escalar primeiro | — |
| $C_{B/I}$ | Matriz de rotação de L para B; $C_{I/B} = C_{B/I}^\mathsf{T}$ | — |
| $C_{E/L}$ | Matriz de rotação de L para ECEF | — |
| $\boldsymbol\omega_B = (\omega_x, \omega_y, \omega_z)$ | Velocidade angular do corpo, em B | rad/s |
| $\Omega(\boldsymbol\omega)$ | Matriz 4×4 da cinemática do quatérnio | rad/s |
| $\hat{\mathbf e}_1, e_1, e_2, e_3$ | Vetores unitários dos eixos x, y, z | — |
| $t$, $t_f$ | Tempo e tempo final (toque) | s |

### Massa e propulsão

| Símbolo | Significado | Unidade |
|---|---|---|
| $m$ | Massa total instantânea | kg |
| $m_{seca}$ | Massa sem propelente | kg |
| $m_p$ | Massa de propelente restante | kg |
| $m_0$, $m_f$ | Massa no início e no fim da queima | kg |
| $\dot m_p$ | Vazão mássica do motor ($\dot m = -\dot m_p$) | kg/s |
| $T$, $\mathbf T_B$ | Empuxo (módulo) e vetor empuxo em B | N |
| $T_{vac}$, $T_{sl}$ | Empuxo máximo no vácuo e ao nível do mar | N |
| $T_{min}$, $T_{max}$ | Empuxo mínimo e máximo permitidos | N |
| $\tau$ | Throttle, fração do empuxo máximo ($\tau_{min} \le \tau \le 1$) | — |
| $I_{sp}$, $I_{sp,vac}$ | Impulso específico (no vácuo) | s |
| $g_0$ | Gravidade padrão usada no Isp, 9,80665 | m/s² |
| $\alpha_{\dot m}$ | Coeficiente de consumo, $1/(I_{sp} g_0)$ | s/m |
| $v_e$ | Velocidade de exaustão em relação ao bocal | m/s |
| $p_e$, $p_a$ | Pressão na saída do bocal e pressão ambiente | Pa |
| $p_0$ | Pressão ao nível do mar, 101325 | Pa |
| $A_e$ | Área de saída do bocal | m² |
| $\hat{\mathbf t}$ | Direção unitária do empuxo | — |
| $\Delta v$ | Variação de velocidade obtida com a queima | m/s |

### Gravidade e rotação da Terra

| Símbolo | Significado | Unidade |
|---|---|---|
| $\mathbf g$ | Aceleração da gravidade | m/s² |
| $\mu$ | Parâmetro gravitacional da Terra, $3{,}986\times10^{14}$ | m³/s² |
| $R_E$ | Raio equatorial da Terra, 6378137 | m |
| $J_2$ | Coeficiente de achatamento, $1{,}0826\times10^{-3}$ | — |
| $X, Y, Z$, $r$ | Componentes de $\mathbf R$ em ECEF e seu módulo | m |
| $\omega_E$ | Velocidade de rotação da Terra, $7{,}2921\times10^{-5}$ | rad/s |
| $\mathbf a_{rot}$ | Aceleração de Coriolis + centrífuga | m/s² |

### Atmosfera e vento

| Símbolo | Significado | Unidade |
|---|---|---|
| $H$ | Altitude geopotencial | m |
| $H_b, T_b, p_b, L_b$ | Altitude, temperatura, pressão e gradiente térmico na base da camada $b$ | m, K, Pa, K/m |
| $T_{atm}$ | Temperatura do ar | K |
| $p$ | Pressão do ar | Pa |
| $\rho$ | Densidade do ar | kg/m³ |
| $a$ | Velocidade do som | m/s |
| $R_{ar}$ | Constante do ar seco, 287,05 | J/(kg·K) |
| $\gamma$ | Razão de calores específicos do ar, 1,4 | — |
| $\mathbf w(h)$ | Velocidade do vento | m/s |
| $\mathbf w_{ref}$, $h_{ref}$ | Vento de referência e altura onde é medido | m/s, m |
| $\mathbf A_g$, $h_1$, $\Delta h$ | Amplitude da rajada, altitude de início e espessura da faixa | m/s, m, m |

### Aerodinâmica

| Símbolo | Significado | Unidade |
|---|---|---|
| $\mathbf v_{ar}$ | Velocidade em relação ao ar, $\mathbf v - \mathbf w$ | m/s |
| $V$ | Módulo de $\mathbf v_{ar}$ | m/s |
| $u, v_y, v_z$ | Componentes de $\mathbf v_{ar}$ no corpo (axial e laterais) | m/s |
| $\bar q$ | Pressão dinâmica, $\tfrac12\rho V^2$ | Pa |
| $M$ | Número de Mach | — |
| $\alpha$ | Ângulo de ataque (entre o eixo e o escoamento) | rad |
| $S_{ref}$ | Área de referência aerodinâmica | m² |
| $C_A$ | Coeficiente de força axial | — |
| $k_{pluma}$ | Fator de redução do arrasto com o motor ligado | — |
| $C_N$ | Coeficiente de força normal total | — |
| $C_{N\alpha,fins}$ | Derivada da força normal das grid fins com $\alpha$ | 1/rad |
| $\eta$, $c_{d,c}$ | Fator de cilindro finito e coeficiente de arrasto de fluxo cruzado | — |
| $R$, $L$ | Raio e comprimento do foguete | m |
| $\mathbf A_B$ | Força aerodinâmica no corpo | N |
| $F_x$, $\mathbf F_\perp$ | Força axial e força normal | N |
| $N$, $N_{liq}$ | Força normal e força normal líquida em trim | N |
| $x_{cp}$ | Posição do centro de pressão, medida da base | m |
| $\mathbf M_A$ | Momento aerodinâmico em torno do CG | N·m |

### Rotação, massa e atuadores

| Símbolo | Significado | Unidade |
|---|---|---|
| $J = \mathrm{diag}(J_A, J_N, J_N)$ | Tensor de inércia: $J_A$ axial, $J_N$ transversal | kg·m² |
| $x_{cg}$ | Posição do centro de massa, medida da base | m |
| $m_i, x_i, J_{A,i}, J_{N,i}$ | Massa, posição e inércias de cada parte (estrutura, motores, propelente) | kg, m, kg·m² |
| $\rho_p$, $h_p$ | Densidade do propelente e altura da coluna de propelente | kg/m³, m |
| $x_{tanque}$, $r_{anel}$ | Posição do fundo do tanque e raio do anel dos motores | m |
| $\mathbf r_e$ | Vetor do CG à saída do bocal (jet damping) | m |
| $\mathbf M_T$ | Momento do empuxo (TVC) | N·m |
| $x_{gimbal}$ | Posição do pivô do gimbal, medida da base | m |
| $\ell_T$ | Braço do TVC, $x_{cg} - x_{gimbal}$ | m |
| $\delta_1$, $\delta_2$ | Ângulos do gimbal (para $y_B$ e $z_B$) | rad |
| $\delta_{max}$, $\dot\delta_{max}$ | Ângulo e taxa máximos de um atuador | rad, rad/s |
| $\tau_\delta$ | Constante de tempo do atuador | s |
| $\delta_{f1}$, $\delta_{f2}$ | Deflexões das grid fins | rad |
| $C_{N\delta}$ | Efetividade de controle das grid fins | 1/rad |
| $x_{fins}$ | Posição das grid fins, medida da base | m |
| $\mathbf F_{fin}$, $\mathbf M_{fin}$ | Força e momento das grid fins | N, N·m |
| $u_{RCS}$ | Comando de rolamento do RCS: −1, 0 ou +1 | — |
| $n_b$, $F_b$, $r_b$ | Bocais ligados por comando, empuxo de cada um e distância ao eixo | —, N, m |
| $I_{sp,RCS}$ | Impulso específico do gás do RCS | s |
| $\mathbf M_{RCS}$ | Momento do RCS | N·m |

### Contato das pernas

| Símbolo | Significado | Unidade |
|---|---|---|
| $n_p$ | Número de pernas | — |
| $x_{pe}$, $r_{pe}$, $\varphi_i$ | Posição axial dos pés (medida da base, negativa: ficam abaixo dela), raio do círculo dos pés e ângulo da perna $i$ | m, m, rad |
| $\mathbf p_i$, $\mathbf v_i$ | Vetor do CG ao pé $i$ (em B) e velocidade do pé (em L) | m, m/s |
| $\delta_i$, $\delta_{curso}$ | Compressão da perna $i$ e curso máximo, na vertical | m |
| $k$, $c$, $\zeta$ | Rigidez, amortecimento e fator de amortecimento de cada perna | N/m, N·s/m, — |
| $\mu_c$, $v_\epsilon$ | Coeficiente de atrito pé–solo e velocidade de suavização do atrito | —, m/s |
| $F_{n,i}$, $\mathbf F_i$ | Força normal e força total no pé $i$ (em L) | N |
| $\mathbf F_{solo}$, $\mathbf M_{solo}$ | Força total do solo (em L) e momento em torno do CG (em B) | N, N·m |

### Restrições e guiagem

| Símbolo | Significado | Unidade |
|---|---|---|
| $\mathbf x$, $\mathbf u$ | Vetor de estado (19) e vetor de controle (6) | — |
| $\gamma_{gs}$ | Ângulo do cone de aproximação (glideslope) | rad |
| $\theta$, $\theta_{max}$ | Inclinação do eixo em relação à vertical e seu máximo | rad |
| $\omega_{max}$ | Taxa angular máxima | rad/s |
| $(\bar q\alpha)_{max}$ | Carga lateral máxima | Pa·rad |
| $v_{td}$ | Velocidade vertical desejada no toque | m/s |
| $z$ | Logaritmo da massa, $\ln m$ | — |
| $\Gamma$, $\sigma$ | Folga do empuxo e folga por unidade de massa, $\Gamma/m$ | N, m/s² |
| $\rho_1$, $\rho_2$ | Limites de empuxo mínimo e máximo na formulação convexa | N |
| $s$ | Tempo normalizado, $t/t_f$ | — |
| $A_k, B_k, \Sigma_k, \mathbf z_k$ | Matrizes e termo afim da dinâmica linearizada no nó $k$ | — |
| $\boldsymbol\nu_k$ | Folga virtual do SCvx | — |
| $K$ | Número de nós da discretização | — |
| $t_{go}$ | Tempo restante até o toque | s |
| $\Delta\mathbf r$, $\Delta\mathbf v$ | Erro de posição e de velocidade em relação ao alvo | m, m/s |
| $\mathbf a_{cmd}$, $a_{ref}$ | Aceleração comandada e desaceleração de referência | m/s² |
| $v_{des}$, $h_{ign}$ | Velocidade vertical desejada e altitude de ignição | m/s, m |
| $\eta_i$, $\omega_i$, $\zeta_i$, $\phi_i$ | Coordenada, frequência, amortecimento e forma do modo de flexão $i$ | —, rad/s, —, — |

## 3. Referenciais, convenções e hipóteses

**Referencial local L** (convenção de [1]): x para cima, y para o leste e z para o norte, com origem no pad. Ele gira com a Terra. A posição geocêntrica é

$$
\mathbf{R} = \mathbf{R}_{pad} + C_{E/L}\,\mathbf{r}, \qquad \mathbf{R}_{pad} = (R_E + h_{pad})\,\hat{\mathbf{u}}(\phi)
$$

onde $\phi$ é a latitude do pad e $C_{E/L}$ leva vetores de L para ECEF.

**Referencial do corpo B**: origem no CG, com $x_B$ ao longo do eixo longitudinal (da base para o topo). As posições axiais ($x_{cg}$, $x_{gimbal}$, $x_{cp}$, $x_{fins}$) são medidas a partir da base.

**Atitude**: quatérnio $\mathbf q_{B/I} = [q_0\ q_1\ q_2\ q_3]^\mathsf{T}$, com o escalar primeiro:

$$
C_{B/I} = \begin{bmatrix} 1-2(q_2^2+q_3^2) & 2(q_1q_2+q_0q_3) & 2(q_1q_3-q_0q_2)\\ 2(q_1q_2-q_0q_3) & 1-2(q_1^2+q_3^2) & 2(q_2q_3+q_0q_1)\\ 2(q_1q_3+q_0q_2) & 2(q_2q_3-q_0q_1) & 1-2(q_1^2+q_2^2) \end{bmatrix}, \qquad C_{I/B} = C_{B/I}^\mathsf{T}
$$

**Hipóteses**

1. O veículo é um corpo rígido axissimétrico, com o CG sobre o eixo e $J = \mathrm{diag}(J_A, J_N, J_N)$.
2. A massa varia lentamente. O jet damping e o termo $\dot J\boldsymbol\omega$ são desprezados (forma quase-estática).
3. O propelente se comporta como um sólido que esvazia de cima para baixo, sem slosh.
4. A navegação é perfeita: o estado é conhecido.
5. Um único motor faz a queima de pouso, com throttle entre $T_{min}$ e $T_{max}$ e $T_{min}/(m g) > 1$, o que impede o veículo de pairar.

## 4. Translação com massa variável e propulsão

**Equação do foguete** (balanço de momento com ejeção de massa à velocidade relativa $v_e$):

$$
m\,\frac{d\mathbf{v}}{dt} = \underbrace{\dot m_p\,\mathbf{v}_e + (p_e - p_a)A_e\,\hat{\mathbf{t}}}_{\mathbf{T}} + \mathbf{A} + m\,\mathbf{g}, \qquad \dot m = -\dot m_p
$$

Sem gravidade nem arrasto, obtém-se Tsiolkovsky: $\Delta v = I_{sp}\,g_0 \ln(m_0/m_f)$.

**Vazão** (throttle $\tau \in [\tau_{min}, 1]$):

$$
\dot m = -\frac{\tau\,T_{vac}}{I_{sp,vac}\,g_0}, \qquad g_0 = 9{,}80665\ \mathrm{m/s^2}
$$

Em [1], a forma equivalente é $\dot m = -\alpha_{\dot m}\lVert\mathbf T\rVert$ com $\alpha_{\dot m} = 1/(I_{sp} g_0)$.

**Empuxo com contrapressão** [6, 7]:

$$
T(\tau, h) = \tau\,T_{vac} - p_a(h)\,A_e, \qquad A_e = \frac{T_{vac} - T_{sl}}{p_0}
$$

**Direção do empuxo no corpo** (gimbal $\delta_1 \to y_B$, $\delta_2 \to z_B$):

$$
\mathbf{T}_B = T\,\begin{bmatrix}\cos\delta_1\cos\delta_2 & \sin\delta_1\cos\delta_2 & \sin\delta_2\end{bmatrix}^\mathsf{T}
$$

**Translação em L:**

$$
\dot{\mathbf r} = \mathbf v, \qquad \dot{\mathbf v} = \frac{1}{m}\left[C_{I/B}\left(\mathbf T_B + \mathbf A_B + \mathbf F_{fin,B}\right) + \mathbf F_{solo}\right] + \mathbf g(\mathbf r) - 2\,\boldsymbol\omega_E\times\mathbf v - \boldsymbol\omega_E\times(\boldsymbol\omega_E\times\mathbf R)
$$

## 5. Gravidade variável e rotação da Terra

Entre o solo e 8 km, $|g|$ cai cerca de 0,25%. A direção também muda: aponta sempre para o centro da Terra.

1. **Constante** (modelo "terra plana" de [1–4]): $\mathbf g = -g_0\,\hat{\mathbf x}_L$.
2. **Inverso do quadrado** [6]:

$$
\mathbf g(\mathbf R) = -\frac{\mu}{\lVert\mathbf R\rVert^{3}}\,\mathbf R, \qquad g(h) = g_0\left(\frac{R_E}{R_E+h}\right)^{2}
$$

3. **Com J2** (em ECEF, $\mathbf R = (X,Y,Z)$, $r = \lVert\mathbf R\rVert$; o resultado volta para L com $C_{E/L}^\mathsf{T}$):

$$
\mathbf g_{J_2} = \mathbf g + \frac{3}{2}\,\frac{J_2\,\mu\,R_E^{2}}{r^{5}}\begin{bmatrix} X\left(5Z^{2}/r^{2}-1\right)\\ Y\left(5Z^{2}/r^{2}-1\right)\\ Z\left(5Z^{2}/r^{2}-3\right)\end{bmatrix}
$$

Constantes: $\mu = 3{,}986004418\times10^{14}\ \mathrm{m^3/s^2}$, $R_E = 6378137$ m e $J_2 = 1{,}08263\times10^{-3}$.

**Rotação da Terra** ($\omega_E = 7{,}2921\times10^{-5}$ rad/s, latitude $\phi$):

$$
\boldsymbol\omega_E = \omega_E\begin{bmatrix}\sin\phi & 0 & \cos\phi\end{bmatrix}^\mathsf{T}, \qquad \mathbf a_{rot} = -2\,\boldsymbol\omega_E\times\mathbf v - \boldsymbol\omega_E\times(\boldsymbol\omega_E\times\mathbf R)
$$

Numa queima de pouso de poucos km, os três modelos dão resultados muito próximos. O modelo esférico e o J2 passam a importar no boostback e na reentrada.

## 6. Atmosfera e aerodinâmica

**US Standard Atmosphere 1976 (0–86 km).** Altitude geopotencial $H = R_E h/(R_E + h)$. Em cada camada $b$, com gradiente $L_b$:

$$
T_{atm} = T_b + L_b (H - H_b), \qquad
p = \begin{cases} p_b\left(T_{atm}/T_b\right)^{-g_0/(R_{ar} L_b)} & L_b \neq 0\\ p_b\exp\!\left(-g_0 (H-H_b)/(R_{ar} T_b)\right) & L_b = 0\end{cases}, \qquad
\rho = \frac{p}{R_{ar} T_{atm}}, \qquad a = \sqrt{\gamma R_{ar} T_{atm}}
$$

Com $R_{ar} = 287{,}05$ J/(kg·K) e $\gamma = 1{,}4$.

**Vento** (lei de potência + rajada 1−cosseno [6]); a velocidade relativa ao ar é $\mathbf v_{ar} = \mathbf v - \mathbf w(h)$:

$$
\mathbf w(h) = \mathbf w_{ref}\left(\frac{h}{h_{ref}}\right)^{0{,}14} + \frac{\mathbf A_g}{2}\left[1-\cos\frac{2\pi (h-h_1)}{\Delta h}\right]_{h_1\le h\le h_1+\Delta h}
$$

**Grandezas aerodinâmicas** ($\mathbf v_{ar,B} = C_{B/I}\mathbf v_{ar} = (u, v_y, v_z)$; com o voo de ré, $\alpha = 0$ corresponde ao escoamento vindo da base):

$$
\bar q = \tfrac12\rho V^{2}, \qquad M = \frac{V}{a}, \qquad \alpha = \arctan\frac{\sqrt{v_y^{2}+v_z^{2}}}{|u|}
$$

**Força axial** ($C_A(M)$ tabelado; $k_{pluma} < 1$ representa a redução de arrasto por retropropulsão):

$$
F_{x} = -\operatorname{sign}(u)\,\bar q\,S_{ref}\,C_A(M)\,k_{pluma}
$$

**Força normal** (grid fins linear + fluxo cruzado do corpo, Allen & Perkins):

$$
C_N = C_{N\alpha,fins}\sin\alpha\cos\alpha + \eta\,c_{d,c}\,\frac{2RL}{S_{ref}}\sin^{2}\alpha, \qquad
\mathbf F_{\perp} = -\bar q\,S_{ref}\,C_N\,\frac{(0, v_y, v_z)}{\sqrt{v_y^2+v_z^2}}
$$

**Centro de pressão e momento:**

$$
x_{cp} = \frac{C_{N,fins}\,x_{fins} + C_{N,corpo}\,L/2}{C_N}, \qquad \mathbf M_A = (x_{cp}-x_{cg})\,\hat{\mathbf e}_1 \times \mathbf A_B
$$

Com as grid fins no topo, o CP fica acima do CG, e o estágio voando de ré é estaticamente estável. Ao inclinar o estágio para gerar empuxo lateral, a força normal age no sentido oposto. Manter $\alpha$ exige um momento de trim, que, se vier do gimbal, inclina o empuxo de volta. Por isso a autoridade lateral com $\bar q$ alto é pequena e depende das grid fins.

## 7. Atitude: quatérnios, rotação, inércia e CG variáveis

**Cinemática** [1] (renormalizar $\mathbf q$ a cada passo de integração):

$$
\dot{\mathbf q}_{B/I} = \tfrac12\,\Omega(\boldsymbol\omega_B)\,\mathbf q_{B/I}, \qquad
\Omega(\boldsymbol\omega) = \begin{bmatrix} 0 & -\omega_x & -\omega_y & -\omega_z\\ \omega_x & 0 & \omega_z & -\omega_y\\ \omega_y & -\omega_z & 0 & \omega_x\\ \omega_z & \omega_y & -\omega_x & 0\end{bmatrix}
$$

**Dinâmica de rotação.** Forma completa para massa variável ($\mathbf r_e$ = vetor do CG à saída do bocal):

$$
J\dot{\boldsymbol\omega} + \dot J\boldsymbol\omega + \boldsymbol\omega\times J\boldsymbol\omega = \mathbf M_T + \mathbf M_A + \mathbf M_{fin} + \mathbf M_{RCS} + \mathbf M_{solo} - \dot m_p\,\mathbf r_e\times(\boldsymbol\omega\times\mathbf r_e)
$$

Forma quase-estática adotada [1, 6]:

$$
J(m)\,\dot{\boldsymbol\omega}_B = \mathbf M_T + \mathbf M_A + \mathbf M_{fin} + \mathbf M_{RCS} + \mathbf M_{solo} - \boldsymbol\omega_B\times J(m)\,\boldsymbol\omega_B
$$

**Momento do TVC:**

$$
\mathbf M_T = (x_{gimbal}-x_{cg})\,\hat{\mathbf e}_1\times\mathbf T_B = \begin{bmatrix}0 & \ell_T\,T_z & -\ell_T\,T_y\end{bmatrix}^\mathsf{T}, \qquad \ell_T = x_{cg}-x_{gimbal}
$$

Um único motor com gimbal não gera momento de rolamento. O rolamento precisa de RCS ou das grid fins em modo diferencial. Este modelo usa o RCS (seção 8). As forças do solo, $\mathbf F_{solo}$ e $\mathbf M_{solo}$, estão na seção 9.

**Propriedades de massa variáveis** (partes $i$: estrutura, motores, propelente; teorema dos eixos paralelos):

$$
m = \sum_i m_i, \qquad x_{cg} = \frac{1}{m}\sum_i m_i x_i, \qquad J_A = \sum_i J_{A,i}, \qquad J_N = \sum_i \left[J_{N,i} + m_i (x_i - x_{cg})^{2}\right]
$$

| Parte | Modelo | $x_i$ | $J_{A,i}$ | $J_{N,i}$ |
|---|---|---|---|---|
| Estrutura | Casca cilíndrica fina | ≈ 0,45 L | $m R^2$ | $m (R^2/2 + L^2/12)$ |
| Motores | Massa concentrada na base | ≈ 1,5 m | $m r_{anel}^2$ | pequena |
| Propelente | Cilindro sólido, $h_p = m_p/(\rho_p \pi R^2)$ | $x_{tanque} + h_p/2$ | $m R^2/2$ | $m (R^2/4 + h_p^2/12)$ |

Como o propelente fica embaixo e vai sendo consumido, o CG sobe durante a queima. Com isso, $\ell_T$ aumenta e $x_{cp} - x_{cg}$ diminui.

## 8. Atuadores: TVC, grid fins e RCS

Gimbal ($\delta_1, \delta_2$), grid fins ($\delta_{f1}, \delta_{f2}$) e throttle ($\tau$) são de 1ª ordem com saturação de posição e de taxa [7]:

$$
\dot\delta = \operatorname{sat}_{\pm\dot\delta_{max}}\!\left(\frac{\delta_{cmd}-\delta}{\tau_\delta}\right), \qquad |\delta_{cmd}| \le \delta_{max}
$$

**Grid fins** (em $x_{fins}$; perdem eficácia com $\bar q$ baixo):

$$
\mathbf F_{fin,B} = \bar q\,S_{ref}\,C_{N\delta}\begin{bmatrix}0 & \delta_{f1} & \delta_{f2}\end{bmatrix}^\mathsf{T}, \qquad \mathbf M_{fin} = (x_{fins}-x_{cg})\,\hat{\mathbf e}_1\times\mathbf F_{fin,B}
$$

**Autoridade de momento:**

$$
M_{TVC,max} \approx T\sin\delta_{max}\,(x_{cg}-x_{gimbal}), \qquad M_{fin,max} \approx \bar q\,S_{ref}\,C_{N\delta}\,\delta_{f,max}\,(x_{fins}-x_{cg})
$$

**Força lateral líquida em trim** (aletas cancelando o momento aerodinâmico):

$$
N_{liq} = N\,\frac{x_{fins}-x_{cp}}{x_{fins}-x_{cg}}
$$

**Propulsores de manobra (RCS).** São $n_b$ bocais de gás iguais, distribuídos em volta do corpo e soprando na tangente, todos no mesmo sentido de giro. As forças se cancelam e sobra só o momento em torno do eixo longitudinal. Eles não têm meio-termo, só ligam ou desligam:

$$
\mathbf M_{RCS} = \begin{bmatrix} n_b F_b r_b\,u_{RCS} & 0 & 0\end{bmatrix}^\mathsf{T}, \qquad u_{RCS}\in\{-1,0,+1\}, \qquad \dot m_{RCS} = \frac{n_b F_b}{I_{sp,RCS}\,g_0}\,\lvert u_{RCS}\rvert
$$

O RCS não é redundante com as grid fins. O momento das fins é proporcional a $\bar q$ e some perto do pouso, enquanto o do RCS não depende da velocidade. Além disso, $\delta_{f1}$ e $\delta_{f2}$ só geram arfagem e guinada. Em troca, o RCS é fraco e gasta gás.

**Lei de controle do rolamento** (liga/desliga com zona morta), com $e_\phi$ o erro de ângulo (referência menos medido), $T_d$ o peso da velocidade angular e $\epsilon$ a zona morta:

$$
s = e_\phi - T_d\,\omega_x, \qquad u_{RCS} = \begin{cases}\operatorname{sign}(s) & \lvert s\rvert > \epsilon\\ 0 & \lvert s\rvert \le \epsilon\end{cases}
$$

O menor tempo para girar um ângulo $\Delta\phi$ partindo do repouso e terminando parado é $t = 2\sqrt{\Delta\phi\,J_A/(n_b F_b r_b)}$: metade acelerando e metade freando.

## 9. Modelo completo e restrições do pouso

**Estado e controle:**

$$
\mathbf x = \left[\mathbf r^\mathsf{T}\ \mathbf v^\mathsf{T}\ \mathbf q^\mathsf{T}\ \boldsymbol\omega_B^\mathsf{T}\ m\ \delta_1\ \delta_2\ \tau\ \delta_{f1}\ \delta_{f2}\right]^\mathsf{T}\in\mathbb R^{19}, \qquad
\mathbf u = \left[\tau_{cmd}\ \delta_{1,cmd}\ \delta_{2,cmd}\ \delta_{f1,cmd}\ \delta_{f2,cmd}\ u_{RCS}\right]^\mathsf{T}
$$

**Sistema $\dot{\mathbf x} = f(\mathbf x, \mathbf u, t)$:**

$$
\begin{aligned}
\dot m &= -\tau T_{vac}/(I_{sp,vac}\,g_0) - n_b F_b\lvert u_{RCS}\rvert/(I_{sp,RCS}\,g_0)\\
\dot{\mathbf r} &= \mathbf v\\
\dot{\mathbf v} &= \tfrac1m \big[C_{I/B}(\mathbf q)\big(\mathbf T_B(\tau,\delta,h) + \mathbf A_B(\mathbf v_{ar},h) + \mathbf F_{fin}(\bar q,\delta_f)\big) + \mathbf F_{solo}\big] + \mathbf g(\mathbf r) - 2\boldsymbol\omega_E\times\mathbf v - \boldsymbol\omega_E\times(\boldsymbol\omega_E\times\mathbf R)\\
\dot{\mathbf q} &= \tfrac12\Omega(\boldsymbol\omega_B)\mathbf q\\
\dot{\boldsymbol\omega}_B &= J(m)^{-1}\big(\mathbf M_T + \mathbf M_A + \mathbf M_{fin} + \mathbf M_{RCS} + \mathbf M_{solo} - \boldsymbol\omega_B\times J(m)\boldsymbol\omega_B\big)\\
\dot\delta,\ \dot\tau,\ \dot\delta_f &= \text{atuadores de 1ª ordem (seção 8)}
\end{aligned}
$$

**Contato das pernas com o solo.** Cada pé é um ponto com mola, amortecedor e atrito. O solo é plano, em $r_x = 0$. A posição do pé $i$ em relação ao CG, a altura dele e a velocidade dele são

$$
\mathbf p_i = \begin{bmatrix} x_{pe}-x_{cg} & r_{pe}\cos\varphi_i & r_{pe}\sin\varphi_i\end{bmatrix}^\mathsf{T}, \quad \varphi_i = \frac{2\pi i}{n_p}, \qquad
h_i = \hat{\mathbf e}_1^\mathsf{T}\left(\mathbf r + C_{I/B}\,\mathbf p_i\right), \qquad \mathbf v_i = \mathbf v + C_{I/B}\left(\boldsymbol\omega_B\times\mathbf p_i\right)
$$

A compressão é $\delta_i = \max(0, -h_i)$, com $\dot\delta_i = -v_{i,x}$. O solo só empurra, nunca puxa:

$$
F_{n,i} = \begin{cases}\max\!\left(0,\ k\,\delta_i + c\,\dot\delta_i\right) & \delta_i > 0\\ 0 & \delta_i = 0\end{cases}, \qquad
\mathbf F_i = F_{n,i}\,\hat{\mathbf e}_1 - \mu_c F_{n,i}\,\frac{(0,\ v_{i,y},\ v_{i,z})}{\sqrt{v_{i,y}^2+v_{i,z}^2+v_\epsilon^2}}
$$

O termo $v_\epsilon$ suaviza o atrito de Coulomb quando o pé está quase parado. A soma das forças entra na translação e o momento entra na rotação:

$$
\mathbf F_{solo} = \sum_{i=1}^{n_p}\mathbf F_i, \qquad \mathbf M_{solo} = \sum_{i=1}^{n_p}\mathbf p_i\times\left(C_{B/I}\,\mathbf F_i\right)
$$

É o momento $\mathbf M_{solo}$ que endireita o foguete ou deixa ele tombar. O contato não cria estados novos.

**Escolha de $k$ e $c$.** Com $\delta_0$ a compressão com o foguete parado:

$$
k = \frac{m\,g_0}{n_p\,\delta_0}, \qquad c = 2\zeta\sqrt{\frac{k\,m}{n_p}}, \qquad \delta_{pico} \le \delta_0 + \sqrt{\delta_0^2 + \frac{m\,v_{td}^2}{n_p\,k}} < \delta_{curso}
$$

O limite de $\delta_{pico}$ supõe toque na vertical, com todos os pés juntos, e despreza o amortecimento. Tocando com um pé só, a carga nele é bem maior.

Cuidados na simulação:

- o motor deve desligar no toque, senão o foguete volta a subir;
- $\mathbf r$ é a posição do CG, então no toque $r_x = x_{cg} - x_{pe}$, e não zero;
- se o contato for feito pelo motor de jogo, não somar também $\mathbf F_{solo}$ e $\mathbf M_{solo}$;
- o contato e o RCS ficam fora da guiagem (seção 10), que termina no toque e não trata comando liga/desliga.

**Restrições** (as seis primeiras são de [1]):

| Restrição | Expressão | Significado |
|---|---|---|
| Massa mínima | $m(t) \ge m_{seca}$ | Não consumir mais propelente do que há |
| Glideslope | $r_x \ge \tan\gamma_{gs}\,\lVert(r_y, r_z)\rVert$ | Chegar ao pad por cima |
| Inclinação | $1 - 2(q_2^2+q_3^2) \ge \cos\theta_{max}$ | Ângulo máximo do eixo em relação à vertical |
| Taxa angular | $\lVert\boldsymbol\omega_B\rVert \le \omega_{max}$ | Limite estrutural e dos sensores |
| Empuxo | $0 < T_{min} \le \lVert\mathbf T\rVert \le T_{max}$ | Throttle mínimo (não convexa) |
| Gimbal | $e_1^\mathsf{T}\mathbf T_B \ge \cos\delta_{max}\lVert\mathbf T_B\rVert$ | Ângulo máximo do TVC |
| Carga lateral | $\bar q\,\alpha \le (\bar q\alpha)_{max}$ | Limite estrutural com $\bar q$ alto |

**Condições de contorno:**

$$
\mathbf r(t_f) = \mathbf 0, \quad \mathbf v(t_f) = -v_{td}\,\hat{\mathbf e}_1, \quad \mathbf q(t_f) = [1\ 0\ 0\ 0]^\mathsf{T}, \quad \boldsymbol\omega_B(t_f) = \mathbf 0, \quad e_2^\mathsf{T}\mathbf T_B(t_f) = e_3^\mathsf{T}\mathbf T_B(t_f) = 0
$$

Tolerâncias ilustrativas no toque: $|v_x| < 2$ m/s, $\lVert v_h\rVert < 1$ m/s e inclinação < 5°. Com $T_{min} > m_{seca} g$, o veículo não paira: a velocidade deve zerar exatamente no solo (hoverslam), o que torna crítico o instante de ignição.

## 10. Formulação do problema de guiagem ótima

**Problema geral** (mínimo combustível ou mínimo tempo):

$$
\min_{\mathbf u(\cdot),\,t_f}\ -m(t_f)\ \ (\text{ou } t_f) \quad \text{s.a.}\quad \dot{\mathbf x} = f(\mathbf x,\mathbf u),\ \text{restrições da seção 9},\ \mathbf x(0)=\mathbf x_0,\ \mathbf x(t_f)\in\mathcal X_f
$$

**3-DoF com convexificação sem perdas** [3, 4]. A troca de variáveis $z = \ln m$, $\mathbf u = \mathbf T/m$, $\sigma = \Gamma/m$ e a folga $\lVert\mathbf u\rVert \le \sigma$ tornam o problema um SOCP:

$$
\ddot{\mathbf r} = \mathbf u + \mathbf g, \qquad \dot z = -\alpha_{\dot m}\,\sigma, \qquad \lVert\mathbf u\rVert \le \sigma, \qquad
\rho_1 e^{-z_0}\left[1-(z-z_0)+\tfrac12(z-z_0)^2\right] \le \sigma \le \rho_2 e^{-z_0}\left[1-(z-z_0)\right]
$$

A solução ótima do problema relaxado satisfaz $\lVert\mathbf u\rVert = \sigma$, logo é ótima para o original. O perfil de empuxo é máx–mín–máx (bang-bang).

**6-DoF com convexificação sucessiva (SCvx)** [1, 2]. Com o tempo normalizado $t = s\,t_f$ e a linearização em torno da iteração anterior:

$$
\mathbf x_{k+1} = A_k\mathbf x_k + B_k^{-}\mathbf u_k + B_k^{+}\mathbf u_{k+1} + \Sigma_k\,t_f + \mathbf z_k + \boldsymbol\nu_k
$$

A cada iteração resolve-se um SOCP com região de confiança e penalização da folga virtual $\boldsymbol\nu$, até $\boldsymbol\nu \to 0$ (em [1]: K = 50 nós, até 15 iterações).

**Alternativas analíticas (linha de base):**

1. ZEM/ZEV (polinomial do Apollo):

$$
\mathbf a_{cmd} = -\frac{6}{t_{go}^{2}}\,\Delta\mathbf r - \frac{4}{t_{go}}\,\Delta\mathbf v - \mathbf g
$$

2. Perfil de velocidade vertical e regra de ignição:

$$
v_{des}(h) = -\sqrt{v_{td}^{2} + 2\,a_{ref}\,h}, \qquad h_{ign} = \frac{v^{2}-v_{td}^{2}}{2\,a_{ref}}
$$

3. MPC em torno de SCP [7].

## 11. Extensões do modelo (simplificações atuais)

São simplificações do modelo, comuns na literatura de guiagem ([1] e [6] também as desprezam). Cada uma pode ser incluída depois:

| Efeito | Como modelar | Estados extras | Quando importa |
|---|---|---|---|
| Slosh do propelente | Análogo mecânico: pêndulo ou massa-mola por tanque, acoplado ao corpo | 4 por tanque (2 ângulos + 2 velocidades) | Tanque parcialmente cheio e manobras, como no fim da queima |
| Flexibilidade | Viga com os primeiros modos de flexão, cada um um oscilador amortecido $\ddot\eta_i + 2\zeta_i\omega_i\dot\eta_i + \omega_i^2\eta_i = \phi_i^\mathsf{T}\mathbf F$ | 2 por modo | Interação com o controle: o sensor "vê" a flexão e o TVC excita os modos |
| Jet damping | Termo $-\dot m_p\,\mathbf r_e\times(\boldsymbol\omega\times\mathbf r_e)$ na equação de rotação (seção 7) | nenhum | Efeito pequeno, fácil de incluir |

**Implementação em motor de jogo (ex.: Godot).** O motor é bom para visualização 3D, colisão e contato das pernas e interação. Ele é fraco na física em si: integrador de baixa ordem, precisão simples na compilação padrão e nenhum tratamento nativo de massa variável, slosh ou flexão. A recomendação é integrar as equações deste documento no `_physics_process` (RK4) e usar o motor para desenhar e para o contato.

## 12. Parâmetros típicos

Valores de domínio público para um primeiro estágio tipo Falcon 9. Os coeficientes aerodinâmicos e as inércias não são publicados e precisam ser estimados.

| Parâmetro | Valor | Fonte |
|---|---|---|
| Comprimento do 1º estágio | 41,2 m | [Falcon 9 v1.1, Wikipedia](https://en.wikipedia.org/wiki/Falcon_9_v1.1) |
| Diâmetro | 3,66 m | [Spaceflight101](https://spaceflight101.com/spacerockets/?p=56) |
| Massa seca (com pernas e grid fins) | ≈ 25,6 t | [Spaceflight101](https://spaceflight101.com/spacerockets/?p=56) |
| Empuxo de um Merlin 1D, nível do mar / vácuo | 845 / 981 kN | [SpaceX Merlin, Wikipedia](https://en.wikipedia.org/wiki/SpaceX_Merlin) |
| Faixa de throttle ao nível do mar | 482–845 kN (57–100%) | [SpaceX Merlin, Wikipedia](https://en.wikipedia.org/wiki/SpaceX_Merlin) |
| Isp nível do mar / vácuo | 282 / 311 s | [SpaceX Merlin, Wikipedia](https://en.wikipedia.org/wiki/SpaceX_Merlin) |
| Posição do pivô do TVC | 0,96 m da base | [6] |
| Área de referência aerodinâmica | 7,14 m² | [6] |
| Densidade média LOX/RP-1 | ≈ 1030 kg/m³ (O/F ≈ 2,36) | Estimativa |
| Ângulo máximo do gimbal | ≈ 5–8° | Estimativa |
| Deflexão máxima das grid fins | ≈ 20–25° | Estimativa |
| RCS: bocais por comando, empuxo de cada um | 4 × ≈ 400 N | Estimativa |
| RCS: distância dos bocais ao eixo | ≈ 1,8 m | Estimativa (raio do corpo) |
| RCS: Isp do gás (nitrogênio frio) | ≈ 70 s | Estimativa |
| Número de pernas | 5 | Desenho do projeto |
| Posição dos pés: axial / raio do círculo | ≈ −3,7 m / 5,4 m | Desenho do projeto, ampliado 2,44 vezes |
| Curso vertical das pernas | ≈ 0,75 m | Desenho do projeto, ampliado 2,44 vezes |
| Rigidez / amortecimento por perna | ≈ 250 kN/m / 20 kN·s/m | Estimativa ($\delta_0$ = 0,2 m, $\zeta$ = 0,28, massa seca) |
| Atrito pé–solo | ≈ 0,5 | Estimativa |

Os dados públicos do Merlin 1D não são totalmente consistentes entre si (empuxo e Isp ao nível do mar e no vácuo não dão a mesma vazão). É melhor fixar $T_{vac}$ e $I_{sp,vac}$ e derivar o empuxo ao nível do mar pela contrapressão ($A_e \approx 1{,}34$ m²).

## 13. Bibliografia

1. Szmuk, M.; Açıkmeşe, B. [Successive Convexification for 6-DoF Mars Rocket Powered Landing with Free-Final-Time](https://arxiv.org/abs/1802.03827). AIAA SciTech, 2018.
2. Szmuk, M.; Reynolds, T.; Açıkmeşe, B. [Successive Convexification for Real-Time 6-DoF Powered Descent Guidance with State-Triggered Constraints](https://arxiv.org/abs/1811.10803). JGCD 43(8), 2020.
3. Açıkmeşe, B.; Ploen, S. Convex Programming Approach to Powered Descent Guidance for Mars Landing. JGCD 30(5):1353–1366, 2007.
4. Blackmore, L.; Açıkmeşe, B.; Scharf, D. [Minimum-Landing-Error Powered-Descent Guidance for Mars Landing Using Convex Optimization](https://ece.uwaterloo.ca/~ece602/Projects/2016/Papers/paper9.pdf). JGCD 33(4), 2010.
5. Malyuta, D. et al. [Advances in Trajectory Optimization for Space Vehicle Control](https://arxiv.org/abs/2108.02335). Annual Reviews in Control, 2021.
6. De Oliveira, A.; Lavagna, M. [Development of a Controlled Dynamics Simulator for Reusable Launcher Descent and Precise Landing](https://www.mdpi.com/2226-4310/10/12/993). Aerospace 10(12):993, 2023.
7. Jung, K.-W. et al. [Model Predictive Guidance for Fuel-Optimal Landing of Reusable Launch Vehicles](https://arxiv.org/abs/2405.01264). arXiv, 2024.
8. Briese, L. E.; Acquatella, P.; Schnepper, K. [Multidisciplinary modeling and simulation framework for launch vehicle system dynamics and control](https://elib.dlr.de/134285/1/AA_2018_1899_Manuskript_elib.pdf). Acta Astronautica 170:652–664, 2020.
9. NOAA/NASA/USAF. U.S. Standard Atmosphere, 1976.
