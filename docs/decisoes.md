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
- Sessão ao vivo: usuário doorsos, senha doorsos, nome "Doors OS", como nas outras versões. O atalho do instalador tinha o caminho /home/mint fixo (hook 0850).
- Atualizações pelo Gerenciador de Atualizações do Mint.
- Chrome como navegador padrão; o Firefox é o do Mint (.deb). Sublime como único editor e VLC como único player: saem o xed e os players do Mint. Sai a tela de boas-vindas. LibreOffice e Thunderbird ficam.
- Os metapacotes mint-meta-* saem junto com o xed. Por isso a montagem marca antes tudo o que eles traziam como instalado de propósito (um "apt autoremove" não leva a área de trabalho).
- Sessão padrão do Cinnamon: X11, como no Mint. Wayland disponível.

A conferir
- BTRFS com @ e @home no instalador do Mint (para o Timeshift).
- Etiqueta no papel de parede do Cinnamon (conky).
- Instalação completa e Secure Boot, em VM e máquina real.
- Atualização para o próximo Mint sem os metapacotes mint-meta-*.
