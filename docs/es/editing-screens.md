# Editar pantallas

La interfaz clásica es un paquete, `packs/ui_classic`. El juego lee sus archivos por id de asset (la ruta dentro del
paquete sin la extensión), así que un archivo sigue funcionando donde sea que se monte el paquete, y un mod puede
reemplazar cualquiera con un archivo del mismo id en su propio paquete.

## Dónde está cada cosa

```
packs/ui_classic/
  pack.yaml                    el paquete: id ui_classic, capa base, los esquemas de sus yaml
  ui/addon.yaml                la interfaz por defecto: el rango de la API para el que está escrita (ui_api) y pantalla -> documento
  ui/common/                   lo que comparten las pantallas: base.rcss, game_options.lua, screen_fit.lua...
  ui/<pantalla>/document.rml   una pantalla, la misma en todos los aspectos
  ui/<pantalla>/structure.rcss su comportamiento en todos los aspectos (una lista que da la vuelta), nunca su look
  ui/<pantalla>/*.lua          su lógica
  ui/skins/<aspecto>/skin.yaml un aspecto: qué hojas pone en cada pantalla, sus sprite sheets, document_classes
  ui/skins/<aspecto>/theme.rcss su estilo común
  ui/skins/<aspecto>/<pantalla>/style.rcss
  ui/ui_skin.yaml              el aspecto por defecto y su respaldo
  ui/ui_sounds.yaml            el sonido de cada acción de menú
```

El Lua de la API de la interfaz (`ui/api/`) y las fuentes (`ui/fonts/`) son del motor: se quedan en el paquete `game`
de dw-engine. Los comandos, eventos y campos que una pantalla puede usar son el contrato de la interfaz de dw-engine
(`packages/content/packs/ui/contract.yaml`); su referencia es `apps/docs/es/modding/ui-api.md` de dw-engine.

Cada documento va en su propia carpeta, porque `menu.rml` y `menu.rcss` en una misma carpeta tendrían el mismo id.
El estilo va en los aspectos, no en el documento: un documento solo enlaza `../common/base.rcss` y su
`structure.rcss`.

`tools/art/make_card_table.py` dibuja los sprites del duelo de cartas de cada aspecto (`card_duel/art.png`) y escribe
sus líneas para `skin.yaml`; necesita Pillow y Chrome o Chromium.

`tools/art/make_card_market.py` dibuja las imágenes de la tienda de sobres (`card_market/art/`): los sobres sencillos,
los signos de las colecciones y las rarezas y las luces de la apertura. Un paquete de contenido puede traer sus sobres
como `duel/pack/<sobre>_front.png`, `_hero.png`, `_body.png` y `_strip.png`; `--tear <carpeta>` saca los dos últimos
de los otros.

## Ver un cambio en el juego

Un build de desarrollo de dw-engine monta la interfaz desde su submódulo, `packages/ui_classic/packs`. Para probar un
checkout de este repositorio, apunta el juego a él:

```sh
DWE_UI_PACKS=$PWD/packs <dw-engine>/packages/tooling/dev.sh run -- --ui-demo --content <contenido extraído>
```

`DWE_UI_PACKS` nombra una carpeta de paquetes de interfaz; su `ui_classic` reemplaza al incluido. Un build de
desarrollo recarga un `.rml`, `.rcss` o `.lua` en cuanto se guarda, y el log nombra el archivo y la línea de cada
error. Un juego empaquetado solo lee paquetes cocinados: cocina este con el `dwx` de dw-engine en `ui_classic.pak`
dentro de la carpeta `packs/` del juego.

Cuando un cambio está listo, sube el submódulo en dw-engine (`git -C packages/ui_classic checkout <commit>` y haz
commit del nuevo pin), para que el juego, sus paquetes y sus tests lo usen.

## Cada pantalla en cada aspecto

Una pantalla se ve igual en todos los aspectos salvo que cada aspecto le dé estilo, así que con el aspecto original o
el pixel mostraría un panel que no le corresponde. Una pantalla nueva lleva una hoja en cada aspecto:

1. En cada aspecto, `ui/skins/<aspecto>/<pantalla>/style.rcss`, listada en el `skin.yaml` de ese aspecto:
   `screens: {<pantalla>: {styles: [<pantalla>/style]}}`. Copia las medidas, colores y marcos de una pantalla
   parecida de ese aspecto.
2. Corre `python3 checks/skin_coverage.py` (menos de un segundo).

Los aspectos de `base_skins` (`checks/skin_coverage.yaml`, el moderno) no cuentan para los que los extienden: sus hojas
son la capa sobre la que se construye cada look. El pixel puede tomar una hoja de `ribbon`, que extiende, pero ningún
aspecto la toma del moderno. La lista `inherit` de ese archivo guarda los pocos pares donde el look genérico es el
correcto, cada uno con su razón; no es un lugar para deuda.

`packages/tooling/skin_sheet.py` de dw-engine muestra una pantalla en todos los aspectos lado a lado, desde un build
del juego.

## Iconos

El aspecto original muestra las imágenes pequeñas del disco del jugador. Los demás muestran nuestros propios dibujos, en
`ui/icons`: el script de una pantalla pone una imagen con `disc_art.set(image, source, rect)`
(`ui/common/disc_art.lua`), que la cambia por el dibujo que la sustituye cuando lo hay. Los dibujos tienen unos 128
píxeles reales por lado, contorno oscuro, tres o cuatro tonos y la luz desde arriba a la izquierda; revisa cada uno
nuevo al tamaño que tiene en la pantalla, no solo ampliado.

Un `<div class="icon">` vacío de una pantalla recibe su tamaño y su dibujo de cada aspecto.
`checks/tests/test_skin_icons.py` falla cuando un aspecto lo dibuja y otro no, y cuando dos órdenes de un combate versus se ven
iguales en un aspecto.

Un aspecto dice qué dibujos muestra cada pantalla con la opción de disposición `icons` de su `skin.yaml`: suaves (sin la
opción), pixel art (`pixel`) o las imágenes del disco (`original`). Los scripts nunca preguntan qué aspecto está puesto.
Una pantalla nueva que use `disc_art` necesita su línea en los aspectos `disc` (`original`), `ribbon` (`smooth`) y `pixel`,
y `pixel` hereda lo que diga `ribbon`.

`disc` es un aspecto oculto sin hojas: guarda las imágenes del disco y la disposición de las pantallas que comparten
`original`, `ribbon` y `pixel`. El jugador elige `ribbon` con el nombre Cinta; el aspecto con id `modern` es la base
sencilla y no se ofrece.

Los sprites del disco que nombra una hoja (`image(stat-hp)`) se cambian en cambio en el `skin.yaml` del aspecto: pon
los dibujos en una hoja de sprites con el nombre de la que sustituyen (`ow-need`). Sustituye entera a la del aspecto
base, así que repite lo que conserva; un sprite repetido en una hoja con otro nombre también vale, pero deja un aviso.

El aspecto pixel tiene su propio pixel art de cada icono, en `ui/skins/pixel/assets` (`icons`, `items`, `glyphs`,
`marks`, `pictures`): un píxel real por píxel dibujado, tres por cada píxel de la imagen del disco, sin bordes
semitransparentes. Esas imágenes son PNG indexados con un `<nombre>_meta.yaml` que lista dos paletas. Así siguen
indexadas al cocinar el pack, y con `palette: 0` en `skin.yaml` (o `?palette=0` en un script) el juego dibuja sus
píxeles nítidos a cualquier tamaño; una imagen sin paleta se suaviza. La segunda paleta es una copia de la primera.

## La comprobación del look de los aspectos

`python3 checks/skin_look.py` comprueba que las hojas de cada aspecto le den de verdad su look a cada elemento: para
cada elemento de cada pantalla y cada aspecto salvo los base, cada regla genérica que pone un color, un relleno, un
marco o una fuente tiene que estar sobrescrita por el aspecto con una regla igual o más específica. Un fallo nombra la
hoja, el selector, los aspectos y algunos elementos. `checks/skin_look.yaml` lista las reglas genéricas que están bien
en algunos aspectos (un icono, el mapa); las entradas con razón `baseline` son deuda vieja por reestilizar. `--all`
imprime también los hallazgos listados.

Un look puede quedarse en un solo aspecto de una familia: `ribbon` pone `look: ribbon` en el `layout` de su menú de
pausa, las páginas del compañero y el combate, y `pixel`, que lo extiende, pone `look: window`. Las reglas de
`ribbon` que empiezan por `.layout-look-ribbon` no llegan así a `pixel`; la comprobación también lee esas opciones.

Un aspecto recibe también las hojas del que extiende, así que una regla más fuerte en `ribbon` cambia `pixel`. La
comprobación lista las reglas que `pixel` hereda de nuevo y no reestiliza desde el merge base con `origin/main`
(`--since` nombra otra rama), y dice qué pantalla necesita una línea `look`. Un aspecto que empieza a extender a su
padre en la rama se compara con el commit que lo hace. Sin ese historial (un clon superficial) la comprobación falla.
Una regla heredada que está bien lleva su entrada en `checks/skin_look.yaml`, que se puede quitar cuando la regla ya
está en `main`.

## Comprobaciones

El CI (`.github/workflows/ci.yml`) corre en cada push y pull request:

- **Lua**: `luacheck packs` (`.luacheckrc`, los mismos globales que el de dw-engine) y `stylua --check packs`
  (`stylua.toml`). `checks/lua_tools.sh <carpeta>` instala las versiones fijadas.
- **Aspectos**: `checks/skin_coverage.py`, `checks/skin_look.py` y sus tests
  (`python3 -m unittest discover -s checks/tests`).
- **Pantallas**: `tests/` tiene los tests de cada pantalla: textos que tienen que caber en cada skin, tamaño e idioma,
  menús manejados con teclado, mando y puntero, la escala tipográfica. Son C++ (doctest) y usan los ayudantes de
  tests de dw-engine (allí, `packages/engine/ui_rmlui/tests` y `packages/engine/ui/tests`). dw-engine solo prueba su
  backend y que cada pantalla abra. `checks/screen_tests.sh` los corre sobre este checkout, junto con los tests del
  contrato de dw-engine. Cada noche corren también con el `main` de dw-engine, porque un texto o una regla que
  cambia allí puede romper una pantalla aquí.

El submódulo `engine` fija el dw-engine con el que se compilan. Clónalo con `git submodule update --init engine` (no
`--recursive`: dw-engine fija a su vez este repositorio). Para correrlos en local:

```sh
mkdir -p engine/build && rsync -a --delete tests/ engine/build/screen-tests/
git -C engine submodule update --init packages/extractor
cd engine && export PRESET=ci
packages/tooling/dev.sh configure -DDWE_SCREEN_TESTS="$PWD/build/screen-tests"
packages/tooling/dev.sh build --target dwe_ui_screen_tests dwe_ui_tests dwe_ui_rmlui_tests dwe_game_tests \
  dwe_ui_contract_tests
cd .. && checks/screen_tests.sh
```

Todo junto tarda mucho: `checks/screen_tests.sh engine 1/8` corre la primera de ocho partes, como cada máquina del
CI. Para un solo archivo, corre `engine/build/ci/packages/engine/ui_rmlui/dwe_ui_screen_tests
--source-file='*HudMinimap*'` en el contenedor (`dev.sh shell -c`), con `DWE_UI_PACKS` apuntando a una copia de
`packs/` dentro de `engine/build`.

Cuando dw-engine cambia el contrato de la interfaz, sube aquí el submódulo `engine` y allí el pin
`packages/ui_classic` de dw-engine.
