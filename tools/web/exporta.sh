#!/bin/bash
# Exporta el juego para el navegador y lo copia en la página:  tools/web/exporta.sh /ruta/a/tintaislena-web
# Necesita Godot 4.7.2 y la plantilla ligera en build/web_ligero.zip (ver tools/web/LEEME.md).
# Cada versión va en su carpeta (orbit-pop/juego/<huella>/) y la anterior se quita.
set -e
J=$(cd "$(dirname "$0")/../.." && pwd); W=$(cd "$1/orbit-pop" && pwd)
cd "$J"; mkdir -p build/web; godot --headless --export-release Web build/web/index.html > build/web/export.log 2>&1
python3 - "$W" "$J" <<'P'
import glob,hashlib,json,os,re,shutil,sys
W,J=sys.argv[1:];B=J+'/build/web/index.'
F={'op.js':'js','op.pck':'pck','op.wasm':'wasm','op.audio.worklet.js':'audio.worklet.js','op.audio.position.worklet.js':'audio.position.worklet.js'}
F={k:B+v for k,v in F.items()};F.update({os.path.basename(f):f for f in sorted(glob.glob(J+'/assets/music/*.ogg'))})
h=hashlib.sha256()
for k in sorted(F):h.update(k.encode()+open(F[k],'rb').read())
v=h.hexdigest()[:8];shutil.rmtree(W+'/juego',ignore_errors=True);os.makedirs(f'{W}/juego/{v}')
for k,f in F.items():shutil.copy(f,f'{W}/juego/{v}/{k}')
p=W+'/index.html';s=open(p,encoding='utf8').read()
# para jugar sin Internet: el juego, y lo que la página pide de la web
L=[f'/orbit-pop/juego/{v}/{k}' for k in F]+['/escena/orbita.js','/escena/orbita.png','/escena/op_logo.png','/escena/letras/reggae.woff2','/orbit-pop/icono-192.png','/orbit-pop/app.webmanifest']
L+=[f'/media/{k}.jpg' for k in re.findall(r"^ \['([\w-]+)','",s,re.M)]
for u in L:assert os.path.exists(os.path.dirname(W)+u),u
def pon(a,b):
    global s;s,n=re.subn(a,lambda m:b,s);assert n==1,a
pon(r"const V='\w+'",f"const V='{v}'")
pon(r'/\*TAM\*/.*?/\*TAM\*/','/*TAM*/'+json.dumps({k:os.path.getsize(F[k]) for k in('op.wasm','op.pck')})+'/*TAM*/')
pon(r'/\*LISTA\*/.*?/\*LISTA\*/','/*LISTA*/'+json.dumps(L)+'/*LISTA*/')
open(p,'w',encoding='utf8').write(s);print('versión',v)
P
ls -l "$W"/juego/*
