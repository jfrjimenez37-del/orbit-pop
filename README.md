# ORBIT POP

Arcade de un solo toque para Android (Godot 4.7.2, GDScript). App para Android 7+ (minSdk 24), targetSdk 36 (Android 16), como exige Google Play. Un bichito gira alrededor de un planeta;
**cada toque invierte el giro**. Esquiva meteoritos, estrellas espinosas y barreras eléctricas,
revienta burbujas y supera tu récord.


## 1.0.28 (código 30)

- **Tabla «APP + WEB»**: una sola tabla para la app y la versión web (https://tintaislena.pages.dev/orbit-pop), en servidor
  propio. Las de Google Play siguen igual. Al abrir esta versión se manda el récord que ya tenía el teléfono.
- **MI PARTIDA** (Ajustes): un código de un solo uso para seguir la misma partida en la web o en otro teléfono, y
  BORRAR MIS DATOS. Las compras no pasan de un lado al otro. Detalles en `tools/web/LEEME.md` (`Shared`).
- **Al reinstalar vuelven también las monedas, el regalo diario y el estilo** desde Google Play (la partida nueva
  parecía más reciente que la copia y se quedaba con las suyas).
- La letra del juego ya tiene el signo #. Un teléfono en «español (Latinoamérica)» ya no cae en la región África.
- Antes de enviarla: páginas de `site/privacy` y `site/delete-data`, y la tabla nueva de «Seguridad de los datos»
  (`store/analytics_setup.md`).

Novedades para la ficha (es): Nueva tabla de récords APP + WEB y MI PARTIDA: sigue tu juego en la web con un código. Al reinstalar recuperas también tus monedas.
(en): New APP + WEB leaderboard and MY GAME: keep playing on the web with a code. Your coins now come back after reinstalling.
(pt): Nova tabela APP + WEB e MEU JOGO: continue na web com um código. Suas moedas agora voltam ao reinstalar.

## 1.0.27 (código 29)

- **Los carteles ya no tapan el juego**: el de "MUNDO N" (con su nombre y la capa de altura) sale
  en el hueco entre el marcador y las órbitas, en una o dos líneas pequeñas si ese hueco es
  estrecho. La pista del mundo ("TOQUE ONDE SE CRUZAM", "OS PLANETAS SE MOVEM!"...) y la franja de
  obstáculos nuevos y oleadas salen justo debajo de las órbitas. Antes el cartel del mundo quedaba
  al 30 % de la pantalla, sobre la parte de arriba de la órbita, y la franja al 78 %, sobre los
  planetas de abajo en los mundos de dos o tres planetas. `Stages.reach(i)` da cuánto ocupan las
  órbitas de cada mundo (con su movimiento) y `ui.set_field_reach` coloca los textos fuera.
  El cartel del mundo dura menos (2,2 s, o 3 s con pista).

## 1.0.26 (código 28)

- **Disponible en tablets, Chromebooks y Google Play Games en PC**: un juego con orientación
  vertical fija hace que Play dé por obligatoria la pantalla vertical
  (`android.hardware.screen.portrait`) y lo oculte en esos dispositivos; Play Console lo marcaba
  como problema al enviar la 1.0.25. El complemento `orbitpop_plugins` la declara opcional
  (`PermissionFilter.OPTIONAL_FEATURES`). El juego sigue en vertical en todos los dispositivos.

## 1.0.25 (código 27)

- **Sin tirones en los mundos de varios planetas**: la comprobación de que cada patrón nuevo tiene
  salida (`Survival.Check`) se reparte entre fotogramas: como mucho 4 ms por fotograma
  (`CHECK_SLICE_US`) y sigue en el siguiente (`Director._job`). `can_survive` ejecuta el mismo
  código de una vez (tests y bots). Peor fotograma de lógica en el servidor, 90 s × 3 por mundo
  con el bot: de 18-62 ms (mundos 5 a 16) a ≤ 16 ms; fotogramas de más de 16,7 ms: de hasta 72 a 0.
  Si el juego libera un obstáculo terminado entre dos fotogramas, la comprobación lo deja fuera
  (su peligro ya pasó); la comprobación de reacción (`robust`) cubre el tiempo extra que tardó.
- **Modo daltónico** (AJUSTES ▸ DALTONISMO, `Save.colorblind`, `Hazard.warn/safe/warn_arc`): los
  avisos rojos y rosas pasan a amarillo con contorno oscuro y el hueco seguro del pulso pasa de
  verde a celeste, para que peligro y seguridad nunca se distingan solo por rojo / verde.
- **Primeras skins más difíciles**: MINTY 50, BERRY 100, FROSTY 150, EMBER 200, VOLT 250 (antes
  30/70/110/150/200). Quien ya las había alcanzado las conserva (`Catalog.OLD_NEEDS_125`,
  `Save._keep_125_unlocks`, también desde una copia antigua en la nube; `unlock_rules` 3).

## 1.0.24 (código 26)

- **TURBO en vez de CÁMARA LENTA** y **EXPLORADOR en vez de empezar en un mundo adelantado**: las
  dos habilidades antiguas hacían el ranking menos justo (una frena el juego, la otra regala
  puntos). TURBO: mantener pulsado 0,5 s da 4 s a 1,5× de velocidad con todos los puntos ×2
  (`Upgrades.TURBO_*`); los patrones son los mismos, solo hay menos tiempo para reaccionar.
  EXPLORADOR: monedas al llegar a cada mundo nuevo (`EXPLORER_COINS`), sin tocar la puntuación.
  Todas las partidas empiezan en el mundo 1 con 0 puntos. El nivel comprado se conserva
  (`Upgrades.RENAMED`, `Save._rename_abilities`, también en copias de la nube antiguas).
- **Ventanas sobre el menú**: el logo se oculta mientras hay una ventana abierta (el título de
  las ventanas altas, como RETOS, caía encima de las letras del logo).
- **Tienda**: 8 capturas nuevas por idioma (`store/screenshots/en|es`) con TURBO y EXPLORADOR, y
  texto de la ficha actualizado (`store/listing.md`).

## 1.0.23 (código 25)

- **Teletransporte apuntado**: al deslizar, el juego va a cámara lenta (`AIM_SCALE` 0,15) y el
  dedo arrastra la mira (línea de puntos + fantasma) hasta el punto más cercano de cualquier
  órbita; al soltar, salta ahí (al sitio seguro más cercano). Volver al jugador cancela sin gastar
  la carga; a los `AIM_MAX` 1,6 s salta solo. `AimPreview`, `Orbit.nearest_angle`.
- **Ranking HOY** = las partidas normales de hoy (tabla global, periodo diario). El ranking del
  reto diario sigue en RETOS › HOY y se titula RETO DIARIO. Cada partida envía su puntuación
  (Play Games guarda la mejor de cada jugador); el récord solo se reenvía al iniciar sesión si
  nunca llegó (`Save.best_sent`), para no meter un récord viejo en la tabla de hoy.
- **Mis mejores partidas**: sin duplicados "189 / 189.0" (la copia en la nube vuelve como JSON;
  `Save._whole`, `Save.clean_tops`, también limpia las partidas guardadas).
- **Analytics**: los eventos guardados antes de cerrar el juego ya no se rechazan (400): los
  números vuelven a enteros al leer la cola. Play Games: si responde "puesto 0" justo después de
  enviar, se conserva el último puesto; el evento semanal se consulta en su periodo semanal.

## 1.0.22 (código 24)

- Eventos semanales de un solo obstáculo de verdad: cada evento dice qué tipos pueden salir
  (`kinds` en `Events.LIST`) y se quita todo lo demás, también el meteorito que algunos patrones
  traen consigo (la "puerta" de minas, la "deriva", la jaula de rayos) y el primer meteorito lento
  de una partida normal. CAMPO DE MINAS: minas y ovnis (sin sierras).

## 1.0.21 (código 23)

- **Skins y estelas valen más**: ya no se ganan por mundo alcanzado sino por **puntos** (récord o
  puntos totales) y con niveles más altos (`Catalog.SKINS` / `TRAILS`). Una primera partida hasta
  el mundo 5 (90 puntos) da 2 skins en vez de 5 + 2 estelas. Lo que cada jugador ya tenía con las
  reglas antiguas se conserva (`Catalog.OLD_NEEDS`, `Save._keep_old_unlocks`, una vez).
- **Aura premium**: las skins legendarias, míticas, de tienda o de 4000+ monedas llevan un halo
  del color de su rareza con rayos y un destello, en el juego y en la pantalla de estilo.
- **Oferta de bienvenida** tras la 5.ª y la 20.ª partida (48 h cada vez).
- **Colección de obstáculos**: al tocar uno visto, una ventana con qué hace, cómo esquivarlo y en
  qué mundo aparece.
- **Ranking**: botón "?" y "¿CÓMO SALGO?" con los pasos para quitar el perfil privado de Play
  Juegos y un botón para abrirlo.
- Las ventanas emergentes salen siempre por encima de la pantalla abierta.

## 1.0.20 (código 22)

- **Eventos semanales**: cada uno en un solo mundo y escalando solos (`Director.escalate`): la
  dificultad llega al máximo a los 80 s sea cual sea el mundo, y el siguiente patrón llega antes
  y se solapa con el anterior (hasta un 35 %), así que el mismo obstáculo viene cada vez más
  seguido y más rápido. TORMENTA DE COMETAS solo con cometas en el mundo 1; mensaje al empezar
  ("¡CADA VEZ MÁS Y MÁS RÁPIDO!") y textos más claros en la ventana del evento.
- **Música** cada dos mundos (el mundo 3 llega en unos 40 s): ver `Sfx.BY_STAGE`.
- **Fin de partida**: "TU MEJOR PARTIDA #3" (o "A 12 DE TU RÉCORD") y "MUNDO 6: FALTAN 12".
  Tras una mala partida (sin récord ni desbloqueo, en las 25 primeras o con menos de un tercio
  del récord), un **consejo** sobre el obstáculo que te venció (uno por tipo, 14 + uno general).
- **Oferta de bienvenida**: tras la 3.ª partida, una vez, el pack inicial al 50 % durante 48 h.
  **Pendiente en Play Console:** crear el producto `starter_50` a la mitad del precio de
  `starter` (sin anuncios + 1000 monedas); hasta que exista, la oferta no sale.
- **Notificaciones**: día 1 regalo / racha, día 2 "¡El mundo 6 te está esperando: solo te faltan
  12 puntos!", día 3 el evento que termina pronto (si quedan monedas) o "los planetas te
  extrañan", día 5 "Tu récord es 189. ¡Hoy es el día de superarlo!", día 7 mejoras / mundos.

## 1.0.19 (código 21)

- **Combo de roces**: los roces seguidos multiplican solo los puntos del roce (×2 desde el 3.º,
  ×3 desde el 6.º, ×5 desde el 10.º: 2, 2, 4, 4, 4, 6, 6, 6, 6, 10…), con contador "COMBO N ×M"
  bajo la barra del mundo; un paso normal lo rompe. Combos de 5, 10 y 20 dan 5, 15 y 40 monedas.
  Dos misiones diarias nuevas ("HAZ UN COMBO DE 5 / 8"); el mejor combo queda en las estadísticas.
- **¡PERFECTO!**: un roce a menos de 0,045 rad da +2 más, destello, una pausa de 70 ms (todo se
  detiene, también los obstáculos: no cambia la dificultad), vibración corta y sonido especial
  (sin destello ni pausa con "Movimiento reducido").
- **Eventos orbitales** en plena partida (desde el mundo 2, el primero a los 45-60 s, luego cada
  40-60 s; no en los eventos semanales): LLUVIA DE METEORITOS (6 s de lluvia, patrones más
  seguidos), TORMENTA DE COMETAS (6 s solo cometas), SUPERNOVA (una onda grande, busca el hueco; en
  mundos que se mueven pasa a cometas) y PULSO GRAVITATORIO (vas un 20 % más rápido 6 s; la
  velocidad solo cambia con el campo vacío, así cada patrón se comprueba a la velocidad en que se
  juega). Todo pasa por la comprobación de justicia. Tienen su propio generador aleatorio, así
  que no cambian el resto de la partida de una semilla.
- **Tarjeta para compartir**: el botón compartir del final manda una imagen 1080×1920 con el
  momento del golpe (sin la interfaz), el logo, la puntuación, ¡RÉCORD! si lo es, el mundo, el
  mejor combo y "¿ME SUPERAS?", más un texto con el enlace de Google Play.

## 1.0.18 (código 20)

- **Evento semanal** (`scripts/game/events.gd`): uno distinto cada semana (lunes a domingo, hora
  del Pacífico como el reto diario), la misma partida para todos esa semana, sin habilidades e
  intentos ilimitados. Se abre desde RETOS (botón DUELOS del menú).
  - Rotación: TORMENTA DE COMETAS (solo cometas), CAMPO DE MINAS (minas, sierras, ovnis), NOCHE DE
    LÁSERES (solo rayos), SEMANA VELOZ (todo un 22 % más rápido), TIERRA DE GIGANTES (toda la
    partida en el mundo 9).
  - Monedas por metas en un intento, cada una una vez por semana: 25 puntos +40, 60 puntos +80,
    120 puntos +150.
  - Tabla propia "Weekly Event" (`CgkI6KO05vMIEAIQKw`, vista semanal de Play Games).
- **Música por grupo de mundos** (`Sfx.set_group`): cielo 1-4, planetas 5-8, espacio 9-13,
  planetas en movimiento 14-16, con fundido; el menú sigue con la canción de siempre. Temas de
  Gemini recortados en bucle: ver `assets/music/README.md`.

## 1.0.17 (código 19)

- **Un obstáculo nuevo por mundo desde el 9** (`scripts/game/hazards/`), con su peso ×2,5 en su
  propio mundo para que se note, y todos pasan por la misma comprobación de justicia
  (`Survival`):

  | Mundo | Obstáculo | Clase | Cómo se esquiva |
  |---|---|---|---|
  | 9 GIGANTES | Bumerán | `Boomerang` | pasa dos veces por el mismo punto (ida y vuelta) |
  | 10 DEFORMADOS | Satélite | `Satellite` | órbita elíptica que corta la tuya al entrar y al salir |
  | 11 LUNAS | Llamarada | `Flare` | cuña de fuego desde el planeta, por todas las órbitas |
  | 12 GIGANTE | Ovni | `Ufo` | suelta 3-4 minas; se ve dónde caerá cada una |
  | 13 CADENA | Cinturón de asteroides | `Belt` | fila de rocas que avanza: da la vuelta o salta |
  | 14 BAILE | Meteorito doble | `Splitter` | se parte en dos antes de la órbita |
  | 15 PÉNDULO | Rayos púlsar | `Beam` | dos rayos que giran y se apagan: pasa cuando se apagan |
  | 16 PÚLSAR | Mezcla | — | uno de los anteriores (+ un meteorito cada vez más a menudo) |

- **"NUEVO: …"**: la primera vez que aparece un tipo de obstáculo sale su nombre y cómo
  esquivarlo, con 1 s de cámara lenta (no en duelos ni en el desafío diario, que deben ser la
  misma partida para todos). Los jugadores de antes no ven el aviso de los obstáculos de los
  mundos a los que ya llegaron.
- **Colección de obstáculos**: pestaña OBSTÁCULOS en la pantalla del trofeo (ranking / logros /
  obstáculos); los no vistos salen en sombra con "LLEGA AL MUNDO N".
- `tests/obstacle_shots.gd` saca capturas de cada obstáculo en su mundo;
  `tests/run_tests.gd -- --only=obstacles` comprueba que cada uno es peligroso, solo dentro de su
  ventana de tiempo, justo, y cuánto tarda la comprobación (`--compare`: los de antes).
- Arreglado: `jump_tip_done` leía las estadísticas antes de cargarlas.

## 1.0.16 (código 18)

- **Habilidades sin botones** (los botones del HUD solo muestran las cargas):
  - **Cámara lenta**: mantener un dedo pulsado 0,5 s (un anillo se llena alrededor del personaje
    desde 0,15 s, para que un toque normal no la active). Dura 3 / 4,5 / 6 s según el nivel; cargas
    = nivel.
  - **Teletransporte**: deslizar el dedo (14 px en menos de 0,35 s). A lo largo de la órbita salta
    1,25 rad en esa dirección; hacia otro planeta, cae en su órbita. Siempre al punto seguro más
    cercano (`Survival.can_survive`). El giro del toque que empieza el gesto se deshace.
  - Un consejo la primera partida con cada habilidad ("MANTÉN = CÁMARA LENTA", "DESLIZA =
    TELETRANSPORTE").
- **Nueva habilidad BURBUJAS+** (nivel 6, 4 niveles): cada burbuja da +1 por nivel (2 → 6). No
  cuenta en duelos.
- **Roces seguidos**: ¡CERCA! +2, luego x2 (+4) y x3 (+6); un paso normal reinicia la racha.
- La lista de habilidades (8 filas) cabe en pantallas de 320 px de alto.

## 1.0.15 (código 17)

- Tarjeta de misiones al volver al menú (lo que avanzó en la partida).
- Ventana "¡NUEVO SKIN / ESTELA!" con USAR / LUEGO al desbloquear o comprar.
- Regalo diario: calendario de 7 días, también cuando ya se recogió hoy.
- Menú: tienda y regalo arriba a la derecha, botón DUELOS grande; precios en rojo si faltan
  monedas.
- Cartel de mundo más largo y cámara lenta breve la primera vez que se llega a un mundo.
- DIAG muestra las líneas más nuevas primero.

## 1.0.14 (código 16)

- **Textos**: `tests/ui_audit.gd` abre todas las pantallas y ventanas en los 4 idiomas con números
  grandes, nombres largos y muesca, y avisa de textos fuera de pantalla, fuera de su recuadro o
  encima de otro texto o icono (`godot47 --headless --path . --script tests/ui_audit.gd --
  --size=1080x2400 --notch=12`; `--shots=DIR` guarda capturas bajo xvfb). Arreglado: filas de
  misiones (progreso y premio desde la derecha), cabecera del menú con muesca (monedas y logo),
  títulos de ventanas sobre el récord/nivel/nombre, monedas del HUD con 4 cifras, altitud con
  puntajes enormes, cartel de mundo bajo la pausa, etiqueta MEJOR VALOR en portugués.
- **Anuncios**: sin pantalla completa en las 10 primeras partidas ni el primer día de juego.
- **Estadísticas** (GameAnalytics, `scripts/services/analytics.gd`): ver `store/analytics_setup.md`.
  Ajustes ▸ DATOS para desactivarlas; política de privacidad actualizada.
- **Tutorial** de la primera partida: el tiempo se detiene antes del primer meteorito hasta el
  primer toque ("¡TOCA Y GIRA!", sin morir mientras tanto) y luego "¡BIEN! LOS ROCES DAN +2";
  el primer cruce de dos planetas va en cámara lenta con "¡TOCA AHORA!" hasta saltar (3 intentos).
  Solo para jugadores nuevos.

## Ejecutar en PC
1. Instala Godot **4.7.2 stable** (https://godotengine.org/download/archive/4.7.2-stable/).
2. Abre `project.godot` y pulsa F5. O por consola: `godot --path .`
3. Controles: clic izquierdo, Espacio, Enter o flecha ↑ = invertir giro.

## Pruebas automatizadas
```
godot --headless --path . --import                       # primera vez
godot --headless --path . --script tests/run_tests.gd    # 26 comprobaciones, código 0 = OK
xvfb-run -a godot --path . --script tests/shots.gd -- /tmp/shots 540 960   # capturas
```
Qué verifican: geometría de colisiones vs distancias reales, que el validador de equidad rechaza
patrones imposibles y acepta los posibles, guardado/carga, curva de dificultad, 4 partidas de 150 s
con un bot "justo" (debe sobrevivir siempre ⇒ ningún patrón generado es imposible), reinicios
sucesivos y un bot "humano" (0,35 s de reacción) que estima la duración de partidas.

## Android
**APK de prueba (ya generado en este entorno):** `build/orbit-pop-debug.apk` (firma debug verificada
con `apksigner`, arm64-v8a + armeabi-v7a). Instalar: `adb install -r build/orbit-pop-debug.apk`.

Para regenerarlo en tu PC:
1. Godot ▸ Editor ▸ Manage Export Templates ▸ descargar 4.7.2.
2. Instala Android Studio (incluye SDK, platform-tools, build-tools y Java/JBR).
3. Editor Settings ▸ Export ▸ Android: ruta del SDK, del JDK y keystore debug
   (`keytool -genkeypair -keystore debug.keystore -storepass android -alias androiddebugkey -keypass android -keyalg RSA -validity 10000 -dname "CN=Android Debug,O=Android,C=US"`).
4. `godot --headless --path . --export-debug "Android APK (debug/test)" build/orbit-pop-debug.apk`

**AAB para Google Play (pendiente, preset ya creado: "Android AAB (Google Play)"):**
1. Requiere SDK Android completo (en este entorno `dl.google.com` estaba bloqueado).
2. Godot ▸ Project ▸ Install Android Build Template (crea `android/`).
3. Crea tu keystore de subida (¡guárdalo a salvo!):
   `keytool -genkeypair -keystore orbitpop-upload.keystore -alias orbitpop -keyalg RSA -keysize 2048 -validity 10000`
4. En el preset AAB rellena `keystore/release`, usuario y contraseña (o variables
   `GODOT_ANDROID_KEYSTORE_RELEASE_PATH/_USER/_PASSWORD`).
5. `godot --headless --path . --export-release "Android AAB (Google Play)" build/orbit-pop.aab`
6. Sube a Play Console con Play App Signing activado. Incrementa `version/code` en cada subida.

## Estructura
```
scenes/main.tscn          escena única (fondo, mundo, UI) -> reinicio instantáneo sin recargar
scripts/main.gd           máquina de estados + bucle (subpasos de 1/120 s)
scripts/game/director.gd  patrones de obstáculos, dificultad progresiva y adaptativa
scripts/game/survival.gd  validador de equidad (bitsets de 128 sectores del anillo)
scripts/game/hazards/     meteor, spiky, barrier (peligros) y bubble (bonus)
scripts/ui/ui.gd          menú, HUD, game over, skins, pausa (construidos en código)
scripts/autoload/         save (ConfigFile local), sfx, monetization (stub vacío)
tools/gen_art.py          genera TODO el pixel art original (python3 + Pillow)
tools/gen_sfx.py          sintetiza efectos y música chiptune (python3)
tests/                    suite headless, bot y capturas
```

## Diseño clave
- **Equidad:** cada patrón candidato se simula con todos los estados alcanzables del jugador.
  Para aceptarlo exige margen humano: la salida debe funcionar aunque el toque llegue 60 ms tarde,
  sin tocar más rápido que cada 0,17 s y **sin tocar durante los primeros 0,25 s** (tiempo de
  reacción: nunca hace falta un toque instantáneo ante algo que acaba de aparecer). También tiene
  en cuenta que la velocidad sube durante el patrón. Si no hay salida, se descarta o simplifica.
  Desde 1.0.11 hay una segunda comprobación **a prueba de reacción** (`Survival.robust`): con
  conjuntos ganadores calculados hacia atrás y alcanzables hacia delante, exige que *cualquier*
  secuencia de toques durante los 0,25 s en que el jugador aún no ha visto el obstáculo nuevo
  deje una salida. Así un patrón nuevo nunca castiga algo que el jugador hizo antes de verlo.
  En los mundos móviles la simulación mueve la geometría en cada paso (`Orbit.set_time`).
  Cada muerte deja un informe en el diagnóstico (últimos 2 s, obstáculo, si era evitable).
  Las mismas funciones `danger()` deciden colisiones y validación; en órbitas no circulares
  (elipses, descentradas) la zona de choque sigue la curva real (error < 2 px, siempre a favor
  del jugador). `tests/audit.gd` juega los 16 mundos con un bot perfecto y otro "humano";
  `tests/audit_react.gd` usa un humano que solo ve cada obstáculo 0,25 s después de aparecer y
  clasifica cada muerte en "imposible" (perdida antes de poder verlo) o "error del jugador".
- **Anti-campeo:** los meteoritos apuntan a la posición actual o prevista del jugador y las minas
  aparecen cerca: quedarse temblando en un sitio no es seguro.
- **Puntos:** +1 por peligro superado, +2 por esquiva cercana ("CLOSE!"), +2 por burbuja ("POP!").
- **Dificultad progresiva:** arranca suave y aprieta poco a poco (curva en S que llega al máximo a
  los ~170 s efectivos) y **cada mundo tiene un tope** (`Director.world_cap`: mundo 1 0,30, mundo 5
  0,50, mundo 10 0,75, del 15 en adelante 1), así que llegar pronto a un mundo no es ir a toda
  velocidad en él. Velocidad orbital 2,30→3,30 rad/s; al principio los meteoritos avisan
  0,55 s y van a 85 px/s, las minas y barreras avisan 1,2 s y hay 0,9 s de respiro entre patrones;
  al final, 0,16 s, 170 px/s, 0,58 s y 0,08 s. Los tipos de obstáculo llegan de uno en uno (pinza 8 s,
  minas 13, rayos 19, puertas 26, lluvia 34, barrera giratoria 44, jaula 54, estrella móvil 64) y los
  de cada mundo, además, no antes de cierto tiempo de partida (ondas 14 s, sierras 24…), para que
  los mundos cercanos no sean un muro. Se desplaza de −10 a +16 s según la media de las últimas 5
  partidas. `tests/difficulty_sim.gd` mide partidas reales con bots de tres niveles: un jugador
  nuevo pasó de 8,8 s a ~26 s de partida típica (moría antes de 10 s el 60 % de las veces; ahora el 23 %).
- **Skins (29, por rareza):** el color de la barra de la carta y la etiqueta indican la rareza.
  | Rareza | Skins y cómo se consiguen |
  |---|---|
  | COMÚN | POPPY (inicial), MINTY (récord 15), BERRY (récord 40), COOKIE (600), MELONY (900) |
  | RARA | FROSTY (mundo 3), EMBER (mundo 4), VOLT (mundo 5, chispas), PIXEL (2500 puntos totales), BUBBLY (1500), ROBO (2200), PANDA (STAR PACK) |
  | ÉPICA (partículas) | GHOSTY (mundo 6, llamas), ALIEN (mundo 7), CRYSTAL (mundo 8), LUNA (mundo 11), COSMO (récord 250, estrellas), NINJA (4000), DRAKE (5500), NEON (STAR PACK) |
  | LEGENDARIA (aura) | MAGMA (mundo 9, brasas), ROYAL (mundo 10), TITAN (mundo 13), SKULLY (9000), PRISM (15000, arcoíris), GOLDIE (STAR PACK) |
  | MÍTICA | NOVA (récord 500), OMEGA (récord 1000), QUASAR (mundo 16) |

  Los números sueltos son precios en monedas. Las skins se guardan por id (las partidas antiguas
  se convierten solas).
- **Móvil:** pausa automática al perder foco, botón Atrás (pausa/menú/salir), vibración al chocar,
  escalado entero pixel-perfect con aspecto "expand" (probado 9:16, 20:9 y 10:16), renderer Compatibility.

## Estado real
| Hecho y verificado | Pendiente |
|---|---|
| Juego completo jugable en PC (headless + capturas renderizadas) | **Prueba en teléfono real** (no había dispositivo) |
| 324 comprobaciones automáticas pasando | Ajuste fino de dificultad con jugadores reales |
| APK debug exportado y firmado | AAB release (requiere SDK completo + keystore propio) |
| Arte, audio y fuente 100% originales generados por script | Política de privacidad / ficha de Play Store |
| Guardado local, récords, estadísticas, 29 skins por rareza | Anuncios/compras reales: instalar plugins + IDs (ver abajo) |

## Monetización
Arquitectura: `scripts/autoload/monetization.gd` (fachada + reglas) con proveedores intercambiables
en `scripts/monetization/`:

| Proveedor | Cuándo se usa |
|---|---|
| `ads_admob.gd` / `store_play.gd` | Android con los plugins oficiales instalados |
| `ads_mock.gd` / `store_mock.gd` | PC y builds **debug** sin plugins (anuncio "TEST AD", compras sin cobro) |
| ninguno | build release sin plugins: botones de anuncio ocultos, tienda "STORE OFFLINE" |

Qué incluye (todo configurable en `scripts/monetization/config.gd`):

**Anuncios (nunca durante una partida)**
- CONTINUE recompensado en Game Over (1 por partida, desde 5 puntos). Con NO ADS el primero de
  cada día es gratis y sin vídeo; después sigue disponible con vídeo (NO ADS quita lo obligatorio,
  no lo que el jugador elige ver).
- x2 MONEDAS recompensado en Game Over; x2 del regalo diario; FREE COINS (+60, máx. 3/día) en la tienda.
- Intersticial obligatorio entre partidas solo si se cumplen **todas**: 3 reintentos desde el
  último, 2,5 min desde el último anuncio de cualquier tipo, a partir de la 3.ª partida y de la
  2.ª sesión (la primera sesión nunca ve uno), y nunca justo después de un récord.
- **Niveles de habilidad con vídeos:** en HABILIDADES, el nivel 1→2 cuesta 3 vídeos y el 2→3,
  5 vídeos (en lugar de monedas). Un nivel por día; el progreso se guarda si se deja a medias.
- Banner pequeño en todas las pantallas del menú: skins/estelas, habilidades, tienda, ranking/logros
  y las ventanas de misiones, ajustes y regalo diario. Nunca en el menú principal, en partida, en el
  fin de partida ni junto a la oferta inicial. Las pantallas se colocan por encima del banner; en
  teléfonos 16:9 (pantalla corta) skins y habilidades no llevan banner para no taparlas. Oculto con NO ADS.
- **Ofertas en el momento justo** (`scripts/monetization/offers.gd`), en el Game Over: como mucho
  una por sesión y la misma no se repite en 3 días; nunca antes de la 5.ª partida, ni tras un récord
  (momento de celebrar), ni si se acaba de pedir valoración. Elige la más relevante: tras un anuncio
  obligatorio → NO ADS; a 1–3 puntos del récord → STARTER (o 5000 monedas); le faltan menos de 200
  monedas para su siguiente mejora → 1500 monedas; hitos de 25/60/120 partidas → STAR PACK /
  TRAIL PACK / SUPPORTER. Nunca ofrece algo que ya tiene.
  Cada oferta trae **monedas extra de verdad por tiempo limitado** (`Offers.BONUS`: +500 en los
  packs, +1000 SUPPORTER, +750 / +1500 en las bolsas) durante 24 h (48 h en los hitos), con cuenta
  atrás en la ventana ("ENDS IN 23:59:12") y en la tienda ("+500 (24H)", fila rosa, "!" en el
  carrito). El precio nunca cambia; al acabar el reloj solo desaparece el extra (sin urgencia
  falsa). El extra cuenta si la compra se inicia antes del final, aunque Play la confirme después.
- **Siguiente objetivo:** el Game Over muestra lo próximo que se desbloquea (mundo, skin,
  habilidad o mejora) y cuánto falta.
- **Recordatorios (notificaciones locales):** plugin "Notification Scheduler" de Cengiz
  (AssetLib). El permiso se pide tras la 3.ª partida, no al abrir. Como máximo una al día, a las
  18:45 hora local: mañana (regalo diario/racha), a los 3 días y a los 7 días (monedas para
  gastar). Se reprograman al salir del juego, así que quien juega a diario no las recibe. Se
  desactivan en AJUSTES ▸ AVISOS. Sin el plugin no hace nada.
- **Valoración dentro del juego:** cuando el jugador ya lleva un tiempo (8 partidas, 2 días distintos
  y 20 minutos de juego) y en un buen momento (récord de 25+, mundo nuevo, duelo ganado o mejor marca
  del reto diario) se abre la hoja oficial de reseñas de Google Play (estrellas + comentario).
  Máximo una vez cada 30 días y 3 en total; Google decide si la muestra. Sin pregunta previa ni
  premio por valorar (lo prohíbe Play). AJUSTES ▸ VALORAR abre siempre la ficha de Play Store.
  Necesita el plugin "In-App Review" de Cengiz (AssetLib); sin él solo queda el botón de AJUSTES.
  En prueba cerrada las reseñas no son públicas: se verá de verdad en producción.
- **Tienda:** ficha en inglés (idioma principal, pensando en EE. UU.) y español en `store/listing.md`;
  8 capturas con texto por idioma en `store/screenshots/en|es` (`tests/shots_store.gd` +
  `tools/gen_store_shots.py`); política de privacidad bilingüe con derechos de estados de EE. UU.
  en `store/privacy_policy.md`.
- `addons/orbitpop_plugins`: al abrir el editor reactiva todos los plugins instalados (AdMob,
  Billing, Share, Play Games), por si `project.godot` se reemplaza con el de GitHub.
- Pausa: botón arriba a la izquierda durante la partida (también tecla P/Esc). CONTINUAR hace
  una cuenta atrás; MENÚ termina la partida y la cuenta igual (récord, monedas, misiones).

**Monedas (moneda blanda, sin compra obligatoria)**
- Se ganan: **recogiéndolas en la partida** (grupos de 3 monedas sobre la órbita cada ~8 s y una
  moneda grande de 5 cada ~45 s; duran 6 s), + puntuación/10 + 1 por burbuja, todo × MONEDAS+.
  También por subir de nivel (20 × nivel), misiones, regalo diario y anuncios opcionales.
  Las monedas no dan puntos (el ranking sigue siendo solo de esquivar). Contador arriba a la derecha.
- Regalo diario con racha de 7 días: 30, 40, 70, 60, 80, 140, 300. Si se salta un día, vuelve al día 1.
- Se gastan en: mejoras de habilidades, skins (600 a 15000) y estelas (300 a 8000).

**Nivel de jugador y habilidades permanentes** (`scripts/game/upgrades.gd`). Cada partida da XP
= puntos + 15 (la primera, mínimo 50, para subir a nivel 2 enseguida). XP para pasar del nivel L:
`40 + 10·L^1.8`, hasta nivel 50. Cada habilidad se desbloquea gratis (nivel 1) al llegar a su nivel
de jugador y luego se mejora con monedas (300, 1200, 4000, 12000). Nada se gasta al jugar.

| Habilidad | Nivel | Máx. | Efecto |
|---|---|---|---|
| MONEDAS+ | 2 | 5 | +10 % monedas por nivel |
| ESCUDO | 3 | 3 | escudo al empezar; nv2 se recarga a los 60 s; nv3 aguanta 2 golpes |
| IMÁN | 5 | 5 | monedas y burbujas a menos de 22/30/38/46/56 px (cualquier órbita) vuelan hacia ti |
| TURBO (1.0.24, antes CÁMARA LENTA) | 8 | 3 | mantener pulsado: 4 s a 1,5× con todos los puntos ×2, 1 carga por nivel |
| TELEPORT | 10 | 3 | deslizar y apuntar: salta adonde sueltes, 1 carga por nivel |
| EXPLORADOR (1.0.24, antes SALTO INICIAL) | 12 | 3 | +5/+10/+15 monedas por cada mundo nuevo alcanzado en la partida |
| SEGUNDA VIDA | 15 | 1 | revive 1 vez por partida (se compra: 10000) |

Simulación anterior (1.0.9): un jugador medio (25 min/día) desbloquea todas en ~5 días, las mejora
al máximo en ~1,5 meses y llega a nivel 50 en ~4 meses. Con el imán al máximo se recogen ~80 % de
las monedas sueltas (~23/min) frente a ~35 % sin él (~10/min). Las partidas guardadas antiguas reciben
en monedas el valor de los boosts que tenían.

**Calendario de desbloqueos (sesiones de 10 min)**: la tabla de cada mundo, nivel de habilidad,
skin y estela está en `tools/unlock_timeline.md` (se regenera con `python3 tools/unlock_sim.py`,
que lee el catálogo y los mundos del código). Resumen: simulación con la economía real del juego
(200 jugadores por perfil, mediana; habilidad que crece con las partidas). Casual: 1 sesión al día,
5 días/semana, sin vídeos. Medio: 2 sesiones al día, 6 días/semana. Dedicado: 4 sesiones al día.

| Hito | Casual | Medio | Dedicado |
|---|---|---|---|
| 1.ª mejora con monedas / IMÁN (nivel 5) | día 1 | día 1 | día 1 |
| Mundo 5 | día 3 | día 1 | día 1 |
| Mundo 8 | día 9 | día 4 | día 2 |
| Todas las habilidades (nivel 15) | día 12 | día 5 | día 3 |
| Mundo 11 (skin LUNA) | día 16 | día 5 | día 3 |
| 1.ª skin/estela con monedas | día 19 | día 5 | día 4 |
| Mundo 13, el primero móvil (TITAN) | día 73 | día 12 | día 4 |
| Mundo 16 (QUASAR) | 41 % en un año | día 51 | día 14 |
| Todas las mejoras al máximo | día 164 | día 64 | día 29 |
| Todas las skins/estelas de monedas | día 191 | día 74 | día 34 |
| Nivel 50 | día 352 | día 144 | día 61 |

Primera sesión (jugador nuevo, mediana): nivel 2 en 0,5 min, MINTY + mundo 2 en 0,8 min, misión
"3 partidas" en 1,6, ESCUDO en 1,9, mundo 3 en 2,4, BERRY en 3,2, primera mejora e IMÁN en 6,0,
mundo 4 en 6,4 (78 %). Algo nuevo cada 1–2 minutos.

**Compras (Google Play)**

| ID | Tipo | Contenido | Precio sugerido |
|---|---|---|---|
| `starter` | único | NO ADS + 1000 monedas (oferta emergente tras 8 partidas) | $1.99 |
| `no_ads` | único | sin intersticiales ni banner + 1 CONTINUE gratis al día | $2.99 |
| `star_pack` | único | skins GOLDIE, NEON, PANDA | $1.99 |
| `trail_pack` | único | estelas RAINBOW, HEARTS, STARS | $0.99 |
| `supporter` | único | todos los packs + NO ADS + 1500 monedas | $3.99 |
| `coins_x2` | único | x2 monedas para siempre (todas las partidas) | $2.99 |
| `coins_1500` | consumible | 1500 monedas | $0.99 |
| `coins_5000` | consumible | 5000 monedas | $2.99 |
| `coins_12000` | consumible | 12000 monedas | $4.99 |
| `coins_30000` | consumible | 30000 monedas | $9.99 |

Activar lo real (requiere build Gradle, ver sección AAB):
1. Plugins (Godot ▸ AssetLib o GitHub, carpeta `addons/`) y actívalos en Project Settings ▸ Plugins:
   - AdMob: https://github.com/godot-sdk-integrations/godot-admob
   - Billing: https://github.com/godot-sdk-integrations/godot-google-play-billing (rama master, Godot 4.2+)
   El juego los detecta solo (clases `Admob` y `BillingClient`); sin ellos compila igual.
2. AdMob: crea la app y 3 bloques (intersticial, recompensado, banner) y pega los IDs en `config.gd`.
   En debug se usan los IDs de prueba de Google. Configura el formulario de consentimiento (UMP/GDPR):
   el adaptador lo pide antes de inicializar.
3. Play Console: crea los productos de la tabla (todos únicos salvo las 4 bolsas `coins_*`
   numeradas, que son consumibles),
   sube una build a prueba interna y añade testers de licencia.
4. Política de privacidad (obligatoria con anuncios) y formulario "Seguridad de los datos".

**No verificado:** los adaptadores reales siguen la API de los README/código fuente oficiales de
ambos plugins, pero no se pudieron compilar ni probar en dispositivo aquí. Probar en "prueba
interna" de Play antes de publicar.

## Mundos y órbitas (gratis, avanzan al jugar)
| Puntos | Mundo | Órbita |
|---|---|---|
| 0 | 1 SKY | círculo normal |
| 15 | 2 LAGOON | círculo más grande |
| 35 | 3 SUNSET | círculo estrecho (cerca del planeta) |
| 60 | 4 CANDY | círculo descentrado: estrecha arriba, ancha abajo |
| 90 | 5 NIGHT | 2 órbitas elípticas que se cruzan en 4 estrellas |
| 125 | 6 TWIN PLANETS | 2 planetas, cada uno con su órbita; se cruzan entre ambos (forma de 8) |
| 165 | 7 BINARY | 2 planetas distintos (círculo + elipse) en diagonal |
| 210 | 8 TRIO | 3 planetas en triángulo, cada órbita cruza a las otras dos |
| 260 | 9 GIANTS | 1 órbita grande y 2 pequeñas |
| 315 | 10 WARPED | 3 órbitas descentradas: anchas hacia el planeta vecino |
| 375 | 11 FOUR MOONS | 4 planetas en rombo; cada órbita cruza a sus dos vecinas |
| 440 | 12 GIANT AND MOONS | un planeta grande y 3 lunas cuyas órbitas cortan la grande |
| 510 | 13 PLANET CHAIN | 3 planetas en zigzag |
| 585 | 14 BINARY DANCE | **móvil:** 2 planetas que giran uno alrededor del otro (16 s por vuelta) |
| 665 | 15 PENDULUM | **móvil:** 2 planetas que suben y bajan en sentidos opuestos (±12 px, 5 s) |
| 750 | 16 PULSAR | **móvil:** 2 órbitas que se acercan y se alejan (±7 px, 4 s) |
| 830+ | 17, 18, … | se repiten 2–16 cada 60 puntos |

Los mundos están más juntos que antes (el 10 llega a los 315 puntos en vez de 450). En los mundos
móviles el movimiento arranca suave (3 s) y avisa "THE PLANETS ARE MOVING!"; los pulsos y rayos
no aparecen mientras se mueven. **Ascenso:** el fondo baja poco a poco (nubes, estrellas con
paralaje, mar de nubes al salir del cielo) y un marcador muestra la altitud, para que se sienta que
los planetas suben; las órbitas oscilan suavemente arriba y abajo. La altitud crece como un viaje
real (2 km de nubes, 100 km en el borde del espacio, 400 km la órbita baja, 36.000 km la alta,
384.000 km la Luna) y al entrar en cada capa el aviso de mundo la nombra: THE SKY, HIGH SKY,
STRATOSPHERE, MESOSPHERE, EDGE OF SPACE, LOW ORBIT, HIGH ORBIT, LUNAR ORBIT, DEEP SPACE e
INTERSTELLAR (`Stages.LAYERS`). AJUSTES ▸ MOVIMIENTO lo reduce
(sin oscilación ni ascenso) para quien se maree.

Auditoría 1.0.11 (`tests/audit_react.gd`, bot humano con 0,25 s de reacción, 5 partidas × 40 s por
mundo): **0 muertes imposibles en los 16 mundos**; 3 muertes tardías (el bot vio el peligro pero no
reaccionó a tiempo) en 3180 s, 0,06 muertes/min, 0,6 patrones/s. El bot perfecto sobrevive 45 s en los 16.
Tras la dificultad progresiva (cada patrón muestra todas sus dianas desde que aparece), otra
pasada de 3 × 40 s por mundo: 0 imposibles, 1 tardía en 1886 s.

**Rendimiento (teléfonos):** el validador es lo más caro del juego. Para que no dé tirones:
las dos comprobaciones comparten las zonas de peligro de cada paso; los mapas de cruces y la parte
de los obstáculos ya en pantalla se calculan una vez por aparición; en mundos móviles la geometría
y los cruces solo se recalculan cuando hace falta; y el director prueba un candidato por fotograma
(la comprobación de reacción va en el fotograma siguiente, anclada al estado del candidato y con la
ventana de reacción alargada lo que tardó). Resultados idénticos a antes en 1280 casos de prueba.
Peor fotograma medido en el servidor: de 436 ms a 67 ms (mundos móviles), de 140 a 33 ms (4 planetas),
≤ 8 ms con un planeta. En el teléfono, AJUSTES ▸ toca 5 veces la versión ▸ DIAG muestra tras cada
partida "perf: worst frame … ms" para medirlo de verdad.

Al cambiar de mundo se espera a que el campo quede libre y la órbita se transforma en 1,3 s.
En NOCHE, tocar dentro de la ventana de una estrella de cruce (±0,16 rad) **cambia de órbita**
en vez de invertir. En los mundos de 2 planetas el cambio te pasa a la órbita del otro planeta en
el mismo punto, invirtiendo el sentido de giro para seguir hacia delante (recorrido en 8). Los
obstáculos pertenecen a un planeta pero su geometría afecta a ambas órbitas. Obstáculos nuevos según avanzas: PULSO (onda desde el planeta con un hueco
seguro, mundo 2+), SIERRA (recorre un arco marcado de la órbita, mundo 3+), y patrones que
obligan a cambiar de órbita (mundo 5). Con 2 o más planetas (mundo 6+): RAYO (enlace eléctrico
entre dos planetas que bloquea la zona de paso), COMETA (cruza la pantalla en línea recta, no
hacia un planeta) y, desde el mundo 8, lluvias de cometas y jaulas de rayos. El validador de justicia simula también los cambios de
órbita: un test hace sobrevivir al bot justo 45 s en cada forma de órbita.

## Misiones, logros, ranking, nube, compartir, idiomas
- **Reto diario (`scripts/game/daily.gd`):** botón de espadas del menú ▸ RETOS (con "!" si no se
  ha jugado hoy). La misma partida para todo el mundo cada día (semilla de la fecha, hora del
  Pacífico de EE. UU., donde Google reinicia los rankings diarios), sin habilidades. 3 intentos
  gratis y hasta 2 más viendo un vídeo; cuenta el mejor. El primer intento del día da +30 monedas.
  La mejor marca va al ranking "DAILY" de Play Games (vista HOY, también en RANKING ▸ HOY).
  Ranking "Daily Challenge" creado en Play Console (id en `play_games_config.gd`).
- **Ranking de amigos:** RANKING ▸ AMIGOS (el ranking mundial filtrado a amigos de Play Games;
  Google pide una vez permiso para ver la lista de amigos).
- **Duelos (por turnos, sin servidores, `scripts/game/duel.gd`):** en la misma ventana RETOS.
  **Enlace de duelo:** el mensaje lleva `https://orbitpopgame.github.io/duel/?c=CÓDIGO` (desde 1.0.13;
  la 1.0.12 compartía `jfrjimenez37-del.github.io`, que sigue publicada y el juego sigue abriendo).
  La web vive en dos repositorios de GitHub Pages con el mismo contenido (`site/`):
  `orbitpopgame/orbitpopgame.github.io` (la principal) y `jfrjimenez37-del/jfrjimenez37-del.github.io`.
  Con el plugin "Deeplink" de Cengiz (AssetLib, carpeta `addons/DeeplinkPlugin`, configurado por
  `addons/DeeplinkPlugin/export.cfg`) el enlace abre el juego directamente con el reto
  (`scripts/services/linker.gd`; si llega en mitad de una partida, se muestra al volver al menú).
  Sin el juego se abre la página `site/duel/` (GitHub Pages), que verifica el código con la misma
  comprobación que el juego y ofrece Play Store, el acceso de testers y el código para PEGAR.
  Para que Android abra el juego sin preguntar, `site/.well-known/assetlinks.json` debe llevar la
  huella SHA-256 de la clave de firma de apps de Play Console.
  NUEVO DUELO juega una partida y crea un código `ORBIT-XXXXXXXXXXXX-NOMBRE` con la semilla, la
  puntuación y el nombre (de Play Games). RETAR lo comparte por WhatsApp con el enlace de Play Store.
  El amigo copia el mensaje y pulsa DUELO ▸ PEGAR CÓDIGO: juega **la misma partida** (misma semilla
  para obstáculos, monedas y burbujas, dificultad fija) **sin habilidades** (ni escudo, imán, cámara
  lenta, teleport, segunda vida, salida avanzada ni CONTINUAR) y con **un solo intento**. Gana quien
  haga más puntos. Si gana o empata, RESPONDER devuelve su puntuación sobre la misma partida; si
  pierde, REVANCHA crea un duelo nuevo. Premios: ganar +50, empatar +25, jugar +10, en los 3 primeros
  duelos de cada día. **Nadie pierde monedas** (no se puede cobrar a quien no abre el resultado, y
  apostar monedas que se compran con dinero real se parece a las apuestas que Play restringe).
  El código lleva una verificación: si se edita la puntuación o el nombre, no vale. Tus propios
  códigos y los duelos ya jugados no se aceptan. No se lee el portapapeles sin que el jugador pulse
  PEGAR (Android avisa cada vez que una app lo lee).
- **Misiones:** 3 diarias (de un grupo de 15, en ciclo; una pide recoger 15 monedas en una partida) + 1 reto semanal (de 5). Dan monedas y
  XP al completarse. Botón de pergamino en el menú (con el número pendiente).
- **HUD:** barra de progreso hasta el siguiente mundo con una marca en tu récord.
- **Skins y estelas por rareza:** 26 skins y 20 estelas (común, rara, épica, legendaria, mítica),
  por récord, mundo alcanzado, nivel, puntos totales, monedas o packs. Las raras en adelante
  tienen efectos (chispas, rayos, aura, arcoíris...); las míticas piden 500 y 1000 puntos.
- **Logros:** 34 (récords hasta 1000, mundo 15, 100.000 puntos totales, 1000 partidas, todas las
  skins...). Funcionan sin conexión (pantalla RANKING ▸ LOGROS) y se sincronizan con Google
  Play Games si está conectado.
- **Ranking:** lista local de tus 10 mejores + tablas de Google Play Games **MUNDIAL** y
  **REGIONAL** (SUDAMÉRICA, CENTROAMÉRICA Y CARIBE —incluye México—, NORTEAMÉRICA, EUROPA, ASIA-PACÍFICO, ÁFRICA/O. MEDIO). La región
  sale del país del idioma del teléfono (sin servidores ni permiso de ubicación). Dentro del juego
  se ve el top 10 con nombres y tu puesto exacto (Play Games entrega como máximo 25 filas por
  consulta); VER TODOS abre la tabla nativa de Google Play, que lista a todos los jugadores sin
  límite (miles). El nombre de la cuenta de Play Games aparece en el menú con tu puesto mundial,
  y al terminar cada partida se muestra tu puesto MUNDIAL y REGIONAL (con aviso si fue récord).
- **Nube:** Saved Games de Play Games. Al conectar se descarga y fusiona: récords y desbloqueos
  se combinan (nunca bajan, incluido nivel y habilidades); las monedas siguen la copia más reciente. Se sube al terminar
  cada partida.
- **Compartir:** botón en Game Over; comparte una captura con el texto de la puntuación (plugin
  godot-share). Sin plugin, copia el texto al portapapeles.
- **Idiomas:** inglés, español, portugués (Portugal) y portugués (Brasil). Detecta el del
  teléfono; se cambia en AJUSTES. Fuente pixel con Á É Í Ó Ú Ñ Ç Ã Õ Â Ê Ô ¡ ¿.
- **Ajustes:** sonido, música, vibración, idioma, región del ranking (AUTO o manual), nube
  (conectar), versión del juego y privacidad (vuelve a abrir el
  formulario de consentimiento de AdMob, obligatorio en la UE).

### Configurar Google Play Games (pendiente, en Play Console)
1. El plugin https://github.com/Iakobs/godot-play-game-services (v3.4.0, con sus .aar) ya viene en
   `addons/GodotPlayGameServices` y activado. Falta poner el App ID de Play Games en el preset de
   exportación (`godot_play_game_services/game_id`).
2. En Play Console ▸ Play Games Services: crear 7 tablas (MUNDIAL + 6 regiones) y 34 logros.
3. Pegar los IDs generados en `scripts/services/play_games_config.gd` (los vacíos se ignoran).
4. Activar "Saved Games" en la configuración de Play Games.
5. Compartir: instalar https://github.com/godot-sdk-integrations/godot-share (AssetLib: "Share").
6. AdMob: instalar el plugin desde AssetLib ("Admob", Android). El id de la app para el manifiesto
   ya está en `addons/AdmobPlugin/android_export.cfg` (el nodo Admob se crea por código).

**No verificado en dispositivo:** Play Games, compartir nativo y la nube dependen de los plugins
y de la configuración de Play Console; no pudieron probarse aquí. Toda la lógica (misiones,
logros, fusión de la nube, regiones, idiomas) está cubierta por tests.
