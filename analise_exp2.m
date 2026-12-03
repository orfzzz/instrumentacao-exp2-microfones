%% Experimento 2: microfones de medição em câmara reverberante
% Análise completa, na ordem dos itens pedidos nos resultados (1 a 9).
% Dados (pasta dados/): calibracao_ajuste_indireto.mat e as medições de cada mic.,
% medicoes_mic_livre_4189.mat e medicoes_mic_difuso_4942.mat.
% Curvas dos microfones: CD do Microphone Viewer da B&K, que não está no repositório
% (ver o README); os arquivos usados vão em dados/microphone_viewer/.
% Requer a ITA-Toolbox no path (os sinais são objetos itaAudio).
% Figuras salvas em figs/ (PDF para os slides e PNG para conferir).
%
% Convenção: "resposta" R(f) = quanto o mic. lê a mais que a pressão real [dB].
% Para corrigir, SUBTRAI-SE a resposta do espectro medido.

clear; clc; close all
pastaCodigos = fileparts(mfilename('fullpath'));
cd(pastaCodigos);                                % trabalha na pasta do script

% Figuras a gerar: 'todas', {} (nenhuma) ou uma lista de nomes, ex.: {'item7_efeito_sala'}.
% Os cálculos e as tabelas impressas rodam sempre.
FIGURAS = 'todas';
gera = @(nome) (ischar(FIGURAS) && strcmp(FIGURAS, 'todas')) || any(strcmp(FIGURAS, nome));

pref = 2e-5;                                     % [Pa]
fs = 51200;                                      % [Hz]
C = load(fullfile('dados', 'calibracao_ajuste_indireto.mat'));
D = load(fullfile('dados', 'medicoes_mic_livre_4189.mat'));
D.meas_difuso = getfield(load(fullfile('dados', 'medicoes_mic_difuso_4942.mat')), 'meas_difuso');
FC = struct('livre', C.FC_mic1, 'difuso', C.FC_mic2);   % ajuste indireto salvo no dia
mics = {'livre', 'difuso'};
nomeMic = struct('livre', '4189 (mic. livre)', 'difuso', '4942 (mic. difuso)');
posicoes = {'proximo', 'distante'};
nomePos = struct('proximo', 'Posição próxima', 'distante', 'Posição distante');
casos = {'proximo_sWS_sFC', 'proximo_cWS_sFC', 'distante_sWS_sFC', 'distante_cWS_sFC'};
[~, cor] = nova_figura(1, 1); close              % só para ter a paleta

%% Ajuste indireto: o calibrador gera 1 Pa (94 dB) em 1 kHz
% O FC salvo no dia foi calculado pela componente mais alta da FFT: FC = 1 Pa / p_max.
% Como o tom não cai exatamente numa componente, p_max fica um pouco abaixo de 1 Pa
% e o FC sai ~1 dB acima do ideal (vazamento espectral); confere-se pelo valor eficaz.
calib = {C.calib_measurement_1_sFC.time, C.calib_measurement_2_sFC.time};
FCv = [FC.livre, FC.difuso];
fprintf('Ajuste indireto\n%-20s %10s %10s %8s %14s\n', 'mic', 'p_max', 'NPS p_max', 'FC', 'NPS eficaz c/ FC')
espCal = cell(1, 2);
for k = 1:2
    x = calib{k} - mean(calib{k});
    [f, P] = espectro_potencia(x, fs);
    espCal{k} = struct('f', f, 'p', sqrt(P));    % valor eficaz de cada componente [Pa]
    pMax = max(espCal{k}.p);
    fprintf('%-20s %8.4f Pa %7.2f dB %8.4f %11.2f dB\n', nomeMic.(mics{k}), pMax, 20*log10(pMax/pref), ...
        FCv(k), 20*log10(FCv(k) * rms(x) / pref))
end

if gera('calib_tempo')                           % 5 ms (cinco períodos) a partir de t = 1 s
    [fig, cor] = nova_figura(30, 12);
    t = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
    n = round(1*fs) + (0:round(5e-3*fs));
    tms = 1e3 * (n - n(1)) / fs;
    for k = 1:2
        ax = nexttile(t); hold(ax, 'on')
        plot(ax, tms, calib{k}(n), 'Color', cor.medido)
        plot(ax, tms, FCv(k) * calib{k}(n), 'Color', cor.corrigido)
        yline(ax, [-1 1] * sqrt(2), '--', 'Color', cor.referencia, 'LineWidth', 2)
        ylim(ax, [-2 2]); xlabel(ax, 'Tempo [ms]'); ylabel(ax, 'Pressão [Pa]'); title(ax, nomeMic.(mics{k}))
        legend(ax, 'Sem FC', sprintf('Com FC = %.4f', FCv(k)), 'Pico de 1 Pa eficaz', 'Location', 'southoutside', 'Orientation', 'horizontal')
    end
    salvar_figura(fig, 'calib_tempo')
end

if gera('calib_espectro')                        % os dois microfones lado a lado
    [fig, cor] = nova_figura(30, 13);
    t = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
    for k = 1:2
        ax = nexttile(t);
        espectro_calibrador(ax, espCal{k}, FCv(k), cor)
        yline(ax, 1, '--', 'Color', cor.referencia, 'LineWidth', 1.5)
        title(ax, nomeMic.(mics{k})); legend(ax, 'Sem FC', 'Com FC', 'Referência: 1 Pa', 'Location', 'southwest')
    end
    salvar_figura(fig, 'calib_espectro')
end

arquivos = {'calib_detalhe_4189', 'calib_detalhe_4942'};
for k = 1:2                                      % espectro inteiro com o tom de 1 kHz ampliado
    if ~gera(arquivos{k}), continue; end
    f = espCal{k}.f;  p = espCal{k}.p;
    [pMax, iMax] = max(p);
    [fig, cor] = nova_figura(28, 13);
    ax = axes(fig, 'Position', [0.08 0.14 0.89 0.74]);
    espectro_calibrador(ax, espCal{k}, FCv(k), cor)
    title(ax, nomeMic.(mics{k})); legend(ax, 'Sem FC', 'Com FC', 'Location', 'northeast')

    ai = axes(fig, 'Position', [0.18 0.50 0.30 0.32], 'FontSize', 10); hold(ai, 'on')
    s = abs(f - f(iMax)) <= 0.45;                % componentes em torno de 1 kHz, escala linear
    stem(ai, f(s), FCv(k) * p(s), 'Color', cor.corrigido, 'LineWidth', 1.5, 'MarkerFaceColor', cor.corrigido)
    stem(ai, f(s), p(s), 'Color', cor.medido, 'LineWidth', 1.5, 'MarkerFaceColor', cor.medido)
    yline(ai, 1, '--', 'Referência: 1 Pa', 'Color', cor.referencia, 'LineWidth', 1.5, ...
        'LabelHorizontalAlignment', 'left', 'FontSize', 10)
    xlim(ai, f(iMax) + [-0.5 0.5]); ylim(ai, [0 1.2])
    xlabel(ai, 'Frequência [Hz]'); ylabel(ai, '|p| [Pa]')
    texto = @(v) strrep(sprintf('%.3f Pa', v), '.', ',');
    text(ai, f(iMax) + 0.08, FCv(k) * pMax, texto(FCv(k) * pMax), 'Color', cor.corrigido, 'FontSize', 10, 'VerticalAlignment', 'bottom')
    text(ai, f(iMax) + 0.08, pMax, texto(pMax), 'Color', cor.medido, 'FontSize', 10, 'VerticalAlignment', 'top')
    salvar_figura(fig, arquivos{k})
end

%% Curvas do fabricante, de 20 Hz a 20 kHz (abaixo de 200 Hz a correção é 0 dB)
fK = logspace(log10(20), log10(20000), 600)';
K = correcoes_mics(fK);
L_ = {'L', 'D'};                                 % prefixos: L = 4189, D = 4942
fTab = [1000 4000 8000 10000 16000]';
Kt = correcoes_mics(fTab);
disp(table(fTab, Kt.L_livre - Kt.L_pressao, Kt.L_difuso - Kt.L_pressao, Kt.D_livre - Kt.D_pressao, ...
    Kt.D_difuso - Kt.D_pressao, Kt.L_difuso - Kt.L_livre, Kt.protetor, 'VariableNames', ...
    {'f_Hz', 'L_livre_pressao', 'L_difuso_pressao', 'D_livre_pressao', 'D_difuso_pressao', 'L_troca', 'protetor'}))

%% Item 1: correção da sensibilidade para o ajuste feito em pressão
% O calibrador gera um campo de PRESSÃO em 1 kHz. Em 1 kHz as respostas nos três campos
% coincidem, então o mesmo FC vale em qualquer campo; nas outras frequências, a
% sensibilidade no campo X difere da de pressão por R_X - R_pressão.
if gera('item1_respostas_mics')
    [fig, cor] = nova_figura(30, 12);
    t = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
    for k = 1:2
        ax = nexttile(t); hold(ax, 'on')
        plot(ax, fK, K.([L_{k} '_pressao']), 'Color', cor.pressao)
        plot(ax, fK, K.([L_{k} '_livre']),   'Color', cor.livre)
        plot(ax, fK, K.([L_{k} '_difuso']),  'Color', cor.difuso)
        xline(ax, 1000, '--', 'Color', cor.referencia, 'LineWidth', 1.5)
        eixo_freq(ax); ylim(ax, [-12 6]); title(ax, nomeMic.(mics{k})); ylabel(ax, 'Resposta [dB]')
        legend(ax, 'Campo de pressão', ['Campo livre (0' char(176) ')'], 'Campo difuso', 'Ajuste em 1 kHz', 'Location', 'southwest')   % char(176) = grau
    end
    salvar_figura(fig, 'item1_respostas_mics')
end
if gera('item1_correcao_sensibilidade')
    [fig, cor] = nova_figura(30, 12);
    t = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
    for k = 1:2
        ax = nexttile(t); hold(ax, 'on')
        plot(ax, fK, K.([L_{k} '_livre'])  - K.([L_{k} '_pressao']), 'Color', cor.livre)
        plot(ax, fK, K.([L_{k} '_difuso']) - K.([L_{k} '_pressao']), 'Color', cor.difuso)
        yline(ax, 0, 'HandleVisibility', 'off')
        xline(ax, 1000, '--', 'Color', cor.referencia, 'LineWidth', 1.5)
        eixo_freq(ax); ylim(ax, [-1 13]); title(ax, nomeMic.(mics{k})); ylabel(ax, 'Correção da sensibilidade [dB]')
        legend(ax, ['Campo livre (0' char(176) ') - pressão'], 'Campo difuso - pressão', 'Ajuste em 1 kHz', 'Location', 'northwest')
    end
    salvar_figura(fig, 'item1_correcao_sensibilidade')
end

%% Item 2: correções do mic. livre (4189) na câmara reverberante
% Troca de campo: tira-se a resposta em campo livre e põe-se a de campo difuso.
% Correção a somar = -(R_difuso - R_livre); com protetor, soma-se também -R_protetor.
if gera('item2_correcoes_4189')
    [fig, cor] = nova_figura(18, 12);
    ax = axes(fig); hold(ax, 'on')
    plot(ax, fK, -(K.L_difuso - K.L_livre), 'Color', cor.difuso)
    plot(ax, fK, -K.protetor, 'Color', cor.protetor)
    plot(ax, fK, -(K.L_difuso - K.L_livre + K.protetor), '--', 'Color', cor.corrigido)
    eixo_freq(ax); ylim(ax, [-1 10]); ylabel(ax, 'Correção a somar [dB]')
    legend(ax, ['Campo livre ' char(8594) ' difuso'], 'Protetor de vento (UA 0237)', 'Total com protetor', 'Location', 'northwest')   % char(8594) = seta
    salvar_figura(fig, 'item2_correcoes_4189')
end

%% Item 3: correção do mic. difuso (4942) para o protetor de vento
% O 4942 já é o mic. certo para a sala; só o protetor precisa ser corrigido.
if gera('item3_correcao_4942_protetor')
    [fig, cor] = nova_figura(18, 12);
    ax = axes(fig); hold(ax, 'on')
    plot(ax, fK, -K.protetor, 'Color', cor.protetor)
    eixo_freq(ax); ylim(ax, [-1 3]); ylabel(ax, 'Correção a somar [dB]')
    legend(ax, 'Protetor de vento (UA 0237)', 'Location', 'northwest')
    salvar_figura(fig, 'item3_correcao_4942_protetor')
end

%% Item 4: cadeia de medição, desenhada em cadeia_medicao.py

%% Níveis em bandas de 1/3 de oitava (base 10), de 50 Hz a 16 kHz
% A curva do atuador do 4942 vai só até 20 kHz, por isso a última banda é a de 16 kHz.
% Cada banda soma a potência das componentes da FFT; a correção é aplicada em cada componente.
% Também em 1/12 de oitava: a mesma série de frequências das curvas do Microphone Viewer.
fc = 1000 * 10.^((-13:12)/10);
fInf = fc * 10^(-1/20);  fSup = fc * 10^(1/20);
fc12 = 1000 * 10.^((-52:48)/40);                 % 50 Hz a 16 kHz
L = struct();                                    % L.(mic).(caso).medido / .corrigido [dB], 1/3 de oitava
L12 = struct();                                  % o mesmo em 1/12 de oitava
for m = 1:2
    for c = 1:numel(casos)
        [f, P] = espectro_potencia(FC.(mics{m}) * D.(['meas_' mics{m}]).(casos{c}).time, fs);
        R = resposta_a_tirar(f, mics{m}, casos{c});
        L.(mics{m}).(casos{c}).medido      = niveis_bandas(f, P, fInf, fSup, pref);
        L.(mics{m}).(casos{c}).corrigido   = niveis_bandas(f, P .* 10.^(-R/10), fInf, fSup, pref);
        L12.(mics{m}).(casos{c}).medido    = niveis_bandas(f, P, fc12 * 10^(-1/80), fc12 * 10^(1/80), pref);
        L12.(mics{m}).(casos{c}).corrigido = niveis_bandas(f, P .* 10.^(-R/10), fc12 * 10^(-1/80), fc12 * 10^(1/80), pref);
    end
end

% Banda estreita (Welch, janela de 2^13 amostras: df = 6,25 Hz)
janela = 2^13;
Pw = struct();                                   % [Pa^2/Hz]
for m = 1:2
    for c = 1:numel(casos)
        [Pw.(mics{m}).(casos{c}), fw] = pwelch(FC.(mics{m}) * D.(['meas_' mics{m}]).(casos{c}).time, ...
            hann(janela), janela/2, janela, fs);
    end
end
W = correcoes_mics(fc');  W = W.protetor';  W(isnan(W)) = 0;   % efeito do protetor (B&K) por banda

ticks = [63 125 250 500 1e3 2e3 4e3 8e3 16e3];
eixoX = @(ax) set(ax, 'XScale', 'log', 'XLim', [45 18000], 'XTick', ticks, ...
    'XTickLabel', {'63','125','250','500','1k','2k','4k','8k','16k'});
yNPS = ['NPS [dB ref. 20 ' char(181) 'Pa]'];    % char(181) = mi
xF = 'Frequência central de 1/3 de oitava [Hz]';
banda = @(f0) find(abs(fc - f0) == min(abs(fc - f0)));   % índice da banda mais próxima

%% Item 5: troca da correção de campo do mic. livre, comparada com o mic. difuso
% Conferência do sinal: com a correção somada (sinal trocado), a diferença deve piorar.
acima1k = fc >= 1000;
fprintf('\nItem 5: 4189 - 4942 nas bandas de 1 a 16 kHz (média +/- desvio) [dB]\n')
for c = 1:numel(casos)
    Ll = L.livre.(casos{c});  Ld = L.difuso.(casos{c}).medido;
    d = {Ll.medido - Ld, Ll.corrigido - Ld, 2*Ll.medido - Ll.corrigido - Ld};
    fprintf('%-18s medido %+5.2f +/- %.2f | corrigido %+5.2f +/- %.2f | sinal trocado %+5.2f +/- %.2f\n', casos{c}, ...
        mean(d{1}(acima1k)), std(d{1}(acima1k)), mean(d{2}(acima1k)), std(d{2}(acima1k)), mean(d{3}(acima1k)), std(d{3}(acima1k)))
end
fprintf('Banda     4189-4942 medido   corrigido   (posição distante, sem protetor)\n')
for f0 = [1000 4000 8000 12500 16000]
    i = banda(f0);
    fprintf('%6.0f   %+12.2f   %+9.2f\n', fc(i), L.livre.distante_sWS_sFC.medido(i) - L.difuso.distante_sWS_sFC.medido(i), ...
        L.livre.distante_sWS_sFC.corrigido(i) - L.difuso.distante_sWS_sFC.medido(i))
end

if gera('item5_troca_correcao')
    [fig, cor] = nova_figura(30, 12);
    t = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
    for p = 1:2
        caso = [posicoes{p} '_sWS_sFC'];
        ax = nexttile(t); hold(ax, 'on')
        plot(ax, fc, L.livre.(caso).medido,    '-o', 'Color', cor.medido,    'MarkerSize', 4)
        plot(ax, fc, L.livre.(caso).corrigido, '-o', 'Color', cor.corrigido, 'MarkerSize', 4)
        plot(ax, fc, L.difuso.(caso).medido,   '-s', 'Color', cor.difuso,    'MarkerSize', 4)
        eixoX(ax); ylim(ax, [55 95]); title(ax, [nomePos.(posicoes{p}) ', sem protetor'])
        xlabel(ax, xF); ylabel(ax, yNPS)
        legend(ax, '4189 medido', ['4189 corrigido (livre ' char(8594) ' difuso)'], '4942 medido (mic. correto)', 'Location', 'southwest')
    end
    salvar_figura(fig, 'item5_troca_correcao')
end
% A mesma troca em banda estreita e em 1/12 de oitava (resolução das curvas do fabricante)
if gera('item5_troca_banda_estreita')
    [fig, cor] = nova_figura(30, 12);
    t = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
    for p = 1:2
        caso = [posicoes{p} '_sWS_sFC'];
        R = resposta_a_tirar(fw, 'livre', caso);
        ax = nexttile(t); hold(ax, 'on')
        plot(ax, fw, 10*log10(Pw.livre.(caso) / pref^2),                'Color', cor.medido,    'LineWidth', 1)
        plot(ax, fw, 10*log10(Pw.livre.(caso) .* 10.^(-R/10) / pref^2), 'Color', cor.corrigido, 'LineWidth', 1)
        plot(ax, fw, 10*log10(Pw.difuso.(caso) / pref^2),               'Color', cor.difuso,    'LineWidth', 1)
        set(ax, 'XScale', 'log', 'XLim', [45 18000], 'XTick', ticks, 'XTickLabel', {'63','125','250','500','1k','2k','4k','8k','16k'})
        ylim(ax, [10 75]); title(ax, [nomePos.(posicoes{p}) ', sem protetor'])
        xlabel(ax, 'Frequência [Hz]'); ylabel(ax, ['DEP [dB ref. 20 ' char(181) 'Pa' char(178) '/Hz]'])
        legend(ax, '4189 medido', ['4189 corrigido (livre ' char(8594) ' difuso)'], '4942 medido (mic. correto)', 'Location', 'southwest')
    end
    salvar_figura(fig, 'item5_troca_banda_estreita')
end
if gera('item5_troca_1_12_oitava')
    [fig, cor] = nova_figura(30, 12);
    t = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
    for p = 1:2
        caso = [posicoes{p} '_sWS_sFC'];
        ax = nexttile(t); hold(ax, 'on')
        plot(ax, fc12, L12.livre.(caso).medido,    '-o', 'Color', cor.medido,    'MarkerSize', 3)
        plot(ax, fc12, L12.livre.(caso).corrigido, '-o', 'Color', cor.corrigido, 'MarkerSize', 3)
        plot(ax, fc12, L12.difuso.(caso).medido,   '-s', 'Color', cor.difuso,    'MarkerSize', 3)
        eixoX(ax); ylim(ax, [50 90]); title(ax, [nomePos.(posicoes{p}) ', sem protetor'])
        xlabel(ax, 'Frequência central de 1/12 de oitava [Hz]'); ylabel(ax, yNPS)
        legend(ax, '4189 medido', ['4189 corrigido (livre ' char(8594) ' difuso)'], '4942 medido (mic. correto)', 'Location', 'southwest')
    end
    salvar_figura(fig, 'item5_troca_1_12_oitava')
end
fprintf('\nItem 5: 1/3 - 1/12 de oitava, mic. difuso, posição distante, nível médio das bandas: %.1f dB\n', ...
    mean(L.difuso.distante_sWS_sFC.medido) - mean(L12.difuso.distante_sWS_sFC.medido))
% Todas as condições, com correção, junto da medição com o mic. correto (difuso sem protetor)
if gera('item5_todas_condicoes')
    [fig, cor] = nova_figura(30, 12);
    t = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
    for p = 1:2
        pos = posicoes{p};
        ax = nexttile(t); hold(ax, 'on')
        plot(ax, fc, L.difuso.([pos '_sWS_sFC']).medido,    '-s', 'Color', cor.medido,   'MarkerSize', 4)
        plot(ax, fc, L.difuso.([pos '_cWS_sFC']).corrigido, '-s', 'Color', cor.difuso,   'MarkerSize', 4)
        plot(ax, fc, L.livre.([pos '_sWS_sFC']).corrigido,  '-o', 'Color', cor.livre,    'MarkerSize', 4)
        plot(ax, fc, L.livre.([pos '_cWS_sFC']).corrigido,  '-o', 'Color', cor.protetor, 'MarkerSize', 4)
        eixoX(ax); ylim(ax, [55 95]); title(ax, nomePos.(pos))
        xlabel(ax, xF); ylabel(ax, yNPS)
        legend(ax, 'Mic. correto: difuso sem protetor', 'Difuso com protetor (corrigido)', 'Livre sem protetor (corrigido)', ...
            'Livre com protetor (corrigido)', 'Location', 'southwest')
    end
    salvar_figura(fig, 'item5_todas_condicoes')
end

%% Item 6: posições próxima e distante (sem protetor, corrigido)
if gera('item6_proximo_distante')
    [fig, cor] = nova_figura(30, 12);
    t = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
    for m = 1:2
        ax = nexttile(t); hold(ax, 'on')
        plot(ax, fc, L.(mics{m}).proximo_sWS_sFC.corrigido,  '-o', 'Color', cor.proxima,  'MarkerSize', 4)
        plot(ax, fc, L.(mics{m}).distante_sWS_sFC.corrigido, '-s', 'Color', cor.distante, 'MarkerSize', 4)
        eixoX(ax); ylim(ax, [55 95]); title(ax, nomeMic.(mics{m}))
        xlabel(ax, xF); ylabel(ax, yNPS); legend(ax, 'Posição próxima', 'Posição distante', 'Location', 'southwest')
    end
    salvar_figura(fig, 'item6_proximo_distante')
end

%% Item 7: efeito da sala, diferença próxima - distante no mesmo mic.
% A correção de campo é a mesma nas duas posições e se cancela: basta o nível medido.
fprintf('\nItem 7: próxima - distante [dB]\nBanda      4189     4942\n')
for f0 = [63 125 500 1000 2000 4000 8000 16000]
    i = banda(f0);
    fprintf('%6.0f  %+7.2f  %+7.2f\n', fc(i), L.livre.proximo_sWS_sFC.medido(i) - L.livre.distante_sWS_sFC.medido(i), ...
        L.difuso.proximo_sWS_sFC.medido(i) - L.difuso.distante_sWS_sFC.medido(i))
end
if gera('item7_efeito_sala')
    [fig, cor] = nova_figura(18, 12);
    ax = axes(fig); hold(ax, 'on')
    plot(ax, fc, L.livre.proximo_sWS_sFC.medido  - L.livre.distante_sWS_sFC.medido,  '-o', 'Color', cor.livre,  'MarkerSize', 4)
    plot(ax, fc, L.difuso.proximo_sWS_sFC.medido - L.difuso.distante_sWS_sFC.medido, '-s', 'Color', cor.difuso, 'MarkerSize', 4)
    yline(ax, 0, 'HandleVisibility', 'off')
    eixoX(ax); ylim(ax, [-2 10]); xlabel(ax, xF); ylabel(ax, 'NPS próximo - NPS distante [dB]')
    legend(ax, '4189 (mic. livre)', '4942 (mic. difuso)', 'Location', 'northeast')
    salvar_figura(fig, 'item7_efeito_sala')
end

%% Item 8: protetor de vento na posição próxima, medido e esperado (B&K, UA 0237)
if gera('item8_protetor_campo_proximo')
    [fig, cor] = nova_figura(30, 12);
    t = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
    for m = 1:2
        ax = nexttile(t); hold(ax, 'on')
        plot(ax, fc, L.(mics{m}).proximo_sWS_sFC.medido,     '-o', 'Color', cor.medido,   'MarkerSize', 4)
        plot(ax, fc, L.(mics{m}).proximo_cWS_sFC.medido,     '-s', 'Color', cor.protetor, 'MarkerSize', 4)
        plot(ax, fc, L.(mics{m}).proximo_sWS_sFC.medido + W, '--', 'Color', cor.referencia)
        eixoX(ax); ylim(ax, [55 95]); title(ax, [nomeMic.(mics{m}) ', posição próxima'])
        xlabel(ax, xF); ylabel(ax, yNPS)
        legend(ax, 'Sem protetor', 'Com protetor', 'Esperado com protetor (B&K)', 'Location', 'southwest')
    end
    salvar_figura(fig, 'item8_protetor_campo_proximo')
end
% Vento no sinal no tempo: apareceria como flutuação lenta da pressão, com o sinal inteiro
% deslocado para cima e depois para baixo. Conferência numérica: o valor eficaz abaixo
% de 20 Hz (onde a fonte emite pouco) em relação ao total.
[b, a] = butter(4, 20/(fs/2));
fprintf('\nItem 8: valor eficaz abaixo de 20 Hz / total, posição próxima [%%]\n')
if gera('item8_sinal_tempo')
    [fig, cor] = nova_figura(30, 13);
    t = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact', 'TileIndexing', 'columnmajor');   % uma coluna por mic.
end
for m = 1:2
    for ws = {'sWS', 'cWS'}
        x = FC.(mics{m}) * D.(['meas_' mics{m}]).(['proximo_' ws{1} '_sFC']).time;
        x = x - mean(x);
        xb = filtfilt(b, a, x);                     % parte abaixo de 20 Hz (filtrada no sinal todo)
        fprintf('%-7s %s: %.1f %%\n', mics{m}, ws{1}, 100 * rms(xb) / rms(x))
        if gera('item8_sinal_tempo')
            n = round(1*fs) + (0:round(2*fs));      % 2 s a partir de t = 1 s
            ax = nexttile(t); hold(ax, 'on')
            plot(ax, (n - n(1)) / fs, x(n), 'Color', cor.medido, 'LineWidth', 0.3)
            plot(ax, (n - n(1)) / fs, xb(n), 'Color', cor.proxima, 'LineWidth', 1)
            xlim(ax, [0 2]); ylim(ax, [-10 10]); xlabel(ax, 'Tempo [s]'); ylabel(ax, 'Pressão [Pa]')
            title(ax, [nomeMic.(mics{m}) ', ' strrep(strrep(ws{1}, 'sWS', 'sem protetor'), 'cWS', 'com protetor')])
            if m == 1 && strcmp(ws{1}, 'sWS')
                lg = legend(ax, {'Sinal gravado', 'Sinal filtrado (passa-baixas de 20 Hz)'}, ...
                    'Orientation', 'horizontal');
                lg.Layout.Tile = 'south';
            end
        end
    end
end
if gera('item8_sinal_tempo'), salvar_figura(fig, 'item8_sinal_tempo'); end

%% Item 9: comparações do efeito do protetor (com - sem), medido x B&K
fprintf('\nItem 9: efeito do protetor (com - sem), medido x B&K (UA 0237) [dB]\n')
fprintf('Banda    4189 próx  4189 dist  4942 próx  4942 dist    B&K\n')
for f0 = [1000 2000 4000 5000 8000 16000]
    i = banda(f0);
    dW = @(mic, pos) L.(mic).([pos '_cWS_sFC']).medido(i) - L.(mic).([pos '_sWS_sFC']).medido(i);
    fprintf('%6.0f   %+8.2f  %+9.2f  %+9.2f  %+9.2f  %+6.2f\n', fc(i), dW('livre','proximo'), ...
        dW('livre','distante'), dW('difuso','proximo'), dW('difuso','distante'), W(i))
end

% Pares gravados ao mesmo tempo: a placa grava os dois canais juntos e, nesse caso,
% os dois mics. captam o mesmo ruído da fonte (pico nítido na correlação cruzada).
% Serve para ver se o aumento com protetor aparece também no outro mic. do par.
fprintf('\nPico da correlação cruzada entre as gravações dos dois mics.\n%-18s', '')
fprintf('%-18s', casos{:}); fprintf('\n')
for i = 1:numel(casos)
    a = D.meas_difuso.(casos{i}).time;
    fprintf('%-18s', casos{i})
    for j = 1:numel(casos)
        b = D.meas_livre.(casos{j}).time;
        fprintf('%-18.3f', max(abs(xcorr(a - mean(a), b - mean(b), round(0.05*fs), 'coeff'))))
    end
    fprintf('\n')
end

% Banda estreita: o efeito do protetor tem forma de ressonância?
% Ressonância: pico em f0, largura a -3 dB definida pelo amortecimento (Q = f0/largura)
% e queda acima de f0. Num tubo fechado de comprimento L, f0 = c/(4L).
fprintf('\n%-7s %-9s %9s %9s %12s %6s %10s\n', 'mic', 'posição', 'f0 [Hz]', 'pico [dB]', 'largura [Hz]', 'Q', 'L=c/4f0')
H = struct();                                    % com - sem [dB], suavizado
for m = 1:2
    for p = 1:2
        mic = mics{m};  pos = posicoes{p};
        H.(mic).(pos) = smoothdata(10*log10(Pw.(mic).([pos '_cWS_sFC']) ./ Pw.(mic).([pos '_sWS_sFC'])), 'movmean', 9);
        s = fw > 2000 & fw < 8000;               % procura o pico na faixa do aumento
        [pico, i] = max(H.(mic).(pos) .* s - 100 * ~s);
        faixa = fw(H.(mic).(pos) >= pico - 3 & s);   % a até 3 dB do pico
        larg = max(faixa) - min(faixa);
        fprintf('%-7s %-9s %9.0f %9.1f %12.0f %6.1f %8.1f mm\n', mic, pos, fw(i), pico, larg, fw(i)/larg, 1e3*343/(4*fw(i)))
    end
end

ordem = {'difuso', 'livre'};                     % linhas da grade: 4942 em cima, 4189 embaixo
if gera('anomalia_banda_estreita')
    [fig, cor] = nova_figura(30, 18);
    t = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact');
    for m = 1:2
        for p = 1:2
            mic = ordem{m};  pos = posicoes{p};
            ax = nexttile(t); hold(ax, 'on')
            plot(ax, fw, 10*log10(Pw.(mic).([pos '_sWS_sFC']) / pref^2), 'Color', cor.medido,   'LineWidth', 1)
            plot(ax, fw, 10*log10(Pw.(mic).([pos '_cWS_sFC']) / pref^2), 'Color', cor.protetor, 'LineWidth', 1)
            set(ax, 'XScale', 'log', 'XLim', [500 20000], 'XTick', [500 1e3 2e3 4e3 8e3 16e3], ...
                'XTickLabel', {'500','1k','2k','4k','8k','16k'})
            ylim(ax, [20 70]); title(ax, [nomeMic.(mic) ', ' lower(nomePos.(pos))])
            xlabel(ax, 'Frequência [Hz]'); ylabel(ax, ['DEP [dB ref. 20 ' char(181) 'Pa' char(178) '/Hz]'])   % char(178) = ao quadrado
            legend(ax, 'Sem protetor', 'Com protetor', 'Location', 'southwest')
        end
    end
    salvar_figura(fig, 'anomalia_banda_estreita')
end
if gera('protetor_razao_com_sem')
    [fig, cor] = nova_figura(30, 12);
    t = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact');
    for m = 1:2
        ax = nexttile(t); hold(ax, 'on')
        plot(ax, fw, H.(ordem{m}).proximo,  'Color', cor.proxima)
        plot(ax, fw, H.(ordem{m}).distante, 'Color', cor.distante)
        yline(ax, 0, 'HandleVisibility', 'off')
        set(ax, 'XScale', 'log', 'XLim', [500 20000], 'XTick', [500 1e3 2e3 5e3 1e4 2e4], 'XTickLabel', {'500','1k','2k','5k','10k','20k'})
        ylim(ax, [-8 16]); title(ax, nomeMic.(ordem{m}))
        xlabel(ax, 'Frequência [Hz]'); ylabel(ax, 'Com protetor - sem protetor [dB]')
        legend(ax, 'Posição próxima', 'Posição distante', 'Location', 'northwest')
    end
    salvar_figura(fig, 'protetor_razao_com_sem')
end

%% Funções locais
function [f, P] = espectro_potencia(x, fs)
% Espectro unilateral de potência [Pa^2] por componente, sem a componente DC.
N = numel(x);
X = fft(x(:)) / N;
P = 2 * abs(X(2:floor(N/2))).^2;
f = (1:floor(N/2)-1)' * fs / N;
end

function Lb = niveis_bandas(f, P, fInf, fSup, pref)
% Nível [dB ref. 20 uPa] em cada banda: soma da potência das componentes dentro dela.
Lb = arrayfun(@(i) 10*log10(sum(P(f >= fInf(i) & f < fSup(i))) / pref^2), 1:numel(fInf));
end

function R = resposta_a_tirar(f, mic, caso)
% Resposta [dB] a subtrair de cada componente: troca de campo no 4189 (difuso - livre)
% e, com protetor, também o efeito do protetor. O 4942 sem protetor não precisa de correção.
K = correcoes_mics(f);
R = zeros(size(K.protetor));
if strcmp(mic, 'livre'), R = K.L_difuso - K.L_livre; end
if contains(caso, 'cWS'), R = R + K.protetor; end
end

function K = correcoes_mics(f)
% Respostas [dB] dos dois mics. nos três campos e efeito do protetor, em f [Hz].
% Resposta em cada campo = resposta do atuador (individual, do n. de série)
%                          + correção do campo (do modelo do microfone).
% Abaixo do primeiro ponto dos arquivos (200 Hz) a resposta não depende do campo: 0 dB.
dirL = fullfile('dados', 'microphone_viewer', 'Free field 4189 DATA');
dirD = fullfile('dados', 'microphone_viewer', 'Diffuse 4942 DATA');
f = f(:);
K.L_atuador = interpola(fullfile(dirL, 'A2689639.BKM'), f);
K.L_pressao = K.L_atuador + interpola(fullfile(dirL, '4189P.BKC'), f);
K.L_livre   = K.L_atuador + interpola(fullfile(dirL, '4189F00B.BKC'), f);   % 0 graus
K.L_difuso  = K.L_atuador + interpola(fullfile(dirL, '4189RB.BKC'), f);
K.D_atuador = interpola(fullfile(dirD, 'A2647513.BKM'), f);
K.D_pressao = K.D_atuador + interpola(fullfile(dirD, '4189P.BKC'), f);   % o 4942.ini da B&K manda usar 4189P (e 4190RG no protetor)
K.D_livre   = K.D_atuador + interpola(fullfile(dirD, '4942F00B.BKC'), f);
K.D_difuso  = K.D_atuador + interpola(fullfile(dirD, '4942RB.BKC'), f);
K.protetor  = interpola(fullfile(dirD, '4190RG.BKC'), f);   % protetor UA 0237 em campo difuso
end

function v = interpola(arquivo, f)
% Lê uma curva da B&K (texto: cabeçalho e pares "frequência,magnitude" depois da linha
% "Frequency Hz,...") e interpola em escala log de frequência.
txt = fileread(arquivo);
inicio = strfind(txt, 'Frequency Hz');
assert(~isempty(inicio), 'Sem tabela de frequência em %s', arquivo)
fimTitulo = inicio(1) + find(txt(inicio(1):end) == newline, 1) - 1;
dados = sscanf(txt(fimTitulo+1:end), '%f,%f', [2 Inf]);
v = interp1(log10(dados(1,:)), dados(2,:), log10(max(f, eps)), 'pchip', NaN);
v(f < dados(1,1)) = 0;
end

function espectro_calibrador(ax, esp, FC, cor)
% Espectro do sinal do calibrador, sem e com FC, em escala log.
hold(ax, 'on')
plot(ax, esp.f, esp.p, 'Color', cor.medido, 'LineWidth', 1)
plot(ax, esp.f, FC * esp.p, 'Color', cor.corrigido, 'LineWidth', 1)
set(ax, 'XScale', 'log', 'YScale', 'log', 'XLim', [20 20000], 'YLim', [1e-6 10], ...
    'XTick', [20 100 1e3 1e4 2e4], 'XTickLabel', {'20','100','1k','10k','20k'})
xlabel(ax, 'Frequência [Hz]'); ylabel(ax, '|p| [Pa]')
end

function eixo_freq(ax)
% Eixo de 20 Hz a 20 kHz, com uma linha onde começam os dados do fabricante (200 Hz).
set(ax, 'XScale', 'log', 'XLim', [20 20000], 'XTick', [20 50 100 200 500 1e3 2e3 5e3 1e4 2e4], ...
    'XTickLabel', {'20','50','100','200','500','1k','2k','5k','10k','20k'})
xline(ax, 200, ':', 'dados do fabricante', 'Color', [0.5 0.5 0.5], 'LineWidth', 1.5, ...
    'LabelVerticalAlignment', 'middle', 'LabelOrientation', 'aligned', 'FontSize', 10, 'HandleVisibility', 'off')
xlabel(ax, 'Frequência [Hz]')
end

function [fig, cores] = nova_figura(largura, altura)
% Figura em tema claro, fontes grandes; tamanho em cm. Cada cor tem um só significado:
% livre azul, difuso vermelho, pressão roxo, medido preto, corrigido verde,
% protetor rosa, posição próxima laranja, distante marrom, referência cinza.
fig = figure('Color', 'w', 'Units', 'centimeters', 'Position', [2 2 largura altura]);
theme(fig, 'light');
set(fig, 'DefaultAxesFontSize', 13, 'DefaultLineLineWidth', 2, ...
    'DefaultAxesXGrid', 'on', 'DefaultAxesYGrid', 'on', 'DefaultAxesXMinorGrid', 'on', ...
    'DefaultAxesBox', 'on', 'DefaultLegendFontSize', 11)
cores.livre      = [0 114 178] / 255;
cores.difuso     = [213 94 0] / 255;
cores.pressao    = [123 50 148] / 255;
cores.medido     = [0 0 0];
cores.corrigido  = [0 158 115] / 255;
cores.protetor   = [204 121 167] / 255;
cores.proxima    = [230 159 0] / 255;
cores.distante   = [140 81 10] / 255;
cores.referencia = [0.5 0.5 0.5];
end

function salvar_figura(fig, nome)
% Salva em figs/<nome>.pdf (vetorial, para os slides) e .png (para conferir).
if ~exist('figs', 'dir'), mkdir('figs'); end
set([findall(fig, 'Type', 'axes').Toolbar], 'Visible', 'off')
exportgraphics(fig, fullfile('figs', [nome '.pdf']), 'ContentType', 'vector')
exportgraphics(fig, fullfile('figs', [nome '.png']), 'Resolution', 200)
end
