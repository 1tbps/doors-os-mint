# Doors OS — base Mint

Doors OS com o Cinnamon do Linux Mint, feito a partir da ISO oficial do Linux Mint 27 "Adrien".
Em desenvolvimento: ainda não há ISO pronta.

| Caminho | Conteúdo |
|---|---|
| `config/doors.env` | versão do Doors, ISO do Mint de partida e o sha256 dela |
| `config/pacotes/` | o que o Doors acrescenta ao Mint e o que tira dele |
| `config/hooks/` | scripts rodados dentro do sistema durante a montagem, em ordem numérica |
| `config/includes/` | arquivos copiados como estão para dentro do sistema |
| `config/edicoes/cinnamon/` | o que é da área de trabalho Cinnamon |
| `packages/doors-release` | nome do sistema e repositório de atualizações |
| `scripts/build.sh` | abre a ISO do Mint, aplica o Doors e fecha a ISO nova |
| `docs/decisoes.md` | decisões do projeto |

## Montar a ISO

No GitHub: aba **Actions** > **Montar ISO** > **Run workflow** ("Executar fluxo de trabalho").
Antes da primeira vez é preciso publicar o `doors-release` (**Actions** > **Publicar doors-release**).
