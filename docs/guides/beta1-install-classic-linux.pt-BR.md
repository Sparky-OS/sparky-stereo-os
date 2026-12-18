# Sparky Stereo OS 9 beta 1: experimente e depois instale ao lado do Windows

**Versão curta:** quer apenas ver o desktop 3D no seu PC com Windows, sem instalar? [Experimente no seu PC com Windows](try-on-windows.pt-BR.md), uma página, dez passos; o passo 1 guarda a sua chave de recuperação do BitLocker.

Este guia leva você do download até o desktop 3D, primeiro a partir de um pendrive e depois instalado ao lado do Windows no mesmo disco.
Ele foi escrito para quem conhece Linux do jeito clássico, com uma partição para cada pasta do sistema, e começa a partir daí.

Sparky Stereo OS, a edição de Daniel Ramos do SparkyLinux (de Paweł "pavroo" Pijanowski).
Ele é o Debian 14 "Forky" com SparkyLinux e KDE Plasma, mais uma pilha de 3D estéreo: o desktop inteiro, não apenas filmes e jogos, pode ser exibido em 3D nas telas que você já tem.

![O menu de inicialização do pendrive](images/beta1/boot-menu-uefi.jpg)

Esta é a beta 1.
Tudo neste guia foi executado na imagem da beta 1 em máquinas virtuais, conforme descrito em cada seção.
O que não pôde ser executado lá está marcado como não testado.
Os problemas conhecidos da beta 1 estão listados perto do final.

<a id="contents"></a>
## Sumário

1. [Baixar e conferir a imagem](#1-download-and-check-the-image)
2. [O pendrive ao vivo: para que ele serve](#2-the-live-usb-what-it-is-for)
3. [Gravar o pendrive](#3-writing-the-stick)
4. [Iniciar pelo pendrive](#4-booting-the-stick)
5. [O desktop 3D na sessão ao vivo](#5-the-3d-desktop-in-the-live-session)
6. [De uma partição por pasta para uma só partição](#6-from-one-partition-per-folder-to-one-partition)
7. [Instalar ao lado do Windows](#7-installing-beside-windows)
8. [Depois da instalação](#8-after-the-installation)
9. [Problemas conhecidos da beta 1](#9-known-issues-of-beta-1)
10. [Relatar o que você encontrar](#10-reporting-what-you-find)

<a id="1-download-and-check-the-image"></a>
## 1. Baixar e conferir a imagem

O link de download vai para testadores da beta: peça no [tópico dos testadores da beta](https://github.com/Sparky-OS/sparky-stereo-os/issues/25).

| Arquivo | sparky-stereo-os-9-mashtabba-beta1-x86_64.iso |
|---|---|
| Tamanho | 5.166.120.960 bytes |
| SHA-256 | `3564fc23315117bb552543235e889e5a398c9cf13e41ec0cceb6086ff43a25ab` |
| SHA-512 | `cd7c3da5ae699b951471a4c9d6e7443f5a8944fd7eb3a0f2f7d311c96275689be1e056c0ea96296f4ffd75ba4c3b21a5d79c499bb8a34e43b7d89784a35bd377` |

Confira o arquivo antes de gravá-lo em um pendrive.

No Windows, em um Prompt de Comando na pasta do download:

```
certutil -hashfile sparky-stereo-os-9-mashtabba-beta1-x86_64.iso SHA256
certutil -hashfile sparky-stereo-os-9-mashtabba-beta1-x86_64.iso SHA512
```

No PowerShell, `Get-FileHash .\sparky-stereo-os-9-mashtabba-beta1-x86_64.iso -Algorithm SHA256` dá o mesmo resultado.
O Windows imprime a soma em letras minúsculas ou maiúsculas; as letras são as mesmas.

No Linux:

```
sha256sum sparky-stereo-os-9-mashtabba-beta1-x86_64.iso
sha512sum sparky-stereo-os-9-mashtabba-beta1-x86_64.iso
```

Se alguma soma for diferente, baixe o arquivo novamente.

<a id="2-the-live-usb-what-it-is-for"></a>
## 2. O pendrive ao vivo: para que ele serve

O pendrive é um sistema completo que roda a partir do pendrive e da memória, e não altera nada nos seus discos até que você abra o instalador.
Ele serve para testar o seu hardware, mostrar o desktop 3D e instalar o sistema.

Uma sessão ao vivo é mais lenta do que um sistema instalado.
Cada programa é lido de uma imagem compactada no pendrive e descompactado enquanto roda, por isso os programas demoram mais para abrir e a primeira inicialização do desktop leva alguns minutos.
Julgue a velocidade do Sparky Stereo OS apenas depois de instalado.

Nada do que você alterar na sessão ao vivo fica guardado após reiniciar.
O usuário da sessão ao vivo é `live`, com a senha `live`.

O que experimentar na sessão ao vivo:

- o desktop 3D nas suas telas, no formato que cada tela entende (seção 5);
- fotos 3D no Gwenview, vídeos 3D no mpv e no Bino, além dos protetores de tela e papéis de parede em 3D;
- suas placas de vídeo e telas: qual placa controla qual tela e se os formatos 3D chegam até elas como esperado.

<a id="3-writing-the-stick"></a>
## 3. Gravar o pendrive

Você precisa de um pendrive de pelo menos 8 GB.
Tudo o que estiver nele será apagado.

Três caminhos foram considerados: Rufus e Ventoy no Windows, Ventoy e dd no Linux.

| Ferramenta | Modo | Situação na beta 1 |
|---|---|---|
| dd (Linux) | cópia bruta | Testado: a imagem inicia como disco USB em todos os firmwares do conjunto de testes |
| Rufus (Windows) | modo Imagem DD | Uma cópia bruta como o dd, então espera-se o mesmo resultado; o próprio Rufus não foi executado |
| Rufus (Windows) | modo Imagem ISO | Não testado; não recomendado para a beta 1 |
| Ventoy (Linux) | Ventoy 1.1.18 com suporte a Secure Boot | Testado: BIOS, UEFI e UEFI com Secure Boot |
| Ventoy (Windows) | o mesmo Ventoy, gravado pelo Windows | Mesmo pendrive acima, então espera-se o mesmo resultado; não executado no Windows |

<a id="rufus-in-dd-image-mode"></a>
### Rufus, no modo Imagem DD

1. Abra o Rufus e escolha o seu pendrive em Device (Dispositivo).
2. Em Boot selection (Seleção de Boot), clique em SELECT (SELECIONAR) e escolha a imagem.
3. Clique em START (INICIAR).
4. O Rufus avisa que a imagem é uma imagem ISOHybrid e pergunta como gravá-la.
   Escolha "Write in DD Image mode" (Gravar no modo Imagem DD) e confirme em OK.
5. Confirme que o pendrive será apagado.

No modo Imagem DD, o Rufus ignora suas opções de esquema de partição e sistema de arquivos: o pendrive vira uma cópia exata da imagem, que inicia em modo BIOS e em modo UEFI, com e sem Secure Boot.

O modo Imagem ISO copia os arquivos para um pendrive FAT32 ou NTFS.
A imagem contém um arquivo maior do que 4 GB, então o Rufus precisaria usar NTFS com o próprio carregador UEFI:NTFS dele.
Esse caminho não foi testado na beta 1, portanto use o modo Imagem DD.

### Ventoy

O Ventoy coloca um pequeno menu de inicialização no pendrive, e você copia os arquivos de imagem para ele como em qualquer outro pendrive.

No Windows, execute `Ventoy2Disk.exe`, abra o menu Option (Opção) e marque Secure Boot Support (Suporte ao Boot Seguro), escolha o seu pendrive e clique em Install (Instalar).
No Linux, a partir da pasta descompactada do Ventoy, como root:

```
sh Ventoy2Disk.sh -i -s /dev/sdX
```

Aqui `-s` adiciona o suporte a Secure Boot e `/dev/sdX` é o seu pendrive (confira antes com `lsblk`).
Depois copie o arquivo da imagem para a partição grande do pendrive e confira novamente com `sha256sum` se quiser ter certeza.

Com o Secure Boot ligado, o Ventoy precisa de um cadastro único próprio, separado da chave do Sparky Stereo OS da seção 4.
Na primeira inicialização, o firmware para com "Verification failed: (0x1A) Security Violation".

![Primeira inicialização do Ventoy sob Secure Boot](images/beta1/ventoy-sb-violation.png)

Pressione Enter, escolha "Enroll key from disk" (Cadastrar chave a partir do disco), abra o volume VTOYEFI do pendrive e escolha `ENROLL_THIS_KEY_IN_MOKMANAGER.cer`.

![A chave do Ventoy no MokManager](images/beta1/ventoy-enrol-key.png)

Escolha Continue (Continuar), depois Yes (Sim) e depois Reboot (Reiniciar).
Depois disso, o menu do Ventoy lista a imagem; escolha a imagem, depois "Boot in normal mode" (Iniciar no modo normal), e o menu do próprio pendrive aparece em seguida.

<a id="dd-on-linux"></a>
### dd, no Linux

```
lsblk
sudo dd if=sparky-stereo-os-9-mashtabba-beta1-x86_64.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

Substitua `/dev/sdX` pelo pendrive inteiro (não por uma partição como `/dev/sdX1`), e confira duas vezes com `lsblk`: o dd grava em qualquer dispositivo que você informar.

<a id="4-booting-the-stick"></a>
## 4. Iniciar pelo pendrive

<a id="choosing-the-stick"></a>
### Escolher o pendrive

A maioria dos firmwares abre um menu de inicialização só para esta vez com uma tecla ao ligar o computador: F8 em placas-mãe ASUS, F11 ou F12 em muitas outras, às vezes Esc.
Escolha o pendrive lá.
Se o pendrive aparecer duas vezes, uma delas com "UEFI:" na frente, escolha a entrada UEFI: é a que você deve usar para uma instalação ao lado de um Windows em modo UEFI.

O menu do pendrive informa em qual modo ele iniciou, "(UEFI mode)" ou "(BIOS mode)" no título.
Para uma sessão ao vivo, os dois modos funcionam.
Para instalar ao lado do Windows, precisa ser o modo UEFI, porque o Windows em um disco GPT inicia em modo UEFI e os dois sistemas compartilham a partição de sistema EFI dele.

O menu oferece:

| Entrada | O que faz |
|---|---|
| Sparky Stereo OS (live) | A sessão ao vivo em inglês, com o kernel da edição |
| Sparky Stereo OS (live, Deutsch) | A mesma sessão, em alemão com teclado alemão |
| Sparky Stereo OS with Debian's signed kernel | A sessão ao vivo com o próprio kernel do Debian, que não precisa de chave; os recursos estéreo do kernel da edição ficam de fora |
| Enrol the Sparky Stereo OS key | Abre o MokManager para cadastrar a chave da edição a partir do pendrive (abaixo) |
| Safe graphics (nomodeset) | Para uma tela que permanece preta com a entrada normal |
| Copy ToRAM | Copia a imagem inteira para a memória primeiro e depois roda sem o pendrive |

<a id="boards-with-their-own-management-controller"></a>
### Placas-mãe com controlador de gerenciamento próprio

Placas-mãe de servidor e de estação de trabalho com controlador de gerenciamento (BMC) têm um pequeno chip VGA próprio.
As telas do firmware, o menu do pendrive e a tela de inicialização podem aparecer nessa porta VGA e não na sua placa de vídeo.
Na configuração do firmware, uma opção geralmente chamada "VGA Priority" (em Advanced, PCI Subsystem Settings, em firmwares AMI) escolhe qual saída vem primeiro; defina para a placa de vídeo dedicada ("Offboard Device").
Algumas placas-mãe também têm um jumper para desligar a VGA integrada.

Nessas placas-mãe, as configurações de fábrica costumam iniciar pendrives apenas em modo legado (CSM).
Procure as configurações de CSM: "Boot Option filter" deve permitir UEFI ("UEFI and Legacy" ou "UEFI only"), e a política de option ROM de vídeo deve ficar em UEFI se você quiser ver as telas do firmware na placa de vídeo dedicada em modo UEFI.

Assim que o desktop inicia, o Sparky Stereo OS coloca o desktop na placa de vídeo que tem telas conectadas, mesmo quando o firmware escolheu primeiro a VGA do controlador de gerenciamento.
Isso foi testado com disposições simuladas de placas, não em uma placa-mãe com controlador de gerenciamento.

<a id="graphics-cards"></a>
### Placas de vídeo

A sessão ao vivo escolhe o driver de vídeo por conta própria e informa isso em uma notificação:

- Placas NVIDIA da geração Turing e mais recentes (GeForce RTX, Quadro RTX, série RTX A e posteriores) recebem o driver NVIDIA da edição, versão 615 com módulos de kernel abertos.
- Placas NVIDIA mais antigas (Pascal e anteriores, como GeForce 10 e Quadro P) recebem o driver aberto nouveau.
  Os drivers legados fechados da NVIDIA não compilam para o kernel da beta 1.
- Com o Secure Boot ligado e a chave da edição não cadastrada, a sessão ao vivo inicia com o kernel do Debian, que não tem módulos NVIDIA, portanto também usa o nouveau.

Para escolher manualmente, edite a entrada do menu com `e` e adicione `sparky.gpu=nvidia` ou `sparky.gpu=nouveau` à linha que começa com `linux`, depois inicie com F10.

<a id="secure-boot-and-the-sparky-stereo-os-key"></a>
### Secure Boot e a chave do Sparky Stereo OS

Com o Secure Boot ligado, o pendrive inicia pelo shim assinado do Debian e pelo GRUB assinado do Debian, que todo computador com Secure Boot aceita.
O kernel próprio da edição é assinado com a chave da edição.
O seu firmware não conhece essa chave até que você a cadastre uma vez, como Machine Owner Key (MOK).

```mermaid
flowchart LR
  FW["Firmware com Secure Boot"] --> SHIM["shim, assinado pela CA UEFI da Microsoft"]
  SHIM --> GRUB["GRUB, assinado pelo Debian"]
  GRUB -->|chave cadastrada| SK["Kernel do Sparky Stereo OS, assinado com a chave da edição"]
  GRUB -->|chave não cadastrada| DK["Kernel do Debian, assinado pelo Debian"]
```

Sem a chave, nada quebra.
O pendrive mostra "error: bad shim loader signature." e "The Sparky Stereo OS key is not enrolled: starting Debian's signed kernel instead.", espera até 10 segundos e inicia o kernel do Debian.
Com a chave cadastrada, o kernel da edição inicia, com seus recursos estéreo e o driver da NVIDIA.

O certificado da chave é "Sparky Stereo OS Secure Boot 2026", válido até outubro de 2036.
O MokManager mostra a impressão digital dele como `02 56 F3 3B 33 F4 68 9A 31 27 0E 8A AF 9F 13 B4 4D 8B 46 D7`; compare antes de cadastrar.

Há duas formas de cadastrá-la.
As duas foram testadas sob Secure Boot com as chaves da Microsoft.

Antes de começar: o MokManager mostra primeiro "Press any key to perform MOK management" e espera apenas cerca de 10 segundos.
Pressione uma tecla imediatamente.
Se você perder o prazo, o MokManager fecha e o computador pode mostrar um erro ou voltar ao menu do firmware; inicie pelo pendrive novamente e repita.

![Se nenhuma tecla for pressionada a tempo](images/beta1/mok-timeout.png)

<a id="way-1-from-the-live-session-with-mokutil"></a>
#### Forma 1: pela sessão ao vivo, com mokutil

Inicie a sessão ao vivo (com o Secure Boot ligado ela roda o kernel do Debian neste momento), abra o Konsole e execute:

```
sudo mokutil --import /usr/lib/sparkybackup/stereo/secureboot/sparky-stereo-secureboot-2026.der
```

O mokutil pede uma senha de uso único duas vezes; escolha algo curto, você só precisa dela uma vez.
Reinicie o computador e inicie pelo pendrive de novo.
O MokManager aparece antes do menu do pendrive.

| | |
|---|---|
| ![Press any key](images/beta1/mok-mokutil-1-press-key.png) | Pressione uma tecla imediatamente. |
| ![Menu do MokManager](images/beta1/mok-mokutil-2-menu.png) | Escolha "Enroll MOK" (Cadastrar MOK). |
| ![Enroll MOK](images/beta1/mok-mokutil-3-enroll.png) | Escolha "View key 0" (Ver chave 0) para conferir, ou Continue (Continuar). |
| ![A chave](images/beta1/mok-mokutil-4-view-key.png) | Compare a impressão digital, pressione uma tecla para voltar e depois escolha Continue (Continuar). |
| ![Cadastrar a chave?](images/beta1/mok-mokutil-5-question.png) | Escolha Yes (Sim). |
| ![Senha](images/beta1/mok-mokutil-6-password.png) | Digite a senha de uso único definida no mokutil. |
| ![Reiniciar](images/beta1/mok-mokutil-7-reboot.png) | Escolha Reboot (Reiniciar). |

<a id="way-2-from-the-sticks-menu"></a>
#### Forma 2: pelo menu do pendrive

Escolha "Enrol the Sparky Stereo OS key (MokManager, Secure Boot)" no menu do pendrive.
Nenhuma senha é necessária nesse caminho.

| | |
|---|---|
| ![Press any key](images/beta1/mok-disk-1-press-key.png) | Pressione uma tecla imediatamente. |
| ![Menu do MokManager](images/beta1/mok-disk-2-menu.png) | Escolha "Enroll key from disk" (Cadastrar chave a partir do disco). |
| ![Selecionar o volume](images/beta1/mok-disk-3-volume.png) | Escolha o primeiro volume, a imagem EFI do pendrive. |
| ![Pastas](images/beta1/mok-disk-4-folders.png) | Abra `EFI/` e depois `boot/`. |
| ![O arquivo do certificado](images/beta1/mok-disk-5-file.png) | Escolha `sparky-stereo-secureboot-2026.der`. |
| ![A chave](images/beta1/mok-disk-6-view-key.png) | Confira a impressão digital e depois escolha Continue (Continuar). |
| ![Cadastrar a chave?](images/beta1/mok-disk-7-question.png) | Escolha Yes (Sim). |
| ![Reiniciar](images/beta1/mok-disk-8-reboot.png) | Escolha Reboot (Reiniciar). |

Depois de qualquer uma das duas formas, a primeira entrada do pendrive inicia o kernel da edição sob Secure Boot.
Na sessão ao vivo, `mokutil --sb-state` responde "SecureBoot enabled" e `uname -r` mostra `7.3.0-rc6-stereo3d8`.

A chave permanece cadastrada no firmware do computador.
Um Sparky Stereo OS instalado usa a mesma chave, então você a cadastra uma vez por computador.

<a id="secure-boot-off"></a>
#### Secure Boot desligado

Com o Secure Boot desligado, o pendrive inicia o kernel da edição diretamente, e nada precisa ser cadastrado.
Esse também é o caso quando o pendrive inicia em modo BIOS (CSM).

<a id="5-the-3d-desktop-in-the-live-session"></a>
## 5. O desktop 3D na sessão ao vivo

![A sessão ao vivo](images/beta1/live-desktop.jpg)

O desktop abre com a janela Sparky Welcome e o Welcome Center (Centro de boas vindas) do KDE.
Feche as duas janelas depois de lê-las.

![A tela de inicialização](images/beta1/splash.jpg)

<a id="where-the-3d-formats-are"></a>
### Onde estão os formatos 3D

Abra System Settings (Configurações do sistema) e Display Configuration (Configurações da tela); ou clique com o botão direito no desktop e escolha Display Configuration (Configurações da tela).
Cada tela tem dois controles, ambos desligados por padrão:

- Anaglyph (Anáglifo): vermelho e ciano, para qualquer tela e um par de óculos anáglifos.
- Other stereo formats (Outros formatos estéreo): os formatos de monitores, projetores e TVs 3D que são colocados em 3D manualmente, e de telas passivas e sem óculos.

![Display Configuration com os dois controles](images/beta1/display-settings.jpg)

Marque um controle e clique em Apply (Aplicar).
As novas opções aparecem então nas listas abaixo.

Com Anaglyph ligado, cada resolução aparece listada duas vezes a mais, "(anaglyph, modern screens)" e "(anaglyph, CRT)", na lista Resolution (Resolução).

![Anaglyph na lista Resolution](images/beta1/anaglyph-under-resolution.jpg)

![O desktop em anáglifo](images/beta1/anaglyph-desktop.jpg)

Com Other stereo formats ligado, a lista Refresh rate (Taxa de atualização) oferece, para a resolução escolhida:

- side by side (lado a lado) e top and bottom (acima e abaixo), para uma tela que você coloca em 3D pelo próprio controle remoto ou menu dela;
- rows (linhas), para telas passivas com linhas polarizadas;
- columns (colunas), para telas com barreira de paralaxe e lenticulares;
- checkerboard (tabuleiro de xadrez), para projetores e TVs DLP 3D-ready;
- frame sequential (sequencial de quadros), para equipamentos com sincronização própria dos óculos, quando a tela funciona em 100 ou 120 Hz.

Rows, columns e checkerboard vêm nas duas ordens de olhos, "left eye first" (olho esquerdo primeiro) e "right eye first" (olho direito primeiro); se a profundidade parecer invertida, escolha a outra ordem.

![Other stereo formats na lista Refresh rate](images/beta1/other-formats-under-refresh-rate.jpg)

Uma tela que anuncia os próprios modos [HDMI®](https://www.hdmi.org/resource/brand) 3D (frame packing, side by side, top and bottom) também os recebe na lista Refresh rate (Taxa de atualização), identificados como "3D frame packing" e assim por diante.
Eles nunca são escolhidos automaticamente; escolher um deles coloca a tela em 3D por conta própria.
As máquinas virtuais dos testes não têm uma tela assim, por isso essas entradas não aparecem nas capturas de tela.

Cada alteração pergunta "Keep display configuration?" (Manter a configuração da tela?) e volta sozinha após 15 segundos se você não clicar em Keep (Manter).

<a id="two-screens-as-one-3d-pair"></a>
### Duas telas como um par 3D

Projetores duplos, montagens com espelho e monitores beam-splitter de dois painéis mostram cada olho em uma tela própria.
Com Other stereo formats ligado e duas telas ativadas, Display Configuration (Configurações da tela) oferece um par estéreo para cada tela:

- Stereo pair (Par estéreo): a outra tela do par.
- Pair type (Tipo de par): Dual projection (Projeção dupla), Mirror rig (Configuração com espelho) ou iZ3D monitor (Monitor iZ3D).
- This output (Esta saída): Left eye (Olho esquerdo) ou Right eye (Olho direito).
- Reflection (Reflexão, para uma configuração com espelho): None (Nenhum), Horizontal ou Vertical.

![As configurações de par estéreo](images/beta1/stereo-pair-settings.jpg)

Para um monitor beam-splitter com dois painéis, escolha Mirror rig (Configuração com espelho), defina um painel como Left eye (Olho esquerdo) e o outro como Right eye (Olho direito), e olhe através dos óculos.
Se a imagem vista pelo espelho estiver de cabeça para baixo, defina a reflexão dela como Vertical; se estiver espelhada da esquerda para a direita, como Horizontal.
Se o monitor já virar a imagem do painel espelhado por conta própria, mantenha None (Nenhum).

As duas telas de um par precisam estar conectadas à mesma placa de vídeo, com a mesma resolução, taxa de atualização e escala.
Na beta 1 o par estéreo não foi testado em hardware real.
Na máquina virtual de testes as duas telas estavam em duas placas virtuais separadas, e o par foi recusado, como esperado; por favor, relate como funciona com o seu equipamento.

<a id="depth-on-the-desktop"></a>
### Profundidade no desktop

System Settings (Configurações do sistema), 3D Depth (Profundidade 3D), define o quanto os elementos avançados (menus, dicas) saem para fora da tela e o quanto o fundo recua atrás dela.

<a id="6-from-one-partition-per-folder-to-one-partition"></a>
## 6. De uma partição por pasta para uma só partição

O esquema clássico dava a cada pasta do sistema a sua própria partição:

```mermaid
flowchart TB
  subgraph classic["O esquema clássico"]
    B["/boot"] --- R["/"] --- U["/usr"] --- V["/var"] --- T["/tmp"] --- H["/home"] --- S["swap"]
  end
  subgraph today["Sparky Stereo OS ao lado do Windows"]
    E["Partição de sistema EFI (compartilhada com o Windows)"] --- W["Windows (C:)"] --- L["Sparky Stereo OS: uma partição ext4 para /"]
  end
```

Cada partição tinha seus motivos, e cada motivo tem hoje uma resposta mais atual:

| Motivo antigo | Hoje |
|---|---|
| `/boot` no início do disco, onde o BIOS conseguia ler | O UEFI lê a partição de sistema EFI em qualquer lugar de um disco GPT, e o GRUB lê `/boot` a partir do sistema de arquivos raiz. |
| `/usr` somente leitura, ou compartilhado pela rede | O Debian uniu `/bin`, `/sbin` e `/lib` dentro de `/usr`; um `/usr` separado precisa ser montado pelo initramfs e não traz ganho em um desktop. |
| `/var` para que os registros não encham a raiz | O journal do systemd se limita sozinho (por padrão a 10 % do sistema de arquivos, no máximo 4 GB), e a rotação de registros cuida do resto. |
| `/tmp` com limite de tamanho próprio | Na beta 1, `/tmp` é uma pasta no sistema de arquivos raiz; `sudo systemctl enable tmp.mount` o transforma em um sistema de arquivos na memória (tmpfs) a partir da próxima inicialização, limitado à metade da RAM e vazio a cada início. |
| `/home` preservado entre reinstalações | Continua sendo uma escolha válida; o particionamento manual do instalador cria essa partição (abaixo). |
| Cotas por pasta | Cotas de projeto do ext4 limitam uma árvore de pastas sem precisar de partição própria. |
| Partição de swap | Opcional; uma área de swap criada pelo instalador fica desligada e só é ligada quando a memória está acabando (o Cushion Swap File), e a hibernação precisa que ela seja pelo menos do tamanho da RAM. O Sparky Stereo OS não configura swap comprimido na memória (zram); o Stereo APTus o instala se você quiser. |

O Windows faz do mesmo jeito: uma partição C: para o sistema, os programas e os usuários, ao lado de algumas pequenas partições ocultas (a partição de sistema EFI, a partição reservada da Microsoft e a partição de recuperação).
O Sparky Stereo OS entra nesse esquema com uma partição própria e compartilha a partição de sistema EFI com o Windows.

Uma só partição também significa um único espaço livre: nenhuma partição enche enquanto outra continua vazia.

Se você quiser um `/home` separado mesmo assim, escolha Manual partitioning (Particionamento manual) no instalador, crie a partição raiz e a partição `/home` no espaço livre, e defina o ponto de montagem da partição de sistema EFI existente como `/boot/efi` sem formatá-la.

![Particionamento manual](images/beta1/installer-manual-partitioning.jpg)

<a id="7-installing-beside-windows"></a>
## 7. Instalar ao lado do Windows

<a id="in-windows-first"></a>
### No Windows, primeiro

1. Libere espaço: no Gerenciamento de Disco (clique com o botão direito no botão Iniciar), clique com o botão direito na partição C:, escolha Diminuir Volume e deixe pelo menos 30 GB livres, mais se puder.
2. Desative a Inicialização rápida: Painel de Controle, Opções de Energia, "Escolher a função dos botões de energia", desmarque "Ligar inicialização rápida".
   A Inicialização rápida deixa a partição do Windows meio fechada, e alterações feitas pelo Linux poderiam se perder.
3. Se o BitLocker estiver ligado, anote a chave de recuperação.
   Iniciar o Windows por um caminho de inicialização diferente pode fazer o BitLocker pedi-la.
4. Faça backup do que importa, como antes de qualquer alteração em partições.

O espaço livre permanece sem formatação; o instalador vai usá-lo.

<a id="the-installer"></a>
### O instalador

Inicie a sessão ao vivo em modo UEFI, feche as janelas de boas-vindas e dê um clique duplo em Sparky Installer na área de trabalho.
O instalador não precisa de conexão com a rede.
Sem rede, ele avisa que o sistema não está conectado à Internet; isso é só um aviso.

| | |
|---|---|
| ![Welcome](images/beta1/installer-welcome.jpg) | Escolha o idioma. |
| ![Location](images/beta1/installer-location.jpg) | Escolha a região e o fuso horário. |
| ![Keyboard](images/beta1/installer-keyboard.jpg) | Escolha o layout do teclado e teste no campo abaixo. |

Em Partitions (Partições), o instalador mostra o disco como ele está: Windows Boot Manager (a partição de sistema EFI), a partição reservada, o Windows, o espaço livre e a partição de recuperação.

![O disco antes](images/beta1/installer-partitions.jpg)

Escolha "Replace a partition" (Substituir uma partição) e clique no espaço livre na barra "Current" (Atual).
A barra "After" (Depois) mostra uma nova partição ext4 para o Sparky Stereo OS no espaço livre, e a linha abaixo informa que a partição de sistema EFI existente será usada para iniciá-lo.
Nada mais é alterado.

![Substituir o espaço livre](images/beta1/installer-replace-free-space.jpg)

"Install alongside" (Instalar lado a lado) diminuiria uma partição pelo instalador; diminuir o Windows pelo próprio Windows, como acima, é mais seguro e foi o caminho testado.
"Erase disk" (Apagar disco) remove o Windows; não escolha essa opção em um disco compartilhado.

| | |
|---|---|
| ![Users](images/beta1/installer-users.jpg) | Seu nome, nome de login, nome do computador e senha. |
| ![Summary](images/beta1/installer-summary.jpg) | Confira o resumo: uma nova partição, a partição de sistema EFI mantida. Depois clique em Install (Instalar). |

Enquanto instala, o instalador mostra slides sobre a edição.
Nas máquinas virtuais de teste a instalação levou cerca de 20 minutos.

![Instalando](images/beta1/installer-slide.jpg)

Quando ele avisar que terminou, reinicie e retire o pendrive.

<a id="what-the-installer-sets-up-for-dual-boot"></a>
### O que o instalador configura para inicialização dupla

- O menu de inicialização lista o Sparky Stereo OS primeiro, depois suas opções avançadas e dois testes de memória, e então o Windows Boot Manager, com tempo limite de 5 segundos.
- O próprio gerenciador de inicialização do Windows e o carregador de reserva dele na partição de sistema EFI são deixados como estão.
- O relógio de hardware permanece na hora local, como o Windows o mantém, para que ambos os sistemas mostrem a hora certa.

![O menu de inicialização do sistema instalado](images/beta1/grub-menu-installed.jpg)

A captura de tela é de uma instalação em alemão, por isso o texto de ajuda abaixo do menu está em alemão.

Os testes usaram um disco organizado da forma como o Windows 10 e o 11 se instalam, com um pequeno substituto no lugar do gerenciador de inicialização do Windows.
A entrada do Windows iniciou esse substituto; como ela inicia um Windows real é algo a confirmar na sua máquina.

Se você preferir o relógio de hardware em UTC, como o Linux costuma mantê-lo, informe ao Windows para lê-lo como UTC, em um Prompt de Comando executado como administrador:

```
reg add "HKLM\System\CurrentControlSet\Control\TimeZoneInformation" /v RealTimeIsUniversal /t REG_DWORD /d 1 /f
```

e no Sparky Stereo OS:

```
sudo timedatectl set-local-rtc 0
```

<a id="8-after-the-installation"></a>
## 8. Depois da instalação

![A primeira inicialização](images/beta1/first-start.jpg)

O sistema instalado inicia o mesmo kernel da edição que está no pendrive e, sob Secure Boot, usa a chave que você cadastrou.
Em um computador onde a chave não esteja cadastrada, cadastre-a como na seção 4.

A fonte de pacotes da edição, `repo.sparkyos.org`, ainda não é pública.
As atualizações do Debian, do SparkyLinux e do deb-multimedia funcionam normalmente.
Até que o repositório da edição fique online, `apt update` informa que essa fonte está inacessível; essa mensagem pode ser ignorada por enquanto.

<a id="9-known-issues-of-beta-1"></a>
## 9. Problemas conhecidos da beta 1

- UEFI de 32 bits (firmware ia32, em geral tablets mais antigos e notebooks pequenos) não inicia a imagem.
- Os slides do instalador estão em inglês, mesmo quando o instalador roda em alemão ou em outro idioma.
- A tela "Press any key" do MokManager espera apenas cerca de 10 segundos (seção 4).
- O repositório de pacotes da edição, `repo.sparkyos.org`, ainda não está online (seção 8).
- O par estéreo de duas telas não foi testado em hardware real (seção 5).
- O Welcome Center (Centro de boas vindas) do KDE abre junto com o Sparky Welcome no primeiro login.
- Os menus do GRUB ainda mostram a imagem de fundo azul do SparkyLinux.
- Placas NVIDIA mais antigas (Pascal e anteriores) rodam com o nouveau (seção 4).

<a id="10-reporting-what-you-find"></a>
## 10. Relatar o que você encontrar

Relate no rastreador de problemas da edição: https://github.com/Sparky-OS/sparky-stereo-os/issues

Diga o que você fez, o que esperava e o que aconteceu, e anexe o que fizer sentido:

```
cat /etc/os-release
uname -r
mokutil --sb-state
inxi -Fxz
stereo-display-info
kscreen-doctor -o
journalctl -b -p warning --no-pager > journal.txt
```

`stereo-display-info` lista o que cada tela conectada consegue fazer em 3D e profundidade de cor, lido do EDID dela, e o que ela está fazendo agora.

Para um problema na instalação, copie o registro do instalador antes de reiniciar a sessão ao vivo, porque a sessão ao vivo o descarta:

```
sudo cp /root/.cache/calamares/session.log ~/installer.log
```

e salve-o em outro pendrive.

Uma foto da tela ajuda em qualquer coisa que aconteça antes do desktop: o firmware, o menu do pendrive, o MokManager.

HDMI®, HDMI® High-Definition Multimedia Interface and the HDMI® Logo are trademarks or registered trademarks of HDMI Licensing Administrator, Inc.
