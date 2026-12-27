# Roteiro do FalaFael

**Português (Brasil)** | [English](roteiro.en.md)

As etapas para tornar o app viável, na ordem em que serão feitas. Cada uma tem uma
issue no GitHub, com o objetivo e os critérios de conclusão. A situação de cada
etapa (aberta ou concluída) é a da issue. O roteiro nasceu do
[Brainstorm do projeto](brainstorm.md).

## Primeira versão usável, no Windows

Ao fim desta parte, uma pessoa consegue ativar o app com o rosto, soletrar uma
frase, ouvi-la em voz alta e mostrá-la em letras grandes para quem está com ela.

| Issue | Etapa | Para que serve |
|---|---|---|
| [#5](https://github.com/bjverde/FalaFael/issues/5) | Gerar o app para Windows pelo GitHub Actions | Baixar, extrair e abrir, sem instalar Flutter nem Visual Studio |
| [#6](https://github.com/bjverde/FalaFael/issues/6) | Reconhecer sinais por limiar, tempo de permanência e suavização | Os valores do rosto viram SIM, NÃO e TALVEZ |
| [#7](https://github.com/bjverde/FalaFael/issues/7) | Ativar, desativar e voltar a dormir sozinho | As expressões são ignoradas até o app ser ativado |
| [#8](https://github.com/bjverde/FalaFael/issues/8) | Varrer as letras e montar a frase | Soletrar só com o rosto, ou com o teclado |
| [#9](https://github.com/bjverde/FalaFael/issues/9) | Criar as telas de espera e de uso, na horizontal e na vertical | Segue os modelos de tela do projeto |
| [#10](https://github.com/bjverde/FalaFael/issues/10) | Falar em voz alta e avisar por som | A outra pessoa escuta a frase |
| [#11](https://github.com/bjverde/FalaFael/issues/11) | Mostrar a frase em letras grandes para quem conversa | A outra pessoa também lê a frase, de longe |
| [#12](https://github.com/bjverde/FalaFael/issues/12) | Calibrar as expressões de cada pessoa | Os limiares saem do rosto da própria pessoa |
| [#13](https://github.com/bjverde/FalaFael/issues/13) | Ajustar velocidade, tempos e limiares, e guardar no aparelho | Os ajustes continuam valendo depois de fechar o app |
| [#14](https://github.com/bjverde/FalaFael/issues/14) | Registrar as detecções para medir acertos e erros | Só números, nunca imagens |
| [#15](https://github.com/bjverde/FalaFael/issues/15) | Botão de emergência | Chama quem está por perto, mesmo em espera |
| [#16](https://github.com/bjverde/FalaFael/issues/16) | Testar no Windows com webcam e definir os valores | **Depende de uma pessoa diante da câmera**; confirma se o app é viável |

## Versão 0.2.0, com o resultado do primeiro teste

| Issue | Etapa | Para que serve |
|---|---|---|
| [#31](https://github.com/bjverde/FalaFael/issues/31) | Mostrar a versão na barra de título | Saber qual versão está aberta |
| [#32](https://github.com/bjverde/FalaFael/issues/32) | Usar "fazer bico" como NÃO padrão | Fechar os olhos ficou parecido demais com o rosto parado |
| [#33](https://github.com/bjverde/FalaFael/issues/33) | Menu e ajustes só com o rosto | Mudar a velocidade e calibrar sem usar as mãos |
| [#34](https://github.com/bjverde/FalaFael/issues/34) | Calibração em etapas e com movimentos finos | Mais clara, e serve para movimentos pequenos |
| [#35](https://github.com/bjverde/FalaFael/issues/35) | Navegação com voltar e ajuda na tela | Voltar a uma letra que já passou |
| [#38](https://github.com/bjverde/FalaFael/issues/38) | Chamar a emergência com o rosto | Pedir ajuda sem usar as mãos |

## Depois da primeira versão

A ordem pode mudar conforme o resultado da issue [#16](https://github.com/bjverde/FalaFael/issues/16).

| Issue | Etapa | Para que serve |
|---|---|---|
| [#17](https://github.com/bjverde/FalaFael/issues/17) | Frases prontas | Falar frases comuns sem soletrar |
| [#18](https://github.com/bjverde/FalaFael/issues/18) | Sugerir palavras | Completar a palavra depois de poucas letras |
| [#19](https://github.com/bjverde/FalaFael/issues/19) | Varredura por linhas e colunas e atalhos pessoais | Chegar mais rápido à letra |
| [#20](https://github.com/bjverde/FalaFael/issues/20) | Perfis por pessoa | Calibração, ajustes e frases de cada um |
| [#21](https://github.com/bjverde/FalaFael/issues/21) | Versão para Android | Uso portátil, na vertical |
| [#22](https://github.com/bjverde/FalaFael/issues/22) | Versão para iPhone | Exige um Mac ou um serviço de compilação em nuvem |
| [#23](https://github.com/bjverde/FalaFael/issues/23) | Escutar o interlocutor e sugerir respostas | Transcrição no próprio aparelho |
| [#24](https://github.com/bjverde/FalaFael/issues/24) | Equipamento fixo para cadeira de rodas | Mini PC ou celular com power bank |
| [#36](https://github.com/bjverde/FalaFael/issues/36) | Prever as próximas letras com um dicionário offline | Letras mais prováveis primeiro, sem internet |
| [#39](https://github.com/bjverde/FalaFael/issues/39) | Escolher a voz: masculina, feminina e tom | Uma voz que represente a pessoa, sem internet |
| [#40](https://github.com/bjverde/FalaFael/issues/40) | Ajustar o volume da voz | Aumentar e diminuir nos ajustes |
| [#44](https://github.com/bjverde/FalaFael/issues/44) | Manual do funcionamento básico | Saber qual movimento usar em cada item da tela |
| [#45](https://github.com/bjverde/FalaFael/issues/45) | Usar o atalho para o ESPAÇO | Separar as palavras com um só movimento |
| [#46](https://github.com/bjverde/FalaFael/issues/46) | Ver as palavras aprendidas e esquecer uma ou todas | Saber o que o app aprendeu |
| [#50](https://github.com/bjverde/FalaFael/issues/50) | Trocar o TALVEZ por VOLTAR, que apaga com o app ativo | Corrigir uma letra com um só movimento |
| [#51](https://github.com/bjverde/FalaFael/issues/51) | Incluir o ESPAÇO como quarto comando, já ligado | Separar as palavras sem abrir os ajustes |
| [#52](https://github.com/bjverde/FalaFael/issues/52) | Botão de ajuda com o manual dentro do app | Aprender a usar sem sair do app nem ter internet |
| [#53](https://github.com/bjverde/FalaFael/issues/53) | Escolher o critério da ordem e do agrupamento das letras | Achar a letra pela regra mais fácil para a pessoa |
| [#55](https://github.com/bjverde/FalaFael/issues/55) | Incluir o FALAR como comando e escolher o movimento de cada comando | Falar na hora e adaptar os movimentos à pessoa |

## Como trabalhamos

- Todo commit cita o número da issue, por exemplo `(#8)`.
- Uma issue é fechada quando o código dela entra na branch `main`.
- Uma etapa nova vira uma issue e uma linha neste documento.
