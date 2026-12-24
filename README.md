# FalaFael

**Português (Brasil)** | [English](README.en.md)

🗣️ Aplicativo de código aberto que transforma expressões faciais em fala, usando
uma webcam.

O FalaFael é pensado para pessoas que não vocalizam e não têm coordenação motora
fina nas mãos. O objetivo é reconhecer expressões faciais pela câmera, conduzir
a varredura de letras, montar frases e falá-las em voz alta, para que a pessoa
converse com qualquer um sem depender de um intérprete.

## Documentos

| Documento | O que contém |
|---|---|
| [Brainstorm do projeto](docs/brainstorm.md) | Visão, arquitetura, plataformas, roadmap, ideias de interface e pesquisa de soluções existentes |
| [Roteiro](docs/roteiro.md) | Etapas para tornar o app viável, com link para a issue de cada uma |
| [Instruções para agentes de IA](AGENTS.md) | Regras de idioma, documentação, código e segurança que os agentes de IA seguem neste repositório |

Todo documento novo do projeto entra nesta lista. O português do Brasil é o idioma
principal; cada documento tem uma tradução para o inglês, e as duas versões são
atualizadas juntas.

## Estado atual

O projeto está no começo. Este é o primeiro marco da prova de conceito: um app
Flutter que abre a webcam, lê o rosto com o MediaPipe Face Landmarker e mostra
ao vivo o valor de cada expressão.

- Ele **ainda não reconhece sinais, não faz a varredura de letras e não fala**.
  Os números na tela vão servir para escolher os limiares de SIM, NÃO e TALVEZ.
- O alvo deste marco é o Windows x64. O app **ainda não foi testado no Windows
  nem com uma webcam**; até aqui ele só foi compilado e testado no Linux.
- A interface está apenas em português.

## Privacidade

As imagens são processadas no próprio computador: o app não as grava nem as envia
pela internet.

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

## O que testar

1. Com o rosto parado, clique em **Zerar picos** e espere uns 10 segundos.
   Anote o "Maior valor" dos quatro cartões: é o ruído do repouso.
2. Zere e faça cada expressão três vezes. Anote os valores.
3. Zere, depois fale, ria e mexa a cabeça por um minuto. Os valores que
   subirem aqui são os futuros falsos positivos.
4. Feche só o olho esquerdo. "Olho esq. fechado" deve subir mais que o direito.
5. Anote também as leituras por segundo e o atraso.

## Estrutura de pastas

```text
FalaFael/
├── README.md            este documento
├── README.en.md         tradução deste documento para o inglês
├── LICENSE              licença do projeto
├── AGENTS.md            instruções para agentes de IA
├── AGENTS.en.md         tradução das instruções para o inglês
├── CLAUDE.md            faz o Claude Code ler o AGENTS.md
├── GEMINI.md            faz o Gemini ler o AGENTS.md
├── .gitattributes       regras de fim de linha e de arquivos binários
├── .github/workflows/   testes automáticos e compilação para Windows no GitHub
├── docs/                documentação
│   ├── brainstorm.md    visão e ideias do projeto, em português (principal)
│   ├── brainstorm.en.md tradução para o inglês
│   ├── roteiro.md       etapas do projeto, em português (principal)
│   └── roteiro.en.md    tradução para o inglês
└── app/                 o aplicativo Flutter
    ├── pubspec.yaml     nome, versão e pacotes usados pelo app
    ├── lib/             código do app
    │   ├── main.dart    ponto de partida
    │   ├── nucleo/      regras do app em Dart puro, sem câmera nem tela
    │   ├── casca/       ligação com a webcam e o MediaPipe
    │   └── tela/        interface
    ├── test/            testes automáticos
    ├── assets/          modelo de reconhecimento facial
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
