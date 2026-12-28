# FalaFael

<img src="docs/imagens/bandeira-br.svg" alt="" height="14"> **Português (Brasil)** | <img src="docs/imagens/bandeira-us.svg" alt="" height="14"> [English (US)](README.en.md)

🗣️ Aplicativo de código aberto que transforma expressões faciais em fala, usando
uma webcam.

O FalaFael é pensado para pessoas que não vocalizam e não têm coordenação motora
fina nas mãos. O objetivo é reconhecer expressões faciais pela câmera, conduzir
a varredura de letras, montar frases e falá-las em voz alta, para que a pessoa
converse com qualquer um sem depender de um intérprete.

🤖 Projeto criado usando **Vibe Coding** com [Claude Code](https://claude.com/claude-code)
e [Gemini](https://gemini.google.com/).

## Vídeo de demonstração

Uma ideia de como o FalaFael deve funcionar no dia a dia. A prévia abaixo não tem
som.

<img src="docs/videos/demonstracao-conceitual.webp" width="640" alt="Prévia do vídeo: uma pessoa em cadeira de rodas usa expressões do rosto para escrever QUERO ÁGUA em um celular preso à cadeira, e outra pessoa lhe entrega um copo de água. No fim aparece a frase: Cada expressão, uma palavra.">

▶️ **[Baixar o vídeo com som](docs/videos/demonstracao-conceitual.mp4?raw=true)**
(MP4, 10 segundos, 3,9 MB)

É um **vídeo conceitual gerado por inteligência artificial**: as pessoas são
fictícias e o vídeo não mostra o app atual em funcionamento.

## Exemplos das telas

Estes são **protótipos** de como o app deve ficar, na horizontal (computador) e na
vertical (celular). Eles não mostram o app atual, e os textos são só ilustrativos.

| Em espera | Ativado |
|:---:|:---:|
| <img src="docs/imagens/tela-1-horizontal-espera.png" alt="Protótipo horizontal em espera: imagem da câmera e os botões Ativar, Ajustes e Emergência" width="420"> | <img src="docs/imagens/tela-2-horizontal-ativado.png" alt="Protótipo horizontal ativado: bordas verdes, frase sendo montada e a letra E em destaque na varredura" width="420"> |
| <img src="docs/imagens/tela-3-vertical-espera.png" alt="Protótipo vertical em espera: imagem da câmera em quase toda a tela e os botões Ativar e SOS" width="220"> | <img src="docs/imagens/tela-4-vertical-ativado.png" alt="Protótipo vertical ativado: letra E enorme em verde, frase sendo montada e os botões Desativar, Apagar e SOS" width="220"> |

## Documentos

| Documento | O que contém |
|---|---|
| [Manual](docs/manual.md) | Funcionamento básico: qual movimento usar para cada item da tela |
| [Brainstorm do projeto](docs/brainstorm.md) | Visão, arquitetura, plataformas, roadmap, ideias de interface e pesquisa de soluções existentes |
| [Arquitetura definida](docs/brainstorm.md#3-arquitetura-definida) | Seção 3 do brainstorm: tecnologias usadas, separação em camadas e plataformas alvo |
| [Roteiro](docs/roteiro.md) | Etapas para tornar o app viável, com link para a issue de cada uma |
| [Changelog](CHANGELOG.md) | O que mudou em cada versão, com link para as issues |
| [Instruções para agentes de IA](AGENTS.md) | Regras de idioma, documentação, código, versões e segurança que os agentes de IA seguem neste repositório |

Todo documento novo do projeto entra nesta lista. O português do Brasil é o idioma
principal; cada documento tem uma tradução para o inglês, e as duas versões são
atualizadas juntas.

## Estado atual

O app já tem o caminho completo, do rosto à fala. No **primeiro teste com webcam**, no
Windows 11, foi possível ativar o app e escrever uma frase só com o rosto. As medições
continuam na issue [#16](https://github.com/bjverde/FalaFael/issues/16).

Para aprender a usar, veja o **[Manual](docs/manual.md)**.

- **Ativar:** segure a expressão de SIM por 2 segundos. Um som avisa, e a tela fica
  verde. Para desativar, segure a de VOLTAR. Sem uso por 2 minutos, o app volta a
  dormir e guarda a frase.
- **Soletrar:** as letras passam uma a uma, das mais às menos prováveis depois do
  que já foi escrito. ESPAÇO e FALAR aparecem no meio das letras. Nos ajustes, dá para
  manter a ordem sempre igual. A tela mostra o que cada expressão faz:
  - **SIM** escolhe a opção.
  - **NÃO** volta uma opção; logo depois de uma escolha, desfaz a escolha.
  - **VOLTAR** vale como **APAGAR**: tira a última letra. Nos grupos, nas frases e no
    menu, volta às letras.
  - **ESPAÇO** termina a palavra e começa outra.
  - **FALAR** fala a frase na hora.
- **Escolher a ordem das letras:** nos ajustes, das mais às menos prováveis ou primeiro
  as vogais e depois as consoantes. O [manual](docs/manual.md#a-ordem-e-os-grupos-das-letras)
  explica cada critério.
- **Escolher por grupos:** nos ajustes, dá para escolher primeiro um grupo de cinco
  letras e depois a letra. Compensa com a ordem sempre igual. Com as letras mais
  prováveis primeiro, passar uma a uma costuma ser mais rápido.
- **Trocar o quarto comando:** em vez do ESPAÇO, ele pode levar às vogais, a FALAR, às
  FRASES ou ao MENU, ou ser desligado.
- **Ler a ajuda:** o botão Ajuda abre o manual dentro do app, também só com o rosto.
- **Abrir o menu:** a opção MENU, no meio das letras, leva a pedir ajuda, mudar a
  velocidade, calibrar, abrir os ajustes e desativar, tudo só com o rosto.
- **Usar frases prontas:** antes da primeira letra, a opção FRASES leva a uma lista
  de frases que são faladas sem soletrar. A lista é editada nos ajustes.
- **Completar palavras:** a partir de duas letras, o app sugere até duas palavras, já
  com acento, e aprende as que a pessoa mais usa. O dicionário tem cerca de 167 mil
  palavras e fica dentro do app, sem usar a internet.
- **Falar:** a frase é dita em voz alta e aparece em letras grandes, para quem
  conversa ouvir e ler.
- **Pedir ajuda:** segure o NÃO por 3 segundos, mesmo com o app em espera, ou use o
  botão de emergência. Um alarme toca até alguém parar ou até a pessoa segurar o SIM.
  O gesto pode ser desligado nos ajustes, por exemplo para quem bebe de canudo diante
  da câmera. Ele não funciona se o NÃO for fechar os olhos, porque dormir chamaria
  alguém.
- **Calibrar:** seis etapas (rosto neutro, SIM, NÃO, VOLTAR, ESPAÇO e FALAR), ou menos com
  comandos desligados, com o resultado logo depois de cada uma. Movimentos pequenos também servem, e o app sugere outra
  expressão quando ela funciona melhor.
- **Escolher a voz:** as vozes em português instaladas no aparelho, com volume, tom e
  velocidade. Só entram vozes que funcionam sem internet. O pedido de ajuda é sempre
  falado no volume máximo.
- **Ter um perfil por pessoa:** cada uma com a sua calibração, seus ajustes, suas
  frases e suas palavras. Os perfis são criados, trocados e apagados nos ajustes.
- **Ajustar:** velocidade, tempos, força de cada expressão e escolha do movimento de cada comando.

As expressões iniciais são levantar as sobrancelhas (SIM), fazer bico (NÃO), abrir a
boca (VOLTAR ou APAGAR), sorrir (ESPAÇO) e franzir a testa (FALAR).

A versão aparece na barra de título. O projeto usa
[versionamento semântico](https://semver.org/lang/pt-BR/), e o número fica no
`app/pubspec.yaml`.

Limitações conhecidas:

- O registro das detecções é um só para todos os perfis.
- As letras não têm acento nem cedilha; eles só aparecem nas palavras sugeridas e nas
  frases prontas.
- No Linux, o app não fala.
- A interface está apenas em português.

## Usar pelo teclado

Serve para experimentar sem câmera.

| Tecla | O que faz |
|---|---|
| Espaço ou Enter | Ativa o app; depois, vale como SIM |
| N | NÃO: volta uma opção ou desfaz |
| V ou Backspace | VOLTAR ou APAGAR |
| E ou A | ESPAÇO, ou o atalho escolhido nos ajustes |
| F | FALAR |
| Esc | Desativa o app ou para o alarme |

## Privacidade

As imagens são processadas no próprio computador: o app não as grava nem as envia
pela internet.

Os perfis, os ajustes, as frases prontas e o registro das detecções ficam guardados só no
aparelho. O registro contém apenas números, datas e nomes de sinais e expressões. O caminho do
registro aparece em **Ajustes > Medir e testar**.

Para melhorar as sugestões, o app também guarda no aparelho as palavras faladas e
quantas vezes cada uma foi usada, sem a frase nem a data. Cada perfil tem a sua lista.
Em **Ajustes > Palavras aprendidas**, dá para ver a lista e esquecer uma palavra ou
todas.

A biblioteca MediaPipe, do Google, envia ao Google métricas de uso quando há
internet: a tarefa usada, tempos de resposta, contagens e versões do sistema,
nunca as imagens. O pacote não oferece opção para desligar esse envio. O
reconhecimento funciona sem internet. Detalhes em
[Privacy and licenses](https://github.com/google/flutter-mediapipe/blob/main/doc/privacy_and_licenses.md)
(em inglês).

## Baixar e abrir no Windows

Não é preciso instalar o Flutter nem o Visual Studio. É preciso ter uma conta no
GitHub.

1. Entre no GitHub e abra as
   [compilações do app](https://github.com/bjverde/FalaFael/actions/workflows/app.yml).
2. Abra a compilação mais recente com a marca verde.
3. No fim da página, em **Artifacts**, baixe **FalaFael-windows-x64**.
4. Clique com o botão direito no arquivo baixado, escolha **Extrair Tudo** e abra
   `falafael.exe` na pasta extraída. Os outros arquivos precisam ficar junto dele.

O app ainda não tem assinatura digital, então o Windows pode mostrar um aviso. Se
você baixou o arquivo desta página, clique em **Mais informações** e em
**Executar assim mesmo**. Cada arquivo fica disponível por até 90 dias.

As duas próximas seções são só para quem vai programar.

## Preparar o Windows (só na primeira vez)

1. Instale o Flutter estável, 3.50.4 ou mais novo:
   https://docs.flutter.dev/get-started/install/windows/desktop
2. Instale o Visual Studio (não é o VS Code) com o item
   **Desenvolvimento para desktop com C++**.
3. Ative o Modo de Desenvolvedor do Windows, exigido pelos plugins:
   `start ms-settings:developers`
4. Confira com `flutter doctor`.

## Rodar

Baixe o repositório em uma pasta de caminho curto, sem acentos nem espaços
(ex.: `C:\dev`), e rode no terminal:

    git clone https://github.com/bjverde/FalaFael.git
    cd FalaFael/app
    flutter run -d windows --release

A primeira compilação baixa os pacotes e a biblioteca do MediaPipe, então
precisa de internet. Depois de compilado, o app funciona offline. O modelo de
reconhecimento já vem no projeto.

Se a câmera não abrir: em Configurações > Privacidade e segurança > Câmera,
permita o acesso de aplicativos da área de trabalho, e feche outros programas
que estejam usando a webcam.

Para compilar no Linux, instale antes estas bibliotecas:

    sudo apt-get install clang cmake ninja-build libgtk-3-dev libegl1 libgles2 \
      libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev \
      gstreamer1.0-plugins-base gstreamer1.0-plugins-good

## O que testar

1. Abra **Ajustes > Voz** e troque a voz, o volume e o tom; cada mudança fala uma
   amostra. Se faltar voz em português, masculina ou feminina, o app avisa. Para
   instalar: Configurações do Windows > Hora e idioma > Fala > Gerenciar vozes.
2. Abra **Ajustes > Calibrar** e siga as instruções. Se um cartão ficar vermelho,
   repita, troque a expressão ou aceite a sugerida.
3. Abra **Ajustes > Medir e testar** e faça cada expressão dez vezes. Conte quantas
   foram reconhecidas.
4. Na mesma tela, fale, ria e mexa a cabeça por um minuto. A cada sinal que você não
   quis fazer, clique em **Foi sem querer**.
5. Feche só o olho esquerdo. "Olho esq. fechado" deve subir mais que o direito.
6. Volte à tela inicial, ative com o rosto e escreva uma palavra curta. Deixe uma letra
   passar e use o NÃO para voltar.
7. Peça ajuda segurando o NÃO e pare o alarme segurando o SIM.
8. Anote as leituras por segundo, o atraso e os enganos na issue
   [#16](https://github.com/bjverde/FalaFael/issues/16). Não envie fotos nem vídeos
   do rosto.

## Estrutura de pastas

```text
FalaFael/
├── README.md            este documento
├── README.en.md         tradução deste documento para o inglês
├── LICENSE              licença do projeto
├── CHANGELOG.md         o que mudou em cada versão, em português (principal)
├── CHANGELOG.en.md      tradução para o inglês
├── AGENTS.md            instruções para agentes de IA
├── AGENTS.en.md         tradução das instruções para o inglês
├── CLAUDE.md            faz o Claude Code ler o AGENTS.md
├── GEMINI.md            faz o Gemini ler o AGENTS.md
├── .gitattributes       regras de fim de linha e de arquivos binários
├── .github/workflows/   testes, compilação para Windows e publicação das versões no GitHub
├── .github/scripts/     script que cria a tag e a release de uma versão
├── docs/                documentação
│   ├── brainstorm.md    visão e ideias do projeto, em português (principal)
│   ├── brainstorm.en.md tradução para o inglês
│   ├── manual.md        funcionamento básico, em português (principal)
│   ├── manual.en.md     tradução para o inglês
│   ├── roteiro.md       etapas do projeto, em português (principal)
│   ├── roteiro.en.md    tradução para o inglês
│   ├── imagens/         protótipos das telas e bandeiras
│   └── videos/          vídeo de demonstração
└── app/                 o aplicativo Flutter
    ├── pubspec.yaml     nome, versão e pacotes usados pelo app
    ├── lib/             código do app
    │   ├── main.dart    ponto de partida
    │   ├── nucleo/      regras do app em Dart puro, sem câmera nem tela
    │   ├── casca/       ligação com a câmera, a voz, os sons e os arquivos
    │   └── tela/        interface
    ├── test/            testes automáticos
    ├── assets/          modelo de reconhecimento facial, dicionário e sons de aviso
    ├── tool/            script que gera o dicionário
    ├── windows/         arquivos de compilação para Windows
    └── linux/           arquivos de compilação para Linux
```

- **Documentação:** cada documento em `docs/` tem dois arquivos, `nome.md` em
  português e `nome.en.md` em inglês.
- **Código:** o `nucleo/` não depende da câmera nem da tela, para poder ser testado
  sozinho e reaproveitado em outras plataformas. O código usa nomes em português.
- **Comandos:** os comandos `flutter` são rodados dentro de `app/`. Para rodar os
  testes, use `flutter test`.

As versões de `mediapipe_vision`, `camera` e `camera_desktop` estão fixas no
`app/pubspec.yaml` porque esses pacotes mudam com frequência.

## Licença

[Apache 2.0](LICENSE).

O modelo `face_landmarker`, incluído em `app/assets/mediapipe/`, é do Google e
também usa a licença Apache 2.0, segundo a documentação do MediaPipe.

O dicionário em `app/assets/dicionario/` é derivado do
[dicionário em português do Brasil do teclado do Android](https://android.googlesource.com/platform/packages/inputmethods/LatinIME/+/refs/heads/main/dictionaries/),
do Android Open Source Project, com licença Apache 2.0. Ele foi convertido pelo script
`app/tool/gerar_dicionario.dart`.
