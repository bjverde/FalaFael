# Brainstorm do FalaFael

**Português (Brasil)** | [English](brainstorm.en.md)

Este é o documento inicial do projeto: reúne a visão, a arquitetura, as
pesquisas e as ideias ainda em aberto. É um documento vivo, que muda conforme o
projeto avança. Nem tudo o que está aqui já existe no app; o estado atual está
no [README](../README.md).

- **Versão:** 0.8 (24/12/2026)
- **Responsável:** Reinaldo ([@bjverde](https://github.com/bjverde))

| Versão | Mudanças |
|---|---|
| 0.8 | Primeira versão publicada no repositório. Licença decidida; dados dos pacotes, privacidade e situação da POC atualizados |
| 0.7 | Pesquisa de soluções existentes e do que aproveitar delas (seção 11) |
| 0.6 | Escuta do interlocutor, com opções de microfone (seção 7.5) |
| 0.5 | Prompt do vídeo conceitual (seção 9) e discussão de licença (seção 10) |
| 0.4 | Orientação vertical no celular, princípio de layout e protótipos visuais (seções 8.5 a 8.7) |
| 0.3 | Interface inicial, comando de ativar e desativar, tema escuro e verde (seção 8) |
| 0.2 | Riscos técnicos (seção 4), Android 9 como mínimo, POC definida em Windows |

## 1. Contexto

O FalaFael é para pessoas que não vocalizam e não têm coordenação motora fina
das mãos. Uma forma de comunicação nessa situação é a varredura falada:

- Um intérprete fala as letras em sequência.
- A pessoa faz uma expressão facial de "sim" quando chega a letra certa.
- Outras expressões podem servir de atalho para um grupo de letras.

Esse método depende de um intérprete que conheça as expressões da pessoa, o que
limita com quem ela pode conversar.

## 2. Objetivo

Criar um sistema que use a câmera para reconhecer as expressões faciais do
usuário, conduza a varredura de letras sozinho, monte palavras e frases e as
fale em voz alta, para que ele converse com qualquer pessoa sem depender de um
intérprete.

## 3. Arquitetura definida

### 3.1 Tecnologia

- **Framework:** Flutter (linguagem Dart), escolhido por gerar a mesma aplicação
  para Android, iPhone, Windows e Linux a partir de um único código.
- **Reconhecimento facial:** Google MediaPipe Face Landmarker, pelo pacote
  oficial do Google para Flutter, `mediapipe_vision`.
  - Detecta 478 pontos 3D do rosto e 52 "blendshapes" (pontuações de expressão,
    como abertura da boca e movimento de sobrancelha), habilitadas com a opção
    `outputFaceBlendshapes: true`.
  - O processamento é local, no próprio aparelho, e funciona sem internet. O
    modelo vai dentro do app.
- **Câmera:** pacote oficial `camera` (Android e iOS) e pacote da comunidade
  `camera_desktop` (Windows, Linux e macOS).
- **Texto para voz:** recurso nativo de cada plataforma.
- **Internet (opcional):** apenas como apoio, por exemplo uma IA para prever
  palavras e sugerir respostas.

### 3.2 Separação em camadas

O projeto é dividido em duas partes, para que trocar de plataforma seja barato:

- **Núcleo ("cérebro"), em Dart puro, sem dependência de plataforma:**
  - Máquina de estados da varredura.
  - Interpretação dos sinais (sim, não, talvez etc.).
  - Montagem de letras, palavras e frases.
  - Predição de palavras.
- **Casca (adaptadores de plataforma):**
  - Câmera e reconhecimento facial.
  - Tela.
  - Voz (texto para fala).
  - Microfone (fase futura).

O núcleo recebe apenas "eventos" já interpretados (ex.: `SIM detectado com
confiança 0,92`), sem saber de onde vieram. Isso também permite testar o núcleo
com teclado, sem câmera.

### 3.3 Plataformas alvo

| Plataforma | Papel | Observações |
|---|---|---|
| Windows x64 | POC e desenvolvimento | O MediaPipe roda só na CPU |
| Linux x64 | Desenvolvimento e equipamento fixo | Exige `libegl1` e `libgles2` (MediaPipe) e as bibliotecas de desenvolvimento do GStreamer (câmera) |
| Android | Uso portátil | Mínimo pelo caminho Flutter: **Android 9 (API 28)**. Em aparelhos de 32 bits, as tarefas de visão rodam na CPU. O emulador só usa CPU; para a câmera, usar um aparelho real |
| iPhone | Uso portátil | iOS 15 ou superior. A compilação exige um Mac ou um serviço em nuvem (ex.: Codemagic). A distribuição exige conta Apple Developer (US$ 99/ano); o teste no próprio aparelho funciona com conta gratuita |
| Mini PC com Linux e bateria | Equipamento fixo na cadeira de rodas | Ex.: mini PC com processador Intel N100. Decisão adiada |
| Celular e power bank | Alternativa ao equipamento fixo | Pode ficar travado no app e sem internet, para não sofrer com atualizações |

O Raspberry Pi foi descartado por enquanto: há mini PCs com Linux mais potentes
que cumprem o mesmo papel.

## 4. Riscos técnicos

Pesquisa de 30/11/2026, com versões de pacotes conferidas em 24/12/2026.

### 4.1 MediaPipe Face Landmarker no Flutter: resolvido, com ressalvas

- O pacote oficial `mediapipe_vision` inclui o Face Landmarker com blendshapes.
- Plataformas suportadas: Android 9 (API 28) ou superior, iOS 15 ou superior,
  macOS 14 em Apple Silicon, Linux x64, Windows x64 e Web.
- Windows: as tarefas rodam somente na CPU.
- Linux: a biblioteca carrega EGL e OpenGL ES mesmo usando a CPU. Instalar com
  `sudo apt-get install libegl1 libgles2`.
- Exige Flutter 3.44 ou superior. O projeto usa o 3.50.4.

Ressalvas:

- O pacote é novo e muda rápido: foi da versão 0.1.3 para a 0.7.0 entre a
  pesquisa e 24/12/2026. Por isso a versão fica fixa no projeto.
- **Aparelhos antigos:** o mínimo do Android é 9, e não 7, como no MediaPipe
  nativo.
- **Métricas de uso:** a biblioteca envia métricas ao Google quando há internet,
  nunca as imagens, e o pacote não permite desligar isso. Ver a seção 7.7.

Alternativa de reserva: o pacote da comunidade `mediapipe_face_mesh` também
entrega blendshapes. Na versão 3.6.0, declara suporte a Android, iOS, macOS,
Windows e Linux.

### 4.2 Câmera no Flutter para desktop: resolvido, com ressalvas

- O pacote oficial `camera` libera a leitura contínua de quadros
  (`startImageStream`) apenas no Android e no iOS. O `camera_windows` oficial não
  oferece esse recurso.
- O pacote da comunidade `camera_desktop` resolve: usa Media Foundation no
  Windows, GStreamer e V4L2 no Linux e AVFoundation no macOS, implementa a
  interface padrão do pacote `camera` e entrega os quadros em BGRA. A licença é
  MIT.
- Linux: requer `libgstreamer1.0-dev` e `libgstreamer-plugins-base1.0-dev`.

**Espelhamento:** as blendshapes de lado esquerdo e direito se referem ao rosto
da pessoa filmada, e uma imagem espelhada troca esses valores. Desde a versão
3.0.0, o `camera_desktop` espelha os quadros por padrão em todas as plataformas,
inclusive no Windows. O app usa `CameraDesktopSettings(mirror: false)` e espelha
só a imagem exibida.

**A verificar:** o projeto flutter_zxing relatou que, no Linux, a câmera do
`camera_desktop` falhava ao iniciar acima da resolução baixa (issue
camera_desktop#8). Para detectar expressões, uma resolução baixa tende a ser
suficiente.

### 4.3 Desempenho em aparelhos antigos: pendente

O Google não publica um mínimo de RAM nem de processador. Testar nos aparelhos
disponíveis, com Android 9 ou superior, usando a galeria ou os exemplos do
repositório flutter-mediapipe.

### 4.4 Voz no Linux: pendente

Os pacotes `flutter_tts` 4.2.5 (texto para fala) e `speech_to_text` 7.5.0
(reconhecimento de voz) não declaram suporte a Linux. Isso não afeta a POC, mas
pesa na escolha de um mini PC com Linux como equipamento fixo.

## 5. POC (primeira entrega)

- **Plataforma:** PC com Windows x64 e webcam. Linux fica para uma segunda
  rodada.
- **Pacotes:** `mediapipe_vision`, `camera` e `camera_desktop`.
- **Primeiro marco técnico:** app Flutter que abre a webcam, envia os quadros ao
  Face Landmarker e mostra na tela os valores das blendshapes em tempo real.
- **Rosto de teste:** o do próprio desenvolvedor.
- **Objetivo:** reconhecer de forma confiável um pequeno vocabulário de sinais
  faciais.

**Situação em 24/12/2026:** os requisitos abaixo estão programados. Falta testá-los
no Windows com uma webcam. As próximas etapas estão no [roteiro](roteiro.md).

### 5.1 Vocabulário inicial

| Sinal | Expressão sugerida para a POC |
|---|---|
| SIM | Levantar as sobrancelhas |
| NÃO | Franzir a testa ou fechar os olhos por um tempo |
| TALVEZ | Abrir a boca |
| Quarto sinal (a definir) | Sugestão: PAUSA ou CANCELAR, com outra expressão distinta |

As expressões da POC são provisórias. No uso real, cada sinal será associado às
expressões que a própria pessoa já usa.

**Ponto de atenção:** em uma foto de teste de alguém sorrindo, "franzir a testa"
marcou 76 de 100. É uma foto só, mas indica que rir pode disparar um NÃO falso.
Por isso o app também mede "fechar os olhos", para comparação.

### 5.2 Requisitos da POC

- Ler a webcam em tempo real e extrair as blendshapes.
- Mostrar na tela os valores das expressões relevantes (painel de depuração).
- Detectar cada sinal por limiar e tempo mínimo de permanência (ex.:
  sobrancelha acima de X por mais de Y milissegundos), para evitar disparos
  acidentais.
- Fazer uma calibração simples: gravar os valores do rosto em repouso e de cada
  expressão algumas vezes, para ajustar os limiares.
- Exibir e falar o sinal reconhecido ("sim", "não", "talvez").
- Registrar em log cada detecção, para medir acertos e falsos positivos.

### 5.3 Critério de sucesso da POC

- Os quatro sinais reconhecidos com boa taxa de acerto em sessões de teste.
- Poucos falsos positivos ao falar, rir ou mexer a cabeça normalmente.
- Latência baixa o suficiente para parecer imediata.

As metas numéricas serão definidas depois dos primeiros testes.

## 6. Roadmap

1. **POC de sinais em Windows** (seção 5).
2. **Varredura de letras** com o sinal SIM, falando as letras em voz alta.
3. **Calibração por pessoa**, com ajuda de quem já entende as expressões do
   usuário, já que elas nem sempre são gestos padrão.
4. **Recursos de aceleração** (seção 7).
5. **Portar para celular** (Android primeiro) e testar em aparelhos antigos.
6. **Equipamento fixo** na cadeira de rodas (mini PC ou celular com power bank).

## 7. Características desejadas para o software

### 7.1 Varredura mais esperta

- Letras na ordem de frequência do português (A, E, O, S, R...) em vez de A a Z.
- Grade de linhas e colunas: primeiro escolhe a linha, depois a letra.
- Velocidade da varredura ajustável.

### 7.2 Atalhos pessoais

- Expressões configuráveis que saltam direto para um grupo de letras,
  aproveitando os atalhos que a pessoa já conheça.

### 7.3 Completar palavras

- Após duas ou três letras, sugerir palavras.
- Aprender com o tempo o vocabulário do usuário: nomes de pessoas, lugares,
  assuntos preferidos.

### 7.4 Frases prontas

- Menu rápido no início, com frases como "sim", "não", "estou com sede", "me
  chama alguém", "estou desconfortável".
- Lista editável pelo usuário e pelas pessoas próximas.

### 7.5 Escuta do interlocutor e IA com contexto

**Objetivo:** acelerar a resposta. O aparelho escuta o que o interlocutor diz,
transcreve e sugere respostas prováveis. O usuário só escolhe uma com o "sim" ou
corrige, sem precisar soletrar.

Exemplo: alguém pergunta "quer água ou suco?". Aparecem as opções "água" e
"suco" na tela, e a varredura passa por elas.

**Configuração do microfone:**

| Opção | Comportamento |
|---|---|
| Desligada | O app nunca usa o microfone |
| Junto com a ativação (**padrão proposto**) | O microfone escuta só enquanto o app está ativo. Desliga quando o usuário desativa ou quando o app volta a dormir sozinho |
| Sempre ligada | Escuta o tempo todo, para máxima agilidade, com mais gasto de bateria |

**Requisitos:**

- **Aviso visível:** quando o microfone estiver ouvindo, um ícone bem visível na
  tela, para o usuário e para quem está por perto.
- **Controle pelo rosto:** o usuário deve conseguir mudar a opção do microfone
  com as expressões, sem depender de outra pessoa.
- **Privacidade:** transcrição no próprio aparelho, sem enviar áudio para a
  internet. Não gravar o áudio; guardar no máximo o texto da conversa atual.
- **IA para sugerir respostas:** opcional. O sistema deve funcionar sem ela, só
  com a transcrição e as frases prontas.

**Por que não deixar sempre ligada como padrão:** a privacidade do usuário e de
quem está por perto, e o gasto de bateria em um equipamento móvel.

**Pendências:**

- Confirmar o suporte a reconhecimento de voz offline em português no Android,
  iOS, Windows e Linux, e qual pacote Flutter usar (ver a seção 4.4).
- Validar com usuários qual opção deve ser o padrão.

### 7.6 Controle e erros

- Expressões para apagar, pausar e cancelar.
- Proteção contra falsos positivos (riso, fala, movimentos involuntários).
- Confirmação antes de falar frases longas, se o usuário desejar.

### 7.7 Requisitos gerais

- Funcionamento offline como padrão.
- Tela com letras grandes e alto contraste, visível para o usuário e para o
  interlocutor.
- Voz clara e com volume suficiente para ambientes com barulho.
- Perfis separados por pessoa, cada um com a sua calibração.
- Privacidade: imagens da câmera processadas apenas no aparelho, sem gravação,
  salvo quando autorizado para calibração.
- Transparência sobre as métricas de uso que o MediaPipe envia ao Google, com o
  consentimento do usuário onde a lei exigir.

## 8. Interface inicial (ideias, em aberto)

### 8.1 Premissas

- A interação principal é pelo rosto, não pelo toque.
- O app fica ligado o tempo todo, em espera, e só passa a "ouvir" as expressões
  depois de ativado.

### 8.2 Comando de ativar e desativar

É o primeiro comando da interface, a base de todo o resto.

- **Gesto difícil de fazer sem querer.** Com o app ligado o dia todo, a pessoa
  vai rir, comer e conversar na frente da câmera. O comando de ativar não pode
  ser uma expressão comum. Opções:
  - Segurar uma expressão por um ou dois segundos.
  - Fazer uma sequência, por exemplo o "sim" duas vezes seguidas.
- **Aviso claro.** Ao ativar, o app toca um som e muda bem a tela, com uma cor
  forte, para todos saberem que está ouvindo. Ao desativar, um som diferente.
- **Desligar sozinho.** Sem uso por um tempo (a definir), o app volta a dormir.
  Isso também economiza bateria.
- **Pendente:** descobrir com usuários quais expressões podem ser seguradas por
  alguns segundos sem cansar.

### 8.3 Layout

- **Área principal:** imagem da câmera com o rosto do usuário, como numa chamada
  de vídeo. Serve para ele se enquadrar e para o interlocutor acompanhar.
- **Lateral e parte de baixo:** botões e outras informações. Conteúdo ainda em
  aberto. Candidatos:
  - Letra ou grupo de letras da varredura em destaque.
  - Texto que está sendo montado.
  - Sugestões de palavras e frases prontas.
  - Indicador do sinal reconhecido (sim, não, talvez).
- **Botões grandes, que não exijam precisão.** Os poucos botões que existirem
  (configurações, emergência, reativar) devem ser enormes e bem espaçados, para
  serem tocados com qualquer parte do corpo ou com um ponteiro. São a reserva
  para quando o rosto não for reconhecido.

### 8.4 Tema e cores

| Estado | Visual | Sugestão de cores |
|---|---|---|
| Desativado (em espera) | Tema escuro inspirado no Dracula | Fundo `#282A36`, painéis `#44475A`, texto `#F8F8F2`, detalhes `#6272A4` |
| Ativado (ouvindo) | Cor forte e evidente, mudança perceptível de longe | Verde do próprio Dracula, `#50FA7B`, por exemplo na borda da câmera ou no fundo das áreas laterais |

Os códigos de cor são os da paleta oficial do Dracula e servem só como ponto de
partida. Vale testar o contraste do verde com o texto em ambientes claros e no
sol, já que o aparelho pode ser usado ao ar livre.

### 8.5 Orientação da tela

- **Celular: vertical (preferida).** A câmera frontal fica no alto e
  centralizada, então, ao olhar para as letras, o rosto continua de frente para
  ela. Combina com o formato do rosto e é mais fácil de prender na cadeira.
- **PC ou mini PC com monitor: horizontal.**
- O Flutter adapta o layout ao tamanho da tela, então as duas versões saem do
  mesmo código.

### 8.6 Princípio de layout: rosto grande em espera, letras grandes quando ativado

- **Em espera:** o rosto ocupa a tela, para o usuário se enquadrar.
- **Ativado:** o rosto encolhe para um canto (no celular, no alto, perto da
  câmera), e a letra atual, a varredura e a frase sendo montada viram o destaque.
- **Indicador de rosto:** sempre visível, "Rosto detectado" ou "Rosto perdido".

### 8.7 Protótipos visuais (versão 1)

Os desenhos estão em [`docs/imagens/`](imagens/). O conteúdo das telas (frase
"QUERO ÁG", sugestão "água", botões "Ajustes" e "Apagar") é só ilustrativo.

**[Tela 1: horizontal, em espera](imagens/tela-1-horizontal-espera.png)** (960×600)

- Borda da tela cinza (`#44475A`), fundo `#282A36`.
- Centro: câmera grande com o rosto do usuário.
- Coluna à direita: status "EM ESPERA" (ponto cinza-azulado), botão "Ativar" com
  contorno verde, "Ajustes" e "Emergência" (vermelho `#FF5555`). Botões de no
  mínimo 96 px de altura.
- Faixa de baixo: "Para ativar: [gesto a definir]" e explicação do gesto.

**[Tela 2: horizontal, ativado](imagens/tela-2-horizontal-ativado.png)** (960×600)

- Borda da tela e moldura da câmera em verde `#50FA7B`.
- Câmera com selo "LENDO EXPRESSÕES" e "Último sinal: SIM".
- Coluna à direita: status "OUVINDO" com fundo verde, "Desativar", "Apagar",
  "Emergência".
- Faixa de baixo: frase sendo montada, sugestão de palavra e linha da varredura
  (A E O S R I N), com a letra atual em verde.
- Observação: nesta versão as letras ficaram pequenas demais. A versão vertical
  já aplica o princípio da seção 8.6, e a horizontal deve ser refeita da mesma
  forma.

**[Tela 3: vertical, em espera](imagens/tela-3-vertical-espera.png)** (390×844)

- Topo: status "EM ESPERA" e indicador "Rosto detectado".
- Centro: câmera ocupando quase toda a tela.
- Abaixo: "Para ativar: [gesto a definir]".
- Base: botão "Ativar" largo (contorno verde) e botão "SOS" vermelho.

**[Tela 4: vertical, ativado](imagens/tela-4-vertical-ativado.png)** (390×844)

- Borda verde em toda a tela.
- Topo: miniatura do rosto (perto da câmera frontal), status "OUVINDO" em verde,
  "Rosto detectado" e "Último sinal".
- Centro: letra atual enorme em verde, com a fileira da varredura logo abaixo.
- Abaixo: frase sendo montada, com cursor verde, e sugestão de palavra.
- Base: três botões grandes lado a lado, "Desativar", "Apagar" e "SOS".

## 9. Vídeo conceitual (divulgação)

O [vídeo de demonstração](videos/demonstracao-conceitual.mp4), de 10 segundos, foi gerado
por inteligência artificial, com personagens fictícios.

### 9.1 Ferramenta

Dados de 30/11/2026:

- Google Flow, modelo **Omni Flash 1.2**: vídeos de 3 a 15 segundos com
  assinatura Google AI (Plus, Pro ou Ultra) e de 3 a 10 segundos sem assinatura.
- Veo 3.1 (Lite, Fast, Quality), também disponível no Flow, com no máximo 8
  segundos.
- **Nano Banana** gera imagens, não vídeos. No Flow, serve para criar quadros e
  "ingredientes" que depois viram base para o vídeo.

### 9.2 Como usar as telas do protótipo

1. Exportar como imagem as telas verticais, em espera e ativada.
2. Enviar as duas imagens ao Flow como referência, junto com o prompt.
3. Se o limite for de 10 segundos (sem assinatura), tirar o trecho do app sendo
   ativado.

### 9.3 Estilo

Minidocumentário realista: luz natural suave, câmera na mão, fundo desfocado, sem
trilha dramática, retrato digno e respeitoso, sem tom de pena. O prompt fica em
inglês; a fala e os textos da tela, em português.

### 9.4 Modelo de prompt (15 segundos)

```text
A warm, realistic 15-second mini-documentary, natural soft daylight, handheld
camera, shallow depth of field, calm and hopeful tone, no dramatic music.
Dignified, respectful portrayal, no pity.

Characters: an adult in a power wheelchair who does not speak and has limited
hand coordination, but is expressive and confident; and a conversation partner,
relaxed and kind. Living room setting.

Device: a smartphone mounted vertically on an articulated arm on the wheelchair,
screen facing the user, front camera at eye level.

Use the two attached images as the exact phone screen design.

First, close-up of the phone showing the standby screen from the first image:
dark purple-gray interface, the user's face filling the screen, the label
"EM ESPERA". The user holds a facial expression for two seconds; a soft chime
plays and the screen changes to the active screen from the second image: bright
green border, small thumbnail of the face at the top next to a green "OUVINDO"
badge, one huge green letter in the center, a row of letters below it, the
sentence being built, and three large buttons at the bottom ("Desativar",
"Apagar", "SOS").

Then, over-the-shoulder shot: the huge letter changes every second. The user
raises their eyebrows at the right moment, the letter is selected, and the
sentence "QUERO ÁGUA" builds up on screen.

The phone speaks aloud in a clear Brazilian Portuguese voice: "Quero água, por
favor."

Final shot: wide view of both people; the conversation partner smiles and hands
over a glass of water with a straw. On-screen text in Portuguese at the end:
"Cada expressão, uma palavra."
```

**Cuidado:** o vídeo pode retratar a deficiência de forma estereotipada. Antes de
divulgar, conferir com pessoas com deficiência se elas se sentem bem
representadas.

## 10. Licença

**Decidido:** o projeto usa a [Apache 2.0](../LICENSE), para que empresas também
possam adotá-lo e comercializá-lo no futuro. Ela inclui proteção contra problemas
de patente e é a mesma licença do MediaPipe.

Alternativas consideradas (isto não é orientação jurídica):

- **GPLv3:** quem modifica e distribui precisa abrir o código, o que garante que
  as melhorias continuem livres.
- **Licenciamento duplo:** código em GPLv3 para todos e uma licença comercial
  separada para quem quiser fechar. Exige que o autor tenha os direitos sobre
  todo o código, inclusive o de contribuidores.

Dependências e código de terceiros:

- MediaPipe (Apache 2.0), Flutter (BSD) e `camera_desktop` (MIT) são permissivos
  e compatíveis com essa escolha.
- Obrigações da Apache 2.0 ao reaproveitar código: manter avisos de licença e
  créditos, incluir o arquivo NOTICE quando existir e indicar as modificações.
- Não copiar código GPL ou AGPL para dentro do projeto.

## 11. Soluções existentes (pesquisa de 30/11/2026)

Objetivo: verificar o que já existe pronto e o que pode ser aproveitado no
projeto.

Conclusão: nenhuma das soluções pesquisadas reconhece as **expressões próprias de
cada pessoa**. Há soluções com gestos padrão, que podem ser testadas hoje, e
código aberto que pode ser estudado.

### 11.1 Visão geral

| Solução | Licença | Plataforma | Tecnologia | Situação | O que faz |
|---|---|---|---|---|---|
| Camera Switches + Switch Access (Google) | Proprietária, gratuita | Android | Fechada | Ativo, vem no Android | Gestos do rosto viram "próximo / selecionar / anterior" numa varredura |
| Look to Speak (Google) | Proprietária, gratuita | Android 9+ | Fechada | Disponível | Olhar para a esquerda ou a direita escolhe frases prontas e fala. Tem português |
| Project Activate (Google) | Proprietária, gratuita | Android | Fechada | Disponível | Um gesto fala uma frase pronta, manda mensagem ou liga. **Só em inglês** |
| Project Gameface (Google) | **Apache 2.0** | Windows e Android | MediaPipe Face Landmarker + blendshapes | **Arquivado** | Controla o cursor com a cabeça e expressões |
| AsTeRICS Grid | **AGPL-3.0** | Navegador (Windows, Linux, Android, iOS) | JavaScript, Vue.js | **Ativo** | Comunicação alternativa: varredura, previsão de palavras, voz |
| ACAT (Intel) | **Apache 2.0** | Windows 10/11 | C#, .NET Framework 4.8.1 | **Ativo** | Sistema usado por Stephen Hawking: varredura, previsão, sensor por webcam |

### 11.2 Detalhes de cada uma

**Camera Switches + Switch Access**

- Gestos: abrir a boca, sorrir, levantar as sobrancelhas, olhar para a esquerda,
  para a direita ou para cima.
- Ajustes: tamanho do gesto e tempo de permanência, por gesto.
- Limitação: os gestos são fixos. Não serve para quem usa outra expressão.
- Uso no projeto: **teste imediato com usuários**, sem programar.

**Look to Speak**

- Usa o olhar, não expressões. A escolha é entre duas colunas de frases. Serve
  para conversas rápidas, não para soletrar.

**Project Activate**

- Descartado por enquanto: só em inglês.

**Project Gameface** (verificado no código-fonte)

- Último commit na branch principal em 15/05/2024; última versão publicada
  v0.3.33; repositório arquivado em 05/09/2025. **Nunca chegou à versão 1.0.**
- Windows: Python, cerca de 5.700 linhas. Dependências: `mediapipe 0.9.3.0`,
  `opencv-contrib-python`, `customtkinter` (interface), `pyautogui` e `pywin32`
  (simular mouse e teclado). São versões antigas, que podem exigir um Python mais
  antigo para rodar (não testado).
- Android: Java, cerca de 5.900 linhas. `com.google.mediapipe:tasks-vision:0.10.8`,
  Android 8.1 ou superior (minSdk 27). Funciona como serviço de acessibilidade.
- Lógica principal, simples e igual à planejada na POC:
  - Cada gesto é uma blendshape com um limiar de 0 a 1.
  - Tempo de permanência para disparar (padrão de 500 ms).
  - Suavização dos valores (média dos últimos quadros), para evitar disparos por
    tremor.
  - Perfis de configuração separados.
  - Tela para ajustar o "tamanho do gesto" vendo o valor ao vivo.
- Já traz o modelo `face_landmarker_with_blendshapes.task` embutido.

**AsTeRICS Grid** (verificado no código-fonte)

- Muito ativo: último commit em 24/11/2026.
- Tecnologia: JavaScript, Vue.js, PouchDB (dados offline) e a biblioteca
  `predictionary` (previsão de palavras).
- Já tem tradução para o português do Brasil.
- Modos de entrada já implementados, cada um em um arquivo: varredura
  (`scanning.js`), sequencial, por direção, Huffman (seleção por códigos curtos),
  hover e clique.
- Não reconhece o rosto: recebe comandos de acionadores ou do teclado.

**ACAT** (verificado no código-fonte)

- Ativo: último commit em 08/11/2026, em processo de modernização.
- Tecnologia: C#, .NET Framework 4.8.1 (algumas partes em .NET 8), só Windows.
- Sensor por webcam com dois gestos, contração da bochecha e levantar a
  sobrancelha, com sensibilidade e tempo de permanência ajustáveis e uma tela de
  calibração automática. Usa biblioteca própria baseada em OpenCV.
- Varredura e previsão de palavras maduras.
- Suporte a português não confirmado.

### 11.3 O que aproveitar no projeto

**1º Project Gameface: referência para o reconhecimento**

- Usa a mesma tecnologia do projeto (MediaPipe e 52 blendshapes).
- O núcleo é pequeno e fácil de entender: limiar, tempo de permanência, suavização
  e perfis.
- Como é Python e Java, e o projeto é Dart, a ideia é ler e reescrever. O código
  Android em Java é o mais próximo do que o Flutter vai fazer.
- A licença é a mesma do projeto, Apache 2.0. Ao reaproveitar trechos, manter o
  aviso de licença e os créditos.
- Estar arquivado não atrapalha: o que interessa é a lógica, não a manutenção.
- Arquivos a estudar primeiro: `Windows/src/controllers/keybinder.py` (disparo por
  limiar e tempo), `Windows/src/shape_list.py`,
  `Windows/configs/default/cursor.json` (parâmetros),
  `Android/.../BlendshapeEventTriggerConfig.java` e `FaceLandmarkerHelper.java`.

**2º AsTeRICS Grid: referência para a comunicação**

- Tem o que o projeto quer depois do reconhecimento: modos de varredura, previsão
  de palavras com aprendizado, frases prontas, voz, uso offline e português.
- **Atenção à licença:** é AGPL-3.0, incompatível com manter o projeto em Apache
  2.0 se o código for copiado. Estudar os algoritmos e reescrever do zero, sem
  copiar código.
- Arquivos a estudar: `src/js/input/scanning.js`, `sequentialInput.js`,
  `huffmanInput.js`.

**3º ACAT: referência de experiência de uso**

- A tecnologia é muito diferente (C# e Windows), então reaproveitar código não
  compensa.
- Vale estudar a calibração automática do sensor de webcam e a organização dos
  painéis de varredura.

**Soluções fechadas (Camera Switches, Look to Speak, Project Activate):** o código
não pode ser aproveitado, mas elas servem para testes com usuários.

### 11.4 Próximos passos sugeridos

1. **Testar com usuários, sem programar:** Camera Switches e Switch Access no
   Android, com um teclado comum ou o AsTeRICS Grid aberto no navegador, para ver
   se os gestos padrão funcionam.
   - Se funcionarem bem, a pessoa já tem uma solução hoje, e o projeto pode focar
     em acelerar a comunicação.
   - Se não funcionarem, porque a pessoa usa outra expressão ou há disparos por
     movimentos involuntários, isso confirma o diferencial do projeto: a
     calibração por pessoa e os atalhos por grupo de letras.
2. **Estudar o Gameface** antes de programar o reconhecimento dos sinais, usando a
   lógica de limiar, tempo e suavização como base.
3. **Hipótese a testar (não verificada):** o Gameface no Windows transforma gestos
   em teclas, e o AsTeRICS Grid aceita teclado como acionador. Juntos, poderiam
   formar uma solução provisória sem programar nada.

## 12. Decisões em aberto

- Opção padrão do microfone (seção 7.5).
- Expressão para ativar e desativar.
- Tempo de inatividade até o app voltar a dormir.
- O que vai na lateral e na parte de baixo da tela.
- Expressão e significado do quarto sinal da POC.
- Hardware do equipamento fixo.
- Qual serviço de IA usar para predição e sugestões.
- Como rotular as expressões de cada pessoa durante a calibração.

## 13. Fontes

Pesquisa de 30/11/2026, exceto onde indicado.

- [Guia de configuração do MediaPipe para Flutter](https://developers.google.com/edge/mediapipe/solutions/setup_flutter) (Google AI Edge)
- [Guia do Face Landmarker](https://developers.google.com/edge/mediapipe/solutions/vision/face_landmarker) (Google AI Edge)
- [Pacote `mediapipe_vision`](https://pub.dev/packages/mediapipe_vision) (versão conferida em 24/12/2026)
- [Repositório flutter-mediapipe](https://github.com/google/flutter-mediapipe), com exemplos e galeria
- [Privacidade e licenças do flutter-mediapipe](https://github.com/google/flutter-mediapipe/blob/main/doc/privacy_and_licenses.md) (consultado em 24/12/2026)
- [Pacote `camera_desktop`](https://pub.dev/packages/camera_desktop) (versão conferida em 24/12/2026)
- [Wiki do yuv_camera](https://github.com/Anfet/yuv_camera/wiki/Platforms-and-troubleshooting): limitação do `startImageStream` no pacote oficial
- [Documentação do flutter_zxing](https://pub.dev/documentation/flutter_zxing/3.1.0/): relato sobre a resolução no Linux e a falta de stream no `camera_windows`
- [Pacote `mediapipe_face_mesh`](https://pub.dev/packages/mediapipe_face_mesh) (versão conferida em 24/12/2026)
- [Pacote `flutter_tts`](https://pub.dev/packages/flutter_tts) e [pacote `speech_to_text`](https://pub.dev/packages/speech_to_text) (versões conferidas em 24/12/2026)
- [Modelos e recursos do Google Flow](https://support.google.com/flow/answer/16352836)
- [Anúncio do Gemini Omni 1.2 Flash](https://www.androidauthority.com/google-gemini-omni-1-2-flash-announced-3732209/) (Android Authority, 05/11/2026)
- [Documentação de vídeo da Gemini API](https://ai.google.dev/gemini-api/docs/video?hl=en)
- [Camera Switches](https://support.google.com/accessibility/android/answer/11150722?hl=en) (Google)
- [Project Activate](https://support.google.com/accessibility/android/answer/11348365?hl=en) (Google)
- [Ferramentas de acessibilidade no Android](https://blog.google/company-news/outreach-and-initiatives/accessibility/making-android-more-accessible/) (Google Blog)
- [Look to Speak em português](https://canaltech.com.br/apps/app-do-google-para-pessoas-paralisadas-ganha-suporte-a-portugues-e-16-idiomas-202576/) (Canaltech)
- [Project Gameface no Android](https://developers.googleblog.com/en/project-gameface-launches-on-android/) (Google Developers Blog)
- [Repositório Project Gameface](https://github.com/google/project-gameface)
- [Repositório AsTeRICS Grid](https://github.com/asterics/AsTeRICS-Grid)
- [Intel ACAT](https://intel.com/content/www/us/en/developer/tools/open/acat/overview.html) e [repositório ACAT](https://github.com/intel/acat)
