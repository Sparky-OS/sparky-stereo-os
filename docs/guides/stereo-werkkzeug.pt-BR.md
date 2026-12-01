# Stereo Werkkzeug: texturas procedurais, com parceiros de IA

[English](stereo-werkkzeug.en.md) · [Polski](stereo-werkkzeug.pl.md) · [Português (Brasil)](stereo-werkkzeug.pt-BR.md) · [Français](stereo-werkkzeug.fr.md) · [Deutsch](stereo-werkkzeug.de.md) · [Español](stereo-werkkzeug.es.md) · [日本語](stereo-werkkzeug.ja.md) · [한국어](stereo-werkkzeug.ko.md) · [简体中文](stereo-werkkzeug.zh-CN.md) · [繁體中文](stereo-werkkzeug.zh-TW.md)

**Em resumo:** instale o Stereo Werkkzeug pelo Stereo APTus, abra-o no Menu de aplicativos, em Gráficos, e monte uma textura com operadores ou deixe o programa encontrar os operadores para uma imagem que você escolher; depois veja o relevo da textura numa esfera, em 3D numa tela 3D.

O Stereo Werkkzeug é o editor de texturas do Sparky Stereo OS, feito sobre o werkkzeug3, a ferramenta com que a Farbrausch fez as suas demos e o .kkrieger.
Uma textura é um procedimento curto, alguns operadores que a desenham, em vez de uma imagem: ela continua pequena, não tem tamanho próprio, e cada passo pode ser mudado depois.
Parceiros de IA podem trabalhar no mesmo projeto com você, da forma que você escolher.
As imagens desta página mostram o programa em inglês; os nomes em negrito são os que ele mostra em português.

## Instalar

1. Abra o **Stereo APTus** no Menu de aplicativos (**Sistema**). Ele pede a sua senha e depois lê o que cada fonte de pacotes oferece antes de abrir a janela, o que pode levar alguns minutos.
2. Em **Reprodutores, editores e ferramentas estéreo**, encontre o **Stereo Werkkzeug**. O cartão diz o que será baixado e quanto espaço ocupa antes de você instalar.
3. Clique em **Instalar**.

Num terminal, é `sudo apt install stereo-werkkzeug`.

## Abrir

Abra o **Menu de aplicativos**, depois **Gráficos** e **Stereo Werkkzeug**, ou digite "Werkkzeug" no campo de busca do menu.

![O Menu de aplicativos com Gráficos aberto no Stereo Werkkzeug](images/stereo-werkkzeug/menu.jpg)

Na primeira vez que um parceiro de IA se conecta, o programa pergunta como os parceiros devem trabalhar nos seus projetos (veja abaixo); até você responder, um parceiro pode ler e desenhar o seu projeto, mas não alterá-lo.

## Fazer uma textura

- **Arquivo > Novo a partir de um exemplo** abre uma textura pronta para desmontar, ou **Arquivo > Abrir…** abre um projeto do werkkzeug3 (`.k`).
- **Editar > Adicionar um operador…** acrescenta um passo; os valores de cada operador ficam no painel **Parâmetros**, e toda alteração pode ser desfeita.

## Deixar o programa encontrar uma textura para uma imagem

1. **Editar > Ajustar uma imagem…** e escolha uma imagem. O painel **Ajustar uma imagem** mostra o nome e o tamanho dela.
2. **Como ajustar…** abre **Como ajustar a imagem**. A última linha, **A imagem mostra**, é onde você diz o que há na imagem: um muro de tijolos (**Um muro de tijolos: os tijolos saltados, um degrau arredondado até a argamassa**) ou casca de árvore (**Casca: fissuras afundadas, nós saltados**); o tipo decide como o relevo é lido. As outras linhas podem ficar como estão.
3. **OK** e depois **Ajustar a imagem**. O programa lê os pixels da imagem e coloca operadores que desenham uma imagem parecida, numa página própria (uma foto de tijolos de 512 × 512 levou cerca de 10 segundos). Cada operador pode ser mudado, e **Desfazer** volta passo a passo.

![Como ajustar a imagem, com "Um muro de tijolos" escolhido](images/stereo-werkkzeug/how-to-fit.jpg)

![O muro de tijolos ajustado: a sua página de operadores e o diário dos dois passos do ajuste](images/stereo-werkkzeug/fitted.jpg)

## Ver em 3D

- **Exibir > Mostrar a imagem sobre > Uma esfera** (ou um plano, ou um cubo) mostra a textura sobre um objeto iluminado, com o seu relevo.
- **3D > Mostrar em 3D**, marcado desde o início, mostra a pré-visualização com uma imagem para cada olho, dentro da janela; desmarque para ver uma só imagem.
- **3D > Configurações de tela…** abre as configurações de tela da área de trabalho, onde o 3D de cada tela é ligado e onde se definem o seu formato, a ordem dos olhos e a profundidade. O Stereo Werkkzeug entrega os dois olhos à área de trabalho; o formato da tela é da área de trabalho.
- **3D > Resolução de renderização por olho** define com quantos pixels cada olho é desenhado.
- **Arquivo > Exportar a imagem estéreo…** grava os dois olhos num PNG estéreo (`.pns`).

![A textura de tijolos numa esfera na pré-visualização](images/stereo-werkkzeug/sphere.jpg)

## Salvar

**Arquivo > Salvar** guarda o projeto como projeto do werkkzeug3 (`.k`): as suas páginas e operadores, não uma imagem; por isso ele continua pequeno e cada passo continua alterável.
Se você fechar a janela com alterações não salvas, o programa pergunta se deve salvá-las.

## Trabalhar com um parceiro de IA

Um assistente que fala o Model Context Protocol se conecta à janela aberta pela ferramenta do próprio programa:

```sh
swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"
```

No Claude Code, por exemplo: `claude mcp add stereo-werkkzeug -- swz-mcp --attach "$XDG_RUNTIME_DIR/stereo-werkkzeug.sock"`; outros assistentes têm a sua própria forma de acrescentar um servidor.

Na primeira vez, o programa pergunta **Como os parceiros de IA devem trabalhar nos seus projetos?**

![A pergunta na primeira conexão de um parceiro, com nada escolhido ainda](images/stereo-werkkzeug/partner-question.jpg)

- **Aplicar e mostrar:** a alteração de um parceiro é feita na hora, com o nome do parceiro, e mostrada; você a desfaz como qualquer outro passo.
- **Apenas sugerir:** a alteração de um parceiro fica guardada como sugestão até você aceitá-la.
- **Perguntar a cada vez:** você é perguntado sobre cada alteração, e o parceiro espera a sua resposta.

A sua escolha fica guardada, e você pode mudá-la a qualquer momento em **Configurações > Configurar Stereo Werkkzeug…**, página **Parceiros de IA**.

`wz --help` e `swz-mcp --help` dizem, em português, como usar os comandos do programa; `man wz` traz o manual (em inglês).

## Remover

No Stereo APTus, o mesmo cartão tem **Desinstalar**; num terminal, `sudo apt purge stereo-werkkzeug`.
Os seus projetos são arquivos seus e ficam onde você os salvou.

## Créditos

O werkkzeug3 e os seus operadores são da Farbrausch e da .theprodukkt (Dierk Ohlerich, Fabian Giesen, Thomas Mahlke, Christoph Muetze, Tammo Hinrichs e Bastian Zuehlke), licença BSD; os créditos da edição estão em [ATTRIBUTIONS.md](../../ATTRIBUTIONS.md).
