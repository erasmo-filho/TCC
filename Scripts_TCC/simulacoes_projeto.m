%% SIM_PROJETO  Simulacao do projeto LQR (modelo linear, malha fechada continua)
% Gera as figuras de simulacao do Capitulo 5:
%   Figuras/simQ_sequencia.pdf     (angulo simulado para cada Q testado)
%   Figuras/sim10s_angulo.pdf      (angulo simulado x ensaios de 10 s)
%   Figuras/sim10s_velocidade.pdf  (vel. angular simulada x ensaios de 10 s)
% e imprime os valores da Tabela de comparacao (tempo ate +-2 graus,
% excursao adicional, comando inicial solicitado).
% Revisao (comentarios da banca): linhas mais grossas e um estilo de linha diferente
% para cada curva (distinguiveis em impressao em preto e branco); alem do PDF, salva PNG.
% Requer inicio_inclinado_10s.xlsx (abas Teste_1..Teste_5, sem cabecalho:
% angulo (graus), vel. angular (graus/s), PWM).
clc; clear; close all;

%% Configuracao
arquivo   = 'inicio_inclinado_10s.xlsx';
Ts_log    = 0.05;      % periodo da telemetria (s)
theta_ref = -3.6;      % graus
K3 = 118990; K4 = 3004;% ganhos gravados no firmware
SAT = 4799;            % limite do comando (contagens)
banda = 2;             % graus
T_sim = 10;  T_plot = 3;
lw = 2.2;  lwRef = 1.0;   % espessura das curvas e das linhas de referencia (pontos)
if ~exist('Figuras','dir'), mkdir('Figuras'); end

%% Modelo (Aguirre, secao 7.5.3)
M = 0.298; m = 0.109; b = 0.01; I = 0.0001; g = 9.8; l = 0.0825;
q = I*(M+m) + M*m*l^2;
A = [0 1 0 0; 0 -((I+m*l^2)*b)/q (m^2*g*l^2)/q 0; 0 0 0 1; 0 -(m*l*b)/q (m*l*g*(M+m))/q 0];
B = [0; (I+m*l^2)/q; 0; m*l/q];
sys = ss(A, B, eye(4), zeros(4,1));

%% Sequencia de Q testada no prototipo
seqQ = [100 10; 1000 100; 10000 1000; 10000 100; 100000 100; 140000 75];
R = 0.00001;  t = (0:0.0005:1)';
figure('Color','w'); hold on; grid on; box on;
fprintf('\nSequencia de Q (partindo de -15 graus):\n  Q33      Q44      K3        K4      sat(graus)  t(+-2graus)\n');
for j = 1:size(seqQ,1)
    K  = lqr(sys, diag([1 1 seqQ(j,1) seqQ(j,2)]), R);
    Kc = [0 0 K(3) K(4)];
    x  = initial(ss(A - B*Kc, B, eye(4), zeros(4,1)), [0;0;deg2rad(-15-theta_ref);0], t);
    th = rad2deg(x(:,3)) + theta_ref;
    [ls, mk] = estiloLinha(j);
    plot(t, th, 'LineStyle', ls, 'LineWidth', larg(ls, lw), 'Marker', mk, 'MarkerSize', 6, 'MarkerFaceColor', 'w', ...
         'MarkerIndices', 1:round(numel(t)/12):numel(t), ...
         'DisplayName', sprintf('Q_{33}=%g, Q_{44}=%g', seqQ(j,1), seqQ(j,2)));
    tb = tBanda(t, th, theta_ref, banda);
    fprintf('%8g %8g %9.0f %8.0f %9.2f %10.3f\n', seqQ(j,1), seqQ(j,2), K(3), K(4), rad2deg(SAT/K(3)), tb);
end
yline(theta_ref, ':k', '\theta_{ref}', 'LineWidth', lwRef, 'HandleVisibility','off');
xlabel('Tempo (s)'); ylabel('Ângulo (°)'); legend('Location','best');
exportgraphics(gcf, fullfile('Figuras','simQ_sequencia.pdf'), 'ContentType','vector');
exportgraphics(gcf, fullfile('Figuras','simQ_sequencia.png'), 'Resolution',200);

%% Ganho final x ensaios de 10 s
Kc = [0 0 K3 K4];  sysCL = ss(A - B*Kc, B, eye(4), zeros(4,1));
cores = lines(5);  ts = (0:0.001:T_sim)';
Fa = figure('Color','w'); hold on; grid on; box on;
Fv = figure('Color','w'); hold on; grid on; box on;
fprintf('\nEnsaios de 10 s: t(+-2graus) sim, theta_min sim, |u0| solicitado (contagens)\n');
for i = 1:5
    C = readcell(arquivo, 'Sheet', sprintf('Teste_%d', i));
    if (ischar(C{1,1}) || isstring(C{1,1})) && isnan(str2double(string(C{1,1}))), C(1,:) = []; end
    X = nan(size(C,1),2);
    for r = 1:size(C,1), for c = 1:2, X(r,c) = cel2num(C{r,c}); end, end
    te = (0:size(X,1)-1)'*Ts_log;  me = te <= T_plot;
    th0 = X(1,1); v0 = X(1,2);
    x  = initial(sysCL, [0;0;deg2rad(th0-theta_ref);deg2rad(v0)], ts);
    th = rad2deg(x(:,3)) + theta_ref;  w = rad2deg(x(:,4));
    u0 = abs(Kc*[0;0;deg2rad(th0-theta_ref);deg2rad(v0)]);
    fprintf('Teste %d: %.3f s, %.2f graus, %.0f\n', i, tBanda(ts, th, theta_ref, banda), min(th), u0);
    ms = ts <= T_plot;
    [ls, mk] = estiloMedido(i);   % simulado: linha continua; ensaio: estilo proprio de cada teste
    mi = 1:5:nnz(me);
    figure(Fa); plot(ts(ms), th(ms), '-', 'Color', cores(i,:), 'LineWidth', lw, 'DisplayName', sprintf('Sim. %d', i));
                plot(te(me), X(me,1), 'Color', cores(i,:), 'LineStyle', ls, 'LineWidth', larg(ls, lw), 'Marker', mk, ...
                     'MarkerSize', 6, 'MarkerFaceColor', 'w', 'MarkerIndices', mi, 'DisplayName', sprintf('Ens. %d', i));
    figure(Fv); plot(ts(ms), w(ms), '-', 'Color', cores(i,:), 'LineWidth', lw, 'DisplayName', sprintf('Sim. %d', i));
                plot(te(me), X(me,2), 'Color', cores(i,:), 'LineStyle', ls, 'LineWidth', larg(ls, lw), 'Marker', mk, ...
                     'MarkerSize', 6, 'MarkerFaceColor', 'w', 'MarkerIndices', mi, 'DisplayName', sprintf('Ens. %d', i));
end
figure(Fa); xlabel('Tempo (s)'); ylabel('Ângulo (°)'); legend('Location','best','NumColumns',2); xlim([0 T_plot]);
exportgraphics(Fa, fullfile('Figuras','sim10s_angulo.pdf'), 'ContentType','vector');
exportgraphics(Fa, fullfile('Figuras','sim10s_angulo.png'), 'Resolution',200);
figure(Fv); xlabel('Tempo (s)'); ylabel('Velocidade angular (°/s)'); legend('Location','best','NumColumns',2); xlim([0 T_plot]);
exportgraphics(Fv, fullfile('Figuras','sim10s_velocidade.pdf'), 'ContentType','vector');
exportgraphics(Fv, fullfile('Figuras','sim10s_velocidade.png'), 'Resolution',200);

%% Funcoes locais
function [ls, mk] = estiloLinha(k)
% Estilo da k-esima curva: tracos diferentes e, a partir da 5a, marcadores.
    LS = {'-', '--', '-.', ':', '-', '--', '-.', ':'};
    MK = {'none','none','none','none','o','s','^','d'};
    j = mod(k-1, numel(LS)) + 1;  ls = LS{j};  mk = MK{j};
end
function [ls, mk] = estiloMedido(k)
% Estilos das curvas dos ensaios (as simuladas sao sempre linha continua).
    LS = {'--', '-.', ':', '--', '-.'};
    MK = {'none','none','none','s','^'};
    j = mod(k-1, numel(LS)) + 1;  ls = LS{j};  mk = MK{j};
end
function w = larg(ls, lw)
% O pontilhado fica mais legivel um pouco mais grosso.
    w = lw;  if strcmp(ls, ':'), w = 1.25*lw; end
end
function tb = tBanda(t, th, ref, banda)
    f = find(abs(th - ref) > banda, 1, 'last');
    if isempty(f), tb = 0; else, tb = t(min(f+1, numel(t))); end
end
function v = cel2num(x)
    if isa(x,'datetime'), v = day(x) + month(x)/100;
    elseif isnumeric(x), v = double(x);
    elseif ischar(x) || isstring(x), v = str2double(strrep(string(x), ',', '.'));
    else, v = NaN; end
end