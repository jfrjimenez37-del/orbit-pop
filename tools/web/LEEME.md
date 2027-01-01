# Orbit Pop en el navegador

El juego de la web (https://tintaislena.pages.dev/orbit-pop) sale de este mismo código, con el perfil de exportación «Web».

- `scripts/services/web.gd` habla con la página: anuncios, tienda, compartir y retos los pone `orbit-pop/index.html` del repositorio `tintaislena-web` (`window.OrbitWeb`). En Android nada de eso se usa.
- Las cuatro canciones de los mundos no van en la descarga inicial: la web las trae cuando hacen falta.
- La plantilla normal de Godot pesa 39 MB y Cloudflare Pages no admite archivos de más de 25 MB. Se usa una más ligera, sin 3D ni lo que el juego no usa. Para rehacerla: código de Godot 4.7.2, emsdk 4.0.11, copiar `tools/web/custom.py` a la raíz de Godot y `scons platform=web target=template_release`. El resultado (`bin/godot.web.template_release.wasm32.nothreads.zip`) va en `build/web_ligero.zip`.
- Para publicar un cambio: `tools/web/exporta.sh /ruta/a/tintaislena-web` y subir esa carpeta.
  Cada versión queda en su carpeta, `orbit-pop/juego/<huella>/`, y el script escribe en la página cuál es, cuánto pesa y qué se guarda para jugar sin Internet.

## Tabla y partida compartidas con la app

- `scripts/services/shared.gd` habla con `/api/orbit` (`functions/api/orbit.js` en `tintaislena-web`). En la web ocupa el lugar de Play Juegos; en la app funciona a la vez que Play Juegos y es el tablero «APP + WEB».
- No hay cuentas: cada aparato recibe un id y una clave. Para seguir la partida en otro: Ajustes > Mi partida > Sacar un código (un solo uso, 15 minutos). Al unirse, las monedas se suman y de lo demás queda lo mejor de los dos.
- La app solo lo usa en Android de verdad. La página pública tiene que tener `/api/orbit` antes de publicar una versión de la app con esto.
- Pruebas: `tests/shared_server_test.gd -- --url=http://127.0.0.1:PUERTO`, con el servidor `srv.mjs` (en las herramientas del rediseño).
