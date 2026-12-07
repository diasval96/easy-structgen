<div align="center">

# 🛠️ easy-structgen (`sforge`)

**Deja de crear carpeta por carpeta a mano — o gastar tokens de IA solo para armar la estructura de un proyecto.**

`v2.2.0` • `Shell Script Puro` • `Cero Dependencias` • `Licencia MIT`

*Dibuja el árbol de tu proyecto en un archivo `.txt` sencillo. `sforge` crea, actualiza, renombra, audita y visualiza todo en disco con seguridad.*

[🇺🇸 English](README.md) • [🇧🇷 Português (pt-BR)](README.pt-BR.md) • [🇪🇸 Español](README.es.md) • [🤖 AI Skill (SKILL.md)](SKILL.md)

</div>

---

## 💡 ¿Por qué creé esto?

Quien programa a diario — especialmente desde el móvil usando **Termux** — sabe lo tedioso que es escribir `mkdir -p`, `cd` y `touch` una y otra vez solo para armar el esqueleto de un proyecto.

Y seamos sinceros: pedirle a un agente de IA que cree 15 carpetas y archivos vacíos es gastar tokens en una tarea que debería ser instantánea y determinística.

1. **v1.0 (Python + JSON):** La primera versión fue hecha en Python y controlaba el estado con archivos `.json`. Funcionaba bien, pero depender de Python resultaba pesado en entornos mínimos, servidores SSH o configuraciones rápidas.
2. **v2.1 (Shell Script Puro):** Reescrito desde cero en POSIX/Bash puro (`find`, `awk`, `sed`, `grep`, `tar`) con estado aislado en `.structure_<proyecto>/` — cero dependencias externas, funcionando en cualquier lugar.

---

## 🛡️ Novedades y Correcciones de la v2.2.0

* **Por qué se creó esta actualización:** Nació del uso real con agentes de IA (que suelen repetir la carpeta raíz dentro del `.txt`) y editores con auto-save que guardan borradores a medio escribir.
* **Escudo de Seguridad Anti-IA (`lib/security.sh`):** Bloquea carpetas raíz duplicadas (`<proyecto>/` dentro de `<proyecto>.txt`, exigiendo `--force`), bloquea *path traversal* (`../`) e impide ejecutar `init` o `dead` en directorios críticos.
* **Vista Previa Segura (`sforge up --dry-run`):** Permite previsualizar cambios (`+`, `=`, `-`) antes de tocar el disco.
* **Vigilancia Protegida contra Auto-Save (`sforge watch`):** Ignora auto-saves sin cambios reales (`cksum`), espera estabilidad de escritura (2s), pausa en bloques `{` o `#` sin cerrar, frena borrados masivos accidentales y guarda copias en `.structure_<proyecto>/autosave/`.

---

## ⚡ Instalación Universal

Funciona en **Termux (Android), Linux, macOS y Windows (Git Bash)**:

```bash
git clone https://github.com/diasval96/easy-structgen.git
cd easy-structgen
./install.sh
```

### Alternativa mediante paquete `.deb` (`pkg` / `apt`)

```bash
./build-deb.sh
pkg install ./easy-structgen_2.1.0_all.deb        # Termux (Android)
# o: sudo apt install ./easy-structgen_2.1.0_all.deb   # Debian / Ubuntu
```

---

## 🚀 Uso Rápido (60 Segundos)

> **Consejo:** Mantén tu `.txt` abierto en tu editor y ejecuta `sforge` en una pestaña dedicada o panel de `tmux` para ver el árbol limpio en vivo.

```bash
# 1. Inicia un espacio de trabajo desde un .txt (o adopta una carpeta existente)
touch myapp.txt
sforge init myapp.txt

# 2. Diseña tu plano en myapp.txt
cat << 'BLUEPRINT' > myapp.txt
# Comentario de bloque multilínea #
src/ {
  index.js, config.js
  api/ {
    auth.js > nota corta ignorada por el parser
  }
}
Dockerfile
.env
BLUEPRINT

# 3. Forja la estructura en disco
sforge up myapp.txt
```

### Comandos del Día a Día

* `sforge up [proyecto.txt]` — Sincroniza el disco (`--dry-run` vista previa | `--force` forzar | `==` renombra | `@` copia)
* `sforge watch [proyecto.txt]` — Vigilancia en vivo protegida contra auto-save y borradores incompletos
* `sforge show [proyecto]` / `sforge all [proyecto]` — Muestra el árbol limpio (`show` oculta archivos ocultos)
* `sforge new [proyecto]` — Auditoría semántica (`+` añadido, `=` renombrado, `-` eliminado)
* `sforge status [proyecto]` — Detecta cambios manuales en disco fuera del `.txt` (`x`)
* `sforge undo [proyecto]` — Restaura archivos borrados (desde `.structure_/trash/`) y revierte renombrados
* `sforge mv <actual> <nuevo>` — Renombra todo el proyecto, el `.txt` y `.structure_`
* `sforge <carpeta> is <plano.txt>` — Verifica si la estructura coincide al 100% (`True` / `False`)
* `sforge done [proyecto]` / `sforge open <destino>` — Empaqueta/reabre `.easy-structgen.tar.gz` para Git

---

## 📄 Licencia

MIT — Creado por **Dias Valente ([@diasval96](https://github.com))**.
