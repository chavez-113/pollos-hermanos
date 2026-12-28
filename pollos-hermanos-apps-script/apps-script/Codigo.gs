/**
 * 🐔 Pollos Hermanos — Registro del clan de Clash of Clans
 *
 * Script de Google Apps Script que vive dentro de la hoja de cálculo.
 * Consulta la API oficial de Clash of Clans (a través del proxy de RoyaleAPI,
 * que tiene IP fija) y guarda en la hoja los ataques de guerra, de liga y la
 * actividad de cada miembro. Además envía avisos de quién falta por atacar y
 * publica un dashboard para el celular (archivo Dashboard.html).
 *
 * Funciones para ejecutar a mano desde el editor:
 *   probarConexion      → verifica que la API key funcione
 *   configurar          → crea las hojas, los activadores automáticos y hace la primera carga
 *   probarAviso         → envía un mensaje de prueba por correo (y Telegram, si está configurado)
 *   buscarChatsTelegram → muestra el TELEGRAM_CHAT_ID de los chats donde está el bot
 */

const CLAN_TAG = '#2JCV9C9CC';
const API_BASE = 'https://cocproxy.royaleapi.dev/v1';

// Cuántas horas antes del final de cada guerra se avisa quién falta por atacar
const AVISO_HORAS = [6, 2];

const HOJAS = {
  RESUMEN: 'Resumen', LIGA: 'Liga', GUERRAS: 'Guerras', MIEMBROS: 'Miembros', CAPITAL: 'Capital', BASES: 'Bases',
  RESULTADOS: 'Resultados', MULTICUENTAS: 'Multicuentas', NOVEDADES: 'Novedades', MOVIMIENTOS: 'Altas y bajas',
};

// Hoja que llenan los líderes a mano: qué cuentas son de la misma persona (por nombre o por tag)
const COLS_MULTICUENTAS = ['Cuenta secundaria', 'Cuenta principal'];

// Lo que va pasando en el clan (subidas de TH, héroes, entradas, salidas, guerras). "Detalle" es JSON.
const COLS_NOVEDADES = ['Fecha', 'Tipo', 'Tag', 'Nombre', 'Detalle'];
const MAX_NOVEDADES = 500;

const COLS_CAPITAL = ['Clave', 'Inicio', 'Fin', 'Estado', 'Tag', 'Nombre', 'Ataques', 'Ataques disponibles',
  'Oro saqueado', 'Actualizado'];

// Hoja que llenan los líderes a mano: bases recomendadas con su link del juego
// (Editor de diseños → compartir → copiar enlace). El dashboard las muestra por TH con un botón para abrirlas.
// Tipo: "Guerra", "Clasificatorias" o "Farmeo". Imagen (opcional): link a una foto de la base.
const COLS_BASES = ['TH', 'Tipo', 'Nombre', 'Link', 'Notas', 'Imagen'];

// Bases para cargar de una vez con agregarBasesSugeridas(): [TH, tipo, nombre, link, notas]
// En las notas va la defensa artesanal contra la que está pensada la base, si corresponde.
const BASE_LINK = 'https://link.clashofclans.com/en/?action=OpenLayout&id=';
const CATAPULTA = 'Catapulta explosiva', CAZAHEROES = 'Cazahéroes', VELA = 'Vela incandescente';
const BASES_SUGERIDAS = [
  [6, 'Guerra', 'Base de guerra 1', BASE_LINK + 'TH6%3AWB%3AAAAABQAAAAKv0a0ab5h54OIB-3eUwk_a', ''],
  [6, 'Guerra', 'Base de guerra 2', BASE_LINK + 'TH6%3AWB%3AAAAABQAAAAKv0bqNDX3M09zqcGV9yCas', ''],
  [6, 'Guerra', 'Base de guerra 3', BASE_LINK + 'TH6%3AWB%3AAAAABQAAAAKtpRm7RX9U39jDwC-fWkx7', ''],
  [7, 'Guerra', 'Base de guerra 1', BASE_LINK + 'TH7%3AWB%3AAAAAAQAAAALLbABo2pCqPH084I0Yt30x', ''],
  [7, 'Guerra', 'Base de guerra 2', BASE_LINK + 'TH7%3AWB%3AAAAAKwAAAAJZkz3DpN9ItQXocgoBwYdK', ''],
  [7, 'Guerra', 'Base de guerra 3', BASE_LINK + 'TH7%3AWB%3AAAAAKwAAAAJZk07gzqX1FNxG_o_Lft31', ''],
  [8, 'Guerra', 'Base de guerra 1', BASE_LINK + 'TH8%3AWB%3AAAAALwAAAAJJfHZFCxg53CBEW9FA6o9H', ''],
  [8, 'Guerra', 'Base de guerra 2', BASE_LINK + 'TH8%3AWB%3AAAAALwAAAAJJfH1FnzvqiBBUrt_02X3W', ''],
  [8, 'Guerra', 'Base de guerra 3', BASE_LINK + 'TH8%3AWB%3AAAAALwAAAAJJfIGwmguykVwdyWx4PlAL', ''],
  [9, 'Guerra', 'Base de guerra 1', BASE_LINK + 'TH9%3AHV%3AAAAALQAAAAJZlZZEAqgdZkfPPFVKPYIf', ''],
  [9, 'Guerra', 'Base de guerra 2', BASE_LINK + 'TH9%3AWB%3AAAAALQAAAAJZlaCS7fPOX7cMQ-6NUUGF', ''],
  [9, 'Guerra', 'Base de guerra 3', BASE_LINK + 'TH9%3AWB%3AAAAALQAAAAJZtUikqXuLPQ-xUBk1tHfY', ''],
  [10, 'Guerra', 'Base de guerra 1', BASE_LINK + 'TH10%3AWB%3AAAAAHQAAAAJsLMjHIXnkQr6WYp25AjZq', ''],
  [10, 'Guerra', 'Base de guerra 2', BASE_LINK + 'TH10%3AWB%3AAAAAHQAAAAJsLM76iPrWfYj92lAjMyi5', ''],
  [10, 'Guerra', 'Base de guerra 3', BASE_LINK + 'TH10%3AWB%3AAAAAHQAAAAJsLNYNSFiRiN6IOxHgZO72', ''],
  [11, 'Guerra', 'Base de guerra 1', BASE_LINK + 'TH11%3AWB%3AAAAARwAAAAJMX84dHrsgOZGidfgvbZsw', CATAPULTA],
  [11, 'Guerra', 'Base de guerra 2', BASE_LINK + 'TH11%3AWB%3AAAAARwAAAAJMX8r0UfwqpBk_m_pKtU6E', CAZAHEROES],
  [11, 'Guerra', 'Base de guerra 3', BASE_LINK + 'TH11%3AWB%3AAAAAWgAAAAHx_Jc-vS_EZ0wz0Mv6_U7f', VELA],
  [12, 'Guerra', 'Base de guerra 1', BASE_LINK + 'TH12%3AWB%3AAAAATgAAAAIOoZGj3BQXZJI1M534uFeX', CATAPULTA],
  [12, 'Guerra', 'Base de guerra 2', BASE_LINK + 'TH12%3AWB%3AAAAATgAAAAIOoY-ZhKyhGYmIy2fUOMXg', CATAPULTA],
  [12, 'Guerra', 'Base de guerra 3', BASE_LINK + 'TH12%3AWB%3AAAAATgAAAAIOoYpsEuhL6jg6w4CZzmDD', CATAPULTA],
  [13, 'Guerra', 'Base de guerra 1', BASE_LINK + 'TH13%3AWB%3AAAAAPwAAAAJaVxne7aY1uNI94Q2yUr3t', CATAPULTA],
  [13, 'Guerra', 'Base de guerra 2', BASE_LINK + 'TH13%3AWB%3AAAAAPwAAAAJaVw5kECC00lxpDNa0oOHs', CATAPULTA],
  [13, 'Guerra', 'Base de guerra 3', BASE_LINK + 'TH13%3AWB%3AAAAAWgAAAAHx3rcSTUcXVqnUoG6GSzhv', CATAPULTA],
  [14, 'Guerra', 'Base de guerra 1', BASE_LINK + 'TH14%3AWB%3AAAAABAAAAAMgFyhORVzahWBtjxxn7zNJ', CATAPULTA],
  [14, 'Guerra', 'Base de guerra 2', BASE_LINK + 'TH14%3AWB%3AAAAALgAAAAKdBwWo2uzfHK1LPwz7szVr', CATAPULTA],
  [14, 'Guerra', 'Base de guerra 3', BASE_LINK + 'TH14%3AWB%3AAAAAFAAAAALB6zgjaf2OYDvCcn63OoIT', CAZAHEROES],
  [15, 'Guerra', 'Base de guerra 1', BASE_LINK + 'TH15%3AWB%3AAAAAKgAAAAKchvBN9g-gPFQjk7RniuT4', CATAPULTA],
  [15, 'Guerra', 'Base de guerra 2', BASE_LINK + 'TH15%3AWB%3AAAAABQAAAAMQNwzbsoxJ1zzv5EAMkV0y', CATAPULTA],
  [15, 'Guerra', 'Base de guerra 3', BASE_LINK + 'TH15%3AWB%3AAAAAKgAAAAKchvNwtFhZ3A1eZLc-h7U3', CATAPULTA],
  [16, 'Guerra', 'Base de guerra 1', BASE_LINK + 'TH16%3AWB%3AAAAAQgAAAAJb_z6R80OYj-a0iVwZsutV', CATAPULTA],
  [16, 'Guerra', 'Base de guerra 2', BASE_LINK + 'TH16%3AWB%3AAAAAGgAAAAK8ng9R8gi7OdooIKQMoAaq', CAZAHEROES],
  [16, 'Guerra', 'Base de guerra 3', BASE_LINK + 'TH16%3AWB%3AAAAAQgAAAAJb_0MwtKZk5_GbbJx-U8EB', CATAPULTA],
  [17, 'Guerra', 'Base de guerra 1', BASE_LINK + 'TH17%3AWB%3AAAAABQAAAAMO6GCcNPxkAM3ThCHu75An', CATAPULTA],
  [17, 'Guerra', 'Base de guerra 2', BASE_LINK + 'TH17%3AWB%3AAAAALQAAAAKdVbUMTkcGBMZvQ3mVZxRm', CATAPULTA],
  [17, 'Guerra', 'Base de guerra 3', BASE_LINK + 'TH17%3AWB%3AAAAANAAAAAJ-QYGtKPSEhvN8Cc3l-r-n', CATAPULTA],
  [18, 'Guerra', 'Base de guerra 1', BASE_LINK + 'TH18%3AWB%3AAAAAMQAAAAKMA4ckploaF-cOtnkETm01', CATAPULTA],
  [18, 'Guerra', 'Base de guerra 2', BASE_LINK + 'TH18%3AWB%3AAAAAMQAAAAKMA37wrNksiFqM3ukJq8hT', CATAPULTA],
  [18, 'Guerra', 'Base de guerra 3', BASE_LINK + 'TH18%3AWB%3AAAAAMQAAAAKMA19ExM8xsruipHSPndxt', CATAPULTA],
];

// "Ataques detalle": [[posición del rival, TH del rival, estrellas, % destrucción], ...] en JSON.
// Las 3 últimas columnas son la defensa: cuántas veces lo atacaron y el mejor ataque que recibió.
const COLS_GUERRAS = ['Clave', 'Tipo', 'Temporada', 'Inicio batalla', 'Fin batalla', 'Rival', 'Estado',
  'Tag', 'Nombre', 'TH', 'Posición', 'Ataques usados', 'Ataques disponibles', 'Ataques perdidos',
  'Estrellas', 'Destrucción %', 'Actualizado',
  'Ataques detalle', 'Veces atacado', 'Estrellas recibidas', 'Destrucción recibida %'];

// Una fila por guerra (normal o ronda de liga) con el marcador de ambos clanes
const COLS_RESULTADOS = ['Clave', 'Tipo', 'Temporada', 'Inicio', 'Fin', 'Rival', 'Estado', 'Resultado',
  'Estrellas', 'Estrellas rival', 'Destrucción %', 'Destrucción rival %', 'Ataques', 'Ataques rival', 'Tamaño'];

const COLS_MIEMBROS = ['Tag', 'Nombre', 'Rol', 'Estado', 'TH', 'Nivel', 'Trofeos', 'Donadas', 'Recibidas',
  'Victorias multijugador', 'Estrellas de guerra', 'Puntos Juegos del Clan (histórico)',
  'Primera vez visto', 'Última actividad detectada', 'Días sin actividad', 'Firma', 'Preferencia de guerra',
  'Aporte capital (total del juego)', 'Aporte capital en el clan', 'Héroes', 'Ejército',
  'Liga ranked', 'Liga ranked ID', 'Liga ranked ícono', 'Fecha de salida',
  // Columnas que llenan los líderes a mano (la actualización las conserva): casilla de WhatsApp y
  // la fecha en que empezó su período de prueba para colíder
  'En grupo WhatsApp', 'Inicio prueba colíder',
  // Lo que donó en la temporada anterior (se guarda cuando el juego reinicia las donaciones a fin de temporada)
  'Donadas temporada anterior'];

// Registro permanente de quién entra, vuelve y se va del clan (las Novedades solo guardan lo reciente)
const COLS_MOVIMIENTOS = ['Fecha', 'Movimiento', 'Tag', 'Nombre', 'TH'];

const COLS_RESUMEN = ['Nombre', 'Rol', 'TH', 'Guerras', 'Ataques usados', 'Ataques perdidos', 'Estrellas',
  'Liga: guerras', 'Liga: ataques usados', 'Liga: ataques perdidos', 'Liga: estrellas',
  'Últimas 5 guerras (reciente → antigua)', 'Donadas', 'Recibidas', 'Días sin actividad', 'Tag'];

const ROLES = { leader: 'Líder', coLeader: 'Colíder', admin: 'Veterano', member: 'Miembro' };
const ESTADOS = { preparation: 'Preparación', inWar: 'En curso', warEnded: 'Terminada' };

// ───────────────────────── Funciones públicas ─────────────────────────

function onOpen() {
  asegurarHojasManuales_();
  SpreadsheetApp.getUi().createMenu('🐔 Pollos Hermanos')
    .addItem('Actualizar ahora', 'actualizarTodo')
    .addItem('Enviar aviso de prueba', 'probarAviso')
    .addToUi();
}

function probarConexion() {
  const clan = api_('/clans/' + enc_(CLAN_TAG));
  Logger.log(`✅ Conectado: ${clan.name} (nivel ${clan.clanLevel}) — ${clan.members} miembros`);
  Logger.log(clan.isWarLogPublic
    ? '✅ Registro de guerras público'
    : '⚠️ El registro de guerras está PRIVADO: hay que hacerlo público para ver los ataques.');
}

function configurar() {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  const resumen = hoja_(HOJAS.RESUMEN, COLS_RESUMEN);
  hoja_(HOJAS.GUERRAS, COLS_GUERRAS);
  hoja_(HOJAS.MIEMBROS, COLS_MIEMBROS).hideColumns(COLS_MIEMBROS.length); // "Firma" es de uso interno

  // Borra la hoja vacía que trae el archivo nuevo ("Hoja 1")
  ss.getSheets().forEach(h => {
    if (!Object.values(HOJAS).includes(h.getName()) && h.getLastRow() === 0) ss.deleteSheet(h);
  });

  // Pinta en rojo los ataques perdidos
  const rojo = col => SpreadsheetApp.newConditionalFormatRule()
    .whenNumberGreaterThan(0).setBackground('#f4c7c3')
    .setRanges([resumen.getRange(2, col, 500, 1)]).build();
  resumen.setConditionalFormatRules([
    rojo(COLS_RESUMEN.indexOf('Ataques perdidos') + 1),
    rojo(COLS_RESUMEN.indexOf('Liga: ataques perdidos') + 1),
  ]);

  ScriptApp.getProjectTriggers().forEach(t => ScriptApp.deleteTrigger(t));
  ScriptApp.newTrigger('actualizarGuerras').timeBased().everyMinutes(15).create();
  ScriptApp.newTrigger('actualizarMiembros').timeBased().everyHours(1).create();

  actualizarTodo();
}

function actualizarTodo() {
  asegurarHojasManuales_();
  actualizarMiembros();
  actualizarGuerras();
}

/** Crea las hojas que llenan los líderes a mano (Multicuentas y Bases), para que estén a la vista desde el inicio. */
function asegurarHojasManuales_() {
  const multicuentas = hoja_(HOJAS.MULTICUENTAS, COLS_MULTICUENTAS);
  if (multicuentas.getColumnWidth(1) < 180) {
    multicuentas.setColumnWidth(1, 220).setColumnWidth(2, 220);
    multicuentas.getRange('D1').setValue('Ejemplo: en "Cuenta secundaria" escribe Dark Shadow II y en "Cuenta principal" ~DI Pulga (por nombre o por tag).');
  }
  hoja_(HOJAS.BASES, COLS_BASES);
}

/** Guarda el estado de la guerra normal actual y de las guerras de liga (CWL). Corre cada 15 min. */
function actualizarGuerras() {
  conLock_(() => {
    const filas = [];
    const paraAvisos = [];

    let grupo = null;
    try {
      grupo = api_('/clans/' + enc_(CLAN_TAG) + '/currentwar/leaguegroup');
    } catch (e) {
      console.warn('Liga no disponible: ' + e.message);
    }
    const clanesLiga = new Set(grupo && grupo.clans ? grupo.clans.map(c => c.tag) : []);

    // La temporada se guarda tal como la entrega la API ("2026-10-01"): identifica cada liga aunque haya más de una al mes
    const temporadaLiga = grupo ? String(grupo.season) : '';

    // Inscritos del clan en la liga: de aquí salen los reemplazos que recomienda el dashboard
    const nuestroGrupo = grupo && grupo.clans && grupo.clans.find(c => c.tag === CLAN_TAG);
    if (nuestroGrupo) {
      PropertiesService.getScriptProperties().setProperty('ROSTER_LIGA', JSON.stringify({
        temporada: temporadaLiga,
        miembros: (nuestroGrupo.members || []).map(m => ({ tag: m.tag, nombre: m.name, th: m.townHallLevel })),
      }));
    }

    // Alineación de los rivales de las guerras activas, para comparar THs en el dashboard
    const rivales = [];
    const anotarRival = g => {
      if (g.state === 'warEnded') return;
      const { rival } = lados_(g);
      rivales.push({
        rival: rival.name, inicio: parseFecha_(g.startTime).getTime(), nivel: rival.clanLevel,
        insignia: rival.badgeUrls && rival.badgeUrls.small,
        miembros: (rival.members || []).map(m => [m.mapPosition, m.townhallLevel, m.name]).sort((a, b) => a[0] - b[0]),
      });
    };

    const actual = api_('/clans/' + enc_(CLAN_TAG) + '/currentwar');
    // Si el rival de la "guerra actual" está en nuestro grupo de liga, es una guerra de liga: se registra abajo
    const resultados = [];
    if (actual && ESTADOS[actual.state] && !clanesLiga.has(actual.opponent.tag)) {
      filas.push(...filasDeGuerra_(actual, 'Normal'));
      resultados.push(filaResultado_(actual, 'Normal', '', 'N|' + actual.preparationStartTime + '|' + lados_(actual).rival.tag));
      paraAvisos.push({ g: actual, titulo: 'Guerra', clave: 'N|' + actual.preparationStartTime });
      anotarRival(actual);
    }

    if (grupo && grupo.rounds) {
      const tags = [];
      grupo.rounds.forEach((r, ronda) => r.warTags.forEach(tag => {
        if (tag && tag !== '#0') tags.push({ tag, ronda });
      }));
      const nuestras = [];
      const todas = [];
      apiVarios_(tags.map(t => '/clanwarleagues/wars/' + enc_(t.tag))).forEach((g, i) => {
        if (!g || !ESTADOS[g.state]) return;
        todas.push(g);
        if (g.clan.tag === CLAN_TAG || g.opponent.tag === CLAN_TAG) {
          filas.push(...filasDeGuerra_(g, 'Liga', temporadaLiga, tags[i].tag));
          resultados.push(filaResultado_(g, 'Liga', temporadaLiga, tags[i].tag));
          nuestras.push({ ronda: tags[i].ronda, g });
          paraAvisos.push({ g, titulo: `Liga ronda ${tags[i].ronda + 1}`, clave: tags[i].tag });
          anotarRival(g);
        }
      });
      if (nuestras.length) actualizarLiga_(temporadaLiga, grupo.rounds.length, nuestras);
      guardarEstadoLiga_(temporadaLiga, grupo, todas, nuestras);
    }

    // Reescribe el encabezado por si se agregaron columnas nuevas al final
    hoja_(HOJAS.GUERRAS, COLS_GUERRAS).getRange(1, 1, 1, COLS_GUERRAS.length).setValues([COLS_GUERRAS]).setFontWeight('bold');
    if (filas.length) guardarPorClave_(HOJAS.GUERRAS, COLS_GUERRAS, filas);
    if (resultados.length) guardarPorClave_(HOJAS.RESULTADOS, COLS_RESULTADOS, resultados);
    actualizarResumen_();
    PropertiesService.getScriptProperties().setProperties({
      ULTIMA_ACTUALIZACION: String(Date.now()),
      RIVALES: JSON.stringify(rivales),
    });

    try {
      revisarAvisos_(paraAvisos);
    } catch (e) {
      console.error('Error revisando avisos: ' + e.message);
    }
  });
}

/** Actualiza la lista de miembros y detecta actividad comparando sus estadísticas. Corre cada hora. */
function actualizarMiembros() {
  conLock_(() => {
    const clan = api_('/clans/' + enc_(CLAN_TAG));
    const lista = clan.memberList;
    const jugadores = apiVarios_(lista.map(m => '/players/' + enc_(m.tag)));

    PropertiesService.getScriptProperties().setProperty('CLAN_INFO', JSON.stringify({
      nombre: clan.name,
      nivel: clan.clanLevel,
      insignia: clan.badgeUrls && clan.badgeUrls.medium,
      miembros: clan.members,
      victorias: clan.warWins,
      racha: clan.warWinStreak,
      ligaGuerra: clan.warLeague && clan.warLeague.name,
    }));

    const C = indices_(COLS_MIEMBROS);
    const hoja = hoja_(HOJAS.MIEMBROS, COLS_MIEMBROS);
    // Reescribe el encabezado por si se agregaron columnas nuevas al final
    hoja.getRange(1, 1, 1, COLS_MIEMBROS.length).setValues([COLS_MIEMBROS]).setFontWeight('bold');
    // Tag y Nombre quedan fijos a la izquierda al deslizar hacia la derecha (para marcar WhatsApp, etc.)
    if (hoja.getFrozenColumns() !== 2) hoja.setFrozenColumns(2);
    const datos = leerDatos_(hoja, COLS_MIEMBROS.length);
    const indice = new Map(datos.map((r, i) => [r[C['Tag']], i]));
    const enClan = new Set();
    const ahora = new Date();

    // Novedades: se comparan los datos nuevos con los de la consulta anterior
    // (la primera vez que corre no hay con qué comparar, así que no se registra nada)
    const habiaDatos = datos.length > 0;
    const novedades = [];
    const movimientos = [];
    const TEXTO_MOVIMIENTO = { entro: 'Entró', volvio: 'Volvió', salio: 'Se fue' };
    const novedad = (tipo, tag, nombre, detalle) => {
      novedades.push([ahora, tipo, tag, nombre, JSON.stringify(detalle || {})]);
      if (TEXTO_MOVIMIENTO[tipo]) movimientos.push([ahora, TEXTO_MOVIMIENTO[tipo], tag, nombre, (detalle || {}).th || '']);
    };
    inicializarMovimientos_(datos, C);

    lista.forEach((m, i) => {
      const p = jugadores[i];
      const pos = indice.get(m.tag);
      const prev = pos === undefined ? null : datos[pos];

      if (habiaDatos) {
        if (!prev) novedad('entro', m.tag, m.name, { th: m.townHallLevel });
        else if (prev[C['Estado']] !== 'En el clan') novedad('volvio', m.tag, m.name, { th: m.townHallLevel });
        if (prev && m.townHallLevel > Number(prev[C['TH']])) novedad('th', m.tag, m.name, { th: m.townHallLevel });
        const rolNuevo = ROLES[m.role] || m.role;
        if (prev && prev[C['Rol']] && prev[C['Rol']] !== rolNuevo) novedad('rol', m.tag, m.name, { antes: prev[C['Rol']], ahora: rolNuevo });
        const heroesAntes = prev ? jsonSeguro_(prev[C['Héroes']], {}) : {};
        if (p && Object.keys(heroesAntes).length) {
          (p.heroes || []).filter(h => h.village === 'home' && heroesAntes[h.name] && h.level > heroesAntes[h.name])
            .forEach(h => novedad('heroe', m.tag, m.name, { heroe: h.name, nivel: h.level, th: m.townHallLevel }));
        }
      }

      // Si cambia cualquiera de estos valores entre una consulta y otra, el jugador estuvo activo.
      // (A fin de temporada se reinician donaciones y victorias, lo que cuenta como actividad una vez.)
      const firma = p
        ? [m.expLevel, m.trophies, m.builderBaseTrophies, m.donations, m.donationsReceived,
          p.attackWins, p.warStars, logro_(p, 'Games Champion'), p.clanCapitalContributions].join('|')
        : (prev ? String(prev[C['Firma']]) : '');

      let ultima = prev ? prev[C['Última actividad detectada']] : '';
      if (prev && p && String(prev[C['Firma']]) !== firma) ultima = ahora;

      // Aporte a la capital solo dentro de Pollos Hermanos: el juego da el total de toda la vida del jugador,
      // así que se suma lo que ese total sube entre una consulta y otra mientras el jugador está en el clan.
      // (Si se fue y volvió, lo que aportó afuera no se cuenta.)
      const aporteTotal = p ? p.clanCapitalContributions : (prev ? prev[C['Aporte capital (total del juego)']] : '');
      const aporteAntes = prev ? prev[C['Aporte capital (total del juego)']] : '';
      let aporteClan = prev ? Number(prev[C['Aporte capital en el clan']]) || 0 : 0;
      if (p && prev && prev[C['Estado']] === 'En el clan' && aporteAntes !== '' && aporteTotal > aporteAntes) {
        aporteClan += aporteTotal - aporteAntes;
      }

      // Si nunca se le detectó un cambio, los días se cuentan desde que empezó el registro (es un mínimo)
      const primeraVez = prev ? prev[C['Primera vez visto']] : ahora;
      const desde = ultima instanceof Date ? ultima : primeraVez instanceof Date ? primeraVez : null;
      const fila = [
        m.tag, m.name, ROLES[m.role] || m.role, 'En el clan', m.townHallLevel, m.expLevel, m.trophies,
        m.donations, m.donationsReceived,
        p ? p.attackWins : '', p ? p.warStars : '', p ? logro_(p, 'Games Champion') : '',
        primeraVez,
        ultima,
        desde ? Math.floor((ahora - desde) / 864e5) : '',
        firma,
        p ? ({ in: 'Dentro', out: 'Fuera' }[p.warPreference] || '') : (prev ? prev[C['Preferencia de guerra']] : ''),
        aporteTotal,
        aporteClan,
        // Nivel de cada héroe de la aldea principal, en JSON: {"Barbarian King": 85, ...}
        p ? JSON.stringify(Object.fromEntries((p.heroes || []).filter(h => h.village === 'home').map(h => [h.name, h.level])))
          : (prev ? prev[C['Héroes']] : ''),
        // Nivel de tropas, máquinas de asedio, mascotas y hechizos de la aldea principal, en JSON
        p ? JSON.stringify(Object.fromEntries([...(p.troops || []), ...(p.spells || [])]
          .filter(t => t.village === 'home').map(t => [t.name, t.level])))
          : (prev ? prev[C['Ejército']] : ''),
        // Liga del modo ranked (viene en la lista del clan, ej. "Titan League 26", con su ícono)
        m.leagueTier ? m.leagueTier.name : '',
        m.leagueTier ? m.leagueTier.id : '',
        m.leagueTier && m.leagueTier.iconUrls ? (m.leagueTier.iconUrls.small || '') : '',
        '', // Fecha de salida: vacía mientras está en el clan
        prev ? prev[C['En grupo WhatsApp']] : false,
        prev ? prev[C['Inicio prueba colíder']] : '',
        // Si las donaciones bajaron, empezó una temporada nueva: se guarda lo que había donado en la anterior
        prev && prev[C['Donadas']] !== '' && Number(prev[C['Donadas']]) > m.donations
          ? Number(prev[C['Donadas']]) : (prev ? prev[C['Donadas temporada anterior']] : ''),
      ];
      if (prev) datos[pos] = fila; else datos.push(fila);
      enClan.add(m.tag);
    });

    datos.forEach(r => {
      if (enClan.has(r[C['Tag']])) return;
      if (r[C['Estado']] === 'En el clan') {
        novedad('salio', r[C['Tag']], String(r[C['Nombre']]), { th: r[C['TH']] });
        r[C['Fecha de salida']] = ahora;
      }
      r[C['Estado']] = 'Fuera del clan';
    });
    if (datos.length) {
      hoja.getRange(2, 1, datos.length, COLS_MIEMBROS.length).setValues(datos);
      // Casilla para marcar quién está en el grupo de WhatsApp (la validación no cambia los valores ya marcados)
      hoja.getRange(2, C['En grupo WhatsApp'] + 1, datos.length, 1)
        .setDataValidation(SpreadsheetApp.newDataValidation().requireCheckbox().build());
      hoja.getRange(2, C['Inicio prueba colíder'] + 1, datos.length, 1).setNumberFormat('dd/mm/yyyy');
    }
    registrarNovedades_(novedades);
    if (movimientos.length) {
      const hojaMov = hoja_(HOJAS.MOVIMIENTOS, COLS_MOVIMIENTOS);
      hojaMov.getRange(hojaMov.getLastRow() + 1, 1, movimientos.length, COLS_MOVIMIENTOS.length).setValues(movimientos);
    }
    const props = PropertiesService.getScriptProperties();
    if (!props.getProperty('APORTES_DESDE')) props.setProperty('APORTES_DESDE', String(Date.now()));
    actualizarResumen_();

    try {
      actualizarCapital_();
    } catch (e) {
      console.error('Error actualizando la capital: ' + e.message);
    }
  });
}

/**
 * Asaltos de la capital: guarda en la hoja "Capital" cuánto atacó y saqueó cada miembro en cada fin de semana.
 * La API trae también los fines de semana anteriores, así que la primera vez se cargan los últimos 10.
 * (La API no informa qué ejército usó cada jugador.)
 */
function actualizarCapital_() {
  const hoja = hoja_(HOJAS.CAPITAL, COLS_CAPITAL);
  const limite = hoja.getLastRow() > 1 ? 2 : 10;
  const res = api_('/clans/' + enc_(CLAN_TAG) + '/capitalraidseasons?limit=' + limite);
  if (!res || !res.items || !res.items.length) return;

  const props = PropertiesService.getScriptProperties();
  const resumen = new Map(JSON.parse(props.getProperty('CAPITAL_RESUMEN') || '[]').map(r => [r.inicio, r]));
  const ahora = new Date();
  const filas = [];
  res.items.forEach(s => {
    const inicio = parseFecha_(s.startTime);
    const fin = parseFecha_(s.endTime);
    const estado = s.state === 'ongoing' ? 'En curso' : 'Terminado';
    (s.members || []).forEach(m => filas.push([
      s.startTime + '|' + m.tag, inicio, fin, estado, m.tag, m.name,
      m.attacks, (m.attackLimit || 0) + (m.bonusAttackLimit || 0), m.capitalResourcesLooted, ahora,
    ]));
    resumen.set(inicio.getTime(), {
      inicio: inicio.getTime(), fin: fin.getTime(), estado,
      oro: s.capitalTotalLoot || 0, ataques: s.totalAttacks || 0, distritos: s.enemyDistrictsDestroyed || 0,
      raids: s.raidsCompleted || 0, medallas: (s.offensiveReward || 0) + (s.defensiveReward || 0),
    });
  });
  if (filas.length) guardarPorClave_(HOJAS.CAPITAL, COLS_CAPITAL, filas);
  const ultimos = [...resumen.values()].sort((a, b) => b.inicio - a.inicio).slice(0, 20);
  props.setProperty('CAPITAL_RESUMEN', JSON.stringify(ultimos));
}

// ───────────────────────── Avisos ─────────────────────────

/**
 * Avisa quién falta por atacar cuando a una guerra le quedan AVISO_HORAS horas,
 * y manda el resultado cuando termina. Cada aviso se envía una sola vez.
 */
function revisarAvisos_(guerras) {
  const props = PropertiesService.getScriptProperties();
  const enviados = JSON.parse(props.getProperty('AVISOS_ENVIADOS') || '{}');
  const ahora = Date.now();
  let cambios = false;
  const marcar = k => { enviados[k] = ahora; cambios = true; };

  guerras.forEach(({ g, titulo, clave }) => {
    const { nuestro, rival } = lados_(g);
    const porMiembro = g.attacksPerMember || (titulo.startsWith('Liga') ? 1 : 2);
    const faltan = (nuestro.members || [])
      .filter(m => (m.attacks || []).length < porMiembro)
      .sort((a, b) => a.mapPosition - b.mapPosition);
    const nombre = `${titulo} vs ${rival.name}`;
    const fin = parseFecha_(g.endTime);

    if (g.state === 'inWar') {
      const cruzados = AVISO_HORAS.filter(h => (fin - ahora) / 36e5 <= h);
      if (!cruzados.some(h => !enviados[clave + '|' + h])) return;
      cruzados.forEach(h => marcar(clave + '|' + h));
      if (!faltan.length) return;

      const quedan = duracion_(fin - ahora);
      enviar_(`⚔️ ${nombre}: quedan ${quedan} y faltan ${faltan.length} por atacar`, [
        `⚔️ ${nombre} — quedan ${quedan}`,
        `Faltan ${faltan.length} de ${nuestro.members.length} por atacar:`,
        ...faltan.map(m => `• ${m.name} (TH${m.townhallLevel}) — ${(m.attacks || []).length}/${porMiembro}`),
        '',
        '📋 Para pegar en el chat del clan:',
        `Faltan por atacar: ${faltan.map(m => m.name).join(', ')}. ¡Quedan ${quedan}! 🐔`,
      ]);
    } else if (g.state === 'warEnded' && !enviados[clave + '|fin'] && ahora - fin < 3 * 36e5) {
      // Solo guerras recién terminadas, para no avisar de rondas viejas al instalar
      marcar(clave + '|fin');
      const resultado = { 1: '🏆 Victoria', 0: '🤝 Empate', '-1': '💀 Derrota' }[ganador_(nuestro, rival)];
      const pct = c => (Math.round(c.destructionPercentage * 10) / 10) + '%';
      registrarNovedades_([[new Date(), 'guerra', '', '', JSON.stringify({
        titulo, rival: rival.name, resultado: { 1: 'victoria', 0: 'empate', '-1': 'derrota' }[ganador_(nuestro, rival)],
        estrellas: nuestro.stars, estrellasRival: rival.stars, sinAtacar: faltan.length,
      })]]);
      enviar_(`🏁 ${nombre}: ${resultado} ${nuestro.stars}★ a ${rival.stars}★`, [
        `🏁 ${nombre} terminada`,
        `${resultado}: ${nuestro.stars}★ a ${rival.stars}★ (${pct(nuestro)} vs ${pct(rival)})`,
        '',
        faltan.length ? `No usaron todos sus ataques (${faltan.length}):` : '✅ ¡Todos usaron sus ataques!',
        ...faltan.map(m => `• ${m.name} — ${(m.attacks || []).length}/${porMiembro}`),
      ]);
    }
  });

  // Olvida los avisos de hace más de 15 días
  Object.keys(enviados).forEach(k => {
    if (ahora - enviados[k] > 15 * 864e5) { delete enviados[k]; cambios = true; }
  });
  if (cambios) props.setProperty('AVISOS_ENVIADOS', JSON.stringify(enviados));
}

/**
 * Envía un aviso por:
 *  - Correo: por defecto al dueño de la hoja. Se cambia con la propiedad AVISO_EMAILS
 *    (varios separados por comas) o se desactiva con AVISO_EMAILS = no.
 *  - WhatsApp (vía CallMeBot): propiedad WHATSAPP = "+56911111111:apikey, +56922222222:apikey".
 *  - Telegram: propiedades TELEGRAM_TOKEN y TELEGRAM_CHAT_ID.
 */
function enviar_(asunto, lineas) {
  const props = PropertiesService.getScriptProperties();
  const url = props.getProperty('DASHBOARD_URL');
  const texto = lineas.join('\n') + (url ? '\n\n📱 Dashboard: ' + url : '');

  const correos = props.getProperty('AVISO_EMAILS') || Session.getEffectiveUser().getEmail();
  if (correos.trim().toLowerCase() !== 'no') {
    try {
      MailApp.sendEmail(correos, asunto, texto);
    } catch (e) {
      console.error('No se pudo enviar el correo: ' + e.message);
    }
  }

  (props.getProperty('WHATSAPP') || '').split(',').filter(s => s.trim()).forEach(destino => {
    const [telefono, apikey] = destino.trim().split(':');
    try {
      const res = UrlFetchApp.fetch('https://api.callmebot.com/whatsapp.php?phone=' + encodeURIComponent(telefono.trim()) +
        '&text=' + encodeURIComponent(texto) + '&apikey=' + encodeURIComponent((apikey || '').trim()), { muteHttpExceptions: true });
      if (res.getResponseCode() !== 200) console.error(`WhatsApp ${telefono}: ${res.getContentText().slice(0, 300)}`);
    } catch (e) {
      console.error(`No se pudo enviar WhatsApp a ${telefono}: ${e.message}`);
    }
  });

  const token = props.getProperty('TELEGRAM_TOKEN');
  const chats = props.getProperty('TELEGRAM_CHAT_ID');
  if (token && chats) {
    chats.split(',').forEach(chat => {
      try {
        const res = UrlFetchApp.fetch(`https://api.telegram.org/bot${token.trim()}/sendMessage`, {
          method: 'post',
          payload: { chat_id: chat.trim(), text: texto, disable_web_page_preview: 'true' },
          muteHttpExceptions: true,
        });
        if (res.getResponseCode() !== 200) console.error('Telegram: ' + res.getContentText());
      } catch (e) {
        console.error('No se pudo enviar a Telegram: ' + e.message);
      }
    });
  }
}

function probarAviso() {
  enviar_('🐔 Prueba de avisos — Pollos Hermanos', [
    '✅ Si lees esto, los avisos funcionan.',
    `Se avisa quién falta por atacar cuando quedan ${AVISO_HORAS.join(' y ')} horas para el final de cada guerra, y el resultado al terminar.`,
  ]);
}

/** Agrega a la hoja "Bases" las de BASES_SUGERIDAS que todavía no estén (compara por link). */
function agregarBasesSugeridas() {
  const hoja = hoja_(HOJAS.BASES, COLS_BASES);
  hoja.getRange(1, 1, 1, COLS_BASES.length).setValues([COLS_BASES]).setFontWeight('bold');
  const existentes = new Set(leerDatos_(hoja, COLS_BASES.length).map(r => String(r[3]).trim()));
  const nuevas = BASES_SUGERIDAS
    .filter(b => !existentes.has(b[3]))
    .map(([th, tipo, nombre, link, notas]) => [th, tipo, nombre, link, notas || '', '']);
  if (nuevas.length) hoja.getRange(hoja.getLastRow() + 1, 1, nuevas.length, COLS_BASES.length).setValues(nuevas);
  formatearHojaBases_(hoja);
  Logger.log(`✅ ${nuevas.length} bases nuevas agregadas (${BASES_SUGERIDAS.length - nuevas.length} ya estaban).`);
}

/** Anchos de columna ordenados y links recortados, para que no se desborden sobre Notas e Imagen. */
function formatearHojaBases_(hoja) {
  [50, 110, 130, 280, 170, 220].forEach((ancho, i) => hoja.setColumnWidth(i + 1, ancho));
  hoja.getRange(1, 1, hoja.getMaxRows(), COLS_BASES.length).setWrapStrategy(SpreadsheetApp.WrapStrategy.CLIP);
  hoja.setFrozenRows(1);
}

/**
 * Diagnóstico de ranked: muestra qué datos de liga y trofeos entrega la API para un jugador y en la lista del clan.
 * Cambia el tag si quieres revisar a otro jugador.
 */
function diagnosticoRanked() {
  const tag = '#2RQJYL98Y'; // ~DI Pulga
  const p = api_('/players/' + enc_(tag));
  const relevante = Object.fromEntries(Object.keys(p)
    .filter(k => /leag|troph|rank|legend|season|tier/i.test(k)).map(k => [k, p[k]]));
  Logger.log('Campos del jugador: ' + Object.keys(p).join(', '));
  Logger.log('Liga y trofeos del jugador: ' + JSON.stringify(relevante));
  const clan = api_('/clans/' + enc_(CLAN_TAG));
  const m = clan.memberList.find(x => x.tag === tag) || clan.memberList[0];
  Logger.log('Campos en la lista del clan: ' + JSON.stringify(m));
  const ligas = api_('/leagues?limit=5');
  Logger.log('Ejemplo de /leagues: ' + JSON.stringify(ligas && ligas.items));
}

/**
 * Diagnóstico: busca en la API el "Top X%" por ayuntamiento del modo ranked.
 * El jugador trae currentLeagueGroupTag; prueba las rutas posibles y anota qué responde cada una.
 */
function diagnosticoTopTH() {
  const tag = '#2RQJYL98Y'; // ~DI Pulga
  const p = api_('/players/' + enc_(tag));
  Logger.log('Datos de liga del jugador: ' + JSON.stringify({
    leagueTier: p.leagueTier, trophies: p.trophies, currentLeagueGroupTag: p.currentLeagueGroupTag,
    currentLeagueSeasonId: p.currentLeagueSeasonId, previousLeagueGroupTag: p.previousLeagueGroupTag,
    previousLeagueSeasonId: p.previousLeagueSeasonId,
  }));
  const grupo = enc_(p.currentLeagueGroupTag || '');
  const rutas = [
    '/leaguegroups/' + grupo, '/leaguegroup/' + grupo, '/leagues/groups/' + grupo,
    '/players/' + enc_(tag) + '/leaguegroup', '/leaguetiers', '/leaguetiers/' + (p.leagueTier ? p.leagueTier.id : ''),
    '/locations/global/rankings/players?limit=3', '/locations/global/rankings/players/th' + p.townHallLevel + '?limit=3',
  ];
  const op = opciones_();
  UrlFetchApp.fetchAll(rutas.map(r => Object.assign({ url: API_BASE + r }, op))).forEach((res, i) => {
    Logger.log(`${rutas[i]} → ${res.getResponseCode()}: ${res.getContentText().slice(0, 700)}`);
  });
}

/** Diagnóstico: qué devuelve la API del grupo de liga y qué lista de inscritos está guardada. */
function diagnosticoLiga() {
  const grupo = api_('/clans/' + enc_(CLAN_TAG) + '/currentwar/leaguegroup');
  if (!grupo) {
    Logger.log('La API no devuelve grupo de liga (404): el clan no está en liga ahora.');
  } else {
    const nuestro = (grupo.clans || []).find(c => c.tag === CLAN_TAG);
    Logger.log(`API → estado: ${grupo.state} · temporada: ${grupo.season} · clanes en el grupo: ${(grupo.clans || []).length}`);
    Logger.log(nuestro
      ? `API → inscritos de nuestro clan: ${(nuestro.members || []).length} (${(nuestro.members || []).map(m => m.name).join(', ')})`
      : 'API → nuestro clan no aparece en el grupo');
  }
  const guardado = JSON.parse(PropertiesService.getScriptProperties().getProperty('ROSTER_LIGA') || 'null');
  Logger.log(guardado
    ? `Guardado → temporada: ${guardado.temporada} · inscritos: ${guardado.miembros.length}`
    : 'Guardado → no hay lista de inscritos (ROSTER_LIGA vacío)');
}

/** Muestra en el registro los chats de Telegram donde escribieron al bot, con su ID. */
function buscarChatsTelegram() {
  const token = PropertiesService.getScriptProperties().getProperty('TELEGRAM_TOKEN');
  if (!token) throw new Error('Primero agrega la propiedad TELEGRAM_TOKEN.');
  const res = JSON.parse(UrlFetchApp.fetch(`https://api.telegram.org/bot${token.trim()}/getUpdates`).getContentText());
  const chats = new Map();
  res.result.forEach(u => {
    const c = (u.message || u.my_chat_member || u.channel_post || {}).chat;
    if (c) chats.set(String(c.id), c.title || [c.first_name, c.last_name].filter(Boolean).join(' '));
  });
  if (!chats.size) Logger.log('No hay mensajes. Escribe /start al bot (o en el grupo donde está) y vuelve a ejecutar.');
  chats.forEach((nombre, id) => Logger.log(`${nombre} → TELEGRAM_CHAT_ID = ${id}`));
}

// ───────────────────────── Dashboard (app web) ─────────────────────────

function doGet(e) {
  // Con ?formato=json entrega solo los datos (para revisar el dashboard fuera de Google o para una página web propia)
  if (e && e.parameter && e.parameter.formato === 'json') {
    const json = e.parameter.accion === 'refrescar' ? refrescarDashboard() : datosDashboard();
    return ContentService.createTextOutput(json).setMimeType(ContentService.MimeType.JSON);
  }
  const info = JSON.parse(PropertiesService.getScriptProperties().getProperty('CLAN_INFO') || '{}');
  const pagina = HtmlService.createHtmlOutputFromFile('Dashboard')
    .setTitle(info.nombre || 'Pollos Hermanos')
    .addMetaTag('viewport', 'width=device-width, initial-scale=1');
  try {
    if (info.insignia) pagina.setFaviconUrl(info.insignia);
  } catch (e) {
    console.warn('Sin ícono: ' + e.message);
  }
  return pagina;
}

/** Datos que muestra el dashboard, leídos de las hojas. Devuelve un JSON en texto. */
function datosDashboard() {
  const props = PropertiesService.getScriptProperties();
  const G = indices_(COLS_GUERRAS);
  const M = indices_(COLS_MIEMBROS);
  const ms = v => (v instanceof Date ? v.getTime() : null);

  // Guerras: se agrupan las filas (una por miembro) en guerras
  const porGuerra = new Map();
  leerDatos_(hoja_(HOJAS.GUERRAS, COLS_GUERRAS), COLS_GUERRAS.length).forEach(r => {
    const k = [r[G['Tipo']], r[G['Rival']], ms(r[G['Inicio batalla']])].join('|');
    if (!porGuerra.has(k)) {
      porGuerra.set(k, {
        tipo: r[G['Tipo']], temporada: temporada_(r[G['Temporada']]), rival: String(r[G['Rival']]),
        estado: r[G['Estado']], inicio: ms(r[G['Inicio batalla']]), fin: ms(r[G['Fin batalla']]), jugadores: [],
      });
    }
    porGuerra.get(k).jugadores.push({
      tag: r[G['Tag']], nombre: String(r[G['Nombre']]), th: r[G['TH']], pos: r[G['Posición']],
      usados: Number(r[G['Ataques usados']]), disponibles: Number(r[G['Ataques disponibles']]),
      estrellas: Number(r[G['Estrellas']]) || 0,
      destruccion: r[G['Destrucción %']] === '' ? null : Number(r[G['Destrucción %']]),
      detalle: jsonSeguro_(r[G['Ataques detalle']], []),
      // Defensa (vacío en guerras registradas antes de que existieran estas columnas)
      vecesAtacado: r[G['Veces atacado']] === '' ? null : Number(r[G['Veces atacado']]),
      estrellasRecibidas: r[G['Estrellas recibidas']] === '' ? null : Number(r[G['Estrellas recibidas']]),
      destruccionRecibida: r[G['Destrucción recibida %']] === '' ? null : Number(r[G['Destrucción recibida %']]),
    });
  });
  const guerras = [...porGuerra.values()].sort((a, b) => b.inicio - a.inicio);
  guerras.forEach(w => w.jugadores.sort((a, b) => a.pos - b.pos));

  // Liga: la temporada más reciente que haya registrada
  const rondasLiga = guerras.filter(w => w.tipo === 'Liga');
  let liga = null;
  if (rondasLiga.length) {
    const temporada = rondasLiga[0].temporada;
    const rondas = rondasLiga.filter(w => w.temporada === temporada).sort((a, b) => a.inicio - b.inicio);
    const suma = (w, campo) => w.jugadores.reduce((s, j) => s + j[campo], 0);
    liga = {
      temporada,
      rondas: rondas.map(w => ({
        rival: w.rival, estado: w.estado, usados: suma(w, 'usados'), total: w.jugadores.length, estrellas: suma(w, 'estrellas'),
      })),
      tabla: tablaLiga_(rondas),
    };
  }


  const miembros = leerDatos_(hoja_(HOJAS.MIEMBROS, COLS_MIEMBROS), COLS_MIEMBROS.length)
    .filter(r => r[M['Estado']] === 'En el clan')
    .map(r => ({
      tag: r[M['Tag']], nombre: String(r[M['Nombre']]), rol: r[M['Rol']], th: r[M['TH']], nivel: r[M['Nivel']],
      donadas: Number(r[M['Donadas']]) || 0, recibidas: Number(r[M['Recibidas']]) || 0,
      estrellasGuerra: r[M['Estrellas de guerra']], juegos: r[M['Puntos Juegos del Clan (histórico)']],
      primeraVez: ms(r[M['Primera vez visto']]), ultimaActividad: ms(r[M['Última actividad detectada']]),
      dias: r[M['Días sin actividad']] === '' ? null : Number(r[M['Días sin actividad']]),
      preferencia: r[M['Preferencia de guerra']] || '',
      aporteCapital: Number(r[M['Aporte capital en el clan']]) || 0,
      heroes: jsonSeguro_(r[M['Héroes']], {}),
      ejercito: jsonSeguro_(r[M['Ejército']], {}),
      trofeos: Number(r[M['Trofeos']]) || 0,
      // Fecha en que entró (o en que empezó el registro, si ya estaba en el clan)
      entrada: ms(r[M['Primera vez visto']]),
      // Casilla de la hoja (también acepta "sí" o "x" escritos a mano)
      whatsapp: r[M['En grupo WhatsApp']] === true || /^(s[ií]|x|true)$/i.test(String(r[M['En grupo WhatsApp']]).trim()),
      pruebaDesde: ms(r[M['Inicio prueba colíder']]),
      donadasAnterior: r[M['Donadas temporada anterior']] === '' ? null : Number(r[M['Donadas temporada anterior']]),
      ranked: r[M['Liga ranked ID']] ? {
        nombre: String(r[M['Liga ranked']]), id: Number(r[M['Liga ranked ID']]), icono: String(r[M['Liga ranked ícono']]),
      } : null,
    }));

  // Asaltos de la capital: los últimos 12 fines de semana con sus participantes
  const K = indices_(COLS_CAPITAL);
  const fines = new Map(JSON.parse(props.getProperty('CAPITAL_RESUMEN') || '[]')
    .map(r => [r.inicio, Object.assign({}, r, { participantes: [] })]));
  leerDatos_(hoja_(HOJAS.CAPITAL, COLS_CAPITAL), COLS_CAPITAL.length).forEach(r => {
    const inicio = ms(r[K['Inicio']]);
    if (!fines.has(inicio)) fines.set(inicio, { inicio, fin: ms(r[K['Fin']]), estado: r[K['Estado']], participantes: [] });
    fines.get(inicio).participantes.push({
      tag: r[K['Tag']], nombre: String(r[K['Nombre']]), ataques: Number(r[K['Ataques']]) || 0,
      limite: Number(r[K['Ataques disponibles']]) || 0, oro: Number(r[K['Oro saqueado']]) || 0,
    });
  });
  const capital = [...fines.values()].sort((a, b) => b.inicio - a.inicio).slice(0, 12);

  // Una fila por guerra terminada (las 30 más recientes, de la más antigua a la más nueva) para los gráficos
  const resumenGuerras = guerras.filter(w => w.estado === 'Terminada').slice(0, 30).reverse().map(w => ({
    tipo: w.tipo, rival: w.rival, inicio: w.inicio, jugadores: w.jugadores.length,
    usados: w.jugadores.reduce((s, j) => s + Math.min(j.usados, j.disponibles), 0),
    disponibles: w.jugadores.reduce((s, j) => s + j.disponibles, 0),
    estrellas: w.jugadores.reduce((s, j) => s + j.estrellas, 0),
  }));

  const filasNovedades = leerDatos_(hoja_(HOJAS.NOVEDADES, COLS_NOVEDADES), COLS_NOVEDADES.length);

  // Estrellas que cada jugador ganó en el clan (todas las guerras y rondas de liga terminadas registradas)
  const estrellasClan = {};
  guerras.filter(w => w.estado === 'Terminada').forEach(w => w.jugadores.forEach(j => {
    estrellasClan[j.tag] = (estrellasClan[j.tag] || 0) + (Number(j.estrellas) || 0);
  }));

  // Marcador de cada guerra terminada (hoja Resultados), por rival e inicio
  const R = indices_(COLS_RESULTADOS);
  const marcadores = new Map(leerDatos_(hoja_(HOJAS.RESULTADOS, COLS_RESULTADOS), COLS_RESULTADOS.length).map(r => [
    `${r[R['Rival']]}|${ms(r[R['Inicio']])}`,
    {
      resultado: String(r[R['Resultado']]).toLowerCase(), estrellas: Number(r[R['Estrellas']]) || 0,
      estrellasRival: Number(r[R['Estrellas rival']]) || 0, destruccion: Number(r[R['Destrucción %']]) || 0,
      destruccionRival: Number(r[R['Destrucción rival %']]) || 0, ataquesRival: Number(r[R['Ataques rival']]) || 0,
    },
  ]));
  // Historial de cada jugador para su perfil (las 40 guerras más recientes)
  const historial = {};
  guerras.forEach(w => w.jugadores.forEach(j => {
    const resultado = w.estado === 'Terminada' ? (marcadores.get(`${w.rival}|${w.inicio}`) || {}).resultado : '';
    const lista = historial[j.tag] || (historial[j.tag] = []);
    if (lista.length >= 40) return;
    lista.push({
      tipo: w.tipo, temporada: w.temporada, rival: w.rival, estado: w.estado, inicio: w.inicio,
      nombre: j.nombre, th: j.th, pos: j.pos,
      usados: j.usados, disponibles: j.disponibles, estrellas: j.estrellas, destruccion: j.destruccion,
      vecesAtacado: j.vecesAtacado, estrellasRecibidas: j.estrellasRecibidas, destruccionRecibida: j.destruccionRecibida,
      resultado: resultado || '',
      // Guerra normal ganada en la que usó al menos 1 ataque: el que le faltó no cambió nada y no se le cuenta
      justificados: w.tipo === 'Normal' && resultado === 'victoria' && j.usados > 0 ? Math.max(0, j.disponibles - j.usados) : 0,
    });
  }));

  // Historial de guerras normales: las 30 más recientes terminadas, con su marcador y el detalle de cada jugador
  const historialNormal = guerras.filter(w => w.tipo === 'Normal' && w.estado === 'Terminada').slice(0, 30)
    .map(w => Object.assign({}, w, { marcador: marcadores.get(`${w.rival}|${w.inicio}`) || null }));

  // Cada temporada de liga con sus rondas (marcador y detalle de cada jugador) y el ranking del clan
  const temporadasLiga = [...new Set(rondasLiga.map(w => w.temporada))].map(temporada => {
    const rondas = rondasLiga.filter(w => w.temporada === temporada).sort((a, b) => a.inicio - b.inicio)
      .map(w => Object.assign({}, w, { marcador: marcadores.get(`${w.rival}|${w.inicio}`) || null }));
    return { temporada, rondas, tabla: tablaLiga_(rondas) };
  });

  // Detalle de ataques de cada ronda de liga (por número de ronda)
  const todasProps = props.getProperties();
  const ligaDetalle = {};
  Object.keys(todasProps).filter(k => k.startsWith('LIGA_DETALLE_')).forEach(k => {
    ligaDetalle[k.slice('LIGA_DETALLE_'.length)] = JSON.parse(todasProps[k]);
  });

  // Resumen de cada temporada de liga registrada (la posición viene de LIGAS_HISTORIAL)
  const posiciones = JSON.parse(props.getProperty('LIGAS_HISTORIAL') || '{}');
  const porTemporada = new Map();
  guerras.filter(w => w.tipo === 'Liga').forEach(w => {
    if (!porTemporada.has(w.temporada)) {
      porTemporada.set(w.temporada, Object.assign({ temporada: w.temporada, rondas: 0, estrellas: 0, usados: 0, disponibles: 0 },
        posiciones[w.temporada] || {}));
    }
    if (w.estado === 'Preparación') return;
    const t = porTemporada.get(w.temporada);
    t.rondas++;
    w.jugadores.forEach(j => {
      t.estrellas += j.estrellas;
      t.usados += Math.min(j.usados, j.disponibles);
      t.disponibles += j.disponibles;
    });
  });
  const ligasHistorial = [...porTemporada.values()].sort((a, b) => b.temporada.localeCompare(a.temporada));

  // Hoja de bases (se crea si no existe; si es de una versión anterior, se le agrega la columna Imagen)
  const hojaBases = hoja_(HOJAS.BASES, COLS_BASES);
  if (hojaBases.getLastColumn() < COLS_BASES.length) {
    hojaBases.getRange(1, 1, 1, COLS_BASES.length).setValues([COLS_BASES]).setFontWeight('bold');
  }

  // Multicuentas: cada fila se resuelve a tags buscando por tag o por nombre (sin distinguir mayúsculas)
  const todosMiembros = leerDatos_(hoja_(HOJAS.MIEMBROS, COLS_MIEMBROS), COLS_MIEMBROS.length);
  const buscarCuenta = texto => {
    const t = String(texto).trim().toLowerCase();
    const r = t && todosMiembros.find(x => String(x[M['Tag']]).toLowerCase() === t || String(x[M['Nombre']]).trim().toLowerCase() === t);
    return r ? { tag: r[M['Tag']], nombre: String(r[M['Nombre']]) } : (t ? { tag: null, nombre: String(texto).trim() } : null);
  };
  const multicuentas = leerDatos_(hoja_(HOJAS.MULTICUENTAS, COLS_MULTICUENTAS), COLS_MULTICUENTAS.length)
    .map(r => ({ secundaria: buscarCuenta(r[0]), principal: buscarCuenta(r[1]) }))
    .filter(x => x.secundaria && x.principal);

  const rosterLiga = JSON.parse(props.getProperty('ROSTER_LIGA') || 'null');
  if (rosterLiga) rosterLiga.temporada = temporada_(rosterLiga.temporada);

  return JSON.stringify({
    clanTag: CLAN_TAG,
    historial,
    estrellasClan,
    clan: JSON.parse(props.getProperty('CLAN_INFO') || '{}'),
    actualizado: Number(props.getProperty('ULTIMA_ACTUALIZACION')) || null,
    activas: guerras.filter(w => w.estado !== 'Terminada'),
    ultima: guerras.find(w => w.estado === 'Terminada') || null,
    ultimaNormal: guerras.find(w => w.tipo === 'Normal' && w.estado === 'Terminada') || null,
    rosterLiga,
    ligaEstado: JSON.parse(props.getProperty('LIGA_ESTADO') || 'null'),
    ligaDetalle,
    ligasHistorial,
    capital,
    resumenGuerras,
    historialNormal,
    temporadasLiga,
    multicuentas,
    // Todas las entradas, regresos y salidas registradas, de la más nueva a la más antigua
    movimientos: leerDatos_(hoja_(HOJAS.MOVIMIENTOS, COLS_MOVIMIENTOS), COLS_MOVIMIENTOS.length).reverse()
      .map(r => ({ fecha: ms(r[0]), tipo: String(r[1]), tag: r[2], nombre: String(r[3]), th: r[4] })),
    // Las 80 novedades más recientes, de la más nueva a la más antigua
    novedades: filasNovedades.slice(-80).reverse()
      .map(r => ({ fecha: ms(r[0]), tipo: String(r[1]), tag: r[2], nombre: String(r[3]), detalle: jsonSeguro_(r[4], {}) })),
    // Cuántas veces bajó cada jugador de Veterano a Miembro (si reincide, la regla es expulsión)
    degradados: filasNovedades.reduce((c, r) => {
      const d = String(r[1]) === 'rol' ? jsonSeguro_(r[4], {}) : {};
      if (d.antes === 'Veterano' && d.ahora === 'Miembro') c[r[2]] = (c[r[2]] || 0) + 1;
      return c;
    }, {}),
    rivales: JSON.parse(props.getProperty('RIVALES') || '[]'),
    bases: leerDatos_(hojaBases, COLS_BASES.length)
      .filter(r => Number(r[0]) && /^https:\/\//.test(String(r[3]).trim()))
      .map(r => ({
        th: Number(r[0]), tipo: String(r[1]), nombre: String(r[2]), link: String(r[3]).trim(), notas: String(r[4]),
        imagen: /^https:\/\//.test(String(r[5]).trim()) ? String(r[5]).trim() : '',
      })),
    aportesDesde: Number(props.getProperty('APORTES_DESDE')) || null,
    liga,
    miembros,
  });
}

/** Ranking del clan en una temporada de liga: estrellas, destrucción, ataques y rondas perdidas de cada jugador. */
function tablaLiga_(rondas) {
  const tabla = new Map();
  rondas.forEach(w => w.jugadores.forEach(j => {
    if (!tabla.has(j.tag)) {
      tabla.set(j.tag, { tag: j.tag, nombre: j.nombre, th: j.th, estrellas: 0, destruccion: 0, ataques: 0, rondas: 0, perdidos: 0 });
    }
    const t = tabla.get(j.tag);
    t.th = Math.max(t.th, j.th);
    if (w.estado === 'Preparación') return;
    t.rondas++;
    t.ataques += j.usados;
    t.estrellas += j.estrellas;
    t.destruccion += j.destruccion || 0;
    if (w.estado === 'Terminada' && j.usados < j.disponibles) t.perdidos++;
  }));
  return [...tabla.values()].sort((a, b) => b.estrellas - a.estrellas || b.destruccion - a.destruccion);
}

/** Botón "Actualizar" del dashboard: consulta la API y devuelve los datos nuevos. */
function refrescarDashboard() {
  actualizarGuerras();
  return datosDashboard();
}

// ───────────────────────── Lógica interna ─────────────────────────

function lados_(g) {
  return g.clan.tag === CLAN_TAG ? { nuestro: g.clan, rival: g.opponent } : { nuestro: g.opponent, rival: g.clan };
}

function filasDeGuerra_(g, tipo, temporada, warTag) {
  const { nuestro, rival } = lados_(g);
  const clave = warTag || ('N|' + g.preparationStartTime + '|' + rival.tag);
  const inicio = parseFecha_(g.startTime);
  const porMiembro = g.attacksPerMember || (tipo === 'Liga' ? 1 : 2);
  const terminada = g.state === 'warEnded';
  const tz = SpreadsheetApp.getActiveSpreadsheet().getSpreadsheetTimeZone();
  const ahora = new Date();
  const enPreparacion = g.state === 'preparation';
  const rivales = new Map((rival.members || []).map(r => [r.tag, r]));

  return (nuestro.members || []).map(m => {
    const atq = m.attacks || [];
    const estrellas = atq.reduce((s, a) => s + a.stars, 0);
    const destruccion = atq.length
      ? Math.round(atq.reduce((s, a) => s + a.destructionPercentage, 0) / atq.length * 10) / 10
      : '';
    // A quién atacó: [posición del rival, TH del rival, estrellas, % destrucción]
    const detalle = atq.map(a => {
      const d = rivales.get(a.defenderTag);
      return [d ? d.mapPosition : null, d ? d.townhallLevel : null, a.stars, a.destructionPercentage];
    });
    const mejorRecibido = m.bestOpponentAttack;
    // El apóstrofo evita que Sheets convierta "2026-10" en una fecha
    return [
      clave + '|' + m.tag, tipo, "'" + (temporada || (inicio ? Utilities.formatDate(inicio, tz, 'yyyy-MM') : '')),
      inicio, parseFecha_(g.endTime), rival.name, ESTADOS[g.state],
      m.tag, m.name, m.townhallLevel, m.mapPosition, atq.length, porMiembro,
      terminada ? porMiembro - atq.length : '', estrellas, destruccion, ahora,
      JSON.stringify(detalle),
      enPreparacion ? '' : (m.opponentAttacks || 0),
      enPreparacion ? '' : (mejorRecibido ? mejorRecibido.stars : 0),
      enPreparacion ? '' : (mejorRecibido ? mejorRecibido.destructionPercentage : 0),
    ];
  });
}

/** Marcador de una guerra (normal o ronda de liga) para la hoja "Resultados". */
function filaResultado_(g, tipo, temporada, clave) {
  const { nuestro, rival } = lados_(g);
  const inicio = parseFecha_(g.startTime);
  const tz = SpreadsheetApp.getActiveSpreadsheet().getSpreadsheetTimeZone();
  const redondear = n => Math.round(n * 10) / 10;
  return [
    clave, tipo, "'" + (temporada || (inicio ? Utilities.formatDate(inicio, tz, 'yyyy-MM') : '')),
    inicio, parseFecha_(g.endTime), rival.name, ESTADOS[g.state],
    g.state === 'warEnded' ? { 1: 'Victoria', 0: 'Empate', '-1': 'Derrota' }[ganador_(nuestro, rival)] : '',
    nuestro.stars, rival.stars, redondear(nuestro.destructionPercentage), redondear(rival.destructionPercentage),
    nuestro.attacks, rival.attacks, g.teamSize,
  ];
}

/**
 * Hoja "Liga": tabla de la liga en curso, con un miembro por fila y una columna por ronda.
 * Cada celda muestra estrellas, % de destrucción y TH del rival atacado. Sirve para repartir
 * medallas extra y decidir la alineación.
 */
function actualizarLiga_(temporada, nRondas, guerras) {
  const jugadores = new Map();
  guerras.forEach(({ ronda, g }) => {
    const { nuestro, rival } = lados_(g);
    const thRival = new Map((rival.members || []).map(m => [m.tag, m.townhallLevel]));

    (nuestro.members || []).forEach(m => {
      if (!jugadores.has(m.tag)) {
        jugadores.set(m.tag, { nombre: m.name, th: m.townhallLevel, celdas: Array(nRondas).fill('—'),
          estrellas: 0, destruccion: 0, usados: 0, perdidos: 0 });
      }
      const j = jugadores.get(m.tag);
      j.th = Math.max(j.th, m.townhallLevel);
      const a = (m.attacks || [])[0];
      if (g.state === 'preparation') {
        j.celdas[ronda] = '🕐';
      } else if (a) {
        j.celdas[ronda] = `${'★'.repeat(a.stars)}${'☆'.repeat(3 - a.stars)} ${a.destructionPercentage}% · TH${thRival.get(a.defenderTag) || '?'}`;
        j.estrellas += a.stars;
        j.destruccion += a.destructionPercentage;
        j.usados++;
      } else if (g.state === 'warEnded') {
        j.celdas[ronda] = '❌';
        j.perdidos++;
      } else {
        j.celdas[ronda] = '⏳';
      }
    });
  });

  const rondas = Array.from({ length: nRondas }, (_, i) => 'Ronda ' + (i + 1));
  const cols = ['Nombre', 'TH', ...rondas, 'Estrellas', 'Destrucción total %', 'Ataques', 'Perdidos', 'Tag'];
  const filas = [...jugadores.entries()]
    .map(([tag, j]) => [j.nombre, j.th, ...j.celdas, j.estrellas, j.destruccion, j.usados, j.perdidos, tag])
    .sort((a, b) => b[nRondas + 2] - a[nRondas + 2] || b[nRondas + 3] - a[nRondas + 3]);

  const hoja = hoja_(HOJAS.LIGA, cols);
  hoja.clearContents();
  hoja.getRange(1, 1, 1, cols.length).setValues([cols]).setFontWeight('bold');
  hoja.getRange(2, 1, filas.length, cols.length).setValues(filas);
  hoja.getRange(1, cols.length + 2).setValue('Temporada ' + temporada);
  hoja.getRange(2, cols.length + 2).setValue('★ estrellas · % destrucción · TH del rival   ❌ no atacó   ⏳ en curso   🕐 preparación   — no estaba en la alineación');
  hoja.setFrozenColumns(1);

  const celdas = hoja.getRange(2, 3, Math.max(filas.length, 1), nRondas);
  const regla = (texto, color) => SpreadsheetApp.newConditionalFormatRule()
    .whenTextContains(texto).setBackground(color).setRanges([celdas]).build();
  hoja.setConditionalFormatRules([
    regla('❌', '#f4c7c3'), regla('⏳', '#fce8b2'), regla('★★★', '#b7e1cd'),
  ]);
}

/**
 * Resultado de cada una de nuestras rondas y tabla de posiciones del grupo de liga, calculada con todas
 * las guerras del grupo como en el juego: estrellas + 10 por cada victoria; desempata la destrucción.
 */
function guardarEstadoLiga_(temporada, grupo, todas, nuestras) {
  const tabla = new Map((grupo.clans || []).map(c => [c.tag, {
    tag: c.tag, nombre: c.name, insignia: c.badgeUrls && c.badgeUrls.small,
    estrellas: 0, destruccion: 0, victorias: 0, derrotas: 0, empates: 0,
  }]));
  todas.filter(g => g.state !== 'preparation').forEach(g => {
    [[g.clan, g.opponent], [g.opponent, g.clan]].forEach(([lado, otro]) => {
      const t = tabla.get(lado.tag);
      if (!t) return;
      t.estrellas += lado.stars;
      t.destruccion += lado.destructionPercentage;
      if (g.state !== 'warEnded') return;
      const r = ganador_(lado, otro);
      if (r > 0) { t.victorias++; t.estrellas += 10; } else if (r < 0) t.derrotas++; else t.empates++;
    });
  });

  const redondear = n => Math.round(n * 10) / 10;
  const rondas = nuestras.map(({ ronda, g }) => {
    const { nuestro, rival } = lados_(g);
    const r = ganador_(nuestro, rival);
    return {
      ronda, rival: rival.name, estado: ESTADOS[g.state],
      resultado: g.state === 'warEnded' ? { 1: 'victoria', 0: 'empate', '-1': 'derrota' }[r] : '',
      estrellas: nuestro.stars, estrellasRival: rival.stars,
      destruccion: redondear(nuestro.destructionPercentage), destruccionRival: redondear(rival.destructionPercentage),
      ataques: nuestro.attacks, tamano: g.teamSize,
    };
  }).sort((a, b) => a.ronda - b.ronda);

  const orden = [...tabla.values()]
    .map(t => Object.assign(t, { destruccion: redondear(t.destruccion) }))
    .sort((a, b) => b.estrellas - a.estrellas || b.destruccion - a.destruccion);

  // Detalle de cada ronda, en una propiedad por ronda (cada propiedad admite ~9 KB):
  // [tag, nombre, posición, TH, posición del rival atacado, TH del rival, estrellas, % destrucción]
  const props = PropertiesService.getScriptProperties();
  const guardar = { LIGA_ESTADO: JSON.stringify({ temporada, rondas, tabla: orden }) };
  nuestras.forEach(({ ronda, g }) => {
    const { nuestro, rival } = lados_(g);
    const defensores = new Map((rival.members || []).map(m => [m.tag, m]));
    const ataques = (nuestro.members || []).slice().sort((a, b) => a.mapPosition - b.mapPosition).map(m => {
      const a = (m.attacks || [])[0];
      const d = a && defensores.get(a.defenderTag);
      return [m.tag, m.name, m.mapPosition, m.townhallLevel,
        d ? d.mapPosition : null, d ? d.townhallLevel : null, a ? a.stars : null, a ? a.destructionPercentage : null];
    });
    guardar['LIGA_DETALLE_' + ronda] = JSON.stringify({ temporada, ataques });
  });

  // Historial de ligas: posición final (o actual) de cada temporada
  const historial = JSON.parse(props.getProperty('LIGAS_HISTORIAL') || '{}');
  const nuestraFila = orden.find(t => t.tag === CLAN_TAG);
  if (nuestraFila) {
    const info = JSON.parse(props.getProperty('CLAN_INFO') || '{}');
    historial[temporada] = {
      posicion: orden.indexOf(nuestraFila) + 1, de: orden.length, liga: info.ligaGuerra || '',
      victorias: nuestraFila.victorias, derrotas: nuestraFila.derrotas, empates: nuestraFila.empates,
    };
    guardar.LIGAS_HISTORIAL = JSON.stringify(historial);
  }
  props.setProperties(guardar);
}

/**
 * La primera vez crea la hoja "Altas y bajas" con las entradas que ya se pueden deducir: los que aparecieron
 * después del día en que empezó el registro. (Las salidas anteriores a esta versión no tienen fecha.)
 */
function inicializarMovimientos_(datos, C) {
  const props = PropertiesService.getScriptProperties();
  if (props.getProperty('MOVIMIENTOS_INICIALIZADO')) return;
  const hoja = hoja_(HOJAS.MOVIMIENTOS, COLS_MOVIMIENTOS);
  const fechas = datos.map(r => r[C['Primera vez visto']]).filter(f => f instanceof Date);
  if (fechas.length) {
    const inicioRegistro = Math.min(...fechas.map(f => f.getTime()));
    const entradas = datos
      .filter(r => r[C['Primera vez visto']] instanceof Date && r[C['Primera vez visto']].getTime() > inicioRegistro + 6 * 36e5)
      .sort((a, b) => a[C['Primera vez visto']] - b[C['Primera vez visto']])
      .map(r => [r[C['Primera vez visto']], 'Entró', r[C['Tag']], String(r[C['Nombre']]), r[C['TH']]]);
    if (entradas.length && hoja.getLastRow() <= 1) {
      hoja.getRange(2, 1, entradas.length, COLS_MOVIMIENTOS.length).setValues(entradas);
    }
  }
  props.setProperty('MOVIMIENTOS_INICIALIZADO', String(Date.now()));
}

/** Agrega novedades a la hoja "Novedades" y deja solo las últimas MAX_NOVEDADES. */
function registrarNovedades_(filas) {
  if (!filas.length) return;
  const hoja = hoja_(HOJAS.NOVEDADES, COLS_NOVEDADES);
  hoja.getRange(hoja.getLastRow() + 1, 1, filas.length, COLS_NOVEDADES.length).setValues(filas);
  const sobran = hoja.getLastRow() - 1 - MAX_NOVEDADES;
  if (sobran > 0) hoja.deleteRows(2, sobran);
}

/** 1 si `a` le ganó a `b`, -1 si perdió, 0 si empataron: primero estrellas, después % de destrucción. */
function ganador_(a, b) {
  if (a.stars !== b.stars) return a.stars > b.stars ? 1 : -1;
  if (a.destructionPercentage !== b.destructionPercentage) return a.destructionPercentage > b.destructionPercentage ? 1 : -1;
  return 0;
}

function actualizarResumen_() {
  const G = indices_(COLS_GUERRAS);
  const M = indices_(COLS_MIEMBROS);
  const guerras = leerDatos_(hoja_(HOJAS.GUERRAS, COLS_GUERRAS), COLS_GUERRAS.length);
  const miembros = leerDatos_(hoja_(HOJAS.MIEMBROS, COLS_MIEMBROS), COLS_MIEMBROS.length)
    .filter(r => r[M['Estado']] === 'En el clan');

  const porTag = new Map();
  guerras.forEach(r => {
    const t = r[G['Tag']];
    if (!porTag.has(t)) porTag.set(t, []);
    porTag.get(t).push(r);
  });

  const icono = r => {
    const completo = Number(r[G['Ataques usados']]) >= Number(r[G['Ataques disponibles']]);
    if (r[G['Estado']] === 'Preparación') return '🕐';
    if (r[G['Estado']] !== 'Terminada') return completo ? '✅' : '⏳';
    return completo ? '✅' : Number(r[G['Ataques usados']]) > 0 ? '⚠️' : '❌';
  };

  const filas = miembros.map(m => {
    const suyas = porTag.get(m[M['Tag']]) || [];
    const stats = tipo => {
      const t = suyas.filter(r => r[G['Tipo']] === tipo && r[G['Estado']] === 'Terminada');
      const suma = col => t.reduce((s, r) => s + (Number(r[G[col]]) || 0), 0);
      return [t.length, suma('Ataques usados'), suma('Ataques perdidos'), suma('Estrellas')];
    };
    const ultimas = suyas.slice()
      .sort((a, b) => (Number(b[G['Inicio batalla']]) || 0) - (Number(a[G['Inicio batalla']]) || 0))
      .slice(0, 5).map(icono).join(' ');
    return [m[M['Nombre']], m[M['Rol']], m[M['TH']], ...stats('Normal'), ...stats('Liga'), ultimas,
      m[M['Donadas']], m[M['Recibidas']], m[M['Días sin actividad']], m[M['Tag']]];
  });

  // Los que más ataques perdieron arriba
  const perdidos = r => r[COLS_RESUMEN.indexOf('Ataques perdidos')] + r[COLS_RESUMEN.indexOf('Liga: ataques perdidos')];
  filas.sort((a, b) => perdidos(b) - perdidos(a) || String(a[0]).localeCompare(String(b[0])));

  const hoja = hoja_(HOJAS.RESUMEN, COLS_RESUMEN);
  if (hoja.getLastRow() > 1) hoja.getRange(2, 1, hoja.getLastRow() - 1, COLS_RESUMEN.length + 2).clearContent();
  if (filas.length) hoja.getRange(2, 1, filas.length, COLS_RESUMEN.length).setValues(filas);

  const tz = SpreadsheetApp.getActiveSpreadsheet().getSpreadsheetTimeZone();
  hoja.getRange(1, COLS_RESUMEN.length + 2).setValue('Actualizado: ' + Utilities.formatDate(new Date(), tz, 'dd/MM HH:mm'));
  hoja.getRange(2, COLS_RESUMEN.length + 2).setValue('✅ atacó todo   ⚠️ incompleto   ❌ no atacó   ⏳ en curso   🕐 preparación');
}

/** Inserta o reemplaza filas usando la primera columna como clave única. */
function guardarPorClave_(nombre, cols, filas) {
  const hoja = hoja_(nombre, cols);
  const datos = leerDatos_(hoja, cols.length);
  const indice = new Map(datos.map((r, i) => [String(r[0]), i]));
  filas.forEach(f => {
    const i = indice.get(f[0]);
    if (i === undefined) {
      indice.set(f[0], datos.length);
      datos.push(f);
    } else {
      datos[i] = f;
    }
  });
  hoja.getRange(2, 1, datos.length, cols.length).setValues(datos);
}

// ───────────────────────── Utilidades ─────────────────────────

function opciones_() {
  const token = PropertiesService.getScriptProperties().getProperty('COC_API_KEY');
  if (!token) {
    throw new Error('Falta la propiedad COC_API_KEY (Configuración del proyecto → Propiedades de la secuencia de comandos).');
  }
  return { headers: { Authorization: 'Bearer ' + token.trim() }, muteHttpExceptions: true };
}

function api_(ruta) {
  return respuesta_(UrlFetchApp.fetch(API_BASE + ruta, opciones_()), ruta);
}

/** Varias consultas en paralelo. Si alguna falla, devuelve null en su lugar. */
function apiVarios_(rutas) {
  if (!rutas.length) return [];
  const op = opciones_();
  return UrlFetchApp.fetchAll(rutas.map(r => Object.assign({ url: API_BASE + r }, op))).map((res, i) => {
    try {
      return respuesta_(res, rutas[i]);
    } catch (e) {
      console.warn(e.message);
      return null;
    }
  });
}

function respuesta_(res, ruta) {
  const codigo = res.getResponseCode();
  if (codigo === 200) return JSON.parse(res.getContentText());
  if (codigo === 404) return null;
  const pistas = {
    403: 'API key inválida, IP no autorizada (debe ser 45.79.218.79) o registro de guerras privado.',
    429: 'Demasiadas consultas; se reintentará en la próxima ejecución.',
    503: 'El juego está en mantenimiento.',
  };
  throw new Error(`API ${codigo} en ${ruta}. ${pistas[codigo] || ''} ${res.getContentText().slice(0, 200)}`);
}

function hoja_(nombre, cols) {
  const ss = SpreadsheetApp.getActiveSpreadsheet();
  // Busca también sin distinguir mayúsculas ni espacios al final ("resultados ", "RESULTADOS")
  const buscar = () => ss.getSheetByName(nombre) ||
    ss.getSheets().find(h => h.getName().trim().toLowerCase() === nombre.toLowerCase()) || null;
  let hoja = buscar();
  if (!hoja) {
    try {
      hoja = ss.insertSheet(nombre, ss.getNumSheets());
    } catch (e) {
      // Otra ejecución (el dashboard o un activador) la creó al mismo tiempo: se usa esa
      SpreadsheetApp.flush();
      hoja = buscar();
      if (!hoja) throw e;
    }
  }
  if (hoja.getLastRow() === 0) {
    hoja.getRange(1, 1, 1, cols.length).setValues([cols]).setFontWeight('bold');
    hoja.setFrozenRows(1);
  }
  return hoja;
}

function leerDatos_(hoja, nCols) {
  const n = hoja.getLastRow() - 1;
  return n > 0 ? hoja.getRange(2, 1, n, nCols).getValues() : [];
}

function conLock_(fn) {
  const lock = LockService.getScriptLock();
  if (!lock.tryLock(30000)) {
    console.warn('Hay otra actualización en curso; se omite esta.');
    return;
  }
  try {
    fn();
  } finally {
    lock.releaseLock();
  }
}

function logro_(jugador, nombre) {
  const a = (jugador.achievements || []).find(x => x.name === nombre);
  return a ? a.value : '';
}

/** "20261007T120000.000Z" → Date */
function parseFecha_(s) {
  const m = s && s.match(/^(\d{4})(\d{2})(\d{2})T(\d{2})(\d{2})(\d{2})/);
  return m ? new Date(Date.UTC(+m[1], m[2] - 1, +m[3], +m[4], +m[5], +m[6])) : '';
}

/**
 * Temporada como texto, sin recortar: en la liga es "2026-10-01" (como la entrega la API) y en guerras normales "2026-10".
 * Si Sheets llegó a convertirla en fecha, la vuelve a texto.
 */
function temporada_(v) {
  if (v instanceof Date) {
    return Utilities.formatDate(v, SpreadsheetApp.getActiveSpreadsheet().getSpreadsheetTimeZone(), 'yyyy-MM-dd');
  }
  return String(v);
}

/** 5400000 → "1 h 30 min" */
function duracion_(ms) {
  const h = Math.floor(ms / 36e5);
  const min = Math.floor((ms % 36e5) / 6e4);
  return h > 0 ? `${h} h ${min} min` : `${min} min`;
}

/** JSON guardado en una celda; si está vacía o es inválida, devuelve `porDefecto`. */
function jsonSeguro_(texto, porDefecto) {
  try {
    return texto ? JSON.parse(texto) : porDefecto;
  } catch (e) {
    return porDefecto;
  }
}

function indices_(cols) {
  return Object.fromEntries(cols.map((c, i) => [c, i]));
}

function enc_(tag) {
  return encodeURIComponent(tag);
}
