/**
 * 🐔 Pollos Hermanos — Importar el historial desde otro dashboard
 *
 * Llena una hoja NUEVA con el historial que publica otro Apps Script de Pollos Hermanos
 * (su URL /exec?formato=json): guerras y ligas terminadas, capital, miembros, altas y bajas,
 * novedades, multicuentas, bases y el estado de la liga. Del lado de origen es UNA sola lectura;
 * no escribe nada allá.
 *
 * Pasos (en la hoja nueva):
 *   1. Propiedades de la secuencia de comandos: COC_API_KEY (tu key) y IMPORTAR_DESDE (la URL /exec de origen).
 *      Si la URL tarda demasiado, descarga el JSON (<URL>?formato=json), súbelo a tu Drive y pon su ID
 *      en IMPORTAR_ARCHIVO_ID en lugar de IMPORTAR_DESDE.
 *   2. Ejecuta probarConexion.
 *   3. Ejecuta importarDesdeDashboard (una sola vez).
 *   4. Ejecuta configurar (activadores y primera actualización desde la API).
 *
 * Lo que no se puede recuperar: el detalle ataque por ataque de las guerras normales más viejas que las
 * últimas 30 (queda el resumen por jugador), las novedades más viejas que las últimas 80 y los datos de
 * quienes ya no están en el clan (solo nombre, TH y fechas de las altas y bajas).
 */

function importarDesdeDashboard() {
  const props = PropertiesService.getScriptProperties();
  if (props.getProperty('IMPORTADO')) {
    throw new Error('Esta hoja ya se importó el ' + props.getProperty('IMPORTADO') +
      '. Importar otra vez pisaría los datos nuevos con los viejos.');
  }
  if (leerDatos_(hoja_(HOJAS.GUERRAS, COLS_GUERRAS), 1).length) {
    throw new Error('La hoja Guerras ya tiene datos: la importación es solo para una hoja nueva.');
  }

  const d = leerOrigen_();
  if (!d || !Array.isArray(d.miembros) || d.clanTag !== CLAN_TAG) {
    throw new Error('El origen no es un dashboard de ' + CLAN_TAG + ' (¿la URL termina en /exec?).');
  }
  const claves = clavesDesdeApi_();
  const ahora = new Date();

  const guerras = guerrasTerminadas_(d);
  guardarPorClave_(HOJAS.GUERRAS, COLS_GUERRAS, guerras.flatMap(w => filasGuerra_(w, claves, ahora)));
  // Solo las que tenían resultado en el origen (las primeras guerras registradas no tienen marcador)
  const conResultado = guerras.filter(w => w.marcador || w.resultado);
  if (conResultado.length) {
    guardarPorClave_(HOJAS.RESULTADOS, COLS_RESULTADOS, conResultado.map(w => filaResultadoImportada_(w, claves)));
  }
  importarMiembros_(d);
  importarCapital_(d, ahora);
  importarListas_(d);

  const guardar = {
    CLAN_INFO: JSON.stringify(d.clan || {}),
    LIGAS_HISTORIAL: JSON.stringify(Object.fromEntries((d.ligasHistorial || []).filter(t => t.posicion)
      .map(t => [t.temporada, { posicion: t.posicion, de: t.de, liga: t.liga || '', victorias: t.victorias,
        derrotas: t.derrotas, empates: t.empates }]))),
    // Las altas y bajas ya vienen completas: que no se vuelvan a deducir
    MOVIMIENTOS_INICIALIZADO: String(Date.now()),
    IMPORTADO: Utilities.formatDate(ahora, SpreadsheetApp.getActiveSpreadsheet().getSpreadsheetTimeZone(), 'dd/MM/yyyy HH:mm'),
  };
  if (d.aportesDesde) guardar.APORTES_DESDE = String(d.aportesDesde);
  if (d.ligaEstado) guardar.LIGA_ESTADO = JSON.stringify(d.ligaEstado);
  if (d.rosterLiga) guardar.ROSTER_LIGA = JSON.stringify(d.rosterLiga);
  Object.keys(d.ligaDetalle || {}).forEach(n => { guardar['LIGA_DETALLE_' + n] = JSON.stringify(d.ligaDetalle[n]); });
  props.setProperties(guardar);
  actualizarResumen_();

  Logger.log(`✅ Importado: ${guerras.length} guerras, ${d.miembros.length} miembros, ${(d.capital || []).length} fines de ` +
    `semana de capital, ${(d.movimientos || []).length} altas y bajas. Ahora ejecuta configurar.`);
}

/** El JSON de origen: por URL (IMPORTAR_DESDE) o desde un archivo de Drive (IMPORTAR_ARCHIVO_ID). */
function leerOrigen_() {
  const props = PropertiesService.getScriptProperties();
  const archivo = props.getProperty('IMPORTAR_ARCHIVO_ID');
  if (archivo) return JSON.parse(DriveApp.getFileById(archivo.trim()).getBlob().getDataAsString('UTF-8'));
  const url = (props.getProperty('IMPORTAR_DESDE') || '').trim();
  if (!/^https:\/\/script\.google\.com\/.+\/exec$/.test(url)) {
    throw new Error('Pon en IMPORTAR_DESDE la URL /exec de origen (https://script.google.com/macros/s/.../exec).');
  }
  const res = UrlFetchApp.fetch(url + '?formato=json', { muteHttpExceptions: true, followRedirects: true });
  if (res.getResponseCode() !== 200) throw new Error('El origen respondió ' + res.getResponseCode());
  return JSON.parse(res.getContentText());
}

/**
 * Claves reales (las que usa actualizarGuerras) de las guerras que la API todavía entrega: la última guerra normal
 * si ya terminó y las rondas de la liga actual. Así, cuando configurar las vuelva a guardar, no quedan duplicadas.
 */
function clavesDesdeApi_() {
  const claves = new Map();
  let grupo = null;
  try {
    grupo = api_('/clans/' + enc_(CLAN_TAG) + '/currentwar/leaguegroup');
  } catch (e) {
    console.warn('Liga no disponible: ' + e.message);
  }
  const clanesLiga = new Set(grupo && grupo.clans ? grupo.clans.map(c => c.tag) : []);
  const actual = api_('/clans/' + enc_(CLAN_TAG) + '/currentwar');
  if (actual && actual.state === 'warEnded' && !clanesLiga.has(actual.opponent.tag)) {
    const { rival } = lados_(actual);
    claves.set(`Normal|${rival.name}|${parseFecha_(actual.startTime).getTime()}`,
      'N|' + actual.preparationStartTime + '|' + rival.tag);
  }
  if (grupo && grupo.rounds) {
    const tags = grupo.rounds.flatMap(r => r.warTags).filter(t => t && t !== '#0');
    apiVarios_(tags.map(t => '/clanwarleagues/wars/' + enc_(t))).forEach((g, i) => {
      if (!g || (g.clan.tag !== CLAN_TAG && g.opponent.tag !== CLAN_TAG)) return;
      claves.set(`Liga|${lados_(g).rival.name}|${parseFecha_(g.startTime).getTime()}`, tags[i]);
    });
  }
  return claves;
}

/**
 * Todas las guerras terminadas que se pueden reconstruir: las completas (historialNormal, temporadasLiga) y,
 * para las más viejas, las que salen del historial de cada jugador (sin el detalle de cada ataque).
 */
function guerrasTerminadas_(d) {
  const porClave = new Map();
  const clave = w => `${w.tipo}|${w.rival}|${w.inicio}`;
  const agregar = w => { if (w && w.estado === 'Terminada' && !porClave.has(clave(w))) porClave.set(clave(w), w); };
  (d.historialNormal || []).forEach(agregar);
  (d.temporadasLiga || []).forEach(t => t.rondas.forEach(agregar));
  [d.ultima, d.ultimaNormal].forEach(agregar);

  const parciales = new Map();
  Object.keys(d.historial || {}).forEach(tag => d.historial[tag].forEach(x => {
    if (x.estado !== 'Terminada' || porClave.has(clave(x))) return;
    if (!parciales.has(clave(x))) {
      parciales.set(clave(x), {
        tipo: x.tipo, temporada: x.temporada, rival: x.rival, estado: x.estado, inicio: x.inicio,
        // El historial no trae la hora de fin: el día de batalla dura 24 h
        fin: x.inicio + 864e5, jugadores: [], resultado: x.resultado,
      });
    }
    parciales.get(clave(x)).jugadores.push(Object.assign({ tag, detalle: [] }, x));
  }));
  parciales.forEach((w, k) => porClave.set(k, w));
  return [...porClave.values()].sort((a, b) => a.inicio - b.inicio);
}

const claveImportada_ = (w, claves) =>
  claves.get(`${w.tipo}|${w.rival}|${w.inicio}`) || `IMP|${w.tipo}|${w.inicio}|${w.rival}`;
const vacio_ = v => (v === null || v === undefined ? '' : v);

/** Filas de la hoja Guerras (COLS_GUERRAS), una por jugador, igual que filasDeGuerra_. */
function filasGuerra_(w, claves, ahora) {
  const clave = claveImportada_(w, claves);
  return w.jugadores.map(j => [
    clave + '|' + j.tag, w.tipo, "'" + w.temporada, new Date(w.inicio), w.fin ? new Date(w.fin) : '', w.rival, w.estado,
    j.tag, j.nombre, j.th, j.pos, j.usados, j.disponibles, Math.max(0, j.disponibles - j.usados), j.estrellas,
    vacio_(j.destruccion), ahora, JSON.stringify(j.detalle || []),
    vacio_(j.vecesAtacado), vacio_(j.estrellasRecibidas), vacio_(j.destruccionRecibida),
  ]);
}

/** Fila de la hoja Resultados (COLS_RESULTADOS), igual que filaResultado_. */
function filaResultadoImportada_(w, claves) {
  const m = w.marcador || {};
  const resultado = m.resultado || w.resultado || '';
  return [
    claveImportada_(w, claves), w.tipo, "'" + w.temporada, new Date(w.inicio), w.fin ? new Date(w.fin) : '', w.rival,
    w.estado, resultado ? resultado.charAt(0).toUpperCase() + resultado.slice(1) : '',
    m.resultado ? m.estrellas : w.jugadores.reduce((s, j) => s + j.estrellas, 0),
    vacio_(m.estrellasRival), vacio_(m.destruccion), vacio_(m.destruccionRival),
    w.jugadores.reduce((s, j) => s + j.usados, 0), vacio_(m.ataquesRival), w.jugadores.length,
  ];
}

/**
 * Hoja Miembros: los del clan con todo lo que trae el origen (actividad, WhatsApp, prueba de colíder, aportes...),
 * más los que se fueron (de las altas y bajas) para que, si vuelven, cuente como "Volvió".
 * La firma de actividad y el aporte total a la capital se toman de la API ahora: son la base para detectar cambios.
 */
function importarMiembros_(d) {
  const C = indices_(COLS_MIEMBROS);
  const fecha = ms => (ms ? new Date(ms) : '');
  const clan = api_('/clans/' + enc_(CLAN_TAG));
  const lista = clan.memberList || [];
  const jugadores = apiVarios_(lista.map(m => '/players/' + enc_(m.tag)));
  const api = new Map(lista.map((m, i) => [m.tag, { m, p: jugadores[i] }]));

  const filas = d.miembros.map(x => {
    const f = Array(COLS_MIEMBROS.length).fill('');
    const { m, p } = api.get(x.tag) || {};
    f[C['Tag']] = x.tag; f[C['Nombre']] = x.nombre; f[C['Rol']] = x.rol; f[C['Estado']] = 'En el clan';
    f[C['TH']] = x.th; f[C['Nivel']] = x.nivel; f[C['Trofeos']] = x.trofeos; f[C['Donadas']] = x.donadas;
    f[C['Recibidas']] = x.recibidas; f[C['Estrellas de guerra']] = vacio_(x.estrellasGuerra);
    f[C['Puntos Juegos del Clan (histórico)']] = vacio_(x.juegos);
    f[C['Primera vez visto']] = fecha(x.primeraVez); f[C['Última actividad detectada']] = fecha(x.ultimaActividad);
    f[C['Días sin actividad']] = vacio_(x.dias); f[C['Preferencia de guerra']] = x.preferencia || '';
    f[C['Aporte capital en el clan']] = x.aporteCapital || 0;
    f[C['Héroes']] = JSON.stringify(x.heroes || {}); f[C['Ejército']] = JSON.stringify(x.ejercito || {});
    if (x.ranked) {
      f[C['Liga ranked']] = x.ranked.nombre; f[C['Liga ranked ID']] = x.ranked.id; f[C['Liga ranked ícono']] = x.ranked.icono;
    }
    f[C['En grupo WhatsApp']] = !!x.whatsapp; f[C['Inicio prueba colíder']] = fecha(x.pruebaDesde);
    f[C['Donadas temporada anterior']] = vacio_(x.donadasAnterior);
    if (m && p) {
      // Misma firma que actualizarMiembros: si cambia en la próxima consulta, el jugador estuvo activo
      f[C['Firma']] = [m.expLevel, m.trophies, m.builderBaseTrophies, m.donations, m.donationsReceived,
        p.attackWins, p.warStars, logro_(p, 'Games Champion'), p.clanCapitalContributions].join('|');
      f[C['Victorias multijugador']] = p.attackWins;
      f[C['Aporte capital (total del juego)']] = p.clanCapitalContributions;
    }
    return f;
  });

  const enClan = new Set(d.miembros.map(x => x.tag));
  const fuera = new Map();
  (d.movimientos || []).slice().sort((a, b) => a.fecha - b.fecha).forEach(x => {
    if (enClan.has(x.tag)) return;
    const f = fuera.get(x.tag) || Array(COLS_MIEMBROS.length).fill('');
    f[C['Tag']] = x.tag; f[C['Nombre']] = x.nombre; f[C['Estado']] = 'Fuera del clan';
    if (x.th) f[C['TH']] = x.th;
    if (!f[C['Primera vez visto']]) f[C['Primera vez visto']] = fecha(x.fecha);
    if (x.tipo === 'Se fue') f[C['Fecha de salida']] = fecha(x.fecha);
    f[C['En grupo WhatsApp']] = false;
    fuera.set(x.tag, f);
  });
  guardarPorClave_(HOJAS.MIEMBROS, COLS_MIEMBROS, [...filas, ...fuera.values()]);
}

/** Hoja Capital (clave = inicio como lo entrega la API + tag) y su resumen CAPITAL_RESUMEN. */
function importarCapital_(d, ahora) {
  const inicioApi = ms => Utilities.formatDate(new Date(ms), 'UTC', "yyyyMMdd'T'HHmmss'.000Z'");
  const fines = d.capital || [];
  const filas = fines.flatMap(f => f.participantes.map(x => [
    inicioApi(f.inicio) + '|' + x.tag, new Date(f.inicio), new Date(f.fin), f.estado, x.tag, x.nombre,
    x.ataques, x.limite, x.oro, ahora,
  ]));
  if (filas.length) guardarPorClave_(HOJAS.CAPITAL, COLS_CAPITAL, filas);
  PropertiesService.getScriptProperties().setProperty('CAPITAL_RESUMEN', JSON.stringify(fines.map(f => ({
    inicio: f.inicio, fin: f.fin, estado: f.estado, oro: f.oro || 0, ataques: f.ataques || 0,
    distritos: f.distritos || 0, raids: f.raids || 0, medallas: f.medallas || 0,
  }))));
}

/** Altas y bajas, novedades, multicuentas y bases: se escriben solo si la hoja está vacía. */
function importarListas_(d) {
  const fecha = ms => (ms ? new Date(ms) : '');
  const llenar = (nombre, cols, filas) => {
    const hoja = hoja_(nombre, cols);
    if (!filas.length || hoja.getLastRow() > 1) return;
    hoja.getRange(2, 1, filas.length, cols.length).setValues(filas);
  };

  llenar(HOJAS.MOVIMIENTOS, COLS_MOVIMIENTOS, (d.movimientos || []).slice().reverse()
    .map(x => [fecha(x.fecha), x.tipo, x.tag, x.nombre, vacio_(x.th)]));

  // Novedades de la más vieja a la más nueva. Los degradados (Veterano → Miembro) se cuentan desde esta hoja:
  // si el origen tiene más de los que caben en sus últimas 80 novedades, se agregan con fecha del inicio del registro.
  const novedades = (d.novedades || []).slice().reverse();
  const inicio = Math.min(...d.miembros.map(x => x.primeraVez || Infinity), ...novedades.map(x => x.fecha || Infinity));
  const degradado = x => x.tipo === 'rol' && x.detalle && x.detalle.antes === 'Veterano' && x.detalle.ahora === 'Miembro';
  const extra = Object.keys(d.degradados || {}).flatMap(tag => {
    const faltan = d.degradados[tag] - novedades.filter(x => x.tag === tag && degradado(x)).length;
    const nombre = ((d.miembros.find(x => x.tag === tag) || {}).nombre) || '';
    return Array.from({ length: Math.max(0, faltan) }, () =>
      [new Date(inicio), 'rol', tag, nombre, JSON.stringify({ antes: 'Veterano', ahora: 'Miembro', importado: true })]);
  });
  llenar(HOJAS.NOVEDADES, COLS_NOVEDADES, [...extra,
    ...novedades.map(x => [fecha(x.fecha), x.tipo, x.tag, x.nombre, JSON.stringify(x.detalle || {})])]);

  llenar(HOJAS.MULTICUENTAS, COLS_MULTICUENTAS, (d.multicuentas || [])
    .map(x => [x.secundaria.tag || x.secundaria.nombre, x.principal.tag || x.principal.nombre]));
  llenar(HOJAS.BASES, COLS_BASES, (d.bases || [])
    .map(b => [b.th, b.tipo, b.nombre, b.link, b.notas || '', b.imagen || '']));
}
