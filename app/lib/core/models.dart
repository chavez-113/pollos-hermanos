// Modelos del JSON de `datosDashboard()` (Codigo.gs). Los nombres siguen los del JSON, en español.
// Las fechas llegan en milisegundos epoch y se convierten a DateTime.

typedef Json = Map<String, dynamic>;

int _i(Object? v, [int def = 0]) => v is num ? v.toInt() : int.tryParse('$v') ?? def;
int? _iN(Object? v) => v == null || v == '' ? null : (v is num ? v.toInt() : int.tryParse('$v'));
double? _dN(Object? v) => v == null || v == '' ? null : (v is num ? v.toDouble() : double.tryParse('$v'));
double _d(Object? v) => _dN(v) ?? 0;
String _s(Object? v) => v == null ? '' : '$v';
DateTime? _f(Object? v) => v is num ? DateTime.fromMillisecondsSinceEpoch(v.toInt()) : null;
List<Json> _l(Object? v) => v is List ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList() : const [];
Json _m(Object? v) => v is Map ? v.cast<String, dynamic>() : const {};

/// Estados de guerra tal como los guarda el Apps Script.
class EstadoGuerra {
  static const preparacion = 'Preparación', enCurso = 'En curso', terminada = 'Terminada';
}

/// Un ataque: [posición del rival, TH del rival, estrellas, % destrucción].
class Ataque {
  Ataque(this.posRival, this.thRival, this.estrellas, this.destruccion);
  final int? posRival, thRival;
  final int estrellas;
  final double destruccion;

  factory Ataque.fromJson(Object? v) {
    final l = v is List ? v : const [];
    Object? at(int i) => i < l.length ? l[i] : null;
    return Ataque(_iN(at(0)), _iN(at(1)), _i(at(2)), _d(at(3)));
  }
}

class JugadorGuerra {
  JugadorGuerra.fromJson(Json j)
      : tag = _s(j['tag']),
        nombre = _s(j['nombre']),
        th = _i(j['th']),
        pos = _i(j['pos']),
        usados = _i(j['usados']),
        disponibles = _i(j['disponibles']),
        estrellas = _i(j['estrellas']),
        destruccion = _dN(j['destruccion']),
        detalle = (j['detalle'] is List ? j['detalle'] as List : const []).map(Ataque.fromJson).toList(),
        vecesAtacado = _iN(j['vecesAtacado']),
        estrellasRecibidas = _iN(j['estrellasRecibidas']),
        destruccionRecibida = _dN(j['destruccionRecibida']);

  final String tag, nombre;
  final int th, pos, usados, disponibles, estrellas;
  final double? destruccion;
  final List<Ataque> detalle;
  final int? vecesAtacado, estrellasRecibidas;
  final double? destruccionRecibida;

  int get usadosValidos => usados < disponibles ? usados : disponibles;
  bool get completo => usados >= disponibles;
}

/// Marcador de una guerra terminada (hoja Resultados).
class Marcador {
  Marcador.fromJson(Json j)
      : resultado = _s(j['resultado']),
        estrellas = _i(j['estrellas']),
        estrellasRival = _i(j['estrellasRival']),
        destruccion = _d(j['destruccion']),
        destruccionRival = _d(j['destruccionRival']),
        ataquesRival = _i(j['ataquesRival']);

  /// 'victoria', 'derrota', 'empate' o ''.
  final String resultado;
  final int estrellas, estrellasRival, ataquesRival;
  final double destruccion, destruccionRival;
}

class Guerra {
  Guerra.fromJson(Json j)
      : tipo = _s(j['tipo']),
        temporada = _s(j['temporada']),
        rival = _s(j['rival']),
        estado = _s(j['estado']),
        inicio = _f(j['inicio']),
        fin = _f(j['fin']),
        jugadores = _l(j['jugadores']).map(JugadorGuerra.fromJson).toList(),
        marcador = j['marcador'] is Map ? Marcador.fromJson(_m(j['marcador'])) : null;

  /// 'Normal' o 'Liga'.
  final String tipo, temporada, rival, estado;
  final DateTime? inicio, fin;
  final List<JugadorGuerra> jugadores;
  final Marcador? marcador;

  bool get esLiga => tipo == 'Liga';
  bool get enPreparacion => estado == EstadoGuerra.preparacion;
  bool get enCurso => estado == EstadoGuerra.enCurso;
  bool get terminada => estado == EstadoGuerra.terminada;
  int get ataquesTotales => jugadores.fold(0, (s, j) => s + j.disponibles);
  int get ataquesUsados => jugadores.fold(0, (s, j) => s + j.usadosValidos);
  int get estrellas => jugadores.fold(0, (s, j) => s + j.estrellas);
}

class ClanInfo {
  ClanInfo.fromJson(Json j)
      : nombre = _s(j['nombre']).isEmpty ? 'Pollos Hermanos' : _s(j['nombre']),
        nivel = _iN(j['nivel']),
        insignia = j['insignia'] as String?,
        miembros = _iN(j['miembros']),
        victorias = _iN(j['victorias']),
        racha = _iN(j['racha']),
        ligaGuerra = j['ligaGuerra'] as String?;

  final String nombre;
  final int? nivel, miembros, victorias, racha;
  final String? insignia, ligaGuerra;
}

class Ranked {
  Ranked.fromJson(Json j)
      : nombre = _s(j['nombre']),
        id = _i(j['id']),
        icono = _s(j['icono']);
  final String nombre, icono;
  final int id;
}

class Miembro {
  Miembro.fromJson(Json j)
      : tag = _s(j['tag']),
        nombre = _s(j['nombre']),
        rol = _s(j['rol']),
        th = _i(j['th']),
        nivel = _i(j['nivel']),
        donadas = _i(j['donadas']),
        recibidas = _i(j['recibidas']),
        estrellasGuerra = _i(j['estrellasGuerra']),
        juegos = _i(j['juegos']),
        primeraVez = _f(j['primeraVez']),
        ultimaActividad = _f(j['ultimaActividad']),
        dias = _iN(j['dias']),
        preferencia = _s(j['preferencia']),
        aporteCapital = _i(j['aporteCapital']),
        heroes = _m(j['heroes']).map((k, v) => MapEntry(k, _i(v))),
        ejercito = _m(j['ejercito']).map((k, v) => MapEntry(k, _i(v))),
        trofeos = _i(j['trofeos']),
        entrada = _f(j['entrada']),
        whatsapp = j['whatsapp'] == true,
        pruebaDesde = _f(j['pruebaDesde']),
        donadasAnterior = _iN(j['donadasAnterior']),
        ranked = j['ranked'] is Map ? Ranked.fromJson(_m(j['ranked'])) : null;

  final String tag, nombre, rol, preferencia;
  final int th, nivel, donadas, recibidas, estrellasGuerra, juegos, aporteCapital, trofeos;
  final DateTime? primeraVez, ultimaActividad, entrada, pruebaDesde;

  /// Días sin actividad detectada (null si no hay datos).
  final int? dias, donadasAnterior;
  final Map<String, int> heroes, ejercito;
  final bool whatsapp;
  final Ranked? ranked;
}

/// Una guerra en el historial de un jugador (para su perfil).
class RegistroJugador {
  RegistroJugador.fromJson(Json j)
      : tipo = _s(j['tipo']),
        temporada = _s(j['temporada']),
        rival = _s(j['rival']),
        estado = _s(j['estado']),
        inicio = _f(j['inicio']),
        nombre = _s(j['nombre']),
        th = _i(j['th']),
        pos = _i(j['pos']),
        usados = _i(j['usados']),
        disponiblesTotal = _i(j['disponibles']),
        estrellas = _i(j['estrellas']),
        destruccion = _dN(j['destruccion']),
        vecesAtacado = _iN(j['vecesAtacado']),
        estrellasRecibidas = _iN(j['estrellasRecibidas']),
        destruccionRecibida = _dN(j['destruccionRecibida']),
        resultado = _s(j['resultado']),
        justificados = _i(j['justificados']);

  final String tipo, temporada, rival, estado, nombre, resultado;
  final DateTime? inicio;
  final int th, pos, usados, estrellas, justificados;

  /// Ataques que tenía en el juego.
  final int disponiblesTotal;
  final double? destruccion, destruccionRecibida;
  final int? vecesAtacado, estrellasRecibidas;

  /// Igual que el dashboard: en una guerra normal ganada en que usó al menos 1 ataque,
  /// el que le faltó no cuenta como disponible en ningún cálculo.
  int get disponibles => disponiblesTotal - justificados;
  bool get terminada => estado == EstadoGuerra.terminada;
}

class RondaLiga {
  RondaLiga.fromJson(Json j)
      : rival = _s(j['rival']),
        estado = _s(j['estado']),
        usados = _i(j['usados']),
        total = _i(j['total']),
        estrellas = _i(j['estrellas']);
  final String rival, estado;
  final int usados, total, estrellas;
}

/// Una fila del ranking del clan en una temporada de liga.
class FilaRankingLiga {
  FilaRankingLiga.fromJson(Json j)
      : tag = _s(j['tag']),
        nombre = _s(j['nombre']),
        th = _i(j['th']),
        estrellas = _i(j['estrellas']),
        destruccion = _d(j['destruccion']),
        ataques = _i(j['ataques']),
        rondas = _i(j['rondas']),
        perdidos = _i(j['perdidos']);
  final String tag, nombre;
  final int th, estrellas, ataques, rondas, perdidos;
  final double destruccion;
}

/// Liga más reciente (`liga`).
class Liga {
  Liga.fromJson(Json j)
      : temporada = _s(j['temporada']),
        rondas = _l(j['rondas']).map(RondaLiga.fromJson).toList(),
        tabla = _l(j['tabla']).map(FilaRankingLiga.fromJson).toList();
  final String temporada;
  final List<RondaLiga> rondas;
  final List<FilaRankingLiga> tabla;
}

class ResultadoRondaLiga {
  ResultadoRondaLiga.fromJson(Json j)
      : ronda = _i(j['ronda']),
        rival = _s(j['rival']),
        estado = _s(j['estado']),
        resultado = _s(j['resultado']),
        estrellas = _i(j['estrellas']),
        estrellasRival = _i(j['estrellasRival']),
        destruccion = _d(j['destruccion']),
        destruccionRival = _d(j['destruccionRival']),
        ataques = _i(j['ataques']),
        tamano = _i(j['tamano']);
  final int ronda, estrellas, estrellasRival, ataques, tamano;
  final String rival, estado, resultado;
  final double destruccion, destruccionRival;
}

class FilaGrupoLiga {
  FilaGrupoLiga.fromJson(Json j)
      : tag = _s(j['tag']),
        nombre = _s(j['nombre']),
        insignia = j['insignia'] as String?,
        estrellas = _i(j['estrellas']),
        destruccion = _d(j['destruccion']),
        victorias = _i(j['victorias']),
        derrotas = _i(j['derrotas']),
        empates = _i(j['empates']);
  final String tag, nombre;
  final String? insignia;
  final int estrellas, victorias, derrotas, empates;
  final double destruccion;
}

/// Resultado de nuestras rondas y tabla del grupo (`ligaEstado`).
class LigaEstado {
  LigaEstado.fromJson(Json j)
      : temporada = _s(j['temporada']),
        rondas = _l(j['rondas']).map(ResultadoRondaLiga.fromJson).toList(),
        tabla = _l(j['tabla']).map(FilaGrupoLiga.fromJson).toList();
  final String temporada;
  final List<ResultadoRondaLiga> rondas;
  final List<FilaGrupoLiga> tabla;
}

/// Ataque de una ronda de liga: [tag, nombre, pos, TH, pos rival, TH rival, estrellas, % destrucción].
class AtaqueRonda {
  AtaqueRonda.fromJson(Object? v)
      : tag = _s(_at(v, 0)),
        nombre = _s(_at(v, 1)),
        pos = _i(_at(v, 2)),
        th = _i(_at(v, 3)),
        posRival = _iN(_at(v, 4)),
        thRival = _iN(_at(v, 5)),
        estrellas = _iN(_at(v, 6)),
        destruccion = _dN(_at(v, 7));
  static Object? _at(Object? v, int i) => v is List && i < v.length ? v[i] : null;
  final String tag, nombre;
  final int pos, th;
  final int? posRival, thRival, estrellas;
  final double? destruccion;
}

class DetalleRonda {
  DetalleRonda.fromJson(Json j)
      : temporada = _s(j['temporada']),
        ataques = (j['ataques'] is List ? j['ataques'] as List : const []).map(AtaqueRonda.fromJson).toList();
  final String temporada;
  final List<AtaqueRonda> ataques;
}

class TemporadaLiga {
  TemporadaLiga.fromJson(Json j)
      : temporada = _s(j['temporada']),
        rondas = _l(j['rondas']).map(Guerra.fromJson).toList(),
        tabla = _l(j['tabla']).map(FilaRankingLiga.fromJson).toList();
  final String temporada;
  final List<Guerra> rondas;
  final List<FilaRankingLiga> tabla;
}

class ResumenTemporadaLiga {
  ResumenTemporadaLiga.fromJson(Json j)
      : temporada = _s(j['temporada']),
        rondas = _i(j['rondas']),
        estrellas = _i(j['estrellas']),
        usados = _i(j['usados']),
        disponibles = _i(j['disponibles']),
        posicion = _iN(j['posicion']),
        de = _iN(j['de']),
        liga = _s(j['liga']),
        victorias = _iN(j['victorias']),
        derrotas = _iN(j['derrotas']),
        empates = _iN(j['empates']);
  final String temporada, liga;
  final int rondas, estrellas, usados, disponibles;
  final int? posicion, de, victorias, derrotas, empates;
}

class InscritoLiga {
  InscritoLiga.fromJson(Json j)
      : tag = _s(j['tag']),
        nombre = _s(j['nombre']),
        th = _i(j['th']);
  final String tag, nombre;
  final int th;
}

class RosterLiga {
  RosterLiga.fromJson(Json j)
      : temporada = _s(j['temporada']),
        miembros = _l(j['miembros']).map(InscritoLiga.fromJson).toList();
  final String temporada;
  final List<InscritoLiga> miembros;
}

class ParticipanteCapital {
  ParticipanteCapital.fromJson(Json j)
      : tag = _s(j['tag']),
        nombre = _s(j['nombre']),
        ataques = _i(j['ataques']),
        limite = _i(j['limite']),
        oro = _i(j['oro']);
  final String tag, nombre;
  final int ataques, limite, oro;
}

/// Un fin de semana de asaltos de la capital.
class FinDeSemana {
  FinDeSemana.fromJson(Json j)
      : inicio = _f(j['inicio']),
        fin = _f(j['fin']),
        estado = _s(j['estado']),
        oro = _iN(j['oro']),
        ataques = _iN(j['ataques']),
        distritos = _iN(j['distritos']),
        raids = _iN(j['raids']),
        medallas = _iN(j['medallas']),
        participantes = _l(j['participantes']).map(ParticipanteCapital.fromJson).toList();
  final DateTime? inicio, fin;

  /// 'En curso' o 'Terminado'.
  final String estado;
  final int? oro, ataques, distritos, raids, medallas;
  final List<ParticipanteCapital> participantes;
  bool get enCurso => estado == 'En curso';
}

class ResumenGuerra {
  ResumenGuerra.fromJson(Json j)
      : tipo = _s(j['tipo']),
        rival = _s(j['rival']),
        inicio = _f(j['inicio']),
        jugadores = _i(j['jugadores']),
        usados = _i(j['usados']),
        disponibles = _i(j['disponibles']),
        estrellas = _i(j['estrellas']);
  final String tipo, rival;
  final DateTime? inicio;
  final int jugadores, usados, disponibles, estrellas;
}

/// Alineación del rival de una guerra activa.
class RivalGuerra {
  RivalGuerra.fromJson(Json j)
      : rival = _s(j['rival']),
        inicio = _f(j['inicio']),
        nivel = _iN(j['nivel']),
        insignia = j['insignia'] as String?,
        miembros = (j['miembros'] is List ? j['miembros'] as List : const [])
            .map((m) => BaseRival(_i(AtaqueRonda._at(m, 0)), _i(AtaqueRonda._at(m, 1)), _s(AtaqueRonda._at(m, 2))))
            .toList();
  final String rival;
  final DateTime? inicio;
  final int? nivel;
  final String? insignia;
  final List<BaseRival> miembros;
}

class BaseRival {
  BaseRival(this.pos, this.th, this.nombre);
  final int pos, th;
  final String nombre;
}

class Movimiento {
  Movimiento.fromJson(Json j)
      : fecha = _f(j['fecha']),
        tipo = _s(j['tipo']),
        tag = _s(j['tag']),
        nombre = _s(j['nombre']),
        th = _iN(j['th']);

  /// 'Entró', 'Volvió' o 'Se fue'.
  final String tipo, tag, nombre;
  final DateTime? fecha;
  final int? th;
}

class Novedad {
  Novedad.fromJson(Json j)
      : fecha = _f(j['fecha']),
        tipo = _s(j['tipo']),
        tag = _s(j['tag']),
        nombre = _s(j['nombre']),
        detalle = _m(j['detalle']);

  /// 'entro', 'volvio', 'salio', 'th', 'rol' o 'heroe'.
  final String tipo, tag, nombre;
  final DateTime? fecha;

  /// th, antes/ahora (rol), heroe/nivel.
  final Json detalle;
}

class CuentaRef {
  CuentaRef.fromJson(Json j)
      : tag = j['tag'] as String?,
        nombre = _s(j['nombre']);
  final String? tag;
  final String nombre;
}

class Multicuenta {
  Multicuenta.fromJson(Json j)
      : secundaria = CuentaRef.fromJson(_m(j['secundaria'])),
        principal = CuentaRef.fromJson(_m(j['principal']));
  final CuentaRef secundaria, principal;
}

class Base {
  Base.fromJson(Json j)
      : th = _i(j['th']),
        tipo = _s(j['tipo']),
        nombre = _s(j['nombre']),
        link = _s(j['link']),
        notas = _s(j['notas']),
        imagen = _s(j['imagen']);
  final int th;
  final String tipo, nombre, link, notas, imagen;
}

/// Todo lo que entrega `GET /exec?formato=json`.
class DatosClan {
  DatosClan.fromJson(Json j)
      : clanTag = _s(j['clanTag']),
        clan = ClanInfo.fromJson(_m(j['clan'])),
        actualizado = _f(j['actualizado']),
        // La hoja puede dejar guerras "pegadas" en Preparación/En curso que ya terminaron hace días:
        // una guerra cuya hora de fin ya pasó no se muestra como activa.
        activas = _l(j['activas'])
            .map(Guerra.fromJson)
            .where((w) => w.fin == null || w.fin!.isAfter(DateTime.now()))
            .toList(),
        ultima = j['ultima'] is Map ? Guerra.fromJson(_m(j['ultima'])) : null,
        ultimaNormal = j['ultimaNormal'] is Map ? Guerra.fromJson(_m(j['ultimaNormal'])) : null,
        rosterLiga = j['rosterLiga'] is Map ? RosterLiga.fromJson(_m(j['rosterLiga'])) : null,
        ligaEstado = j['ligaEstado'] is Map ? LigaEstado.fromJson(_m(j['ligaEstado'])) : null,
        ligaDetalle = _m(j['ligaDetalle'])
            .map((k, v) => MapEntry(int.tryParse(k) ?? -1, DetalleRonda.fromJson(_m(v)))),
        ligasHistorial = _l(j['ligasHistorial']).map(ResumenTemporadaLiga.fromJson).toList(),
        capital = _l(j['capital']).map(FinDeSemana.fromJson).toList(),
        resumenGuerras = _l(j['resumenGuerras']).map(ResumenGuerra.fromJson).toList(),
        historialNormal = _l(j['historialNormal']).map(Guerra.fromJson).toList(),
        temporadasLiga = _l(j['temporadasLiga']).map(TemporadaLiga.fromJson).toList(),
        multicuentas = _l(j['multicuentas']).map(Multicuenta.fromJson).toList(),
        movimientos = _l(j['movimientos']).map(Movimiento.fromJson).toList(),
        novedades = _l(j['novedades']).map(Novedad.fromJson).toList(),
        degradados = _m(j['degradados']).map((k, v) => MapEntry(k, _i(v))),
        rivales = _l(j['rivales']).map(RivalGuerra.fromJson).toList(),
        bases = _l(j['bases']).map(Base.fromJson).toList(),
        aportesDesde = _f(j['aportesDesde']),
        liga = j['liga'] is Map ? Liga.fromJson(_m(j['liga'])) : null,
        miembros = _l(j['miembros']).map(Miembro.fromJson).toList(),
        historial = _m(j['historial'])
            .map((k, v) => MapEntry(k, _l(v).map(RegistroJugador.fromJson).toList())),
        estrellasClan = _m(j['estrellasClan']).map((k, v) => MapEntry(k, _i(v)));

  final String clanTag;
  final ClanInfo clan;
  final DateTime? actualizado, aportesDesde;
  final List<Guerra> activas;
  final Guerra? ultima, ultimaNormal;
  final RosterLiga? rosterLiga;
  final LigaEstado? ligaEstado;

  /// Detalle de cada ronda de liga, por número de ronda (0 = primera).
  final Map<int, DetalleRonda> ligaDetalle;
  final List<ResumenTemporadaLiga> ligasHistorial;
  final List<FinDeSemana> capital;
  final List<ResumenGuerra> resumenGuerras;
  final List<Guerra> historialNormal;
  final List<TemporadaLiga> temporadasLiga;
  final List<Multicuenta> multicuentas;
  final List<Movimiento> movimientos;
  final List<Novedad> novedades;

  /// Cuántas veces bajó cada tag de Veterano a Miembro.
  final Map<String, int> degradados;
  final List<RivalGuerra> rivales;
  final List<Base> bases;
  final Liga? liga;
  final List<Miembro> miembros;

  /// Las 40 guerras más recientes de cada tag.
  final Map<String, List<RegistroJugador>> historial;
  final Map<String, int> estrellasClan;

  Miembro? miembro(String tag) {
    for (final m in miembros) {
      if (m.tag == tag) return m;
    }
    return null;
  }
}
