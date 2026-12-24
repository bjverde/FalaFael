# AGENTS.md

**Português (Brasil)** | [English](AGENTS.en.md)

Instruções para os agentes de IA que trabalham neste repositório. A descrição do
projeto, a estrutura de pastas e a lista de documentos estão no
[README](README.md).

## Idioma e comunicação

- Responda em **português do Brasil (pt-BR)**, de forma objetiva e clara.
- Escreva em português os comentários, as mensagens de commit, os pull requests
  e os nomes criados no código.

## Documentação

- O português é o idioma principal. Cada documento tem dois arquivos: `nome.md`
  em português e `nome.en.md`, identificado como tradução para o inglês.
- Ao criar ou alterar um documento, atualize as duas versões na mesma alteração.
- Ao criar um documento ou mudar as pastas, atualize o sumário e a estrutura de
  pastas em `README.md` e `README.en.md`.

## Código

- O aplicativo Flutter fica em `app/`. Rode os comandos `flutter` dentro dela.
- `app/lib/nucleo/` é Dart puro: não importe Flutter, câmera nem MediaPipe ali.
- `app/lib/tela/` usa a câmera e o reconhecimento só por meio de `LeitorFacial`.
- Analise a imagem da câmera **sem espelhar**; espelhe só o que aparece na tela.
  Caso contrário, os lados esquerdo e direito do rosto são trocados.
- `mediapipe_vision`, `camera` e `camera_desktop` têm versão fixa no
  `pubspec.yaml`. Só as atualize quando isso for pedido.
- Não edite à mão os arquivos gerados pelo Flutter
  (`app/*/flutter/generated_*`) nem `app/assets/mediapipe/manifest.json`.
- Antes de concluir uma alteração no código, rode `flutter analyze` e
  `flutter test`. Diga o que foi testado e em qual sistema.

## Boas práticas

- **Alterações mínimas:** mude só o que foi pedido, sem refatorar código não
  relacionado.
- **Comentários:** mantenha os comentários existentes que não façam parte da
  alteração.
- **Arquivos ignorados:** respeite os `.gitignore` do repositório.
- **Fins de linha:** siga o `.gitattributes`.
- **Segurança:** nunca versione credenciais, tokens, senhas, chaves de assinatura
  do app nem arquivos `.env`.
- **Privacidade:** nunca versione fotos, vídeos, gravações ou dados que
  identifiquem quem usa ou testa o app. Não acrescente envio de dados pela
  internet sem que isso seja pedido.
- **Licença:** o projeto usa Apache 2.0. Não copie código de projetos com licença
  incompatível, como GPL e AGPL.

## Scripts

- Salve `.sh`, `.bat` e `.cmd` em UTF-8 **sem BOM**. O BOM quebra a linha
  `#!/usr/bin/env bash`.
- Em `.bat` e `.cmd` com acentos, use `chcp 65001 >nul` no início.
- Salve `.ps1` em UTF-8 **com BOM**, para os acentos funcionarem no Windows
  PowerShell 5.1.
- Informe a codificação exigida em um comentário no cabeçalho de cada script.

## Nomes de arquivos

- Não use acentos, espaços, emojis nem caracteres especiais.
