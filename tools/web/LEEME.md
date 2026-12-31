# Orbit Pop en el navegador

El juego de la web (https://tintaislena.pages.dev/orbit-pop) sale de este mismo código, con el perfil de exportación «Web».

- `scripts/services/web.gd` habla con la página: anuncios, tienda, compartir y retos los pone `orbit-pop/index.html` del repositorio `tintaislena-web` (`window.OrbitWeb`). En Android nada de eso se usa.
- Las cuatro canciones de los mundos no van en la descarga inicial: la web las trae cuando hacen falta.
- La plantilla normal de Godot pesa 39 MB y Cloudflare Pages no admite archivos de más de 25 MB. Se usa una más ligera, sin 3D ni lo que el juego no usa. Para rehacerla: código de Godot 4.7.2, emsdk 4.0.11, copiar `tools/web/custom.py` a la raíz de Godot y `scons platform=web target=template_release`. El resultado (`bin/godot.web.template_release.wasm32.nothreads.zip`) va en `build/web_ligero.zip`.
- Para publicar un cambio: `tools/web/exporta.sh /ruta/a/tintaislena-web` y subir esa carpeta.
