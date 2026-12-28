"""Copia phosphor_flutter 2.1.0 a third_party/ y lo adapta a Flutter 3.50.

En Flutter 3.50 `IconData` lleva @RecordUse y ya no se puede heredar, así que `PhosphorIconData extends IconData`
no compila. El parche deja cada ícono como un `IconData` constante con la misma fuente y código.
Los íconos duotone quedan con su capa principal (sin la capa translúcida de fondo).

Uso (desde app/): python3 -I tool/parchear_phosphor.py
Se usa con `dependency_overrides: phosphor_flutter: path: third_party/phosphor_flutter` en pubspec.yaml.
Cuando salga una versión de phosphor_flutter compatible, se borra third_party/ y el override.
"""
import os
import re
import shutil
import sys

APP = os.path.join(os.path.dirname(os.path.abspath(sys.argv[0])), '..')
ORIGEN = os.path.expanduser('~/.pub-cache/hosted/pub.dev/phosphor_flutter-2.1.0')
DESTINO = os.path.join(APP, 'third_party', 'phosphor_flutter')
ICONO = "IconData({cp}, fontFamily: 'Phosphor{estilo}', fontPackage: 'phosphor_flutter', matchTextDirection: true)"

if os.path.exists(DESTINO):
    shutil.rmtree(DESTINO)
shutil.copytree(ORIGEN, DESTINO, ignore=shutil.ignore_patterns('example', 'test', '.dart_tool', 'doc'))
src = os.path.join(DESTINO, 'lib', 'src')

with open(os.path.join(src, 'phosphor_icon_data.dart'), 'w') as f:
    f.write("import 'package:flutter/widgets.dart';\n\n"
            "/// Parche para Flutter 3.50: los íconos son IconData constantes (ver tool/parchear_phosphor.py).\n"
            "typedef PhosphorIconData = IconData;\n")

with open(os.path.join(src, 'phosphor_icon.dart'), 'w') as f:
    f.write("import 'package:flutter/widgets.dart';\n\n"
            "/// Igual que Icon (parche para Flutter 3.50: sin la capa secundaria de los duotone).\n"
            "class PhosphorIcon extends StatelessWidget {\n"
            "  const PhosphorIcon(this.icon, {super.key, this.size, this.color, this.semanticLabel});\n"
            "  final IconData? icon;\n  final double? size;\n  final Color? color;\n  final String? semanticLabel;\n\n"
            "  @override\n  Widget build(BuildContext context) =>\n"
            "      Icon(icon, size: size, color: color, semanticLabel: semanticLabel);\n}\n")

plano = re.compile(r"Phosphor(?:Flat)?IconData\((0x[0-9a-fA-F]+), '(\w+)'\)")
duo = re.compile(r"PhosphorDuotoneIconData\(\s*(0x[0-9a-fA-F]+),\s*PhosphorIconData\(0x[0-9a-fA-F]+, 'Duotone'\),?\s*\)")
for nombre in os.listdir(src):
    if not nombre.startswith('phosphor_icons_') or nombre == 'phosphor_icons_base.dart':
        continue
    ruta = os.path.join(src, nombre)
    texto = open(ruta, encoding='utf-8').read()
    texto = duo.sub(lambda m: ICONO.format(cp=m[1], estilo='Duotone'), texto)
    texto = plano.sub(lambda m: ICONO.format(cp=m[1], estilo=m[2]), texto)
    assert 'IconData(' in texto and 'PhosphorFlatIconData' not in texto and 'PhosphorDuotoneIconData' not in texto, nombre
    open(ruta, 'w', encoding='utf-8').write(texto)
pub = os.path.join(DESTINO, 'pubspec.yaml')
texto = re.sub(r"sdk: ['\"]?>=[^\n]*", "sdk: '>=3.0.0 <4.0.0'", open(pub).read(), count=1)
open(pub, 'w').write(texto)
print('Listo:', os.path.normpath(DESTINO))
