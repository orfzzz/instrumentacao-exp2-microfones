# Experimento 2: microfones de medição em câmara reverberante

Código e dados do Experimento 2 da disciplina Instrumentação em Acústica e Vibrações (Engenharia Acústica, UFSM), 2026.

Autores: J. O. Alves, L. S. Marques e V. V. Gambini.

## Conteúdo

```
analise_exp2.m                       análise completa, em seções (itens 1 a 9)
dados/
  calibracao_ajuste_indireto.mat     ajuste indireto com o calibrador (1 Pa em 1 kHz)
  medicoes_mic_livre_4189.mat        gravações do mic. de campo livre (B&K 4189)
  medicoes_mic_difuso_4942.mat       gravações do mic. de campo difuso (B&K 4942)
  microphone_viewer/                 vazia: ver "Curvas dos microfones" abaixo
```

Cada seção do script (`%%`) corresponde a um item dos resultados. Os slides da apresentação indicam, em cada gráfico, a seção que o gerou.

## Dados

Os sinais são objetos `itaAudio`, amostrados a 51,2 kHz, com 30 s cada, em Pa, ainda **sem** o fator de calibração (FC).

- **`calibracao_ajuste_indireto.mat`:** `FC_mic1` (4189) e `FC_mic2` (4942), calculados no dia, e as gravações do calibrador.
- **`medicoes_mic_livre_4189.mat`:** `meas_livre`, com as quatro condições; `calib`; `info`, com as sensibilidades e a configuração; e `labjack`, com temperatura e umidade.
- **`medicoes_mic_difuso_4942.mat`:** `meas_difuso`, com as quatro condições.

Nome de cada condição: `posição_protetor_sFC`.
- **Posição:** `proximo` ou `distante` da fonte.
- **Protetor de vento:** `sWS` (sem) ou `cWS` (com).
- **`sFC`:** sinal sem o FC aplicado.

As medições foram gravadas juntas num único arquivo e aqui estão divididas por microfone, para cada arquivo ficar abaixo de 100 MB. Os sinais são idênticos aos originais. Ficaram de fora só os objetos de sessão da placa de aquisição, que não podem ser salvos e não são usados na análise.

## Curvas dos microfones

As curvas de resposta e de correção de campo vêm do CD **Microphone Viewer**, que a Brüel & Kjær fornece com os microfones. Esses arquivos são do fabricante e não estão no repositório.

Para rodar a análise, copie as pastas do CD para `dados/microphone_viewer/`:

```
dados/microphone_viewer/Free field 4189 DATA/   A2689639.BKM, 4189P.BKC, 4189F00B.BKC, 4189RB.BKC
dados/microphone_viewer/Diffuse 4942 DATA/      A2647513.BKM, 4189P.BKC, 4942F00B.BKC, 4942RB.BKC, 4190RG.BKC
```

O 4942 usa os arquivos `4189P.BKC` (pressão) e `4190RG.BKC` (protetor UA 0237), como indica o arquivo `4942.ini` do próprio CD.

## Como rodar

Requisitos:
- MATLAB com a Signal Processing Toolbox;
- [ITA-Toolbox](https://www.ita-toolbox.org/) no path.

Abra `analise_exp2.m` e rode. As tabelas saem na janela de comandos e as figuras vão para `figs/` (PDF e PNG). Para gerar só algumas figuras, mude a variável `FIGURAS` no início do script.
