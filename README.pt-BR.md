<div align="center">

# 🛠️ easy-structgen (`sforge`)

**Chega de criar pasta por pasta na mão — ou gastar tokens de IA só para montar a estrutura de um projeto.**

`v2.2.0` • `Shell Script Puro` • `Zero Dependências` • `Licença MIT`

*Desenhe a árvore do seu projeto em um arquivo `.txt` simples. O `sforge` cria, atualiza, renomeia, audita e visualiza tudo no disco com segurança.*

[🇺🇸 English](README.md) • [🇧🇷 Português (pt-BR)](README.pt-BR.md) • [🇪🇸 Español](README.es.md) • [🤖 AI Skill (SKILL.md)](SKILL.md)

</div>

---

## 💡 Por que eu criei isso?

Quem programa no dia a dia — especialmente direto do celular usando **Termux** — sabe como é chato ficar digitando `mkdir -p`, `cd` e `touch` repetidas vezes só para montar o esqueleto de um projeto.

E convenhamos: pedir para um agente de IA criar 15 pastas e arquivos vazios é gastar tokens à toa para uma tarefa que deveria ser instantânea e determinística.

1. **v1.0 (Python + JSON):** A primeira versão foi feita em Python e controlava o estado usando arquivos `.json`. Funcionava bem, mas depender do Python instalado pesava em ambientes enxutos, servidores SSH ou setups rápidos.
2. **v2.1 (Shell Script Puro):** Reescrito do zero em POSIX/Bash puro (`find`, `awk`, `sed`, `grep`, `tar`) com estado isolado em `.structure_<projeto>/` — zero dependências externas, rodando em qualquer lugar.

---

## 🛡️ Novidades e Correções da v2.2.0

* **Por que esta atualização foi criada:** Nasceu do uso real com agentes de IA (que costumam repetir o nome da pasta raiz dentro do `.txt`) e editores com auto-save automático que salvam arquivos pela metade.
* **Escudo de Segurança Anti-IA (`lib/security.sh`):** Bloqueia pasta raiz duplicada (`<projeto>/` dentro de `<projeto>.txt`, exigindo `--force`), bloqueia *path traversal* (`../`) e impede rodar `init` ou `dead` em diretórios críticos do sistema.
* **Pré-visualização Segura (`sforge up --dry-run`):** Permite a humanos e IAs simular criações (`+`), renomeações (`=`) e exclusões (`-`) antes de alterar o disco.
* **Monitoramento Blindado contra Auto-Save (`sforge watch`):** Ignora auto-saves sem mudança real (`cksum`), aguarda estabilidade de digitação (2s), pausa em blocos `{` ou `#` abertos, trava exclusões em lote acidentais e guarda snapshots em `.structure_<projeto>/autosave/`.

---

## ⚡ Instalação Universal

Funciona no **Termux (Android), Linux, macOS e Windows (Git Bash)**:

```bash
git clone https://github.com/diasval96/easy-structgen.git
cd easy-structgen
./install.sh
```

### Alternativa via pacote `.deb` (`pkg` / `apt`)

```bash
./build-deb.sh
pkg install ./easy-structgen_2.1.0_all.deb        # Termux (Android)
# ou: sudo apt install ./easy-structgen_2.1.0_all.deb   # Debian / Ubuntu
```

---

## 🚀 Como Usar (60 Segundos)

> **Dica:** Deixe seu `.txt` aberto no editor e rode o `sforge` em uma aba dedicada ou painel do `tmux` para acompanhar a árvore limpa ao vivo.

```bash
# 1. Inicia um workspace a partir de um .txt (ou adota uma pasta existente)
touch myapp.txt
sforge init myapp.txt

# 2. Desenhe sua planta no myapp.txt
cat << 'BLUEPRINT' > myapp.txt
# Comentário em bloco de várias linhas #
src/ {
  index.js, config.js
  api/ {
    auth.js > nota curta ignorada pelo parser
  }
}
Dockerfile
.env
BLUEPRINT

# 3. Forja a estrutura no disco
sforge up myapp.txt
```

### Comandos do Dia a Dia

* `sforge up [projeto.txt]` — Sincroniza o disco (`--dry-run` prévia | `--force` forçar | `==` renomeia | `@` copia)
* `sforge watch [projeto.txt]` — Monitoramento ao vivo blindado contra auto-save e rascunhos incompletos
* `sforge show [projeto]` / `sforge all [projeto]` — Exibe a árvore limpa (`show` oculta arquivos com ponto)
* `sforge new [projeto]` — Auditoria semântica (`+` adicionado, `=` renomeado, `-` removido)
* `sforge status [projeto]` — Detecta mexidas manuais no disco fora do `.txt` (`x`)
* `sforge undo [projeto]` — Restaura arquivos apagados (via `.structure_/trash/`) e desfaz renomeações
* `sforge mv <atual> <novo>` — Renomeia o projeto inteiro, o `.txt` e o `.structure_`
* `sforge <pasta> is <planta.txt>` — Verifica se a estrutura bate 100% (`True` / `False`)
* `sforge done [projeto]` / `sforge open <alvo>` — Empacota/reabre `.easy-structgen.tar.gz` para Git

---

## 📄 Licença

MIT — Criado por **Dias Valente ([@diasval96](https://github.com))**.
