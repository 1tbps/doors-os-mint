Doors OS - Base Mint: a versão do Doors feita a partir do Linux Mint Cinnamon (decidida pelo Fernando em 23/12/2026), ao lado do Doors base Ubuntu, Debian e Pop.

Regras de trabalho
- Responder sempre em português, uma resposta por vez.
- Testes em VM só depois de juntar um lote razoável de alterações.
- O que for comum às versões do Doors vai para o doors-componentes; o que for da distribuição, em todas, respeitando as diferenças de base (veja CLAUDE.md).

Base
- Linux Mint 27 "Adrien" Cinnamon = Ubuntu 26.04 LTS (resolute) + o repositório do Mint.
- É a ISO oficial do Mint remontada (as outras versões do Doors são montadas do zero): a montagem baixa a ISO, confere o sha256 de config/doors.env, abre o sistema, aplica o Doors e fecha uma ISO nova.
- Boot da ISO igual ao do Mint, BIOS e UEFI, com o shim, o GRUB e o kernel assinados sem alteração.
- Versão: número do Mint + codinome de tipos de porta (27 Arco). Em desenvolvimento: "27 Arco dev N" (pacotes 27~devN).
- Repositórios: doors-os-mint (este), doors-componentes e doors-os-apt (suíte mint-adrien: comum + o deste).
- os-release: NAME="Doors OS", ID=linuxmint e ID_LIKE="ubuntu debian", para as ferramentas do Mint.

Nomes internos do Mint que precisam ficar
- /etc/linuxmint/info: só o GRUB_TITLE e a DESCRIPTION levam o nome do Doors (/usr/lib/doors/nome-mint, do doors-release, com gatilho do dpkg). RELEASE, CODENAME e EDITION ficam.
- A classe "linuxmint" no menu do GRUB e o script adjust-grub-title: o instalador confere o GRUB por eles.
- GRUB_DISTRIBUTOR="Ubuntu": o GRUB assinado procura a configuração em EFI/ubuntu. O nome da entrada na placa-mãe vira "Doors OS (Mint)" no primeiro boot do sistema instalado (doors-efi-nome.service).
- A pasta pool/ da ISO: o instalador tira dela o GRUB e o shim.

Sistema
- Instalador do Mint (live-installer). Calamares fica como plano B.
- Sessão ao vivo: usuário doorsos, senha doorsos, nome "Doors OS", como nas outras versões. O atalho do instalador do Mint vai sempre para /home/mint/Desktop: quem o põe na área de trabalho é o Doors (hook 0850).
- Atualizações pelo Gerenciador de Atualizações do Mint.
- Chrome como navegador padrão; o Firefox é o do Mint (.deb). Sublime como único editor e VLC como único player: saem o xed e o celluloid. A tela de boas-vindas não abre mais, mas o pacote mintwelcome fica: o mint-meta-core depende dele. LibreOffice e Thunderbird ficam.
- Os metapacotes mint-meta-* ficam, porque a troca de versão do Mint os usa. A montagem para se a retirada de um programa for levá-los junto.
- BTRFS: o instalador do Mint já cria @ e @home, o formato do Timeshift (conferido no código do instalador, 23/12/2026).
- Idiomas: a ISO traz vários e o instalador tira os que não são o escolhido. A sessão ao vivo abre em português do Brasil.
- O pendrive é achado pelo uuid= do menu, igual ao .disk/casper-uuid-generic: os dois ficam os do Mint.
- Sessão padrão do Cinnamon: X11, como no Mint. Wayland disponível.

Teclado e instalador (23/12/2026, pedidos do Fernando)
- Dois teclados de fábrica: ABNT2 (primeiro) e EUA internacional com teclas mortas. Alt+Shift troca, como nas outras versões (no Cinnamon vai na opção xkb-options do doors-cinnamon-tema); Super+Espaço, do Mint, continua valendo.
- Instalando em português do Brasil, o instalador não pergunta o teclado. Em outro idioma, pergunta.
- ª e º no EUA internacional (23/12/2026, pedido do Fernando): Alt da direita + 9 e Alt da direita + 0, como no Mac, no lugar das aspas simples curvas. É o pacote doors-teclado, do doors-componentes, igual em todas as versões; ele refaz o ajuste a cada atualização do xkb-data.
- ' + c dá ç nos dois teclados (arquivo XCompose do Doors). Conferido no Cinnamon, no EUA internacional, em programas GTK 3, GTK 4, Qt 6 e no Firefox.
- Tela "Programas opcionais" no instalador, entre as opções avançadas e o resumo, com as mesmas escolhas do Calamares das outras versões. Sem internet, o que ficou de fora é lembrado no primeiro login.
- Idioma português e fuso de São Paulo já escolhidos, mesmo sem o serviço de localização. A zram não aparece na lista de discos.
- As mudanças no instalador ficam no hook 0870 e no doors_instalador.py. Cada troca confere o texto original do Mint: se o instalador mudar, a montagem para e avisa.
- Menu do pendrive em BIOS com o fundo do Doors (config/boot/isolinux) e margem menor, para os textos em português não saírem cortados.

Visual (23/12/2026; pacote doors-cinnamon-tema, do doors-componentes)
- Dois temas, como nas outras versões: Doors Escuro (padrão, fundo #0f1b2d, como no Pop) e Doors Claro, os dois com o azul do Doors. Aparecem em Configurações > Temas, no estilo "Doors". Os temas do Mint continuam lá.
- Os temas são feitos no computador a partir dos Mint-Y instalados, trocando só as cores, e refeitos quando o mint-themes é atualizado: assim acompanham as mudanças do Cinnamon.
- Ícones Mint-Y (pastas azuis) e cursor Bibata, os do Mint.
- Porta do Doors no botão do menu. Os logos do Mint nos ícones do sistema são trocados pelo 16-doors-logos.overwrite, no mecanismo do próprio mintsystem.
- Papéis de parede do Doors na lista do Cinnamon, montada a partir do que o doors-papeis-de-parede traz: os novos aparecem sozinhos.
- Tela de login (slick-greeter) com o tema e o fundo do Doors e o teclado numérico ligado (numlockx).
- As frases do instalador citam a área de trabalho (Doors OS Cinnamon), não a base; vale para todas as versões (Fernando, 23/12/2026).
- Sorteio dos papéis de parede, como no Ubuntu e no Debian: um diferente a cada vez que liga pelo pendrive, e em ordem sorteada na apresentação do instalador (hook 0860). A apresentação depende de toda imagem ter o mesmo nome, 5120x2880.jpg (a resolução real; padrão pedido pelo Fernando em 23/12/2026).
- Instalador do Mint com a porta do Doors, as cores do Doors e a primeira tela em português (no Mint ela é sempre em inglês).
- Computador, pasta pessoal e lixeira na área de trabalho.
- Etiqueta no papel de parede: a mesma do COSMIC (conky), agora também no X11. Entra pelos "Programas opcionais".

A conferir
- Instalação completa e Secure Boot, em VM e máquina real.
