import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const kNavy = Color(0xFF0F1B2D);
const kOrange = Color(0xFFF97D1F);
const kBg = Color(0xFFF5F3EF);
const kRed = Color(0xFFE53935);

final _supabase = Supabase.instance.client;

String f(double v) => v.toString().replaceAll('.', ',');
String kg(num v) => v.round().toString().replaceAllMapped(
  RegExp(r'(\d)(?=(\d{3})+$)'),
  (m) => '${m[1]} ',
);

String? validarPasswordForte(String password) {
  if (password.length < 8) {
    return 'A password deve ter pelo menos 8 caracteres.';
  }
  if (!RegExp(r'[A-Z]').hasMatch(password)) {
    return 'A password deve incluir pelo menos uma letra maiúscula.';
  }
  if (!RegExp(r'[^A-Za-z0-9]').hasMatch(password)) {
    return 'A password deve incluir pelo menos um símbolo (ex.: . ou ,).';
  }
  return null;
}

class _DataNascimentoFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digitsOnly = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    final clamped = digitsOnly.length > 8
        ? digitsOnly.substring(0, 8)
        : digitsOnly;

    final buffer = StringBuffer();
    for (int i = 0; i < clamped.length; i++) {
      buffer.write(clamped[i]);
      if ((i == 1 || i == 3) && i != clamped.length - 1) {
        buffer.write('/');
      }
    }

    final formatted = buffer.toString();
    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

// ---------- widgets partilhados ----------
class Header extends StatelessWidget {
  final String title;
  const Header(this.title, {super.key});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    color: kNavy,
    padding: EdgeInsets.fromLTRB(
      20,
      MediaQuery.of(context).padding.top + 14,
      20,
      12,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: List.generate(
            10,
            (_) => Expanded(
              child: Container(
                height: 4,
                margin: const EdgeInsets.only(right: 6),
                color: kOrange,
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class Box extends StatelessWidget {
  final Widget child;
  final Color color;
  final Color? border;
  final EdgeInsets pad;
  const Box({
    super.key,
    required this.child,
    this.color = Colors.white,
    this.border,
    this.pad = const EdgeInsets.all(14),
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: pad,
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(18),
      border: border == null ? null : Border.all(color: border!, width: 1.5),
    ),
    child: child,
  );
}

class OsmMap extends StatelessWidget {
  final LatLng center;
  final double zoom;
  final List<LatLng> line;
  const OsmMap({
    super.key,
    required this.center,
    required this.zoom,
    this.line = const [],
  });

  @override
  Widget build(BuildContext context) {
    final cameraFit = line.length >= 2
        ? CameraFit.bounds(
            bounds: LatLngBounds.fromPoints(line),
            padding: const EdgeInsets.all(28),
          )
        : null;

    return FlutterMap(
      key: ValueKey('${line.length}_${center.latitude}_${center.longitude}'),
      options: MapOptions(
        initialCenter: center,
        initialZoom: zoom,
        initialCameraFit: cameraFit,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'pt.truckway.app',
        ),
        if (line.isNotEmpty) ...[
          PolylineLayer(
            polylines: [Polyline(points: line, strokeWidth: 5, color: kOrange)],
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: line.first,
                width: 24,
                height: 24,
                child: const Icon(
                  Icons.trip_origin,
                  color: Colors.green,
                  size: 20,
                ),
              ),
              Marker(
                point: line.last,
                width: 28,
                height: 28,
                child: const Icon(Icons.location_on, color: kRed, size: 26),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

// ---------- Mapa ----------
class MapaScreen extends StatelessWidget {
  final VoidCallback onPlan;
  const MapaScreen({super.key, required this.onPlan});
  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const OsmMap(center: LatLng(38.9, -9.0), zoom: 9),
      SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: GestureDetector(
            onTap: onPlan,
            child: const Box(
              pad: EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.search),
                  SizedBox(width: 10),
                  Text('Para onde vai hoje?', style: TextStyle(fontSize: 16)),
                ],
              ),
            ),
          ),
        ),
      ),
      Positioned(
        left: 16,
        right: 16,
        bottom: 16,
        child: Box(
          color: kNavy,
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/logo.png',
                  width: 36,
                  height: 36,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Pronto para a estrada',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Planeie a próxima viagem',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              FloatingActionButton.small(
                onPressed: onPlan,
                backgroundColor: kOrange,
                child: const Icon(Icons.navigation, color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}

// ---------- Planear viagem ----------
class PlanearScreen extends StatefulWidget {
  const PlanearScreen({super.key});
  @override
  State<PlanearScreen> createState() => _PlanearScreenState();
}

class _PlanearScreenState extends State<PlanearScreen> {
  final _origem = TextEditingController(text: 'Lisboa');
  final _dest = TextEditingController(text: 'Madrid, Espanha');
  final _camiao = TextEditingController(text: '12000');
  final _carga = TextEditingController(text: '0');
  final _alt = TextEditingController(text: '4,3');
  final _larg = TextEditingController(text: '2,55');
  final _comp = TextEditingController(text: '16,5');

  double _n(TextEditingController c) =>
      double.tryParse(c.text.replaceAll(',', '.')) ?? 0;

  @override
  void initState() {
    super.initState();
    App.reuse.addListener(_aplicar);
  }

  @override
  void dispose() {
    App.reuse.removeListener(_aplicar);
    _origem.dispose();
    _dest.dispose();
    _camiao.dispose();
    _carga.dispose();
    _alt.dispose();
    _larg.dispose();
    _comp.dispose();
    super.dispose();
  }

  void _aplicar() {
    final v = App.reuse.value;
    if (v == null) return;
    setState(() {
      _origem.text = v.origem;
      _dest.text = v.destino;
      _camiao.text = g(v.camiao);
      _carga.text = g(v.carga);
      _alt.text = g(v.altura);
      _larg.text = g(v.largura);
      _comp.text = g(v.comp);
    });
    App.reuse.value = null;
  }

  Widget _campo(String label, TextEditingController c, String un) => Expanded(
    child: Box(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black54,
              fontWeight: FontWeight.w600,
            ),
          ),
          TextField(
            controller: c,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            decoration: InputDecoration(
              border: InputBorder.none,
              isDense: true,
              suffixText: un,
            ),
          ),
        ],
      ),
    ),
  );

  Widget _titulo(IconData i, String t) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 18, 0, 8),
    child: Row(
      children: [
        Icon(i, color: kOrange, size: 18),
        const SizedBox(width: 6),
        Text(t, style: const TextStyle(fontWeight: FontWeight.w900)),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final total = _n(_camiao) + _n(_carga);
    return Column(
      children: [
        const Header('Planear viagem'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Box(
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.circle, color: Colors.green, size: 14),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _origem,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              hintText: 'Origem (ex: Porto, Lisboa...)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const Divider(height: 24),
                    Row(
                      children: [
                        const Icon(Icons.location_on, color: kRed, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _dest,
                            decoration: const InputDecoration(
                              border: InputBorder.none,
                              isDense: true,
                              hintText: 'Destino',
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _titulo(Icons.scale, 'PESO'),
              Row(
                children: [
                  _campo('Camião', _camiao, 'kg'),
                  const SizedBox(width: 10),
                  _campo('Carga (0 = vazio)', _carga, 'kg'),
                ],
              ),
              _titulo(Icons.straighten, 'DIMENSÕES'),
              Row(
                children: [
                  _campo('Altura', _alt, 'm'),
                  const SizedBox(width: 10),
                  _campo('Largura', _larg, 'm'),
                  const SizedBox(width: 10),
                  _campo('Compr.', _comp, 'm'),
                ],
              ),
              const SizedBox(height: 16),
              Box(
                color: kNavy,
                child: Row(
                  children: [
                    const Icon(Icons.inventory_2_outlined, color: kOrange),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Peso total',
                          style: TextStyle(color: Colors.white70),
                        ),
                        Text(
                          '${kg(total)} kg',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 54,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kOrange,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onPressed: () {
                    if (_origem.text.trim().isEmpty ||
                        _dest.text.trim().isEmpty) {
                      return;
                    }
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => ResultadosScreen(
                          origem: _origem.text.trim(),
                          destino: _dest.text.trim(),
                          carga: _n(_carga),
                          total: total,
                          altura: _n(_alt),
                          largura: _n(_larg),
                          comp: _n(_comp),
                        ),
                      ),
                    );
                  },
                  child: const Text(
                    'CALCULAR ROTAS',
                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------- Ligação Real ao Supabase ----------
String g(double v) => v == v.roundToDouble() ? v.round().toString() : f(v);

class Viagem {
  final String? id;
  final String origem, destino, data;
  final int km;
  final double carga, camiao, altura, largura, comp;
  bool favorita;
  String? favoritoId;

  Viagem(
    this.origem,
    this.destino,
    this.data,
    this.km,
    this.carga, {
    this.id,
    this.camiao = 12000,
    this.altura = 4.3,
    this.largura = 2.55,
    this.comp = 16.5,
    this.favorita = false,
    this.favoritoId,
  });
}

class TopTripEntry {
  final String origem;
  final String destino;
  final int count;
  final int km;
  final double carga;
  final double camiao;
  final double altura;
  final double largura;
  final double comp;

  const TopTripEntry({
    required this.origem,
    required this.destino,
    required this.count,
    required this.km,
    required this.carga,
    required this.camiao,
    required this.altura,
    required this.largura,
    required this.comp,
  });
}

class App {
  static final user = ValueNotifier<String?>(_supabase.auth.currentUser?.email);
  static String nome =
      _supabase.auth.currentUser?.userMetadata?['name'] ??
      _supabase.auth.currentUser?.userMetadata?['nome'] ??
      (_supabase.auth.currentUser?.email?.split('@').first ?? '');
  static String? avatarUrl =
      _supabase.auth.currentUser?.userMetadata?['avatar_url'] as String?;
  static final profileVersion = ValueNotifier<int>(0);
  static final reuse = ValueNotifier<Viagem?>(null);
  static final tab = ValueNotifier<int>(0);
  static final viagens = ValueNotifier<List<Viagem>>([]);

  static String hojeIso() => DateTime.now().toIso8601String().split('T')[0];

  static String formatarDataPt(String iso) {
    final p = iso.split('-');
    return p.length == 3 ? '${p[2]}/${p[1]}/${p[0]}' : iso;
  }

  static List<TopTripEntry> top3Viagens(List<Viagem> lista) {
    final map = <String, _TripAgg>{};
    for (final v in lista) {
      final key =
          '${v.origem.trim().toLowerCase()}__${v.destino.trim().toLowerCase()}';
      final existing = map[key];
      if (existing == null) {
        map[key] = _TripAgg(v);
      } else {
        existing.count++;
      }
    }
    final entries = map.values
        .map(
          (e) => TopTripEntry(
            origem: e.sample.origem,
            destino: e.sample.destino,
            count: e.count,
            km: e.sample.km,
            carga: e.sample.carga,
            camiao: e.sample.camiao,
            altura: e.sample.altura,
            largura: e.sample.largura,
            comp: e.sample.comp,
          ),
        )
        .toList();
    entries.sort((a, b) => b.count.compareTo(a.count));
    return entries.take(3).toList();
  }

  static Future<void> carregarDadosBD() async {
    final u = _supabase.auth.currentUser;
    if (u == null) return;

    try {
      final prof = await _supabase
          .from('profiles')
          .select('name, avatar_url')
          .eq('id', u.id)
          .maybeSingle();

      if (prof != null) {
        if (prof['name'] != null && prof['name'].toString().trim().isNotEmpty) {
          nome = prof['name'].toString().trim();
        }
        if (prof['avatar_url'] != null &&
            prof['avatar_url'].toString().trim().isNotEmpty) {
          avatarUrl = prof['avatar_url'].toString().trim();
        }
      }
      profileVersion.value++;

      final resViagens = await _supabase
          .from('trips')
          .select()
          .eq('user_id', u.id)
          .order('created_at', ascending: false);

      final resFavs = await _supabase
          .from('favorites')
          .select()
          .eq('user_id', u.id);

      final favList = (resFavs as List).cast<Map<String, dynamic>>();
      final lista = <Viagem>[];

      for (final row in (resViagens as List).cast<Map<String, dynamic>>()) {
        final favMatch = favList
            .where((f) => f['trip_id'] == row['id'])
            .toList();
        final isFav = favMatch.isNotEmpty;
        final favId = isFav ? favMatch.first['id'].toString() : null;

        final cargaVal = (row['cargo_weight'] as num?)?.toDouble() ?? 0;
        final totalVal = (row['truck_weight'] as num?)?.toDouble() ?? 12000;
        final camiaoVal = (totalVal - cargaVal) > 0
            ? (totalVal - cargaVal)
            : 12000.0;

        lista.add(
          Viagem(
            row['origin'] ?? '',
            row['destination'] ?? '',
            formatarDataPt(row['trip_date'] ?? hojeIso()),
            (row['distance_km'] as num?)?.toInt() ?? 0,
            cargaVal,
            id: row['id'].toString(),
            camiao: camiaoVal,
            altura: (row['height'] as num?)?.toDouble() ?? 4.3,
            largura: (row['width'] as num?)?.toDouble() ?? 2.55,
            comp: (row['length'] as num?)?.toDouble() ?? 16.5,
            favorita: isFav,
            favoritoId: favId,
          ),
        );
      }
      viagens.value = lista;
    } catch (e) {
      debugPrint('Erro ao carregar dados do Supabase: $e');
    }
  }

  static Future<void> guardarViagemBD({
    required String origem,
    required String destino,
    required String dataIso,
    required int km,
    required double carga,
    required double camiao,
    required double altura,
    required double largura,
    required double comp,
  }) async {
    final u = _supabase.auth.currentUser;
    if (u == null) return;

    await _supabase.from('trips').insert({
      'user_id': u.id,
      'origin': origem,
      'destination': destino,
      'trip_date': dataIso,
      'distance_km': km,
      'cargo_weight': carga,
      'truck_weight': camiao + carga,
      'height': altura,
      'width': largura,
      'length': comp,
    });

    await carregarDadosBD();
  }

  static Future<void> toggleFavoritoBD(Viagem v) async {
    final u = _supabase.auth.currentUser;
    if (u == null || v.id == null) return;

    if (v.favorita && v.favoritoId != null) {
      await _supabase.from('favorites').delete().eq('id', v.favoritoId!);
    } else {
      await _supabase.from('favorites').insert({
        'user_id': u.id,
        'trip_id': v.id,
        'origin': v.origem,
        'destination': v.destino,
      });
    }
    await carregarDadosBD();
  }

  static Future<void> apagarViagemBD(Viagem v) async {
    if (v.id == null) return;
    await _supabase.from('trips').delete().eq('id', v.id!);
    await carregarDadosBD();
  }

  static Future<void> atualizarNomePerfil(String novoNome) async {
    final u = _supabase.auth.currentUser;
    if (u == null) return;

    final limpo = novoNome.trim();
    await _supabase.from('profiles').upsert({'id': u.id, 'name': limpo});
    await _supabase.auth.updateUser(UserAttributes(data: {'name': limpo}));
    nome = limpo;
    profileVersion.value++;
  }

  static Future<void> atualizarAvatarPerfil(Uint8List bytes, String ext) async {
    final u = _supabase.auth.currentUser;
    if (u == null) return;

    final cleanExt = ext.toLowerCase().replaceAll('.', '');
    final fileExt = cleanExt.isEmpty ? 'jpg' : cleanExt;
    final path =
        '${u.id}/avatar_${DateTime.now().millisecondsSinceEpoch}.$fileExt';

    await _supabase.storage
        .from('avatars')
        .uploadBinary(
          path,
          bytes,
          fileOptions: FileOptions(
            upsert: true,
            contentType: fileExt == 'png' ? 'image/png' : 'image/jpeg',
          ),
        );

    final publicUrl = _supabase.storage.from('avatars').getPublicUrl(path);

    await _supabase.from('profiles').upsert({
      'id': u.id,
      'avatar_url': publicUrl,
    });
    await _supabase.auth.updateUser(
      UserAttributes(data: {'avatar_url': publicUrl}),
    );

    avatarUrl = publicUrl;
    profileVersion.value++;
  }
}

class _TripAgg {
  final Viagem sample;
  int count = 1;
  _TripAgg(this.sample);
}

// ---------- Login / Registo + Código OTP na mesma janela (sem precisar de SMTP) ----------
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _primeiroNome = TextEditingController();
  final _apelido = TextEditingController();
  final _email = TextEditingController();
  final _dataNasc = TextEditingController();
  final _telemovel = TextEditingController();
  final _pass = TextEditingController();
  final _confPass = TextEditingController();
  final _codigoOtp = TextEditingController();

  bool _registo = false;
  bool _aguardarCodigo = false;
  bool _aCarregar = false;
  bool _esconderPass = true;
  bool _esconderConfPass = true;
  String? _erro;
  String? _info;
  String _nomePendente = '';

  @override
  void initState() {
    super.initState();
    if (_supabase.auth.currentUser != null) {
      App.carregarDadosBD();
    }
  }

  @override
  void dispose() {
    _primeiroNome.dispose();
    _apelido.dispose();
    _email.dispose();
    _dataNasc.dispose();
    _telemovel.dispose();
    _pass.dispose();
    _confPass.dispose();
    _codigoOtp.dispose();
    super.dispose();
  }

  Future<void> _escolherDataNascimento() async {
    final agora = DateTime.now();
    final inicial = DateTime(agora.year - 25, agora.month, agora.day);
    final data = await showDatePicker(
      context: context,
      initialDate: inicial,
      firstDate: DateTime(1930),
      lastDate: agora,
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: kOrange,
            onPrimary: Colors.white,
            onSurface: kNavy,
          ),
        ),
        child: child!,
      ),
    );
    if (data != null) {
      final d = data.day.toString().padLeft(2, '0');
      final m = data.month.toString().padLeft(2, '0');
      _dataNasc.text = '$d/$m/${data.year}';
      setState(() {});
    }
  }

  Future<void> _recuperarPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty || !email.contains('@')) {
      setState(
        () => _erro =
            'Introduza o seu email acima para recuperar a palavra-passe.',
      );
      return;
    }

    try {
      await _supabase.auth.resetPasswordForEmail(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Email de recuperação enviado para $email.'),
          backgroundColor: Colors.green,
        ),
      );
    } on AuthException catch (e) {
      if (e.statusCode == '429' ||
          e.message.toLowerCase().contains('rate limit')) {
        setState(
          () => _erro =
              'Limite de emails atingido. Aguarde um pouco antes de tentar novamente.',
        );
      } else {
        setState(() => _erro = e.message);
      }
    } catch (e) {
      setState(() => _erro = 'Erro ao enviar recuperação: $e');
    }
  }

  Future<void> _concluirSessaoUtilizador(User u, String nomeFallback) async {
    final nomeFinal =
        (u.userMetadata?['name'] ??
                u.userMetadata?['nome'] ??
                (nomeFallback.trim().isNotEmpty
                    ? nomeFallback.trim()
                    : (u.email?.split('@').first ?? '')))
            .toString();

    await _supabase.from('profiles').upsert({
      'id': u.id,
      'name': nomeFinal,
      if (u.email != null) 'email': u.email,
    });

    await _supabase.from('login_history').insert({
      'user_id': u.id,
      'device': 'TruckWay App',
    });

    App.nome = nomeFinal;
    await App.carregarDadosBD();
    App.user.value = u.email;
  }

  Future<void> _confirmarCodigoOtp() async {
    final email = _email.text.trim();
    final token = _codigoOtp.text.trim();

    if (token.isEmpty) {
      setState(
        () => _erro = 'Introduza o código que recebeu por email.',
      );
      return;
    }

    setState(() {
      _aCarregar = true;
      _erro = null;
    });

    try {
      final res = await _supabase.auth.verifyOTP(
        type: OtpType.email,
        email: email,
        token: token,
      );

      final u = res.user ?? _supabase.auth.currentUser;
      if (u != null) {
        final pNome = _primeiroNome.text.trim();
        final ap = _apelido.text.trim();
        await _supabase.auth.updateUser(
          UserAttributes(
            password: _pass.text,
            data: {
              'name': _nomePendente,
              'first_name': pNome,
              'last_name': ap,
              'birth_date': _dataNasc.text.trim(),
              'phone': _telemovel.text.trim().isEmpty
                  ? null
                  : '+351 ${_telemovel.text.trim()}',
            },
          ),
        );
        await _concluirSessaoUtilizador(u, _nomePendente);
      } else {
        setState(
          () => _erro =
              'Código validado, mas não foi possível abrir a sessão. Tente iniciar sessão.',
        );
      }
    } on AuthException catch (e) {
      setState(() => _erro = e.message);
    } catch (e) {
      setState(() => _erro = 'Erro ao confirmar código: $e');
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  Future<void> _reenviarCodigoOtp() async {
    final email = _email.text.trim();
    if (email.isEmpty) return;

    setState(() {
      _aCarregar = true;
      _erro = null;
    });

    try {
      await _supabase.auth.signInWithOtp(
        email: email,
        shouldCreateUser: true,
        data: {'name': _nomePendente},
      );
      if (!mounted) return;
      setState(
        () => _info = 'Enviámos um novo código para $email.',
      );
    } on AuthException catch (e) {
      setState(() => _erro = e.message);
    } catch (e) {
      setState(() => _erro = 'Erro ao reenviar código: $e');
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  Future<void> _entrar() async {
    if (_aguardarCodigo) {
      await _confirmarCodigoOtp();
      return;
    }

    final email = _email.text.trim();
    final password = _pass.text;
    final pNome = _primeiroNome.text.trim();
    final ap = _apelido.text.trim();
    final nomeCompleto = '$pNome $ap'.trim();

    if (email.isEmpty || !email.contains('@') || password.isEmpty) {
      setState(() => _erro = 'Email e password são obrigatórios.');
      return;
    }

    if (_registo) {
      final erroPass = validarPasswordForte(password);
      if (erroPass != null) {
        setState(() => _erro = erroPass);
        return;
      }
      if (pNome.isEmpty || ap.isEmpty) {
        setState(() => _erro = 'Preencha o primeiro nome e o apelido.');
        return;
      }
      if (password != _confPass.text) {
        setState(() => _erro = 'A confirmação da password não coincide.');
        return;
      }
    }

    setState(() {
      _aCarregar = true;
      _erro = null;
      _info = null;
    });

    try {
      if (_registo) {
        _nomePendente = nomeCompleto;
        await _supabase.auth.signInWithOtp(
          email: email,
          shouldCreateUser: true,
          data: {
            'name': nomeCompleto,
            'first_name': pNome,
            'last_name': ap,
            'birth_date': _dataNasc.text.trim(),
            'phone': _telemovel.text.trim().isEmpty
                ? null
                : '+351 ${_telemovel.text.trim()}',
          },
        );

        setState(() {
          _aguardarCodigo = true;
          _info =
              'Enviámos um código para $email. Escreve-o abaixo para entrares automaticamente.';
        });
      } else {
        final res = await _supabase.auth.signInWithPassword(
          email: email,
          password: password,
        );
        final u = res.user;
        if (u != null) {
          await _concluirSessaoUtilizador(u, '');
        }
      }
    } on AuthException catch (e) {
      setState(() => _erro = e.message);
    } catch (e) {
      setState(() => _erro = 'Erro de ligação ao Supabase: $e');
    } finally {
      if (mounted) setState(() => _aCarregar = false);
    }
  }

  Widget _reqChip(String texto, bool ok) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
    decoration: BoxDecoration(
      color: ok ? Colors.green.shade50 : kBg,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: ok ? Colors.green.shade400 : Colors.grey.shade300,
      ),
    ),
    child: Text(
      texto,
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: ok ? Colors.green.shade800 : Colors.black54,
      ),
    ),
  );

  Widget _campo(
    String label,
    TextEditingController c, {
    String? hint,
    bool pass = false,
    bool isConfPass = false,
    IconData? icon,
    TextInputType? type,
    List<TextInputFormatter>? formatters,
    Widget? prefixWidget,
    Widget? suffixWidget,
    bool readOnly = false,
    VoidCallback? onTap,
    Widget? abaixo,
  }) {
    final obscure = pass
        ? (isConfPass ? _esconderConfPass : _esconderPass)
        : false;
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: kNavy,
            ),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: c,
            readOnly: readOnly,
            onTap: onTap,
            onChanged: (_) => setState(() {}),
            obscureText: obscure,
            keyboardType:
                type ??
                (pass ? TextInputType.visiblePassword : TextInputType.text),
            inputFormatters: formatters,
            decoration: InputDecoration(
              hintText: hint,
              prefixIcon:
                  prefixWidget ??
                  (icon != null
                      ? Icon(
                          icon,
                          color: kNavy.withValues(alpha: 0.7),
                          size: 20,
                        )
                      : null),
              filled: true,
              fillColor: kBg,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 13,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: kOrange, width: 2),
              ),
              suffixIcon:
                  suffixWidget ??
                  (pass
                      ? IconButton(
                          icon: Icon(
                            obscure
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                          onPressed: () => setState(() {
                            if (isConfPass) {
                              _esconderConfPass = !_esconderConfPass;
                            } else {
                              _esconderPass = !_esconderPass;
                            }
                          }),
                        )
                      : null),
            ),
          ),
          if (abaixo != null) ...[const SizedBox(height: 8), abaixo],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pAtual = _pass.text;
    final tem8 = pAtual.length >= 8;
    final temMaiuscula = RegExp(r'[A-Z]').hasMatch(pAtual);
    final temSimbolo = RegExp(r'[^A-Za-z0-9]').hasMatch(pAtual);

    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [kNavy, Color(0xFF172A45), Color(0xFF09111E)],
              ),
            ),
          ),
          Positioned(
            top: -110,
            right: -110,
            child: Container(
              width: 280,
              height: 280,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kOrange.withValues(alpha: 0.12),
              ),
            ),
          ),
          Positioned(
            bottom: -130,
            left: -90,
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: kOrange.withValues(alpha: 0.07),
              ),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 24,
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.35),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(16),
                          child: Image.asset(
                            'assets/logo.png',
                            width: 84,
                            height: 84,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) =>
                                const SizedBox(width: 84, height: 84),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      const Text(
                        'TRUCKWAY',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.6,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _aguardarCodigo
                            ? 'Confirma o teu código por e-mail'
                            : (_registo
                                  ? 'Cria a tua conta TruckWay'
                                  : 'Inicia sessão na tua conta TruckWay'),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13.5,
                        ),
                      ),
                      const SizedBox(height: 20),
                      Container(
                        padding: const EdgeInsets.all(22),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(24),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.30),
                              blurRadius: 28,
                              offset: const Offset(0, 14),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              _aguardarCodigo
                                  ? 'Código de confirmação'
                                  : (_registo ? 'Criar conta' : 'Iniciar sessão'),
                              style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: kNavy,
                              ),
                            ),
                            const SizedBox(height: 16),
                            if (_aguardarCodigo) ...[
                              _campo(
                                'Código recebido por e-mail',
                                _codigoOtp,
                                hint: 'Ex.: 123456',
                                icon: Icons.verified_user_outlined,
                                type: TextInputType.number,
                              ),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  TextButton(
                                    onPressed: _aCarregar
                                        ? null
                                        : _reenviarCodigoOtp,
                                    child: const Text(
                                      'Reenviar código',
                                      style: TextStyle(
                                        color: kOrange,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  TextButton(
                                    onPressed: _aCarregar
                                        ? null
                                        : () => setState(() {
                                            _aguardarCodigo = false;
                                            _codigoOtp.clear();
                                            _info = null;
                                            _erro = null;
                                          }),
                                    child: const Text(
                                      'Alterar dados',
                                      style: TextStyle(
                                        color: Colors.black54,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ] else ...[
                              if (_registo) ...[
                                _campo(
                                  'Primeiro Nome',
                                  _primeiroNome,
                                  hint: 'Insere o teu primeiro nome',
                                  icon: Icons.person_outline,
                                ),
                                _campo(
                                  'Apelido',
                                  _apelido,
                                  hint: 'Insere o teu apelido',
                                  icon: Icons.badge_outlined,
                                ),
                              ],
                              _campo(
                                'E-mail',
                                _email,
                                hint: 'Insere o teu e-mail',
                                icon: Icons.email_outlined,
                                type: TextInputType.emailAddress,
                              ),
                              if (_registo) ...[
                                _campo(
                                  'Data de Nascimento',
                                  _dataNasc,
                                  hint: 'dd/mm/aaaa',
                                  readOnly: false,
                                  type: TextInputType.number,
                                  formatters: [_DataNascimentoFormatter()],
                                  icon: Icons.calendar_today_outlined,
                                  suffixWidget: IconButton(
                                    icon: const Icon(
                                      Icons.calendar_month,
                                      color: kNavy,
                                    ),
                                    onPressed: _escolherDataNascimento,
                                  ),
                                ),
                                _campo(
                                  'Telemóvel',
                                  _telemovel,
                                  hint: '912 345 678',
                                  type: TextInputType.phone,
                                  prefixWidget: const Padding(
                                    padding: EdgeInsets.only(
                                      left: 12,
                                      right: 8,
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '🇵🇹',
                                          style: TextStyle(fontSize: 16),
                                        ),
                                        SizedBox(width: 6),
                                        Text(
                                          '+351',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            color: kNavy,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                              _campo(
                                'Password',
                                _pass,
                                hint: 'Insere a tua password',
                                pass: true,
                                icon: Icons.lock_outline,
                                abaixo: _registo
                                    ? Wrap(
                                        spacing: 6,
                                        runSpacing: 6,
                                        children: [
                                          _reqChip('8+ caracteres', tem8),
                                          _reqChip(
                                            '1+ maiúscula',
                                            temMaiuscula,
                                          ),
                                          _reqChip(
                                            '1+ símbolo (. ,)',
                                            temSimbolo,
                                          ),
                                        ],
                                      )
                                    : null,
                              ),
                              if (_registo)
                                _campo(
                                  'Confirma a tua password',
                                  _confPass,
                                  hint: 'Confirma a tua password',
                                  pass: true,
                                  isConfPass: true,
                                  icon: Icons.lock_reset_outlined,
                                ),
                              if (!_registo)
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: _recuperarPassword,
                                    child: const Text(
                                      'Esqueceste-te da password? Recuperar',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w600,
                                        color: kOrange,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                            if (_info != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: Text(
                                  _info!,
                                  style: TextStyle(
                                    color: Colors.green.shade800,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            if (_erro != null)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 12),
                                child: Text(
                                  _erro!,
                                  style: const TextStyle(
                                    color: kRed,
                                    fontWeight: FontWeight.w600,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                            const SizedBox(height: 4),
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: kOrange,
                                  foregroundColor: Colors.white,
                                  elevation: 2,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                                onPressed: _aCarregar ? null : _entrar,
                                child: _aCarregar
                                    ? const SizedBox(
                                        width: 22,
                                        height: 22,
                                        child: CircularProgressIndicator(
                                          color: Colors.white,
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Text(
                                        _aguardarCodigo
                                            ? 'CONFIRMAR E ENTRAR'
                                            : (_registo
                                                  ? 'REGISTAR'
                                                  : 'INICIAR SESSÃO'),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w900,
                                          letterSpacing: 1,
                                        ),
                                      ),
                              ),
                            ),
                            if (!_aguardarCodigo) ...[
                              const SizedBox(height: 8),
                              TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: kOrange,
                                ),
                                onPressed: () => setState(() {
                                  _registo = !_registo;
                                  _erro = null;
                                  _info = null;
                                }),
                                child: Text(
                                  _registo
                                      ? 'Já tens conta? Iniciar sessão'
                                      : 'Ainda não tens conta? Criar',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- Resultados com OSRM Real ----------
class Rota {
  final String nome, tempo, aviso;
  final int km;
  final double? maxAltura;
  final List<LatLng> linha;
  const Rota(
    this.nome,
    this.km,
    this.tempo,
    this.aviso,
    this.linha, {
    this.maxAltura,
  });
}

class ResultadosScreen extends StatefulWidget {
  final String origem, destino;
  final double carga, total, altura, largura, comp;
  const ResultadosScreen({
    super.key,
    required this.origem,
    required this.destino,
    required this.carga,
    required this.total,
    required this.altura,
    required this.largura,
    required this.comp,
  });
  @override
  State<ResultadosScreen> createState() => _ResultadosState();
}

class _ResultadosState extends State<ResultadosScreen> {
  LatLng _origemCoords = const LatLng(38.7223, -9.1393);

  List<Rota> _rotas = [];
  bool _aCarregar = true;
  String? _erro;

  late double carga, camiao, altura, largura, comp;
  int sel = 0;

  @override
  void initState() {
    super.initState();
    carga = widget.carga;
    camiao = widget.total - widget.carga;
    altura = widget.altura;
    largura = widget.largura;
    comp = widget.comp;
    _calcularRotasOSRM();
  }

  String _formatarTempo(num segundos) {
    final totalMin = (segundos / 60).round();
    final h = totalMin ~/ 60;
    final m = totalMin % 60;
    return h > 0 ? '$h h $m min' : '$m min';
  }

  Future<LatLng> _obterCoordenadas(String local, String tipo) async {
    final geoUrl = Uri.parse(
      'https://nominatim.openstreetmap.org/search?q=${Uri.encodeComponent(local)}&format=json&limit=1',
    );
    final geoRes = await http.get(
      geoUrl,
      headers: {'User-Agent': 'pt.truckway.app'},
    );

    if (geoRes.statusCode != 200) {
      throw Exception('Falha ao pesquisar $tipo.');
    }

    final geoData = json.decode(geoRes.body) as List;
    if (geoData.isEmpty) {
      throw Exception('$tipo "$local" não encontrado no mapa.');
    }

    return LatLng(
      double.parse(geoData[0]['lat']),
      double.parse(geoData[0]['lon']),
    );
  }

  Future<void> _calcularRotasOSRM() async {
    setState(() {
      _aCarregar = true;
      _erro = null;
    });

    try {
      final orig = await _obterCoordenadas(widget.origem, 'Origem');
      final dest = await _obterCoordenadas(widget.destino, 'Destino');
      _origemCoords = orig;

      final osrmUrl = Uri.parse(
        'https://router.project-osrm.org/route/v1/driving/'
        '${orig.longitude},${orig.latitude};${dest.longitude},${dest.latitude}'
        '?overview=full&geometries=geojson&alternatives=true&steps=true',
      );

      final osrmRes = await http.get(osrmUrl);
      if (osrmRes.statusCode != 200) {
        throw Exception('Erro ao calcular rota no OSRM.');
      }

      final osrmData = json.decode(osrmRes.body);
      final routesList = osrmData['routes'] as List;

      if (routesList.isEmpty) {
        throw Exception('Nenhuma estrada encontrada entre estes locais.');
      }

      final List<Rota> rotasCalculadas = [];

      for (int i = 0; i < routesList.length; i++) {
        final r = routesList[i];
        final km = ((r['distance'] as num) / 1000).round();
        final tempo = _formatarTempo(r['duration'] as num);

        final coords = r['geometry']['coordinates'] as List;
        final linha = coords
            .map(
              (c) => LatLng((c[1] as num).toDouble(), (c[0] as num).toDouble()),
            )
            .toList();

        String viaNome = i == 0
            ? 'Rota Principal (Autoestrada)'
            : 'Alternativa ${i + 1}';
        final legs = r['legs'] as List;
        if (legs.isNotEmpty) {
          final steps = legs[0]['steps'] as List;
          final estradas = <String>{};
          for (final s in steps) {
            final ref = s['ref']?.toString();
            if (ref != null && ref.isNotEmpty) {
              estradas.add(ref.split(';').first.trim());
              if (estradas.length >= 2) break;
            }
          }
          if (estradas.isNotEmpty) {
            viaNome = 'VIA ${estradas.join(' / ')}';
          }
        }

        String aviso = i == 0
            ? 'Portagens para classe 4 · Via adequada a pesados'
            : (i == 1
                  ? 'Troço secundário com limite de altura 4,2 m'
                  : 'Estrada nacional mais estreita');
        double? maxAlt = i == 1 ? 4.2 : null;

        rotasCalculadas.add(
          Rota(viaNome, km, tempo, aviso, linha, maxAltura: maxAlt),
        );
      }

      setState(() {
        _rotas = rotasCalculadas;
        sel = _livre();
        _aCarregar = false;
      });
    } catch (e) {
      setState(() {
        _erro = e.toString().replaceAll('Exception: ', '');
        _aCarregar = false;
      });
    }
  }

  bool _bloq(Rota r) => r.maxAltura != null && altura > r.maxAltura!;
  int _livre() {
    final idx = _rotas.indexWhere((r) => !_bloq(r));
    return idx < 0 ? 0 : idx;
  }

  void _editar() {
    final cs = [
      camiao,
      carga,
      altura,
      largura,
      comp,
    ].map((v) => TextEditingController(text: g(v))).toList();
    const nomes = [
      'Peso do camião (kg)',
      'Carga (kg)',
      'Altura (m)',
      'Largura (m)',
      'Comprimento (m)',
    ];
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 5; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: TextField(
                  controller: cs[i],
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: nomes[i],
                    border: const OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
              ),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: kOrange,
                  foregroundColor: Colors.white,
                ),
                onPressed: () {
                  double n(int i) =>
                      double.tryParse(cs[i].text.replaceAll(',', '.')) ?? 0;
                  setState(() {
                    camiao = n(0);
                    carga = n(1);
                    altura = n(2);
                    largura = n(3);
                    comp = n(4);
                    sel = _livre();
                  });
                  Navigator.pop(ctx);
                },
                child: const Text(
                  'GUARDAR',
                  style: TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _chip(String t) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
    decoration: BoxDecoration(
      color: kNavy,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(
      t,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    ),
  );

  Widget _tag(String t, Color c) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: c,
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      t,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 12,
        fontWeight: FontWeight.bold,
      ),
    ),
  );

  Widget _aviso(String t, bool erro) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: erro ? Colors.red.shade50 : Colors.amber.shade100,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          erro ? Icons.block : Icons.warning_amber,
          size: 18,
          color: erro ? kRed : Colors.orange.shade800,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            t,
            style: TextStyle(
              fontSize: 13,
              color: erro ? kRed : Colors.brown.shade700,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _card(int i, int rec) {
    final r = _rotas[i];
    final b = _bloq(r);
    final s = i == sel && !b;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GestureDetector(
        onTap: b ? null : () => setState(() => sel = i),
        child: Opacity(
          opacity: b ? 0.75 : 1,
          child: Box(
            border: b ? kRed : (s ? kOrange : null),
            pad: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        r.nome,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    if (b)
                      _tag('Bloqueada', kRed)
                    else if (i == rec)
                      _tag('Recomendada', kOrange),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.straighten, size: 16),
                    Text(' ${r.km} km    '),
                    const Icon(Icons.schedule, size: 16),
                    Text(' ${r.tempo}'),
                  ],
                ),
                if (b)
                  _aviso(
                    'Não passa: altura ${f(altura)} m acima do máximo ${f(r.maxAltura!)} m neste troço',
                    true,
                  ),
                _aviso(r.aviso, false),
                if (s)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: kOrange,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () async {
                          await App.guardarViagemBD(
                            origem: widget.origem,
                            destino: widget.destino,
                            dataIso: App.hojeIso(),
                            km: r.km,
                            carga: carga,
                            camiao: camiao,
                            altura: altura,
                            largura: largura,
                            comp: comp,
                          );
                          if (!mounted) return;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => NavegacaoScreen(
                                rota: r,
                                destino: widget.destino,
                              ),
                            ),
                          );
                        },
                        child: const Text(
                          'INICIAR NAVEGAÇÃO',
                          style: TextStyle(fontWeight: FontWeight.w900),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: kNavy,
        foregroundColor: Colors.white,
        title: Text(
          '${widget.origem} → ${widget.destino}',
          maxLines: 2,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900),
        ),
      ),
      body: _aCarregar
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: kOrange),
                  SizedBox(height: 16),
                  Text(
                    'A calcular rotas reais no OSRM...',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            )
          : _erro != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: kRed, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      _erro!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kOrange,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: _calcularRotasOSRM,
                      child: const Text('TENTAR NOVAMENTE'),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: SizedBox(
                    height: 200,
                    child: OsmMap(
                      center: _origemCoords,
                      zoom: 6.5,
                      line: _rotas[sel].linha,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    _chip('Carga ${kg(carga)} kg'),
                    _chip('Total ${kg(camiao + carga)} kg'),
                    _chip('Altura ${f(altura)} m'),
                    _chip('Largura ${f(largura)} m'),
                    _chip('Comp. ${f(comp)} m'),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: kOrange,
                        side: const BorderSide(color: kOrange),
                      ),
                      onPressed: _editar,
                      icon: const Icon(Icons.edit, size: 16),
                      label: const Text('Alterar'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < _rotas.length; i++) _card(i, _livre()),
              ],
            ),
    );
  }
}

// ---------- Navegacao ----------
class NavegacaoScreen extends StatefulWidget {
  final Rota rota;
  final String destino;
  const NavegacaoScreen({super.key, required this.rota, required this.destino});
  @override
  State<NavegacaoScreen> createState() => _NavState();
}

class _NavState extends State<NavegacaoScreen> {
  int _p = 0;
  List<String> get _passos => [
    'Siga pela ${widget.rota.nome}',
    'Continue durante ${widget.rota.km ~/ 2} km',
    'Atenção: ${widget.rota.aviso}',
    'Aproxime-se de ${widget.destino}',
    'Chegou ao destino',
  ];

  @override
  Widget build(BuildContext context) {
    final ultimo = _p >= _passos.length - 1;
    return Scaffold(
      body: Stack(
        children: [
          OsmMap(
            center: widget.rota.linha.first,
            zoom: 7,
            line: widget.rota.linha,
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Box(
                color: kNavy,
                child: Row(
                  children: [
                    const Icon(Icons.turn_right, color: kOrange, size: 36),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _passos[_p],
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 24,
            child: Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kRed,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => Navigator.pop(context),
                      child: const Text(
                        'TERMINAR',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: kOrange,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => ultimo
                          ? Navigator.pop(context)
                          : setState(() => _p++),
                      child: Text(
                        ultimo ? 'CONCLUIR' : 'PRÓXIMA',
                        style: const TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------- Histórico ----------
class HistoricoScreen extends StatelessWidget {
  const HistoricoScreen({super.key});

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Header('Histórico'),
      Expanded(
        child: ValueListenableBuilder<List<Viagem>>(
          valueListenable: App.viagens,
          builder: (_, lista, _) {
            if (lista.isEmpty) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'Ainda não tens viagens guardadas no histórico.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black54, fontSize: 15),
                  ),
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: lista.length,
              itemBuilder: (ctx, i) {
                final v = lista[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Box(
                    pad: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${v.origem} → ${v.destino}',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: kNavy,
                                ),
                              ),
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                v.favorita ? Icons.star : Icons.star_border,
                                color: v.favorita ? kOrange : Colors.grey,
                              ),
                              onPressed: () async {
                                try {
                                  await App.toggleFavoritoBD(v);
                                } catch (e) {
                                  if (!ctx.mounted) return;
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text('Erro nos favoritos: $e'),
                                      backgroundColor: kRed,
                                    ),
                                  );
                                }
                              },
                            ),
                            IconButton(
                              visualDensity: VisualDensity.compact,
                              icon: const Icon(
                                Icons.delete_outline,
                                color: kRed,
                              ),
                              onPressed: () async {
                                try {
                                  await App.apagarViagemBD(v);
                                } catch (e) {
                                  if (!ctx.mounted) return;
                                  ScaffoldMessenger.of(ctx).showSnackBar(
                                    SnackBar(
                                      content: Text('Erro ao apagar viagem: $e'),
                                      backgroundColor: kRed,
                                    ),
                                  );
                                }
                              },
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${v.data} · ${v.km} km · Carga ${kg(v.carga)} kg',
                          style: const TextStyle(
                            color: Colors.black54,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: kOrange,
                              side: const BorderSide(color: kOrange),
                            ),
                            onPressed: () {
                              App.reuse.value = v;
                              App.tab.value = 1;
                            },
                            icon: const Icon(Icons.alt_route, size: 16),
                            label: const Text('Reutilizar'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    ],
  );
}

// ---------- Perfil ----------
class PerfilScreen extends StatefulWidget {
  const PerfilScreen({super.key});
  @override
  State<PerfilScreen> createState() => _PerfilScreenState();
}

class _PerfilScreenState extends State<PerfilScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _aGuardar = false;

  void _msg(String texto, {bool erro = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(texto),
        backgroundColor: erro ? kRed : Colors.green,
      ),
    );
  }

  Future<void> _escolherFoto(ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 900,
      );
      if (picked == null) return;
      setState(() => _aGuardar = true);
      final bytes = await picked.readAsBytes();
      final ext = picked.name.split('.').last;
      await App.atualizarAvatarPerfil(bytes, ext);
      _msg('Foto de perfil atualizada!');
    } catch (e) {
      _msg('Erro ao atualizar foto: $e', erro: true);
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  void _abrirOpcoesFoto() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera, color: kOrange),
              title: const Text('Tirar foto com a câmara'),
              onTap: () {
                Navigator.pop(ctx);
                _escolherFoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: kOrange),
              title: const Text('Escolher da galeria'),
              onTap: () {
                Navigator.pop(ctx);
                _escolherFoto(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _editarNome() {
    final c = TextEditingController(text: App.nome);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Alterar nome'),
        content: TextField(
          controller: c,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Novo nome',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kOrange,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (c.text.trim().isEmpty) return;
              Navigator.pop(ctx);
              setState(() => _aGuardar = true);
              try {
                await App.atualizarNomePerfil(c.text.trim());
                _msg('Nome atualizado!');
              } catch (e) {
                _msg('Erro ao alterar nome: $e', erro: true);
              } finally {
                if (mounted) setState(() => _aGuardar = false);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  void _alterarPassword() {
    final p1 = TextEditingController();
    final p2 = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Alterar palavra-passe'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: p1,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Nova password (mín. 8, A-Z, símbolo)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: p2,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Confirmar nova password',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: kOrange,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              final erroPass = validarPasswordForte(p1.text);
              if (erroPass != null) {
                _msg(erroPass, erro: true);
                return;
              }
              if (p1.text != p2.text) {
                _msg('As passwords não coincidem.', erro: true);
                return;
              }
              Navigator.pop(ctx);
              setState(() => _aGuardar = true);
              try {
                await _supabase.auth.updateUser(
                  UserAttributes(password: p1.text),
                );
                _msg('Palavra-passe alterada com sucesso!');
              } catch (e) {
                _msg('Erro ao alterar password: $e', erro: true);
              } finally {
                if (mounted) setState(() => _aGuardar = false);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
  }

  Future<void> _recuperarPassword() async {
    final email = _supabase.auth.currentUser?.email ?? App.user.value;
    if (email == null || email.isEmpty) return;

    setState(() => _aGuardar = true);
    try {
      await _supabase.auth.resetPasswordForEmail(email);
      _msg('Instruções de recuperação enviadas para $email.');
    } on AuthException catch (e) {
      if (e.statusCode == '429' ||
          e.message.toLowerCase().contains('rate limit')) {
        _msg(
          'Limite de emails atingido. Aguarde um pouco ou use "Alterar palavra-passe".',
          erro: true,
        );
      } else {
        _msg(
          'Não foi possível recuperar a palavra-passe: ${e.message}',
          erro: true,
        );
      }
    } catch (e) {
      _msg('Erro ao recuperar palavra-passe: $e', erro: true);
    } finally {
      if (mounted) setState(() => _aGuardar = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Header('Perfil'),
      Expanded(
        child: ValueListenableBuilder<int>(
          valueListenable: App.profileVersion,
          builder: (_, _, _) {
            final hasAvatar =
                App.avatarUrl != null && App.avatarUrl!.isNotEmpty;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Box(
                  pad: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          CircleAvatar(
                            radius: 44,
                            backgroundColor: kNavy,
                            backgroundImage: hasAvatar
                                ? NetworkImage(App.avatarUrl!)
                                : null,
                            child: !hasAvatar
                                ? const Icon(
                                    Icons.person_outline,
                                    color: kOrange,
                                    size: 42,
                                  )
                                : null,
                          ),
                          Material(
                            color: kOrange,
                            shape: const CircleBorder(),
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: _aGuardar ? null : _abrirOpcoesFoto,
                              child: const Padding(
                                padding: EdgeInsets.all(8),
                                child: Icon(
                                  Icons.camera_alt,
                                  color: Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        App.nome.isEmpty ? 'Utilizador' : App.nome,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        App.user.value ?? '',
                        style: const TextStyle(color: Colors.black54),
                      ),
                      if (_aGuardar) ...[
                        const SizedBox(height: 10),
                        const LinearProgressIndicator(color: kOrange),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Box(
                  pad: EdgeInsets.zero,
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(
                          Icons.edit_outlined,
                          color: kOrange,
                        ),
                        title: const Text(
                          'Alterar nome',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _aGuardar ? null : _editarNome,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.lock_reset, color: kOrange),
                        title: const Text(
                          'Alterar palavra-passe',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _aGuardar ? null : _alterarPassword,
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(
                          Icons.mark_email_read_outlined,
                          color: kOrange,
                        ),
                        title: const Text(
                          'Recuperar palavra-passe',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _aGuardar ? null : _recuperarPassword,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const Padding(
                  padding: EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    'TOP 3 VIAGENS MAIS UTILIZADAS',
                    style: TextStyle(fontWeight: FontWeight.w900, color: kNavy),
                  ),
                ),
                ValueListenableBuilder<List<Viagem>>(
                  valueListenable: App.viagens,
                  builder: (_, lista, _) {
                    final top3 = App.top3Viagens(lista);
                    if (top3.isEmpty) {
                      return const Box(
                        child: Text(
                          'Ainda não existem viagens suficientes para ranking.',
                          style: TextStyle(color: Colors.black54),
                        ),
                      );
                    }
                    const medalhas = ['1º', '2º', '3º'];
                    return Box(
                      pad: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (int i = 0; i < top3.length; i++) ...[
                            if (i > 0) const Divider(height: 1),
                            ListTile(
                              leading: CircleAvatar(
                                backgroundColor: i == 0 ? kOrange : kNavy,
                                child: Text(
                                  medalhas[i],
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w900,
                                    fontSize: 13,
                                  ),
                                ),
                              ),
                              title: Text(
                                '${top3[i].origem} → ${top3[i].destino}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              subtitle: Text(
                                '${top3[i].count} ${top3[i].count == 1 ? 'utilização' : 'utilizações'} · ${top3[i].km} km',
                              ),
                              trailing: const Icon(
                                Icons.alt_route,
                                color: kOrange,
                              ),
                              onTap: () {
                                App.reuse.value = Viagem(
                                  top3[i].origem,
                                  top3[i].destino,
                                  App.formatarDataPt(App.hojeIso()),
                                  top3[i].km,
                                  top3[i].carga,
                                  camiao: top3[i].camiao,
                                  altura: top3[i].altura,
                                  largura: top3[i].largura,
                                  comp: top3[i].comp,
                                );
                                App.tab.value = 1;
                              },
                            ),
                          ],
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: kRed,
                      side: const BorderSide(color: kRed, width: 1.5),
                    ),
                    onPressed: () async {
                      await _supabase.auth.signOut();
                      App.viagens.value = [];
                      App.avatarUrl = null;
                      App.tab.value = 0;
                      App.user.value = null;
                    },
                    icon: const Icon(Icons.logout),
                    label: const Text(
                      'TERMINAR SESSÃO',
                      style: TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    ],
  );
}
