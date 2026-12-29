import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/models.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/clan_store.dart';
import '../../data/supabase_sesion.dart';

final _sesion = SesionSupabase.instancia;

void _aviso(BuildContext context, String texto) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(texto)));

/// "Este soy yo": el miembro elige su cuenta del clan.
class EsteSoyYoPage extends StatefulWidget {
  const EsteSoyYoPage({super.key});

  @override
  State<EsteSoyYoPage> createState() => _EsteSoyYoPageState();
}

class _EsteSoyYoPageState extends State<EsteSoyYoPage> {
  String _filtro = '';

  Future<void> _elegir(Miembro m) async {
    try {
      await _sesion.guardarMiTag(m.tag);
      if (!mounted) return;
      _aviso(context, 'Listo: eres ${m.nombre}');
      context.pop();
    } catch (e) {
      if (mounted) _aviso(context, 'No se pudo guardar: ${mensajeError(e)}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final miembros = [...?ClanScope.of(context).datos?.miembros]..sort((a, b) => a.nombre.toLowerCase().compareTo(b.nombre.toLowerCase()));
    final f = _filtro.toLowerCase();
    final lista = miembros.where((m) => m.nombre.toLowerCase().contains(f) || m.tag.toLowerCase().contains(f));

    return PantallaDetalle(titulo: 'Este soy yo', hijos: [
      Text('Elige tu cuenta principal del clan. Sirve para tus metas y tus avisos.', style: context.txt.bodyMedium),
      const SizedBox(height: 12),
      TextField(
        decoration: const InputDecoration(hintText: 'Buscar por nombre o tag', prefixIcon: Icon(Icons.search)),
        onChanged: (t) => setState(() => _filtro = t),
      ),
      const SizedBox(height: 12),
      Tarjeta(padding: const EdgeInsets.symmetric(horizontal: 16), children: [
        for (final m in lista)
          FilaLista(
            titulo: m.nombre,
            detalle: '${m.tag} · ${m.rol}',
            final_: InsigniaTH(m.th),
            onTap: () => _elegir(m),
          ),
      ]),
    ]);
  }
}

/// Teléfono viejo: muestra el código y el QR para pasar la sesión.
class PasarTelefonoPage extends StatefulWidget {
  const PasarTelefonoPage({super.key});

  @override
  State<PasarTelefonoPage> createState() => _PasarTelefonoPageState();
}

class _PasarTelefonoPageState extends State<PasarTelefonoPage> {
  String? _codigo, _error;
  DateTime? _vence;
  Timer? _reloj;

  @override
  void initState() {
    super.initState();
    _generar();
    _reloj = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
  }

  @override
  void dispose() {
    _reloj?.cancel();
    super.dispose();
  }

  Future<void> _generar() async {
    setState(() => _codigo = _error = null);
    try {
      final c = await _sesion.crearTraspaso();
      setState(() {
        _codigo = c;
        _vence = DateTime.now().add(const Duration(minutes: 10));
      });
    } catch (e) {
      setState(() => _error = mensajeError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final resta = _vence?.difference(DateTime.now());
    final vencido = resta != null && resta.isNegative;
    final reloj = resta == null || vencido
        ? ''
        : '${resta.inMinutes}:${(resta.inSeconds % 60).toString().padLeft(2, '0')}';

    return PantallaDetalle(titulo: 'Pasar a otro teléfono', hijos: [
      Text(
        'En el teléfono nuevo abre Ajustes → Traer de otro teléfono y escanea este código. '
        'Tu perfil, metas, avisos y rol pasarán allá. No compartas este código con nadie.',
        style: context.txt.bodyMedium,
      ),
      const SizedBox(height: 16),
      Tarjeta(children: [
        if (_error != null)
          Text('No se pudo generar: $_error', style: context.txt.bodyMedium)
        else if (_codigo == null)
          const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
        else ...[
          Center(
            child: Opacity(
              opacity: vencido ? 0.2 : 1,
              child: QrImageView(data: '$prefijoTraspaso$_codigo', size: 220, backgroundColor: Colors.white),
            ),
          ),
          const SizedBox(height: 12),
          Center(child: SelectableText(_codigo!, style: context.txt.headlineMedium)),
          const SizedBox(height: 4),
          Center(child: Text(vencido ? 'Venció' : 'Vence en $reloj', style: context.txt.bodySmall)),
        ],
      ]),
      const SizedBox(height: 12),
      OutlinedButton(onPressed: _generar, child: const Text('Generar otro código')),
    ]);
  }
}

/// Teléfono nuevo: escanea o escribe el código del teléfono viejo.
class TraerTelefonoPage extends StatefulWidget {
  const TraerTelefonoPage({super.key});

  @override
  State<TraerTelefonoPage> createState() => _TraerTelefonoPageState();
}

class _TraerTelefonoPageState extends State<TraerTelefonoPage> {
  final _texto = TextEditingController();
  bool _enviando = false;

  @override
  void dispose() {
    _texto.dispose();
    super.dispose();
  }

  Future<void> _canjear(String codigo) async {
    if (_enviando || codigo.trim().isEmpty) return;
    setState(() => _enviando = true);
    try {
      await _sesion.canjearTraspaso(codigo.trim());
      if (!mounted) return;
      _aviso(context, 'Listo: tus datos ya están en este teléfono');
      context.pop();
    } catch (e) {
      if (mounted) _aviso(context, 'No se pudo: ${mensajeError(e)}');
    } finally {
      if (mounted) setState(() => _enviando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PantallaDetalle(titulo: 'Traer de otro teléfono', hijos: [
      Text(
        'En el teléfono viejo abre Ajustes → Pasar a otro teléfono y escanea su código. '
        'Lo que tengas en este teléfono se reemplaza por lo del viejo.',
        style: context.txt.bodyMedium,
      ),
      const SizedBox(height: 16),
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 260,
          child: MobileScanner(
            onDetect: (captura) {
              final valor = captura.barcodes.firstOrNull?.rawValue;
              if (valor != null && valor.startsWith(prefijoTraspaso)) _canjear(valor);
            },
          ),
        ),
      ),
      const SizedBox(height: 16),
      TextField(
        controller: _texto,
        textCapitalization: TextCapitalization.characters,
        decoration: const InputDecoration(hintText: 'O escribe el código'),
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed: _enviando ? null : () => _canjear(_texto.text),
        child: Text(_enviando ? 'Pasando…' : 'Traer mis datos'),
      ),
    ]);
  }
}
