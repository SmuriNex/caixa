import 'dart:async';

import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'update/update_models.dart';
import 'update/update_service.dart';

const navy = Color(0xFF123B59);
const blue = Color(0xFF087B9B);
const paleBlue = Color(0xFFE5F3F7);
const green = Color(0xFF13845E);
const red = Color(0xFFC94852);
const entries = <String, String>{'dinheiro': 'Dinheiro', 'pix': 'Pix', 'credito': 'Crédito', 'debito': 'Débito', 'boleto': 'Boleto', 'investimento': 'Investimento', 'outro': 'Outro'};
const exits = <String, String>{'salario': 'Salário', 'despesas': 'Despesas', 'contas': 'Contas', 'investimentos': 'Investimentos', 'marketing': 'Marketing', 'outros': 'Outros'};
const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

bool get cloudReady => supabaseUrl.startsWith('https://') && supabaseKey.isNotEmpty;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('pt_BR');
  Intl.defaultLocale = 'pt_BR';
  if (cloudReady) {
    await Supabase.initialize(
      url: supabaseUrl,
      publishableKey: supabaseKey,
      authOptions: const FlutterAuthClientOptions(autoRefreshToken: true),
    );
  }
  runApp(const NilLavApp());
}

class NilLavApp extends StatelessWidget {
  const NilLavApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'NIL LAV',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: blue, primary: blue),
          scaffoldBackgroundColor: const Color(0xFFF4F8FA),
          inputDecorationTheme: const InputDecorationTheme(border: OutlineInputBorder()),
        ),
        home: cloudReady ? const SessionGate() : const CloudSetupPage(),
      );
}

class NilLavLogo extends StatelessWidget {
  const NilLavLogo({super.key, this.size = 48});
  final double size;

  @override
  Widget build(BuildContext context) => ClipRRect(
        borderRadius: BorderRadius.circular(size * .22),
        child: Image.asset(
          'assets/nil-lav.jpeg',
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, error, stack) {
            debugPrint('Não foi possível carregar o logo NIL LAV: $error');
            return Container(
              width: size,
              height: size,
              color: paleBlue,
              alignment: Alignment.center,
              child: Icon(Icons.local_laundry_service, color: navy, size: size * .62),
            );
          },
        ),
      );
}

class CloudSetupPage extends StatelessWidget {
  const CloudSetupPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: const Column(mainAxisSize: MainAxisSize.min, children: [
                  NilLavLogo(size: 72),
                  SizedBox(height: 16),
                  Text('NIL LAV Caixa', style: TextStyle(fontSize: 27, fontWeight: FontWeight.bold, color: navy)),
                  SizedBox(height: 10),
                  Text('A versão em nuvem ainda não está configurada neste ambiente.', textAlign: TextAlign.center),
                ]),
              ),
            ),
          ),
        ),
      );
}

class SessionGate extends StatefulWidget {
  const SessionGate({super.key});
  @override
  State<SessionGate> createState() => _SessionGateState();
}

class _SessionGateState extends State<SessionGate> {
  Session? session;
  StreamSubscription<AuthState>? subscription;

  @override
  void initState() {
    super.initState();
    _restore();
    subscription = Supabase.instance.client.auth.onAuthStateChange.listen((event) {
      if (mounted) setState(() => session = event.session);
    });
  }

  Future<void> _restore() async {
    final preferences = await SharedPreferences.getInstance();
    final keepSignedIn = preferences.getBool('keep_signed_in') ?? true;
    if (!keepSignedIn && Supabase.instance.client.auth.currentSession != null) {
      await Supabase.instance.client.auth.signOut();
    }
    if (mounted) setState(() => session = Supabase.instance.client.auth.currentSession);
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => session == null ? const LoginPage() : const Shell();
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool keep = true;
  bool loading = false;

  void note(String text) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      note('Informe e-mail e senha.');
      return;
    }
    setState(() => loading = true);
    try {
      await Supabase.instance.client.auth.signInWithPassword(email: email.text.trim(), password: password.text);
      final preferences = await SharedPreferences.getInstance();
      await preferences.setBool('keep_signed_in', keep);
      if (!keep) await Supabase.instance.client.auth.signOut();
    } on AuthException catch (error, stack) {
      debugPrint('Falha de login: $error\n$stack');
      note(error.message);
    } catch (error, stack) {
      debugPrint('Falha inesperada de login: $error\n$stack');
      note('Não foi possível entrar.');
    }
    if (mounted) setState(() => loading = false);
  }

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(30),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    const Center(child: NilLavLogo(size: 86)),
                    const SizedBox(height: 18),
                    Text('NIL LAV', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: navy, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 6),
                    const Text('Entre para acessar o caixa.', textAlign: TextAlign.center),
                    const SizedBox(height: 24),
                    TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'E-mail')),
                    const SizedBox(height: 14),
                    TextField(controller: password, obscureText: true, onSubmitted: (_) => login(), decoration: const InputDecoration(labelText: 'Senha')),
                    CheckboxListTile(contentPadding: EdgeInsets.zero, value: keep, onChanged: (value) => setState(() => keep = value ?? true), title: const Text('Manter conectado')),
                    FilledButton(onPressed: loading ? null : login, child: Text(loading ? 'Entrando...' : 'ENTRAR')),
                  ]),
                ),
              ),
            ),
          ),
        ),
      );
}

class Move {
  const Move(this.id, this.date, this.kind, this.category, this.description, this.amount, this.reference);
  final String id;
  final DateTime date;
  final String kind;
  final String category;
  final String description;
  final Decimal amount;
  final String? reference;
  factory Move.from(Map<String, dynamic> json) => Move(json['id'].toString(), DateTime.parse(json['movement_date']), json['kind'], json['category'], json['description'], Decimal.parse(json['amount'].toString()), json['reference']);
}

class Totals {
  const Totals(this.entry, this.exit);
  final Decimal entry;
  final Decimal exit;
  Decimal get result => entry - exit;
}

String dateSql(DateTime date) => DateFormat('yyyy-MM-dd').format(date);
String money(Decimal amount) => NumberFormat.currency(locale: 'pt_BR', symbol: 'R\$').format(amount.toDouble());
DateTime monday(DateTime date) => DateTime(date.year, date.month, date.day).subtract(Duration(days: date.weekday - 1));

class CashApi extends ChangeNotifier {
  CashApi({this._client});
  final SupabaseClient? _client;
  SupabaseClient get client => _client ?? Supabase.instance.client;

  Future<T> _retryExpiredSession<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on PostgrestException catch (error) {
      if (error.code != 'PGRST303') rethrow;
      debugPrint('Sessão desatualizada; renovando token antes de repetir a consulta.');
      await client.auth.refreshSession();
      return action();
    }
  }

  Future<List<Move>> list(DateTime start, DateTime end, {int limit = 50}) => _retryExpiredSession(() => client
      .from('movements')
      .select()
      .gte('movement_date', dateSql(start))
      .lte('movement_date', dateSql(end))
      .order('movement_date', ascending: false)
      .order('created_at', ascending: false)
      .range(0, limit - 1)
      .then((value) => (value as List).cast<Map<String, dynamic>>().map(Move.from).toList()));

  Future<Totals> total(DateTime start, DateTime end) => _retryExpiredSession(() => client.rpc('cash_book_summary', params: {'period_start': dateSql(start), 'period_end': dateSql(end)}).then((value) {
        final row = (value as List).isEmpty ? <String, dynamic>{} : value.first as Map<String, dynamic>;
        return Totals(Decimal.parse((row['entries'] ?? 0).toString()), Decimal.parse((row['exits'] ?? 0).toString()));
      }));

  Future<String> save({required DateTime date, required String kind, required String category, required String description, required Decimal amount, String? reference}) async {
    final row = await _retryExpiredSession<Map<String, dynamic>>(() => client.from('movements').insert({
          'movement_date': dateSql(date),
          'kind': kind,
          'category': category,
          'description': description.trim(),
          'reference': reference == null || reference.trim().isEmpty ? null : reference.trim(),
          'amount': amount.toString(),
          'created_by': client.auth.currentUser!.id,
        }).select('id').single());
    final id = row['id']?.toString();
    if (id == null || id.isEmpty) throw StateError('Supabase não confirmou o lançamento inserido.');
    notifyListeners();
    return id;
  }
}

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int tab = 0;
  late final CashApi api = CashApi();
  late final AppUpdateController updater = AppUpdateController(Supabase.instance.client);

  @override
  void initState() {
    super.initState();
    unawaited(updater.start());
  }

  @override
  void dispose() {
    updater.dispose();
    api.dispose();
    super.dispose();
  }

  void select(int index) => setState(() => tab = index);

  @override
  Widget build(BuildContext context) {
    final pages = [Summary(api: api, onNewMove: () => select(1)), NewMove(api: api), History(api: api)];
    final destinations = const [
      NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Resumo'),
      NavigationDestination(icon: Icon(Icons.add_circle_outline), selectedIcon: Icon(Icons.add_circle), label: 'Novo lançamento'),
      NavigationDestination(icon: Icon(Icons.history), selectedIcon: Icon(Icons.history), label: 'Histórico'),
    ];
    return Scaffold(
      appBar: AppBar(
        backgroundColor: navy,
        foregroundColor: Colors.white,
        title: const Row(children: [NilLavLogo(size: 34), SizedBox(width: 10), Text('NIL LAV — Controle de Caixa')]),
        actions: [IconButton(tooltip: 'Sair', onPressed: () => Supabase.instance.client.auth.signOut(), icon: const Icon(Icons.logout))],
      ),
      body: LayoutBuilder(builder: (context, constraints) {
        final desktop = constraints.maxWidth >= 850;
        final content = Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1180), child: IndexedStack(index: tab, children: pages)));
        final page = !desktop ? SafeArea(child: content) : SafeArea(
          child: Row(children: [
            NavigationRail(
              selectedIndex: tab,
              onDestinationSelected: select,
              labelType: NavigationRailLabelType.all,
              backgroundColor: Colors.white,
              destinations: const [
                NavigationRailDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: Text('Resumo')),
                NavigationRailDestination(icon: Icon(Icons.add_circle_outline), selectedIcon: Icon(Icons.add_circle), label: Text('Novo lançamento')),
                NavigationRailDestination(icon: Icon(Icons.history), selectedIcon: Icon(Icons.history), label: Text('Histórico')),
              ],
            ),
            const VerticalDivider(width: 1),
            Expanded(child: content),
          ]),
        );
        return AnimatedBuilder(animation: updater, builder: (context, _) => Stack(children: [page, UpdateNotice(controller: updater)]));
      }),
      bottomNavigationBar: LayoutBuilder(builder: (context, constraints) => constraints.maxWidth >= 850 ? const SizedBox.shrink() : NavigationBar(selectedIndex: tab, onDestinationSelected: select, destinations: destinations)),
    );
  }
}

class UpdateNotice extends StatelessWidget {
  const UpdateNotice({super.key, required this.controller});
  final AppUpdateController controller;

  @override
  Widget build(BuildContext context) {
    final status = controller.status;
    if (status.phase == UpdatePhase.idle || status.phase == UpdatePhase.checking || (status.phase == UpdatePhase.error && !status.required)) return const SizedBox.shrink();
    final release = status.release;
    final downloading = status.phase == UpdatePhase.downloading;
    final installing = status.phase == UpdatePhase.installing;
    final ready = status.phase == UpdatePhase.ready;
    final message = status.phase == UpdatePhase.error
        ? 'Não foi possível baixar a atualização obrigatória.'
        : downloading
            ? 'Baixando NIL LAV ${release?.version ?? ''}...'
            : installing
                ? 'Preparando a atualização...'
                : status.required
                    ? 'É necessário atualizar o NIL LAV para continuar.'
                    : 'NIL LAV ${release?.version ?? ''} está disponível.';
    final card = Card(
      elevation: 12,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(status.required ? Icons.system_update_alt : Icons.download_done, color: blue, size: 40),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
            if (release?.releaseNotes?.isNotEmpty == true) ...[const SizedBox(height: 8), Text(release!.releaseNotes!, textAlign: TextAlign.center)],
            const SizedBox(height: 16),
            if (downloading || installing) const CircularProgressIndicator(),
            if (ready) FilledButton.icon(onPressed: controller.install, icon: const Icon(Icons.restart_alt), label: const Text('ATUALIZAR AGORA')),
            if (status.phase == UpdatePhase.error) OutlinedButton.icon(onPressed: controller.checkNow, icon: const Icon(Icons.refresh), label: const Text('TENTAR NOVAMENTE')),
          ]),
        ),
      ),
    );
    if (status.required) return Positioned.fill(child: ColoredBox(color: Colors.black54, child: Center(child: card)));
    return Positioned(left: 16, right: 16, bottom: 16, child: Align(alignment: Alignment.bottomCenter, child: card));
  }
}

class PageTitle extends StatelessWidget {
  const PageTitle({super.key, required this.title, required this.subtitle});
  final String title;
  final String subtitle;
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: navy, fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(subtitle, style: Theme.of(context).textTheme.bodyLarge),
        ]),
      );
}

class AsyncError extends StatelessWidget {
  const AsyncError({super.key, required this.error, required this.retry});
  final Object error;
  final VoidCallback retry;
  @override
  Widget build(BuildContext context) {
    debugPrint('Falha ao carregar dados: $error');
    return Center(child: Card(child: Padding(padding: const EdgeInsets.all(24), child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.error_outline, color: red, size: 42), const SizedBox(height: 12), const Text('Não foi possível carregar os dados.', textAlign: TextAlign.center), const SizedBox(height: 8), OutlinedButton.icon(onPressed: retry, icon: const Icon(Icons.refresh), label: const Text('Tentar novamente'))]))));
  }
}

class MetricCard extends StatelessWidget {
  const MetricCard({super.key, required this.label, required this.value, required this.color});
  final String label;
  final Decimal value;
  final Color color;
  @override
  Widget build(BuildContext context) => Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label), const SizedBox(height: 8), Text(money(value), style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: color, fontWeight: FontWeight.bold))])));
}

class Summary extends StatefulWidget {
  const Summary({super.key, required this.api, required this.onNewMove});
  final CashApi api;
  final VoidCallback onNewMove;
  @override
  State<Summary> createState() => _SummaryState();
}

class _SummaryState extends State<Summary> {
  late Future<_SummaryData> future;
  @override
  void initState() { super.initState(); widget.api.addListener(_refresh); _load(notify: false); }
  @override
  void didUpdateWidget(covariant Summary oldWidget) { super.didUpdateWidget(oldWidget); if (oldWidget.api != widget.api) { oldWidget.api.removeListener(_refresh); widget.api.addListener(_refresh); _load(); } }
  @override
  void dispose() { widget.api.removeListener(_refresh); super.dispose(); }
  void _refresh() => _load();
  void _load({bool notify = true}) {
    final now = DateTime.now();
    final weekStart = monday(now);
    final next = Future.wait([widget.api.total(DateTime(2000), DateTime(2100, 12, 31)), widget.api.total(weekStart, weekStart.add(const Duration(days: 6))), widget.api.list(now.subtract(const Duration(days: 45)), now)]).then((items) => _SummaryData(items[0] as Totals, items[1] as Totals, items[2] as List<Move>));
    if (notify && mounted) {
      setState(() { future = next; });
    } else {
      future = next;
    }
  }
  @override
  Widget build(BuildContext context) => FutureBuilder<_SummaryData>(future: future, builder: (context, snapshot) {
    if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
    if (snapshot.hasError) return AsyncError(error: snapshot.error!, retry: _load);
    final data = snapshot.data!;
    return ListView(padding: const EdgeInsets.all(24), children: [
      const PageTitle(title: 'Resumo do caixa', subtitle: 'Visão atual do livro-caixa'),
      Card(color: navy, child: Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Saldo acumulado', style: TextStyle(color: Colors.white70)), const SizedBox(height: 8), Text(money(data.all.result), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold))]))),
      const SizedBox(height: 18),
      Text('Semana atual', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      LayoutBuilder(builder: (context, box) { final width = (box.maxWidth - 24) / (box.maxWidth >= 720 ? 3 : 1); return Wrap(spacing: 12, runSpacing: 12, children: [SizedBox(width: width, child: MetricCard(label: 'Entradas', value: data.week.entry, color: green)), SizedBox(width: width, child: MetricCard(label: 'Saídas', value: data.week.exit, color: red)), SizedBox(width: width, child: MetricCard(label: 'Resultado', value: data.week.result, color: data.week.result < Decimal.zero ? red : green))]); }),
      const SizedBox(height: 20),
      Text('Ações rápidas', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      Wrap(spacing: 12, runSpacing: 12, children: [FilledButton.icon(onPressed: widget.onNewMove, icon: const Icon(Icons.add), label: const Text('+ Entrada')), OutlinedButton.icon(onPressed: widget.onNewMove, icon: const Icon(Icons.remove), label: const Text('- Saída'))]),
      const SizedBox(height: 22),
      Text('Últimas movimentações', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      if (data.recent.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(20), child: Text('Ainda não há movimentações recentes.'))),
      for (final item in data.recent) MovementTile(item: item),
    ]);
  });
}

class _SummaryData { const _SummaryData(this.all, this.week, this.recent); final Totals all, week; final List<Move> recent; }

class MovementTile extends StatelessWidget {
  const MovementTile({super.key, required this.item});
  final Move item;
  @override
  Widget build(BuildContext context) {
    final incoming = item.kind == 'entrada';
    return Card(child: ListTile(leading: CircleAvatar(backgroundColor: (incoming ? green : red).withValues(alpha: .12), child: Icon(incoming ? Icons.south_west : Icons.north_east, color: incoming ? green : red)), title: Text(item.description), subtitle: Text('${DateFormat('dd/MM/yyyy').format(item.date)} · ${(incoming ? entries : exits)[item.category] ?? item.category}${item.reference == null ? '' : '\n${item.reference}'}'), trailing: Text('${incoming ? '+' : '-'} ${money(item.amount)}', style: TextStyle(color: incoming ? green : red, fontWeight: FontWeight.bold))));
  }
}

class NewMove extends StatefulWidget {
  const NewMove({super.key, required this.api});
  final CashApi api;
  @override
  State<NewMove> createState() => _NewMoveState();
}

class _NewMoveState extends State<NewMove> {
  final formKey = GlobalKey<FormState>();
  String kind = 'entrada';
  String category = 'dinheiro';
  DateTime date = DateTime.now();
  final description = TextEditingController();
  final amount = TextEditingController();
  final reference = TextEditingController();
  bool saving = false;
  Map<String, String> get categories => kind == 'entrada' ? entries : exits;
  Decimal? get parsedAmount => Decimal.tryParse(amount.text.trim().replaceAll('.', '').replaceAll(',', '.'));

  Future<void> save() async {
    if (!(formKey.currentState?.validate() ?? false)) return;
    setState(() => saving = true);
    try {
      await widget.api.save(date: date, kind: kind, category: category, description: description.text, amount: parsedAmount!, reference: reference.text);
      description.clear(); amount.clear(); reference.clear();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Lançamento salvo com sucesso.')));
    } catch (error, stack) {
      debugPrint('Falha ao salvar lançamento: $error\n$stack');
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Não foi possível salvar o lançamento.')));
    }
    if (mounted) setState(() => saving = false);
  }

  @override
  void dispose() { description.dispose(); amount.dispose(); reference.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(24), children: [
    const PageTitle(title: 'Novo lançamento', subtitle: 'Registre uma entrada ou saída no caixa'),
    Card(child: Padding(padding: const EdgeInsets.all(20), child: Form(key: formKey, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SegmentedButton<String>(segments: const [ButtonSegment(value: 'entrada', label: Text('Entrada')), ButtonSegment(value: 'saida', label: Text('Saída'))], selected: {kind}, onSelectionChanged: (selected) => setState(() { kind = selected.first; category = categories.keys.first; })),
      const SizedBox(height: 16),
      ListTile(shape: const OutlineInputBorder(), title: const Text('Data'), subtitle: Text(DateFormat('dd/MM/yyyy').format(date)), trailing: const Icon(Icons.calendar_today), onTap: () async { final chosen = await showDatePicker(context: context, initialDate: date, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (chosen != null) setState(() => date = chosen); }),
      const SizedBox(height: 16),
      TextFormField(controller: description, decoration: const InputDecoration(labelText: 'Descrição'), validator: (value) => value == null || value.trim().isEmpty ? 'Informe a descrição.' : null),
      const SizedBox(height: 16),
      TextFormField(controller: amount, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: r'Valor (R$)'), validator: (_) { final value = parsedAmount; return value == null || value <= Decimal.zero ? 'Informe um valor maior que zero.' : null; }),
      const SizedBox(height: 16),
      DropdownButtonFormField<String>(initialValue: category, decoration: const InputDecoration(labelText: 'Categoria / forma'), items: categories.entries.map((entry) => DropdownMenuItem(value: entry.key, child: Text(entry.value))).toList(), onChanged: (value) => setState(() => category = value!)),
      if (kind == 'entrada') const Padding(padding: EdgeInsets.only(top: 8), child: Text('Entradas: Dinheiro, Pix, Crédito, Débito, Boleto, Investimento e Outro.')),
      const SizedBox(height: 16),
      TextFormField(controller: reference, decoration: const InputDecoration(labelText: 'Observação opcional')),
      const SizedBox(height: 22),
      FilledButton.icon(onPressed: saving ? null : save, icon: const Icon(Icons.save), label: Text(saving ? 'Salvando...' : 'SALVAR')),
    ])))),
  ]);
}

class History extends StatefulWidget {
  const History({super.key, required this.api});
  final CashApi api;
  @override
  State<History> createState() => _HistoryState();
}

class _HistoryState extends State<History> {
  late DateTime start;
  late DateTime end;
  late Future<_HistoryData> future;
  @override
  void initState() { super.initState(); start = monday(DateTime.now()); end = start.add(const Duration(days: 6)); widget.api.addListener(_refresh); _load(); }
  @override
  void didUpdateWidget(covariant History oldWidget) { super.didUpdateWidget(oldWidget); if (oldWidget.api != widget.api) { oldWidget.api.removeListener(_refresh); widget.api.addListener(_refresh); _refresh(); } }
  @override
  void dispose() { widget.api.removeListener(_refresh); super.dispose(); }
  void _refresh() { if (mounted) setState(() => _load()); }
  void _load() { future = Future.wait([widget.api.list(start, end), widget.api.total(start, end)]).then((items) => _HistoryData(items[0] as List<Move>, items[1] as Totals)); }
  void quick(String option) { final now = DateTime.now(); setState(() { switch (option) { case 'Hoje': start = DateTime(now.year, now.month, now.day); end = start; break; case 'Esta semana': start = monday(now); end = start.add(const Duration(days: 6)); break; case 'Este mês': start = DateTime(now.year, now.month); end = DateTime(now.year, now.month + 1, 0); break; default: start = DateTime(now.year); end = DateTime(now.year, 12, 31); } _load(); }); }
  Future<void> pick(bool initial) async { final chosen = await showDatePicker(context: context, initialDate: initial ? start : end, firstDate: DateTime(2020), lastDate: DateTime(2100)); if (chosen == null) return; setState(() { if (initial) { start = chosen; if (end.isBefore(start)) end = start; } else { end = chosen.isBefore(start) ? start : chosen; } }); }
  void apply() => setState(() => _load());

  @override
  Widget build(BuildContext context) => FutureBuilder<_HistoryData>(future: future, builder: (context, snapshot) {
    if (snapshot.connectionState != ConnectionState.done) return const Center(child: CircularProgressIndicator());
    if (snapshot.hasError) return AsyncError(error: snapshot.error!, retry: apply);
    final data = snapshot.data!;
    return ListView(padding: const EdgeInsets.all(24), children: [
      PageTitle(title: 'Histórico', subtitle: '${DateFormat('dd/MM/yyyy').format(start)} até ${DateFormat('dd/MM/yyyy').format(end)}'),
      Wrap(spacing: 8, runSpacing: 8, children: ['Hoje', 'Esta semana', 'Este mês', 'Este ano'].map((label) => ActionChip(label: Text(label), onPressed: () => quick(label))).toList()),
      const SizedBox(height: 14),
      LayoutBuilder(builder: (context, box) => Wrap(spacing: 12, runSpacing: 12, children: [SizedBox(width: box.maxWidth >= 600 ? (box.maxWidth - 12) / 2 : box.maxWidth, child: ListTile(shape: const OutlineInputBorder(), title: const Text('Data inicial'), subtitle: Text(DateFormat('dd/MM/yyyy').format(start)), trailing: const Icon(Icons.calendar_today), onTap: () => pick(true))), SizedBox(width: box.maxWidth >= 600 ? (box.maxWidth - 12) / 2 : box.maxWidth, child: ListTile(shape: const OutlineInputBorder(), title: const Text('Data final'), subtitle: Text(DateFormat('dd/MM/yyyy').format(end)), trailing: const Icon(Icons.calendar_today), onTap: () => pick(false)))])),
      const SizedBox(height: 10),
      Align(alignment: Alignment.centerLeft, child: OutlinedButton.icon(onPressed: apply, icon: const Icon(Icons.search), label: const Text('Aplicar período'))),
      const SizedBox(height: 12),
      LayoutBuilder(builder: (context, box) { final width = (box.maxWidth - 24) / (box.maxWidth >= 720 ? 3 : 1); return Wrap(spacing: 12, runSpacing: 12, children: [SizedBox(width: width, child: MetricCard(label: 'Entradas', value: data.total.entry, color: green)), SizedBox(width: width, child: MetricCard(label: 'Saídas', value: data.total.exit, color: red)), SizedBox(width: width, child: MetricCard(label: 'Resultado', value: data.total.result, color: data.total.result < Decimal.zero ? red : green))]); }),
      const SizedBox(height: 20),
      if (data.items.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(20), child: Text('Nenhum lançamento neste período.'))),
      for (final item in data.items) MovementTile(item: item),
    ]);
  });
}

class _HistoryData { const _HistoryData(this.items, this.total); final List<Move> items; final Totals total; }
