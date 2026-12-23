# doors-release

Identificação do Doors OS: `/usr/lib/os-release` (e o link `/etc/os-release`), `/etc/issue` e
`/etc/issue.net`. Os originais do Mint ficam desviados para `*.mint` pelo `dpkg-divert`, então as
atualizações não trocam o nome de volta.

O `ID` continua `linuxmint`, para as ferramentas do Mint reconhecerem o sistema. O
`/usr/lib/doors/nome-mint` põe o nome do Doors no `GRUB_TITLE` e na `DESCRIPTION` do
`/etc/linuxmint/info` e na descrição do `/etc/lsb-release`; um gatilho do dpkg o roda de novo quando o
Mint atualiza esses arquivos.

Traz ainda o repositório de atualizações do Doors (suíte `mint-adrien`), o do GitHub CLI, as regras do
firewall e os "Programas opcionais".

Os textos `@NOME_BONITO@`, `@MINT_VERSION@` etc. são trocados pelo `scripts/empacotar-release.sh` com
os valores de `config/doors.env`.
