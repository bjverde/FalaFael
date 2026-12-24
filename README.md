# FalaFael

**Português (Brasil)** | [English](README.en.md)

🗣️ Aplicativo de código aberto que transforma expressões faciais em fala, usando
uma webcam.

O FalaFael é pensado para pessoas que não vocalizam e não têm coordenação motora
fina nas mãos. O objetivo é reconhecer expressões faciais pela câmera, conduzir
a varredura de letras, montar frases e falá-las em voz alta, para que a pessoa
converse com qualquer um sem depender de um intérprete.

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

## Organização

- `docs/`: documentação, em português e em inglês.
- `app/`: o aplicativo Flutter. Os comandos `flutter` são rodados dentro desta
  pasta.
  - `lib/nucleo/`: Dart puro, sem câmera nem tela.
  - `lib/casca/`: webcam e MediaPipe.
  - `lib/tela/`: interface.
  - `test/`: testes automáticos, rodados com `flutter test`.
  - `assets/`: modelo de reconhecimento facial.
  - `windows/` e `linux/`: arquivos de compilação de cada plataforma.

O código usa nomes em português.

As versões de `mediapipe_vision`, `camera` e `camera_desktop` estão fixas no
`app/pubspec.yaml` porque esses pacotes mudam com frequência.

## Documentação

O português do Brasil é o idioma principal da documentação. Cada documento tem
uma tradução para o inglês, e as duas versões são atualizadas juntas.

- [Brainstorm do projeto](docs/brainstorm.md): visão, arquitetura, plataformas,
  roadmap, ideias de interface e pesquisa de soluções existentes.

## Licença

[Apache 2.0](LICENSE).

O modelo `face_landmarker`, incluído em `app/assets/mediapipe/`, é do Google e
também usa a licença Apache 2.0, segundo a documentação do MediaPipe.
