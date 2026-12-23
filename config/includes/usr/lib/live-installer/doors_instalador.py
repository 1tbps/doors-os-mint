''' Doors OS: o que o Doors acrescenta ao instalador do Mint.

- A tela "Programas opcionais", com as mesmas escolhas da tela "Opcionais" do Calamares do Doors
  Ubuntu e Debian. A lista vem de /usr/lib/doors/opcionais, o mesmo programa que instala.
- O teclado do Doors (ABNT2 e EUA internacional), sem perguntar a quem instala em português.

O main.py e o installer.py chamam estas funções (config/hooks/0870-instalador-doors.chroot).
'''
import os
import subprocess

import gi
gi.require_version("Gtk", "3.0")
from gi.repository import GLib, Gtk

SCRIPT = "/usr/lib/doors/opcionais"
IDIOMA_DO_DOORS = "pt_BR"
TITULO = "Programas opcionais"
PERGUNTA = "O que mais você quer instalar?"
EXPLICACAO = ("O que você marcar é baixado e instalado agora, com internet. Se preferir, instale depois "
              "pelo menu, em \"Programas opcionais\".")


# ---- Teclado ----

def usar_teclado_do_doors(setup):
    ''' Os dois teclados de fábrica do Doors, com Alt+Shift para alternar (hook 0400-teclados) '''
    setup.keyboard_model, setup.keyboard_model_description = "abnt2", "ABNT2"
    setup.keyboard_layout, setup.keyboard_variant = "br,us", ",intl"
    setup.keyboard_layout_description = "Português (Brasil) e Inglês (EUA, internacional)"
    setup.keyboard_variant_description = setup.keyboard_layout_description
    if not __debug__:
        subprocess.call(["setxkbmap", "-model", "abnt2", "-layout", "br,us", "-variant", ",intl",
                         "-option", "", "-option", "grp:alt_shift_toggle"])


def teclas_para_alternar(setup):
    if setup.keyboard_layout == "br,us":
        return "grp:alt_shift_toggle"
    return "grp:win_space_toggle"


# ---- Tela dos opcionais ----

class TelaOpcionais:

    def __init__(self, setup):
        self.setup = setup
        self.caixas = []   # (id, nome, já vem instalado, caixa de marcar)
        lista = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
        for codigo, nome, descricao, ja_vem in self.opcoes():
            texto = Gtk.Label(xalign=0, wrap=True)
            texto.set_markup("<b>%s</b>\n<small>%s</small>" % (GLib.markup_escape_text(nome), GLib.markup_escape_text(descricao)))
            texto.set_margin_start(6)
            caixa = Gtk.CheckButton()
            caixa.add(texto)
            caixa.set_active(ja_vem)
            caixa.connect("toggled", self.guardar)
            self.caixas.append((codigo, nome, ja_vem, caixa))
            lista.pack_start(caixa, False, False, 0)
        lista.get_style_context().add_class("live-installer-form")
        explicacao = Gtk.Label(label=EXPLICACAO, xalign=0, wrap=True, max_width_chars=90)
        for classe in ("live-installer-notice", "live-installer-notice-accent"):
            explicacao.get_style_context().add_class(classe)
        rolagem = Gtk.ScrolledWindow(hscrollbar_policy=Gtk.PolicyType.NEVER, vexpand=True)
        rolagem.add(lista)
        self.pagina = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12, border_width=12)
        self.pagina.pack_start(explicacao, False, False, 0)
        self.pagina.pack_start(rolagem, True, True, 0)
        self.pagina.show_all()
        self.guardar()

    def opcoes(self):
        try:
            saida = subprocess.run([SCRIPT, "listar"], stdout=subprocess.PIPE, timeout=30).stdout.decode("utf-8")
        except Exception as e:
            print("Doors: não deu para ler os opcionais: %s" % e)
            return []
        campos = [linha.split("\t") for linha in saida.splitlines()]
        return [(c[0], c[1], c[2], c[3] == "sim") for c in campos if len(c) == 4]

    def guardar(self, _caixa=None):
        ''' Passa as escolhas para o setup, que o instalador lê '''
        marcados = [(codigo, nome, ja_vem) for codigo, nome, ja_vem, caixa in self.caixas if caixa.get_active()]
        self.setup.doors_instalar = [codigo for codigo, _nome, ja_vem in marcados if not ja_vem]
        self.setup.doors_remover = [codigo for codigo, _nome, ja_vem, caixa in self.caixas if ja_vem and not caixa.get_active()]
        self.setup.doors_nomes = [nome for _codigo, nome, _ja_vem in marcados]


# ---- Instalação ----

def instalar_opcionais(engine):
    ''' Instala as escolhas dentro do sistema novo. Nada aqui interrompe a instalação: sem internet,
    ou se um programa falhar, ele fica anotado e o "Programas opcionais" lembra no primeiro login '''
    remover = getattr(engine.setup, "doors_remover", [])
    instalar = getattr(engine.setup, "doors_instalar", [])
    try:
        if remover:
            print(" --> Doors: tirando %s" % " ".join(remover))
            subprocess.call(["chroot", "/target", SCRIPT, "remover"] + remover)
        if instalar:
            print(" --> Doors: instalando %s" % " ".join(instalar))
            engine.update_progress(93, False, False, "Preparando os programas opcionais...")
            processo = subprocess.Popen(["chroot", "/target", SCRIPT, "instalar"] + instalar,
                                        stdin=subprocess.DEVNULL, stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
            for linha in processo.stdout:
                linha = linha.decode("utf-8", errors="replace").rstrip()
                if linha.startswith("passo:"):   # passo:N:TOTAL:NOME
                    _passo, n, total, nome = linha.split(":", 3)
                    texto = nome + "..." if n == "0" else "Instalando %s (%s de %s)..." % (nome, n, total)
                    engine.update_progress(93, True, False, texto)
                elif not linha.startswith(("dlstatus:", "pmstatus:", "fpstatus:")):
                    print("    " + linha)
            print("    Doors: opcionais terminaram com o código %d" % processo.wait())
    except Exception as e:
        print("Doors: os opcionais não foram instalados: %s" % e)
    if not engine.setup.oem_mode:
        # arquivos do Doors que o pacote do instalador, já removido, não leva junto
        os.system("rm -rf /target/usr/lib/live-installer /target/usr/share/live-installer")
