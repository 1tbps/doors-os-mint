# Doors OS base Mint: regras para quem mexe neste repositório

- Responder sempre em português.
- Esta versão é a ISO oficial do Linux Mint Cinnamon remontada; as outras são montadas do zero.
- **Toda correção feita aqui deve ser feita também no `doors-os-ubuntu`, no `doors-os-debian` e no
  `doors-os-pop`, e vice-versa, no mesmo trabalho**, quando se aplicar.
  - Componente comum (Digitação, etiqueta, papéis de parede, Corporativo...): vai para o `doors-componentes`.
  - Da distribuição (config/, scripts/, packages/doors-release), respeitando as diferenças de base:

    | Mint (`doors-os-mint`) | Nas outras |
    |---|---|
    | `scripts/build.sh` abre e fecha a ISO do Mint | montam o sistema do zero com debootstrap |
    | casper: `/casper`, `boot=casper`, `/cdrom` | igual no Ubuntu; dracut no Pop; live-boot no Debian |
    | `MINT_SUITE` adrien + `UBUNTU_SUITE` resolute; APT do Doors em `mint-adrien` | a suíte de cada uma |
    | Cinnamon (edição `cinnamon`), sem doors-kwin-* e doors-kde-tema | KDE; COSMIC no Pop |
    | instalador do Mint (live-installer) | Calamares; instalador do Pop |
    | `ID=linuxmint`, EFI em `EFI/ubuntu`, entrada "Doors OS (Mint)" | `EFI/doors` |
    | rede como o Mint configura | netplan no Ubuntu e no Pop |

  - No fim, diga o que foi aplicado em cada uma e o que não se aplicava (e por quê).
- Não trocar os nomes internos do Mint listados em `docs/decisoes.md`: o instalador depende deles.
- A ISO só é montada quando o Fernando manda (Actions > Montar ISO > Run workflow). Os workflows de
  publicar também são só manuais.
- Decisões completas: `docs/decisoes.md`.
