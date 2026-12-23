#!/usr/bin/env bash
# Gera a ISO do Doors OS base Mint a partir da ISO oficial do Linux Mint Cinnamon: abre a ISO, aplica o
# Doors no sistema dela e fecha uma ISO nova, com o mesmo boot (BIOS e UEFI) e os mesmos shim e GRUB
# assinados. Roda DENTRO do container de build (scripts/builder.sh, ou o GitHub Actions).
#
#   scripts/build.sh [edição]   edição = uma pasta de config/edicoes (padrão: cinnamon)
#
#   /doors/repo   este repositório
#   /doors/build  pasta de trabalho (apagada a cada build)
#   /doors/isos   onde a ISO fica pronta; a ISO do Mint fica guardada em /doors/isos/base
# DOORS_MINT_ISO=<arquivo>  usa uma ISO do Mint já baixada (o sha256 é conferido do mesmo jeito)
# DOORS_DEBS_EXTRA=<pasta>  .deb do doors-componentes ainda não publicados (entram por cima dos do APT)
set -euo pipefail
R=${DOORS_REPO:-/doors/repo}; . "$R/config/doors.env"
EDICAO=${1:-${DOORS_EDICAO:-cinnamon}}; E=$R/config/edicoes/$EDICAO
[ -f "$E/edicao.env" ] || { echo "edição desconhecida: $EDICAO (veja config/edicoes)" >&2; exit 1; }
. "$E/edicao.env"
W=${DOORS_WORK:-/doors/build}; CH=$W/chroot; IMG=$W/iso; OUT=${DOORS_OUT:-/doors/isos}
NOME="doors-os-${DOORS_VERSION//\~/-}-mint-$EDICAO-amd64"
BASE=${DOORS_VERSION%%~*}; DEV=""
case "$DOORS_VERSION" in *~dev*) DEV=" dev ${DOORS_VERSION##*~dev}" ;; esac
NOME_BONITO="Doors OS $BASE $DOORS_CODENAME$DEV"        # ex.: Doors OS 27 Arco dev 1
CDLABEL="DOORS_OS_MINT_${BASE//./}"

etapa() { echo; echo "=== $(date +%H:%M:%S) $* ==="; }
erro() { echo "ERRO: $*" >&2; exit 1; }
no_chroot() { chroot "$CH" /usr/bin/env DEBIAN_FRONTEND=noninteractive LANG=C.UTF-8 "$@"; }
lista() { for f in "$@"; do [ -f "$f" ] && { grep -hv '^\s*\(#\|$\)' "$f" || true; }; done; true; }
desmontar() { for m in dev/pts dev proc sys run; do umount -l "$CH/$m" 2>/dev/null || true; done; }
instalar() { no_chroot apt-get install -y --no-install-recommends -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold "$@"; }

etapa "1. ISO do Linux Mint $MINT_VERSION"
desmontar
mkdir -p "$W" "$OUT/base"; find "$W" -mindepth 1 -maxdepth 1 -exec rm -rf {} +   # $W pode ser um volume montado
mkdir -p "$IMG"
ORIGEM=${DOORS_MINT_ISO:-$OUT/base/$MINT_ISO}
confere() { echo "$MINT_ISO_SHA256  $1" | sha256sum -c - >/dev/null 2>&1; }
if ! { [ -f "$ORIGEM" ] && confere "$ORIGEM"; }; then
  [ -z "${DOORS_MINT_ISO:-}" ] || erro "$ORIGEM não é a ISO esperada (sha256 diferente)"
  wget -q --tries=3 -O "$ORIGEM.baixando" "$MINT_ISO_URL"
  confere "$ORIGEM.baixando" || erro "a ISO baixada não confere com o sha256 de config/doors.env"
  mv "$ORIGEM.baixando" "$ORIGEM"
fi
xorriso -osirrox on -indev "$ORIGEM" -extract / "$IMG" 2>&1 | tail -3
chmod -R u+w "$IMG"
SQ=$IMG/casper/filesystem.squashfs
[ -f "$SQ" ] || erro "a ISO não tem casper/filesystem.squashfs"
unsquashfs -no-progress -d "$CH" "$SQ" | tail -3
grep -q "^VERSION_CODENAME=$MINT_SUITE" "$CH/usr/lib/os-release" || erro "o sistema da ISO não é o Mint $MINT_SUITE"

mount --bind /dev "$CH/dev"; mount --bind /dev/pts "$CH/dev/pts"
mount -t proc proc "$CH/proc"; mount -t sysfs sys "$CH/sys"; mount -t tmpfs tmpfs "$CH/run"
trap desmontar EXIT
# o resolv.conf do Mint (um link) volta para o lugar no fim
if [ -e "$CH/etc/resolv.conf" ] || [ -L "$CH/etc/resolv.conf" ]; then mv "$CH/etc/resolv.conf" "$W/resolv.conf.original"; fi
cp /etc/resolv.conf "$CH/etc/resolv.conf"
printf '#!/bin/sh\nexit 101\n' > "$CH/usr/sbin/policy-rc.d"; chmod +x "$CH/usr/sbin/policy-rc.d"

etapa "2. Repositórios extras (Sublime, Chrome)"
cp -r --preserve=mode,timestamps,links "$R/config/includes/etc/apt/." "$CH/etc/apt/"
mkdir -p "$CH/etc/apt/keyrings" "$CH/usr/share/keyrings"
# Cada chave só entra se for a esperada (as mesmas dos outros Doors)
chave() {  # chave URL DESTINO IMPRESSAO-DIGITAL...
  local t; t=$(mktemp); wget -qO "$t" "$1"
  local tem; tem=$(gpg --show-keys --with-colons "$t" | awk -F: '/^pub/ { p = 1 } /^fpr/ && p { print $10; p = 0 }' | sort | tr '\n' ' ')
  local quer; quer=$(printf '%s\n' "${@:3}" | sort | tr '\n' ' ')
  [ "$tem" = "$quer" ] || erro "chave de $1 não confere: veio [$tem], esperado [$quer]"
  case "$2" in *.gpg) gpg --dearmor < "$t" > "$t.gpg"; mv "$t.gpg" "$t" ;; esac
  install -m 644 "$t" "$2"; rm -f "$t"
}
chave https://download.sublimetext.com/sublimehq-pub.gpg "$CH/etc/apt/keyrings/sublimehq-pub.asc" \
  1EDDE2CDFC025D17F6DA9EC0ADAE6AD28A8F901A 1B64279675A4299DCFC70858CA464A9A222D23D0 EBC733B78AAB352DC773BF857FE2FA12CF6E38F2
chave https://dl.google.com/linux/linux_signing_key.pub "$CH/usr/share/keyrings/google-chrome.gpg" \
  EB4C1BFD4F042F6DDDCCEC917721F63BD38B4796

etapa "3. Pacotes"
no_chroot apt-get update
no_chroot dpkg-query -W --showformat='${Package}\n' | LC_ALL=C sort > "$W/mint.lista"
# Só podem sair os pacotes de remover.list; se o apt quiser levar outro junto (os metapacotes mint-meta-*,
# que a troca de versão do Mint usa, ou a área de trabalho), a montagem para aqui
lista "$R/config/pacotes/remover.list" "$E/remover.list" | LC_ALL=C sort -u | LC_ALL=C comm -12 - "$W/mint.lista" > "$W/tirar.lista"
if [ -s "$W/tirar.lista" ]; then
  # shellcheck disable=SC2046
  no_chroot apt-get -s purge $(cat "$W/tirar.lista") | awk '/^(Purg|Remv) / { print $2 }' | LC_ALL=C sort -u > "$W/sairiam.lista"
  extras=$(LC_ALL=C comm -23 "$W/sairiam.lista" "$W/tirar.lista")
  # shellcheck disable=SC2086
  [ -z "$extras" ] || erro "remover.list levaria junto: $(echo $extras)"
  # shellcheck disable=SC2046
  no_chroot apt-get purge -y $(cat "$W/tirar.lista")
fi
# shellcheck disable=SC2046
instalar $(lista "$R/config/pacotes/apps.list" "$E/pacotes.list" "$R/config/pacotes/corporativo.list")
rm -f "$CH/etc/apt/sources.list.d/google-chrome.list"   # o Chrome cria o próprio arquivo; fica só o nosso
deb=$("$R/scripts/empacotar-release.sh" "$CH/tmp/doors-debs")
no_chroot dpkg -i "/tmp/doors-debs/$(basename "$deb")"
no_chroot apt-get update
if [ -n "${DOORS_DEBS_EXTRA:-}" ]; then
  mkdir -p "$CH/tmp/doors-extra"; cp "$DOORS_DEBS_EXTRA"/*.deb "$CH/tmp/doors-extra/"
  no_chroot sh -c 'apt-get install -y --no-install-recommends --allow-downgrades /tmp/doors-extra/*.deb'
else
  no_chroot apt-cache show doors-digitacao >/dev/null 2>&1 \
    || erro "a pasta $DOORS_APT_SUITE ainda não existe no doors-os-apt (rode Actions > Publicar doors-release)"
fi
# shellcheck disable=SC2046
instalar $(lista "$R/config/pacotes/doors.list" "$E/doors.list")
# Cópia do Digitação e do Corporativo, para o "Programas opcionais" funcionar sem internet
mkdir -p "$CH/var/lib/doors/pacotes"
for p in doors-digitacao doors-corporativo; do
  if ls "$CH"/tmp/doors-extra/"$p"_*.deb >/dev/null 2>&1; then cp "$CH"/tmp/doors-extra/"$p"_*.deb "$CH/var/lib/doors/pacotes/"
  else no_chroot sh -c "cd /var/lib/doors/pacotes && apt-get download $p"; fi
done
rm -rf "$CH/tmp/doors-debs" "$CH/tmp/doors-extra"

etapa "4. Arquivos do Doors (depois dos pacotes, para valerem os nossos)"
cp -r --preserve=mode,timestamps,links "$R/config/includes/." "$CH/"
if [ -d "$E/includes" ]; then cp -r --preserve=mode,timestamps,links "$E/includes/." "$CH/"; fi
# nada do sistema pode ficar com outro dono (o sudo se recusa a funcionar)
chown root:root "$CH" "$CH/etc" "$CH/usr" "$CH/usr/bin" "$CH/usr/lib" "$CH/usr/share" "$CH/etc/xdg"

etapa "5. Hooks"
for h in "$R"/config/hooks/*.chroot "$E"/hooks/*.chroot; do   # comuns, depois os da edição
  [ -f "$h" ] || continue
  echo "-- $(basename "$h")"; cp "$h" "$CH/tmp/hook"; no_chroot sh -e /tmp/hook; rm -f "$CH/tmp/hook"
done
grep PRETTY_NAME "$CH/usr/lib/os-release"

etapa "6. Kernel, initramfs e limpeza"
no_chroot update-initramfs -u -k all
VM=$(ls -1 "$CH"/boot/vmlinuz-* | sort -V | tail -1); RD=$CH/boot/initrd.img-${VM##*/vmlinuz-}
cp "$VM" "$IMG/casper/vmlinuz"
ALVO=initrd; if [ -f "$IMG/casper/initrd.lz" ]; then ALVO=initrd.lz; fi   # o mesmo nome que o menu da ISO usa
cp "$RD" "$IMG/casper/$ALVO"
# o casper acha o pendrive pelo uuid= do menu, igual ao .disk/casper-uuid-generic: os dois ficam os do Mint
UUID=$(cat "$IMG/.disk/casper-uuid-generic")
grep -q "uuid=$UUID" "$IMG/boot/grub/grub.cfg" || erro "o uuid do menu não é o do .disk/casper-uuid-generic"
no_chroot apt-get clean
rm -f "$CH/usr/sbin/policy-rc.d"
rm -rf "${CH:?}"/tmp/* "${CH:?}"/var/lib/apt/lists/* "${CH:?}"/var/cache/apt/*.bin "${CH:?}"/var/log/*.log
: > "$CH/etc/machine-id"; rm -f "$CH/var/lib/dbus/machine-id"
rm -f "${CH:?}"/etc/ssh/ssh_host_*   # cada computador gera as suas chaves do SSH
rm -f "$CH/etc/resolv.conf"
if [ -e "$W/resolv.conf.original" ] || [ -L "$W/resolv.conf.original" ]; then mv "$W/resolv.conf.original" "$CH/etc/resolv.conf"; fi
desmontar; trap - EXIT

# o que sai do sistema instalado (instalador, casper...): a lista do Mint, sem nada que o Doors usa
REMOVE=$IMG/casper/filesystem.manifest-remove
[ -f "$REMOVE" ] || erro "a ISO não tem o filesystem.manifest-remove"
usados=$(LC_ALL=C comm -12 \
  <(lista "$R"/config/pacotes/{apps,corporativo,doors}.list "$E/pacotes.list" "$E/doors.list" | LC_ALL=C sort -u) \
  <(awk '{ print $1 }' "$REMOVE" | LC_ALL=C sort -u))
# shellcheck disable=SC2086
[ -z "$usados" ] || erro "o instalador removeria do sistema instalado: $(echo $usados)"
chroot "$CH" dpkg-query -W --showformat='${Package} ${Version}\n' > "$IMG/casper/filesystem.manifest"
du -sx --block-size=1 "$CH" | cut -f1 > "$IMG/casper/filesystem.size"
rm -f "$SQ" "$SQ.gpg"
mksquashfs "$CH" "$SQ" -no-progress -comp zstd -Xcompression-level 19 -noappend -wildcards -e 'proc/*' 'sys/*' 'dev/*' 'run/*' 'tmp/*'

etapa "7. Menu do pendrive"
# Os menus do Mint são mantidos (mesmo boot); mudam o nome, os textos e o usuário da sessão ao vivo
mapfile -t MENUS < <(find "$IMG/boot/grub" "$IMG/isolinux" -name '*.cfg' 2>/dev/null)
[ "${#MENUS[@]}" -gt 0 ] || erro "não achei os menus da ISO"
sed -i -E \
  -e "s/Start Linux Mint.*\(compatibility mode\)/$NOME_BONITO (modo de compatibilidade)/" \
  -e "s/Start Linux Mint in compatibility mode/$NOME_BONITO (modo de compatibilidade)/" \
  -e "s/Start Linux Mint( $MINT_VERSION Cinnamon 64-bit)?/Experimentar ou instalar o $NOME_BONITO/" \
  -e "s/Welcome to Linux Mint.*/$NOME_BONITO/" \
  -e "s/OEM install \(for manufacturers\)/Instalação OEM (para fabricantes)/" \
  -e "s/Boot from next volume/Iniciar pelo próximo disco/; s/UEFI Firmware Settings/Configurações do firmware (UEFI)/" \
  -e "s/menu label Hardware Detection$/menu label Detecção de hardware/; s/Boot from local drive/Iniciar pelo disco do computador/; s/Memory test/Teste de memória/" \
  -e 's/--class linuxmint/--class doors/' \
  -e '/^menuentry .*modo de compatibilidade/{/--class/!s/ \{$/ --class doors {/}' \
  -e '/^menuentry .*\(UEFI\)/{/--class/!s/ \{$/ --class efi {/}; /^menuentry .*Teste de memória/{/--class/!s/ \{$/ --class memtest {/}' \
  -e "s/username=mint\b/username=doorsos/g; s/hostname=mint\b/hostname=doors-ao-vivo/g" \
  "${MENUS[@]}"
# o isolinux (BIOS) não mostra UTF-8: os textos dele ficam sem acento
sed -i -e 's/ã/a/g; s/ç/c/g; s/õ/o/g; s/ó/o/g; s/é/e/g; s/í/i/g; s/á/a/g' "$IMG"/isolinux/*.cfg
# fundo do Doors no lugar do que tem o logo do Mint, e margem menor: com a do Mint os nomes, mais
# compridos em português, saíam cortados
cp "$R/config/boot/isolinux/splash.png" "$IMG/isolinux/splash.png"
grep -q '^MENU MARGIN 15$' "$IMG/isolinux/live.cfg" || erro "o menu da BIOS (isolinux/live.cfg) mudou"
sed -i 's/^MENU MARGIN 15$/MENU MARGIN 10\nMENU TABMSG Tecle [Tab] para editar as opcoes\nMENU AUTOBOOT Inicio automatico em # segundo{,s}.../' \
  "$IMG/isolinux/live.cfg"
if grep -HnE 'Linux Mint|username=mint' "${MENUS[@]}"; then erro "sobrou o nome do Mint no menu do pendrive"; fi
grep -q 'username=doorsos' "${MENUS[@]}" || erro "o menu do pendrive não define o usuário doorsos"
# tema do Doors no menu UEFI (o GRUB assinado já lê PNG e JPEG)
if [ -d "$CH/usr/share/grub/themes/doors" ]; then
  mkdir -p "$IMG/boot/grub/themes"; cp -r "$CH/usr/share/grub/themes/doors" "$IMG/boot/grub/themes/"
  cat > "$W/tema.cfg" <<'G'
if [ -e /boot/grub/themes/doors/theme.txt ]; then
  # com o Secure Boot o GRUB recusa as fontes ("prohibited by secure boot policy") e usa a embutida
  if [ "$lockdown" != y ]; then for f in /boot/grub/themes/doors/*.pf2; do loadfont $f; done; fi
  insmod gfxterm
  insmod jpeg
  insmod png
  set gfxmode=1920x1080,auto
  terminal_output gfxterm
  set theme=/boot/grub/themes/doors/theme.txt
fi
G
  # antes da primeira opção do menu, depois do que o Mint configura
  l=$(grep -n -m1 '^menuentry' "$IMG/boot/grub/grub.cfg" | cut -d: -f1)
  [ "${l:-0}" -gt 1 ] || erro "não achei as opções do grub.cfg"
  sed -i "$((l - 1))r $W/tema.cfg" "$IMG/boot/grub/grub.cfg"
fi
echo "$NOME_BONITO - amd64 ($(date +%Y%m%d))" > "$IMG/.disk/info"
rm -f "$IMG/.disk/mkisofs"   # é o comando da ISO do Mint
# soma de cada arquivo, conferida pelo casper no boot (menos o que o próprio boot da ISO altera)
(cd "$IMG" && find . -type f ! -name md5sum.txt ! -path './isolinux/*' ! -path './.disk/*' -print0 \
  | sort -z | xargs -0 md5sum > "$W/md5sum.txt" && mv "$W/md5sum.txt" md5sum.txt)

etapa "8. ISO"
# "replay": o mesmo boot da ISO do Mint (isolinux na BIOS, efi.img com shim e GRUB assinados na UEFI);
# o -update_r troca os arquivos que mudaram e tira os que não existem mais
rm -f "$OUT/$NOME.iso"
xorriso -indev "$ORIGEM" -outdev "$OUT/$NOME.iso" -boot_image any replay -volid "$CDLABEL" \
  -overwrite on -update_r "$IMG" / -- -commit 2>&1 | tail -15
xorriso -indev "$OUT/$NOME.iso" -report_el_torito plain > "$W/boot.txt" 2>/dev/null
grep -q UEFI "$W/boot.txt" || erro "a ISO saiu sem o boot UEFI"
(cd "$OUT" && sha256sum "$NOME.iso" > "$NOME.iso.sha256")
ls -lh "$OUT/$NOME.iso"
echo "ISO=$OUT/$NOME.iso"
