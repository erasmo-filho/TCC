%% ANALISE_ENSAIOS  Telemetria do robo autoequilibrante: graficos + indicadores
% Versao revisada para o Capitulo 5 (comentarios da banca):
%   - as figuras mostram apenas os primeiros 4 s de cada ensaio (t_janela);
%   - o ensaio de 20 s tem tambem figuras ampliadas (zoom) de 1,5 s, para angulo e PWM;
%   - linhas mais grossas e um estilo de linha diferente para cada teste
%     (distinguiveis mesmo em impressao em preto e branco);
%   - os arquivos saem com os mesmos nomes usados no .tex do Capitulo 5.
% Os INDICADORES (tabelas do capitulo) continuam calculados sobre o registro
% completo de cada ensaio (400 e 200 amostras), e nao apenas sobre a janela mostrada.
% Substitui testes_sem_pertubacao.m e testes_inicio_inclinado.m.
% Colunas esperadas em cada aba: Angulo (graus) | Vel. Angular (graus/s) | PWM (contagens)
clc; clear; close all;

%% ------------------------- CONFIGURACAO ---------------------------------
Ts         = 0.05;    % periodo de amostragem do log (s)
theta_ref  = -3.6;    % angulo de referencia do firmware (graus)
PWM_SAT    = 4799;    % valor maximo do duty (saturacao)
banda      = 2.0;     % banda de acomodacao (+- graus) em torno do angulo final
t_final    = 3.0;     % janela final (s) usada para estimar o angulo de regime
saveFigs   = true;    % salva PDF/PNG em ./figuras_resultados
figPos     = [100 100 900 220];  % [x y largura altura] em pixels de cada figura
folgaLeg   = 0.35;    % fracao extra do eixo y, abaixo dos dados, reservada para a legenda

t_janela   = 4.0;         % janela mostrada nas figuras, a partir de t = 0 (s)
t_zoom     = [2.0 3.5];   % janela das figuras ampliadas (1,5 s), ensaio de 20 s
lw         = 2.2;         % espessura das curvas (pontos)
lwRef      = 1.0;         % espessura das linhas de referencia (theta_ref e +-4799)
passosMarc = 12;          % numero aproximado de marcadores por curva (estilos com marcador)

ensaios = struct( ...
  'arquivo',    {'sem_perturbacao_20s.xlsx', 'inicio_inclinado_10s.xlsx'}, ...
  'rotulo',     {'sem_perturbacao_20s',      'inicio_inclinado_10s'}, ...
  'nome',       {'Sem perturbação (20 s)',   'Início inclinado (10 s)'}, ...  % texto dos titulos
  'sufixoFig',  {'sem_perturbacao_20s',      'inclinado_10s'}, ...            % sufixo do nome do arquivo da figura
  'zoomSufixo', {'20s',                      ''}, ...                         % vazio = sem figuras ampliadas
  'N',          {400,                        200});   % amostras esperadas por teste
paginas = compose('Teste_%d', 1:5);

% Grandezas plotadas: prefixo do arquivo da figura, rotulo do eixo y e titulo
grandezas = struct( ...
  'prefixo', {'ang',        'vel_ang',            'pwm'}, ...
  'ylabel',  {'Ângulo (°)', 'Vel. angular (°/s)', 'PWM (contagens)'}, ...
  'titulo',  {'Ângulo',     'Velocidade angular', 'PWM'});

if saveFigs && ~exist('figuras_resultados','dir'), mkdir('figuras_resultados'); end

%% ------------------------- LOOP PRINCIPAL -------------------------------
for e = 1:numel(ensaios)
    E = ensaios(e);

    M    = zeros(numel(paginas), 9);   % matriz de indicadores
    tAll = cell(numel(paginas),1);
    dAll = cell(numel(paginas),3);     % {ang, vel, pwm} de cada teste

    for i = 1:numel(paginas)
        [ang, vel, pwm] = lerTeste(E.arquivo, paginas{i});
        if numel(ang) ~= E.N
            warning('%s/%s: %d amostras (esperado %d).', E.arquivo, paginas{i}, numel(ang), E.N);
        end
        t = (0:numel(ang)-1)' * Ts;
        tAll{i} = t;  dAll{i,1} = ang;  dAll{i,2} = vel;  dAll{i,3} = pwm;

        % ---- indicadores (registro completo) ----
        nfin   = round(t_final/Ts);
        a_ss   = mean(ang(end-nfin+1:end));            % angulo de regime
        fora   = find(abs(ang - a_ss) > banda, 1, 'last');
        if isempty(fora), t_acom = 0; else, t_acom = t(min(fora+1,end)); end
        M(i,:) = [ ang(1), a_ss, ...
                   sqrt(mean((ang - theta_ref).^2)), ...   % RMS do erro em relacao a theta_ref
                   std(ang), ...                           % dispersao em torno da media
                   max(abs(ang)), ...
                   sqrt(mean(vel.^2)), ...
                   mean(abs(pwm)), ...
                   sum(abs(pwm) >= PWM_SAT), ...           % amostras saturadas
                   t_acom ];
    end

    % ---- uma figura individual por grandeza (primeiros t_janela segundos) ----
    for g = 1:numel(grandezas)
        G   = grandezas(g);
        fig = desenharGrandeza(tAll, dAll, g, G, [G.titulo ' - ' E.nome], [0 t_janela], ...
                  theta_ref, PWM_SAT, figPos, folgaLeg, lw, lwRef, Ts, passosMarc);
        if saveFigs
            salvarFigura(fig, fullfile('figuras_resultados', [G.prefixo '_' E.sufixoFig]));
        end
    end

    % ---- figuras ampliadas (zoom): angulo e PWM, somente no ensaio de 20 s ----
    if ~isempty(E.zoomSufixo)
        for g = [1 3]
            G   = grandezas(g);
            fig = desenharGrandeza(tAll, dAll, g, G, [G.titulo ' - ' E.nome ' (detalhe)'], t_zoom, ...
                      theta_ref, PWM_SAT, figPos, folgaLeg, lw, lwRef, Ts, passosMarc);
            if saveFigs
                salvarFigura(fig, fullfile('figuras_resultados', [G.prefixo '_zoom_' E.zoomSufixo]));
            end
        end
    end

    % ---- tabela de indicadores ----
    T = array2table(M, 'VariableNames', {'Ang_inicial','Ang_regime','RMS_erro_ref','Desvio', ...
        'Max_abs_ang','RMS_vel','PWM_medio_abs','N_saturadas','T_acomod'}, ...
        'RowNames', paginas);
    disp(E.rotulo); disp(T);
    fprintf('Media dos 5 testes:\n'); disp(array2table(mean(M,1), 'VariableNames', T.Properties.VariableNames));
    writetable(T, fullfile('figuras_resultados', [E.rotulo '_indicadores.csv']), 'WriteRowNames', true);
end

%% ------------------------- FUNCOES LOCAIS -------------------------------
function fig = desenharGrandeza(tAll, dAll, g, G, titulo, janela, theta_ref, PWM_SAT, ...
                                figPos, folgaLeg, lw, lwRef, Ts, passosMarc)
% Desenha uma grandeza (coluna g de dAll) dos testes em tAll, na janela de tempo dada.
    n     = numel(tAll);
    cores = lines(n);
    fig   = figure('Name', titulo, 'Color', 'w', 'Position', figPos);
    ax    = axes(fig); hold(ax,'on'); grid(ax,'on'); box(ax,'on');
    set(ax, 'FontSize', 10);
    passo = max(1, round(diff(janela)/Ts/passosMarc));
    ymin  = inf;  ymax = -inf;
    for i = 1:n
        t   = tAll{i};  y = dAll{i,g};
        idx = (t >= janela(1)) & (t <= janela(2));
        [ls, mk] = estiloLinha(i);
        lwi = lw;  if strcmp(ls, ':'), lwi = 1.25*lw; end   % pontilhado fica mais legivel mais grosso
        plot(ax, t(idx), y(idx), 'Color', cores(i,:), 'LineStyle', ls, 'LineWidth', lwi, ...
             'Marker', mk, 'MarkerSize', 6, 'MarkerFaceColor', 'w', ...
             'MarkerIndices', 1:passo:nnz(idx), 'DisplayName', sprintf('Teste %d', i));
        ymin = min(ymin, min(y(idx)));  ymax = max(ymax, max(y(idx)));
    end
    if g == 1
        yline(ax, theta_ref, '--k', '\theta_{ref}', 'LineWidth', lwRef, 'HandleVisibility','off');
        ymin = min(ymin, theta_ref);  ymax = max(ymax, theta_ref);
    elseif g == 3
        yline(ax,  PWM_SAT, '--r', '', 'LineWidth', lwRef, 'HandleVisibility','off');
        yline(ax, -PWM_SAT, '--r', '', 'LineWidth', lwRef, 'HandleVisibility','off');
        ymin = min(ymin, -PWM_SAT);  ymax = max(ymax, PWM_SAT);
    end
    xlabel(ax,'Tempo (s)'); ylabel(ax, G.ylabel); title(ax, titulo);
    xlim(ax, janela);
    pad  = 0.06*(ymax - ymin);
    ymin = ymin - pad;  ymax = ymax + pad;
    % abre folga na parte de baixo do eixo y para a legenda nao cobrir as curvas
    ylim(ax, [ymin - folgaLeg*(ymax - ymin), ymax]);
    legend(ax, 'show', 'Location', 'southeast', 'NumColumns', n, 'FontSize', 9);
end

function [ls, mk] = estiloLinha(k)
% Estilo da k-esima curva: tracos diferentes e, a partir da 5a, marcadores.
% As 5 primeiras combinacoes sao distinguiveis em impressao em preto e branco.
    LS = {'-', '--', '-.', ':', '-', '--', '-.', ':'};
    MK = {'none','none','none','none','o','s','^','d'};
    j  = mod(k-1, numel(LS)) + 1;
    ls = LS{j};  mk = MK{j};
end

function salvarFigura(fig, base)
    exportgraphics(fig, [base '.pdf'], 'ContentType','vector');
    exportgraphics(fig, [base '.png'], 'Resolution',200);
end

function [ang, vel, pwm] = lerTeste(arquivo, pagina)
% Le uma aba tolerando: cabecalho opcional, numeros guardados como texto e
% celulas que o Excel converteu em data (ex.: "22.04" virou 22/abr).
    C = readcell(arquivo, 'Sheet', pagina);
    if (ischar(C{1,1}) || isstring(C{1,1})) && isnan(str2double(string(C{1,1})))
        C(1,:) = [];                 % cabecalho textual ("Angulo"); o arquivo inclinado nao tem
    end
    n = size(C,1);  X = nan(n,3);
    for r = 1:n
        for c = 1:3
            X(r,c) = celulaParaNumero(C{r,c});
        end
    end
    if any(isnan(X(:)))
        warning('%s/%s: %d celulas invalidas.', arquivo, pagina, nnz(isnan(X)));
    end
    ang = X(:,1); vel = X(:,2); pwm = X(:,3);
end

function v = celulaParaNumero(x)
    if isa(x,'datetime')            % "dd.mm" lido como data -> dia + mes/100
        v = day(x) + month(x)/100;
    elseif isnumeric(x)
        v = double(x);
    elseif ischar(x) || isstring(x)
        v = str2double(strrep(string(x), ',', '.'));
    else
        v = NaN;
    end
end