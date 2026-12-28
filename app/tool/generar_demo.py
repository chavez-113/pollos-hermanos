"""Genera assets/demo.json: datos inventados con la forma exacta de datosDashboard() (Codigo.gs).

Uso: python3 -I tool/generar_demo.py   (desde la carpeta app/)
Las fechas son relativas al momento de generarlo, para que la guerra en curso tenga tiempo restante.
"""
import json
import os
import random
import sys
import time

random.seed(7)
AHORA = int(time.time() * 1000)
H = 3600 * 1000
D = 24 * H
CLAN_TAG = '#2JCV9C9CC'
SALIDA = os.path.join(os.path.dirname(os.path.abspath(sys.argv[0])), '..', 'assets', 'demo.json')

# Niveles máximos por TH (subconjunto de MAXIMOS de Dashboard.html)
HEROES = {
    'Barbarian King': [0, 0, 0, 0, 0, 0, 10, 20, 30, 40, 50, 65, 75, 85, 90, 95, 100, 110],
    'Archer Queen': [0, 0, 0, 0, 0, 0, 0, 10, 30, 40, 50, 65, 75, 85, 90, 95, 100, 110],
    'Minion Prince': [0, 0, 0, 0, 0, 0, 0, 0, 10, 20, 30, 40, 50, 60, 70, 80, 90, 95],
    'Grand Warden': [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 20, 40, 50, 60, 65, 70, 75, 85],
    'Royal Champion': [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 25, 30, 40, 45, 50, 55],
    'Dragon Duke': [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 15, 20, 25],
}
EJERCITO = {
    'Barbarian': [1, 1, 2, 2, 3, 3, 4, 5, 6, 7, 8, 9, 9, 10, 11, 12, 12, 13],
    'Archer': [1, 1, 2, 2, 3, 3, 4, 5, 6, 7, 8, 9, 9, 10, 11, 12, 13, 14],
    'Giant': [1, 1, 1, 2, 2, 3, 4, 5, 6, 7, 8, 9, 10, 10, 11, 12, 13, 14],
    'Balloon': [0, 0, 0, 2, 2, 3, 4, 5, 6, 6, 7, 8, 9, 10, 10, 11, 12, 13],
    'Dragon': [0, 0, 0, 0, 0, 0, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13],
    'Hog Rider': [0, 0, 0, 0, 0, 0, 2, 4, 5, 6, 7, 9, 10, 11, 12, 13, 14, 15],
    'Electro Dragon': [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 3, 4, 5, 6, 7, 8, 9],
    'Root Rider': [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 2, 3, 3, 4],
    'Lightning Spell': [0, 0, 0, 0, 4, 4, 4, 5, 6, 7, 8, 9, 9, 9, 10, 11, 13, 13],
    'Rage Spell': [0, 0, 0, 0, 0, 0, 4, 5, 5, 5, 5, 6, 6, 6, 6, 6, 6, 7],
    'Freeze Spell': [0, 0, 0, 0, 0, 0, 0, 1, 2, 5, 6, 7, 7, 7, 7, 7, 7, 8],
    'Electro Owl': [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 10, 15, 15, 15],
    'Unicorn': [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 10, 10, 10, 15, 15],
    'Log Launcher': [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 4, 4, 5, 5, 6],
    'Wall Wrecker': [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 3, 4, 4, 5, 5, 6, 6],
}

NOMBRES = ['Pulga', 'Mamba', 'Tormenta', 'Toro Loco', 'Kraken', 'ElChino', 'Nube', 'Rayo', 'Chispa', 'Lobo',
           'Halcón', 'Cuervo', 'Tifón', 'Pantera', 'Gallo Fino', 'Coyote', 'Bruma', 'Trueno', 'Zorro Gris', 'Cobra',
           'Ámbar', 'Bisonte', 'Centella', 'Dinamo', 'Eclipse', 'Fénix', 'Granizo', 'Jaguar', 'Lince', 'Orca']
RIVALES = ['Los Vikingos del Norte', 'Clan Dragón Rojo', 'Guerreros Aztecas', 'La Legión', 'Titanes MX', 'Furia Andina',
           'Los Inmortales', 'Reyes del Sur', 'Tribu Salvaje', 'Escuadrón Alfa', 'Lobos Grises', 'Cóndores', 'Spartans HN',
           'Club Tormenta', 'Los Halcones', 'Imperio Latino', 'Bárbaros Unidos', 'Garra Negra', 'Neón', 'Atlas']
LIGAS_RANKED = ['Legend League', 'Titan League 26', 'Titan League 25', 'Champion League 24', 'Master League 22',
                'Crystal League 19', 'Gold League 15', 'Silver League 12']
LETRAS = '0289PYLQGRJCUV'


def tag():
    return '#' + ''.join(random.choice(LETRAS) for _ in range(8))


def nivel_al(maximos, th, minimo=0.6):
    tope = maximos[th - 1]
    return max(1, round(tope * random.uniform(minimo, 1))) if tope else 0


# ─── Miembros ───
ROLES = ['Líder'] + ['Colíder'] * 4 + ['Veterano'] * 10 + ['Miembro'] * 15
miembros = []
for i, nombre in enumerate(NOMBRES):
    th = max(9, min(17, 17 - i // 3 + random.choice([0, 0, 1, -1])))
    rol = ROLES[i]
    dias = random.choice([0, 0, 0, 1, 1, 2, 4, 5, 8, 12, None]) if i else 0
    con_actividad = dias is not None and random.random() > 0.15
    ultima = AHORA - (dias or 0) * D - random.randint(1, 20) * H if con_actividad else None
    primera = AHORA - random.randint(20, 200) * D
    if i in (27, 28):  # dos que entraron hace poco
        primera = AHORA - random.randint(2, 10) * D
    donadas = random.randint(0, 2500)
    ranked_i = min(len(LIGAS_RANKED) - 1, max(0, (17 - th) + random.randint(-1, 1)))
    miembros.append({
        'tag': tag(), 'nombre': nombre, 'rol': rol, 'th': th, 'nivel': 100 + th * 12 + random.randint(0, 40),
        'donadas': donadas, 'recibidas': random.randint(0, 2000),
        'estrellasGuerra': random.randint(150, 1800), 'juegos': random.randint(10000, 90000),
        'primeraVez': primera, 'ultimaActividad': ultima, 'dias': dias,
        'preferencia': random.choice(['Dentro'] * 5 + ['Fuera', '']),
        'aporteCapital': random.randint(0, 120000),
        'heroes': {h: nivel_al(m, th) for h, m in HEROES.items() if m[th - 1]},
        'ejercito': {e: nivel_al(m, th, 0.5) for e, m in EJERCITO.items() if m[th - 1]},
        'trofeos': random.randint(1800, 5600),
        'entrada': primera,
        'whatsapp': random.random() > 0.25,
        'pruebaDesde': AHORA - random.randint(5, 40) * D if rol == 'Colíder' and i in (3, 4) else None,
        'donadasAnterior': random.randint(0, 4000) if random.random() > 0.2 else None,
        'ranked': {'nombre': LIGAS_RANKED[ranked_i], 'id': 105000000 + (len(LIGAS_RANKED) - ranked_i) * 10,
                   'icono': ''} if random.random() > 0.15 else None,
    })
por_tag = {m['tag']: m for m in miembros}


# ─── Guerras ───
def jugadores_de(lista, ataques, estado, rival_ths, forzar_faltan=0):
    """Una fila por jugador, con ataques, detalle y defensa."""
    filas = []
    n = len(lista)
    for pos, m in enumerate(lista, 1):
        usados = ataques
        if estado == 'Preparación':
            usados = 0
        elif estado == 'En curso':
            usados = random.choice([0, 1, 2, 2]) if ataques == 2 else random.choice([0, 1, 1])
            if pos <= forzar_faltan:
                usados = min(usados, ataques - 1)
        else:
            usados = ataques if random.random() > 0.12 else random.randint(0, ataques - 1)
        detalle = []
        for _ in range(usados):
            p = max(1, min(n, pos + random.randint(-3, 3)))
            th_r = rival_ths[p - 1]
            dif = m['th'] - th_r
            e = max(0, min(3, random.choice([3, 3, 2, 2, 1]) + (1 if dif > 0 else -1 if dif < 0 else 0)))
            dest = 100 if e == 3 else round(random.uniform(45 + e * 15, 99), 0)
            detalle.append([p, th_r, e, dest])
        prep = estado == 'Preparación'
        veces = None if prep else random.choice([0, 1, 1, 2])
        filas.append({
            'tag': m['tag'], 'nombre': m['nombre'], 'th': m['th'], 'pos': pos,
            'usados': usados, 'disponibles': ataques,
            'estrellas': sum(a[2] for a in detalle),
            'destruccion': round(sum(a[3] for a in detalle) / len(detalle), 1) if detalle else None,
            'detalle': detalle,
            'vecesAtacado': veces,
            'estrellasRecibidas': None if prep else (random.randint(0, 3) if veces else 0),
            'destruccionRecibida': None if prep else (round(random.uniform(30, 100), 1) if veces else 0),
        })
    return filas


def alineacion(tamano):
    elegidos = sorted(random.sample(miembros, tamano), key=lambda m: -m['th'])
    return elegidos


def ths_rival(lista):
    return [max(9, min(17, m['th'] + random.choice([-1, 0, 0, 0, 1]))) for m in lista]


def mes(ms):
    return time.strftime('%Y-%m', time.localtime(ms / 1000))


def marcador_de(jug, ataques_por, tamano):
    estrellas = sum(j['estrellas'] for j in jug)
    dest = round(sum(j['destruccion'] or 0 for j in jug) / tamano * 0.9, 1)
    er = max(0, estrellas + random.randint(-12, 10))
    dr = round(min(100, max(20, dest + random.uniform(-8, 8))), 1)
    res = 'victoria' if (estrellas, dest) > (er, dr) else 'derrota' if (estrellas, dest) < (er, dr) else 'empate'
    return {'resultado': res, 'estrellas': estrellas, 'estrellasRival': er, 'destruccion': dest,
            'destruccionRival': dr, 'ataquesRival': random.randint(tamano, tamano * ataques_por)}


guerras = []  # todas (normales + liga), con marcador
# Normales terminadas: 12, una cada ~3 días hacia atrás
for k in range(12):
    tam = random.choice([15, 20, 25, 30])
    inicio = AHORA - (3 + k * 3) * D
    lista = alineacion(tam)
    rt = ths_rival(lista)
    jug = jugadores_de(lista, 2, 'Terminada', rt)
    guerras.append({'tipo': 'Normal', 'temporada': mes(inicio), 'rival': RIVALES[k], 'estado': 'Terminada',
                    'inicio': inicio, 'fin': inicio + D, 'jugadores': jug, '_marcador': marcador_de(jug, 2, tam)})

# Normal en curso: 30 vs 30, termina en ~5 h
inicio_actual = AHORA - 19 * H
lista_actual = sorted(miembros, key=lambda m: -m['th'])
rt_actual = ths_rival(lista_actual)
guerras.append({'tipo': 'Normal', 'temporada': mes(inicio_actual), 'rival': 'Los Vikingos del Norte',
                'estado': 'En curso', 'inicio': inicio_actual, 'fin': inicio_actual + D,
                'jugadores': jugadores_de(lista_actual, 2, 'En curso', rt_actual, forzar_faltan=6)})

# Liga: temporada actual (7 rondas, 4 terminadas, 1 en curso... la 6 en preparación) y la anterior (7 terminadas)
t_actual = time.strftime('%Y-%m-01', time.localtime(AHORA / 1000))
anio, m_ = map(int, t_actual[:7].split('-'))
t_anterior = f'{anio if m_ > 1 else anio - 1}-{(m_ - 1 or 12):02d}-01'
roster = sorted(random.sample(miembros, 20), key=lambda m: -m['th'])
rondas_actual = []  # (ronda, guerra)


def ronda_liga(temporada, r, estado, inicio, rival):
    lista = sorted(random.sample(roster, 15), key=lambda m: -m['th'])
    rt = ths_rival(lista)
    jug = jugadores_de(lista, 1, estado, rt)
    g = {'tipo': 'Liga', 'temporada': temporada, 'rival': rival, 'estado': estado, 'inicio': inicio,
         'fin': inicio + D, 'jugadores': jug, '_rt': rt}
    if estado == 'Terminada':
        g['_marcador'] = marcador_de(jug, 1, 15)
    return g


rivales_liga = RIVALES[12:19]
for r in range(7):
    g = ronda_liga(t_anterior, r, 'Terminada', AHORA - (40 - r) * D, rivales_liga[r])
    guerras.append(g)
estados_actual = ['Terminada'] * 4 + ['En curso', 'Preparación']
for r, est in enumerate(estados_actual):
    inicio = AHORA - (5 - r) * D + 2 * H if est != 'Preparación' else AHORA + 5 * H
    if est == 'En curso':
        inicio = AHORA - 20 * H
    g = ronda_liga(t_actual, r, est, inicio, rivales_liga[(r + 3) % 7])
    guerras.append(g)
    rondas_actual.append((r, g))

guerras.sort(key=lambda w: -w['inicio'])
for w in guerras:
    w['jugadores'].sort(key=lambda j: j['pos'])


def publica(w, con_marcador=False):
    x = {k: v for k, v in w.items() if not k.startswith('_')}
    if con_marcador:
        x['marcador'] = w.get('_marcador')
    return x


def suma(lista, f):
    return sum(f(x) for x in lista)


def tabla_liga(rondas):
    tabla = {}
    for w in rondas:
        for j in w['jugadores']:
            t = tabla.setdefault(j['tag'], {'tag': j['tag'], 'nombre': j['nombre'], 'th': j['th'], 'estrellas': 0,
                                            'destruccion': 0, 'ataques': 0, 'rondas': 0, 'perdidos': 0})
            t['th'] = max(t['th'], j['th'])
            if w['estado'] == 'Preparación':
                continue
            t['rondas'] += 1
            t['ataques'] += j['usados']
            t['estrellas'] += j['estrellas']
            t['destruccion'] += j['destruccion'] or 0
            if w['estado'] == 'Terminada' and j['usados'] < j['disponibles']:
                t['perdidos'] += 1
    return sorted(tabla.values(), key=lambda t: (-t['estrellas'], -t['destruccion']))


ligas = [w for w in guerras if w['tipo'] == 'Liga']
rondas_ult = sorted([w for w in ligas if w['temporada'] == t_actual], key=lambda w: w['inicio'])
liga = {
    'temporada': t_actual,
    'rondas': [{'rival': w['rival'], 'estado': w['estado'], 'usados': suma(w['jugadores'], lambda j: j['usados']),
                'total': len(w['jugadores']), 'estrellas': suma(w['jugadores'], lambda j: j['estrellas'])}
               for w in rondas_ult],
    'tabla': tabla_liga(rondas_ult),
}

# Estado de liga: nuestras rondas + tabla del grupo (8 clanes)
grupo = [{'tag': CLAN_TAG, 'nombre': 'Pollos Hermanos'}] + [{'tag': tag(), 'nombre': n} for n in rivales_liga]
tabla_grupo = []
for c in grupo:
    v = random.randint(1, 4)
    d = random.randint(0, 4 - min(v, 4))
    tabla_grupo.append({'tag': c['tag'], 'nombre': c['nombre'], 'insignia': '',
                        'estrellas': random.randint(80, 140) + v * 10, 'destruccion': round(random.uniform(400, 560), 1),
                        'victorias': v, 'derrotas': d, 'empates': 5 - v - d if 5 - v - d >= 0 else 0})
tabla_grupo.sort(key=lambda t: (-t['estrellas'], -t['destruccion']))
rondas_estado = []
for r, g in rondas_actual:
    mk = g.get('_marcador')
    est = g['estado']
    estrellas = suma(g['jugadores'], lambda j: j['estrellas'])
    rondas_estado.append({
        'ronda': r, 'rival': g['rival'], 'estado': est, 'resultado': mk['resultado'] if mk else '',
        'estrellas': estrellas, 'estrellasRival': mk['estrellasRival'] if mk else (0 if est == 'Preparación' else max(0, estrellas - 3)),
        'destruccion': mk['destruccion'] if mk else (0 if est == 'Preparación' else 61.3),
        'destruccionRival': mk['destruccionRival'] if mk else (0 if est == 'Preparación' else 58.9),
        'ataques': suma(g['jugadores'], lambda j: j['usados']), 'tamano': 15,
    })
liga_estado = {'temporada': t_actual, 'rondas': rondas_estado, 'tabla': tabla_grupo}

liga_detalle = {}
for r, g in rondas_actual:
    ataques = []
    for j in g['jugadores']:
        a = j['detalle'][0] if j['detalle'] else None
        ataques.append([j['tag'], j['nombre'], j['pos'], j['th'], a[0] if a else None, a[1] if a else None,
                        a[2] if a else None, a[3] if a else None])
    liga_detalle[str(r)] = {'temporada': t_actual, 'ataques': ataques}

temporadas_liga = []
for t in [t_actual, t_anterior]:
    rondas = sorted([w for w in ligas if w['temporada'] == t], key=lambda w: w['inicio'])
    temporadas_liga.append({'temporada': t, 'rondas': [publica(w, True) for w in rondas], 'tabla': tabla_liga(rondas)})

posiciones = {
    t_actual: {'posicion': tabla_grupo.index(next(x for x in tabla_grupo if x['tag'] == CLAN_TAG)) + 1, 'de': 8,
               'liga': 'Liga de Cristal I', 'victorias': 3, 'derrotas': 1, 'empates': 0},
    t_anterior: {'posicion': 2, 'de': 8, 'liga': 'Liga de Cristal II', 'victorias': 5, 'derrotas': 2, 'empates': 0},
}
ligas_historial = []
for t in [t_actual, t_anterior]:
    x = {'temporada': t, 'rondas': 0, 'estrellas': 0, 'usados': 0, 'disponibles': 0}
    x.update(posiciones[t])
    for w in ligas:
        if w['temporada'] != t or w['estado'] == 'Preparación':
            continue
        x['rondas'] += 1
        for j in w['jugadores']:
            x['estrellas'] += j['estrellas']
            x['usados'] += min(j['usados'], j['disponibles'])
            x['disponibles'] += j['disponibles']
    ligas_historial.append(x)

# Historial por jugador (40 más recientes)
historial = {}
for w in guerras:
    mk = w.get('_marcador') if w['estado'] == 'Terminada' else None
    resultado = mk['resultado'] if mk else ''
    for j in w['jugadores']:
        lista = historial.setdefault(j['tag'], [])
        if len(lista) >= 40:
            continue
        lista.append({
            'tipo': w['tipo'], 'temporada': w['temporada'], 'rival': w['rival'], 'estado': w['estado'],
            'inicio': w['inicio'], 'nombre': j['nombre'], 'th': j['th'], 'pos': j['pos'],
            'usados': j['usados'], 'disponibles': j['disponibles'], 'estrellas': j['estrellas'],
            'destruccion': j['destruccion'], 'vecesAtacado': j['vecesAtacado'],
            'estrellasRecibidas': j['estrellasRecibidas'], 'destruccionRecibida': j['destruccionRecibida'],
            'resultado': resultado,
            'justificados': max(0, j['disponibles'] - j['usados'])
            if w['tipo'] == 'Normal' and resultado == 'victoria' and j['usados'] > 0 else 0,
        })

estrellas_clan = {}
for w in guerras:
    if w['estado'] == 'Terminada':
        for j in w['jugadores']:
            estrellas_clan[j['tag']] = estrellas_clan.get(j['tag'], 0) + j['estrellas']

terminadas = [w for w in guerras if w['estado'] == 'Terminada']
resumen_guerras = [{
    'tipo': w['tipo'], 'rival': w['rival'], 'inicio': w['inicio'], 'jugadores': len(w['jugadores']),
    'usados': suma(w['jugadores'], lambda j: min(j['usados'], j['disponibles'])),
    'disponibles': suma(w['jugadores'], lambda j: j['disponibles']),
    'estrellas': suma(w['jugadores'], lambda j: j['estrellas']),
} for w in terminadas[:30]][::-1]
normales_term = [w for w in terminadas if w['tipo'] == 'Normal']

# Rivales de las guerras activas
activas = [w for w in guerras if w['estado'] != 'Terminada']
rivales = []
for w in activas:
    rt = rt_actual if w['tipo'] == 'Normal' else w['_rt']
    rivales.append({'rival': w['rival'], 'inicio': w['inicio'], 'nivel': random.randint(8, 22), 'insignia': '',
                    'miembros': [[p + 1, th, f'Rival {p + 1}'] for p, th in enumerate(rt)]})

# ─── Capital: 12 fines de semana, el más reciente en curso ───
capital = []
for k in range(12):
    inicio = AHORA - (1 + k * 7) * D
    en_curso = k == 0
    participantes = []
    for m in random.sample(miembros, random.randint(18, 26)):
        limite = 6 if random.random() > 0.3 else 5
        ataques = random.randint(0 if en_curso else 2, limite)
        participantes.append({'tag': m['tag'], 'nombre': m['nombre'], 'ataques': ataques, 'limite': limite,
                              'oro': ataques * random.randint(2200, 4200)})
    oro = suma(participantes, lambda p: p['oro'])
    capital.append({'inicio': inicio, 'fin': inicio + 3 * D, 'estado': 'En curso' if en_curso else 'Terminado',
                    'oro': oro, 'ataques': suma(participantes, lambda p: p['ataques']),
                    'distritos': random.randint(20, 45), 'raids': random.randint(3, 7),
                    'medallas': random.randint(900, 1600), 'participantes': participantes})

# ─── Novedades, movimientos, multicuentas, bases ───
m_ = miembros
novedades = [
    {'fecha': AHORA - 3 * H, 'tipo': 'heroe', 'tag': m_[1]['tag'], 'nombre': m_[1]['nombre'],
     'detalle': {'heroe': 'Archer Queen', 'nivel': m_[1]['heroes'].get('Archer Queen', 50), 'th': m_[1]['th']}},
    {'fecha': AHORA - 10 * H, 'tipo': 'th', 'tag': m_[12]['tag'], 'nombre': m_[12]['nombre'], 'detalle': {'th': m_[12]['th']}},
    {'fecha': AHORA - 20 * H, 'tipo': 'rol', 'tag': m_[9]['tag'], 'nombre': m_[9]['nombre'],
     'detalle': {'antes': 'Miembro', 'ahora': 'Veterano'}},
    {'fecha': AHORA - 30 * H, 'tipo': 'entro', 'tag': m_[28]['tag'], 'nombre': m_[28]['nombre'], 'detalle': {'th': m_[28]['th']}},
    {'fecha': AHORA - 40 * H, 'tipo': 'salio', 'tag': '#Q8GLRJ2PU', 'nombre': 'Granjero', 'detalle': {'th': 11}},
    {'fecha': AHORA - 50 * H, 'tipo': 'rol', 'tag': m_[22]['tag'], 'nombre': m_[22]['nombre'],
     'detalle': {'antes': 'Veterano', 'ahora': 'Miembro'}},
    {'fecha': AHORA - 60 * H, 'tipo': 'heroe', 'tag': m_[5]['tag'], 'nombre': m_[5]['nombre'],
     'detalle': {'heroe': 'Barbarian King', 'nivel': m_[5]['heroes'].get('Barbarian King', 60), 'th': m_[5]['th']}},
    {'fecha': AHORA - 6 * D, 'tipo': 'entro', 'tag': m_[27]['tag'], 'nombre': m_[27]['nombre'], 'detalle': {'th': m_[27]['th']}},
    {'fecha': AHORA - 9 * D, 'tipo': 'volvio', 'tag': m_[20]['tag'], 'nombre': m_[20]['nombre'], 'detalle': {'th': m_[20]['th']}},
]
movimientos = [
    {'fecha': AHORA - 30 * H, 'tipo': 'Entró', 'tag': m_[28]['tag'], 'nombre': m_[28]['nombre'], 'th': m_[28]['th']},
    {'fecha': AHORA - 40 * H, 'tipo': 'Se fue', 'tag': '#Q8GLRJ2PU', 'nombre': 'Granjero', 'th': 11},
    {'fecha': AHORA - 6 * D, 'tipo': 'Entró', 'tag': m_[27]['tag'], 'nombre': m_[27]['nombre'], 'th': m_[27]['th']},
    {'fecha': AHORA - 9 * D, 'tipo': 'Volvió', 'tag': m_[20]['tag'], 'nombre': m_[20]['nombre'], 'th': m_[20]['th']},
    {'fecha': AHORA - 15 * D, 'tipo': 'Se fue', 'tag': '#2PYQ8LGC0', 'nombre': 'Saltamontes', 'th': 10},
    {'fecha': AHORA - 22 * D, 'tipo': 'Se fue', 'tag': '#URC8V0JQ2', 'nombre': 'Pirata', 'th': 13},
    {'fecha': AHORA - 34 * D, 'tipo': 'Entró', 'tag': m_[24]['tag'], 'nombre': m_[24]['nombre'], 'th': m_[24]['th']},
]
degradados = {m_[22]['tag']: 1, m_[25]['tag']: 2}
multicuentas = [
    {'secundaria': {'tag': m_[29]['tag'], 'nombre': m_[29]['nombre']}, 'principal': {'tag': m_[0]['tag'], 'nombre': m_[0]['nombre']}},
    {'secundaria': {'tag': m_[26]['tag'], 'nombre': m_[26]['nombre']}, 'principal': {'tag': m_[6]['tag'], 'nombre': m_[6]['nombre']}},
    {'secundaria': {'tag': None, 'nombre': 'Pollito Viejo'}, 'principal': {'tag': m_[2]['tag'], 'nombre': m_[2]['nombre']}},
]
bases = []
for th in range(9, 18):
    for k, tipo in enumerate(['Guerra', 'Guerra', 'Clasificatorias', 'Farmeo'][: random.randint(2, 4)]):
        bases.append({'th': th, 'tipo': tipo, 'nombre': f'Base de {tipo.lower()} {k + 1}',
                      'link': f'https://link.clashofclans.com/en/?action=OpenLayout&id=TH{th}%3AWB%3ADEMO{th}{k}',
                      'notas': random.choice(['', 'Catapulta explosiva', 'Cazahéroes', 'Anti aire']) if th >= 11 else '',
                      'imagen': ''})

datos = {
    'clanTag': CLAN_TAG,
    'historial': historial,
    'estrellasClan': estrellas_clan,
    'clan': {'nombre': 'Pollos Hermanos', 'nivel': 18, 'insignia': '', 'miembros': len(miembros), 'victorias': 214,
             'racha': 3, 'ligaGuerra': 'Liga de Cristal I'},
    'actualizado': AHORA - 4 * 60 * 1000,
    'activas': [publica(w) for w in activas],
    'ultima': publica(terminadas[0]) if terminadas else None,
    'ultimaNormal': publica(normales_term[0]) if normales_term else None,
    'rosterLiga': {'temporada': t_actual,
                   'miembros': [{'tag': m['tag'], 'nombre': m['nombre'], 'th': m['th']} for m in roster]},
    'ligaEstado': liga_estado,
    'ligaDetalle': liga_detalle,
    'ligasHistorial': ligas_historial,
    'capital': capital,
    'resumenGuerras': resumen_guerras,
    'historialNormal': [publica(w, True) for w in normales_term[:30]],
    'temporadasLiga': temporadas_liga,
    'multicuentas': multicuentas,
    'movimientos': movimientos,
    'novedades': novedades,
    'degradados': degradados,
    'rivales': rivales,
    'bases': bases,
    'aportesDesde': AHORA - 120 * D,
    'liga': liga,
    'miembros': miembros,
}

with open(SALIDA, 'w', encoding='utf-8') as f:
    json.dump(datos, f, ensure_ascii=False, indent=1)
print(f'{os.path.normpath(SALIDA)}: {len(miembros)} miembros, {len(guerras)} guerras, {len(capital)} fines de semana')
