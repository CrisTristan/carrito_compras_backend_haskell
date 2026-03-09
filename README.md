# carrito-backend

Backend en Haskell para un carrito de compras.

Este README explica, paso a paso, como descargar y ejecutar el proyecto en una maquina local usando `stack`.

## 1. Requisitos

Antes de empezar, necesitas instalar:

1. `Git`
2. `Stack` (incluye GHC automaticamente cuando hace falta)

### Instalar Git

- Windows: https://git-scm.com/download/win
- macOS: `brew install git` (o instalador oficial)
- Linux (Debian/Ubuntu): `sudo apt update && sudo apt install -y git`

### Instalar Stack

- Guia oficial (recomendada): https://docs.haskellstack.org/en/stable/install_and_upgrade/

Imagen de referencia para instalacion de Stack en Windows:

![Pasos de instalacion de Stack](images/pasos-instalacion-stack.png)

Opcional Usando chocolately
- Windows (con Chocolatey): `choco install haskell-stack`

Verifica la instalacion con:

```bash
stack --version
git --version
```

## 2. Descargar (clonar) el proyecto

Abre una terminal y ejecuta:

```bash
git clone https://github.com/CrisTristan/carrito_compras_backend_haskell.git
cd carrito_compras_backend_haskell
```

## 3. Compilar el proyecto

Dentro de la carpeta del proyecto, ejecuta:

```bash
stack build
```

La primera vez puede tardar varios minutos porque Stack descarga el compilador y dependencias.

## 4. Ejecutar la aplicacion

Ejecuta:

```bash
stack run
```

Esto compila (si hace falta) y lanza el ejecutable definido en `app/Main.hs`.

## 5. Ejecutar tests (opcional pero recomendado)

```bash
stack test
```

## 6. Comandos utiles durante desarrollo

- Recompilar rapido: `stack build`
- Ejecutar en modo interactivo (REPL): `stack ghci`
- Limpiar artefactos de compilacion: `stack clean`

## 7. Solucion de problemas comunes

1. `stack: command not found`
	- Stack no esta instalado o no esta en el `PATH`.
	- Cierra y abre la terminal despues de instalar.

2. Error al descargar dependencias
	- Revisa conexion a internet o proxy/firewall.
	- Intenta de nuevo: `stack build --verbose`

3. Versiones conflictivas
	- Actualiza Stack: `stack upgrade`
	- Limpia y recompila: `stack clean && stack build`

## 8. Resumen rapido

```bash
git clone https://github.com/CrisTristan/carrito_compras_backend_haskell.git
cd carrito_compras_backend_haskell
stack build
stack run
```
