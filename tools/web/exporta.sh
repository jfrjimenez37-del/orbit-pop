#!/bin/bash
# Exporta el juego para el navegador y lo copia en la página:  tools/web/exporta.sh /ruta/a/tintaislena-web
# Necesita Godot 4.7.2 y la plantilla ligera en build/web_ligero.zip (ver tools/web/LEEME.md).
set -e
J=$(cd "$(dirname "$0")/../.." && pwd); W=$1/orbit-pop
cd "$J"; mkdir -p build/web; godot --headless --export-release Web build/web/index.html > build/web/export.log 2>&1
cp build/web/index.js "$W/juego/op.js"; cp build/web/index.pck "$W/juego/op.pck"; cp build/web/index.wasm "$W/juego/op.wasm"
cp build/web/index.audio.worklet.js "$W/juego/op.audio.worklet.js"; cp build/web/index.audio.position.worklet.js "$W/juego/op.audio.position.worklet.js"
cp assets/music/*.ogg "$W/juego/"
python3 - "$W" <<'P'
import os,re,sys
W=sys.argv[1];p=W+'/index.html';s=open(p,encoding='utf8').read()
t='{"op.wasm":%d,"op.pck":%d}'%tuple(os.path.getsize(W+'/juego/'+f) for f in('op.wasm','op.pck'))
s=re.sub(r'/\*TAM\*/.*?/\*TAM\*/',lambda m:'/*TAM*/'+t+'/*TAM*/',s);open(p,'w',encoding='utf8').write(s)
P
ls -l "$W/juego"
