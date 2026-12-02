#!/usr/bin/env bash
# Uso: tools/cv/build.sh            -> versión pública (sin datos personales) en public/cv/
#      tools/cv/build.sh privado    -> con los datos de .env, en tools/cv/privado/ (ignorado por git)
set -euo pipefail
cd "$(dirname "$0")/../.."
nombre=Francisco-Barbero-cv-es
esc() { sed 's/%/\\%/g'; } # único carácter especial de LaTeX que esperamos en estos valores

if [[ "${1:-}" == privado ]]; then
  [[ -f tools/cv/.env ]] || { echo "Falta .env (copia tools/cv/.env.example a tools/cv/.env)" >&2; exit 1; }
  set -a; source tools/cv/.env; set +a
  : "${CV_TELEFONO:?} ${CV_EMAIL:?}"
  out=tools/cv/privado
  {
    printf '\\newcommand{\\cvcontacto}{ \\quad|\\quad %s \\quad|\\quad %s}\n' "$CV_TELEFONO" "$CV_EMAIL"
    printf '\\newcommand{\\cvextra}{%s}\n' "${CV_EXTRA:+\\item $(printf %s "$CV_EXTRA" | esc)}"
  } > tools/cv/datos.tex
else
  out=public/cv
  printf '\\newcommand{\\cvcontacto}{}\n\\newcommand{\\cvextra}{}\n' > tools/cv/datos.tex
fi
mkdir -p "$out"
tectonic -o "$out" tools/cv/cv-es.tex
mv "$out/cv-es.pdf" "$out/$nombre.pdf"
rm -f tools/cv/datos.tex
# Páginas en SVG (vectorial, nítido a cualquier zoom) para la vista previa de la web (sin el visor nativo, que parpadea al cargar)
[[ "$out" == public/cv ]] && for n in 1 2; do
  pdftocairo -svg -f $n -l $n "$out/$nombre.pdf" "$out/cv-es-$n.svg"
  # Minificado: menos decimales y sin espacios sobrantes (de 420 a 280 KB)
  perl -0pi -e 's/(\d+\.\d{2})\d+/$1/g; s/ fill-opacity="1"//g; s/rgb\(0%, 0%, 0%\)/#000/g; s/<\/g>\n<g fill="#000">\n//g; s/>\n</></g; s/\n//g; s/([MLCZ]) /$1/g; s/ ([MLCZ])/$1/g; s/ -/-/g' "$out/cv-es-$n.svg"
done
echo "→ $out/$nombre.pdf"
