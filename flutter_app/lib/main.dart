import 'package:flutter/material.dart';
import 'models/school_state.dart';
import 'screens/app_controller.dart';
import 'screens/dashboard.dart';
import 'screens/features.dart';
import 'services/api_service.dart';
import 'widgets/ui.dart';

void main() => runApp(const SmartSchoolApp());

class SmartSchoolApp extends StatelessWidget {
  const SmartSchoolApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SmartSchool OS',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4F46E5)),
        scaffoldBackgroundColor: kBg,
        fontFamily: 'Roboto',
      ),
      home: const Shell(),
    );
  }
}

const _schools = ['Green Valley School', 'Hill View School'];
const _years = ['2026-27', '2027-28'];

class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  final ApiService _api = ApiService();
  AppController? _c;
  bool _loading = true;
  String? _bootError;
  String _role = 'Admin';
  String? _page; // null = dashboard

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    setState(() { _loading = true; _bootError = null; });
    try {
      final state = await _api.bootstrap();
      _c = AppController(_api, state)..addListener(_onChange);
      _loading = false;
    } catch (e) {
      _bootError = e.toString();
      _loading = false;
    }
    if (mounted) setState(() {});
  }

  void _onChange() { if (mounted) setState(() {}); }

  @override
  void dispose() { _c?.removeListener(_onChange); super.dispose(); }

  static const Map<String, List<String>> _pages = {
    'Admin': ['Today','Fees','Staff','Plans','Admissions','Transport','Billing','Holiday','Lifecycle','Academics','Ledger','Structure','Circulars','AI notice'],
    'Teacher': ['Register','Scan','Remedial','Me','Exams','Timetable','Leave','Periods','Marks','Homework','AI remarks','My classes'],
    'Parent': ['Today','Practice','Fees','Report','Timetable','Bus','Alerts','Homework','Circulars','Library','Meetings','Ask school','Child leave'],
    'Student': ['Homework','Timetable','Library','Circulars'],
    'Principal': ['Brief','Approvals','Audit','Organisation'],
    'HOD': ['My team','My students','Approvals'],
    'Accountant': ['Ledger','Structure','Counter'],
    'Transport': ['Routes','Manifest','Gate pass'],
    'Super Admin': ['Schools','Roles','Audit'],
  };

  void _switchRole(String role) => setState(() { _role = role; _page = null; });
  void _openPage(String page) => setState(() => _page = page);

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final hue = kHue[_role] ?? kHue['Admin']!;
    final hue2 = kHue2[_role] ?? kHue2['Admin']!;
    final theme = ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(seedColor: hue, primary: hue, secondary: hue2),
      scaffoldBackgroundColor: kBg,
      appBarTheme: AppBarTheme(backgroundColor: hue, foregroundColor: Colors.white),
    );
    return Theme(
      data: theme,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _bootError != null
                      ? _bootErrorView()
                      : c == null
                          ? const SizedBox()
                          : _buildMain(c, hue, hue2),
            ),
          ),
        ),
      ),
    );
  }

  Widget _bootErrorView() => Padding(
    padding: const EdgeInsets.all(24),
    child: SectionCard(title: 'Connect to the Java backend', child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Could not load sample data from ${_api.baseUrl}'),
        const SizedBox(height: 8),
        Text(_bootError ?? '', style: const TextStyle(color: kBad)),
        const SizedBox(height: 12),
        const Text('Start the backend (see README), then retry.'),
        const SizedBox(height: 8),
        PillButton(label: 'Retry', onPressed: _bootstrap),
      ],
    )),
  );

  Widget _buildMain(AppController c, Color hue, Color hue2) {
    final s = c.state;
    final pages = _pages[_role] ?? const <String>[];
    final builders = rolePages()[_role] ?? const <String, PageBuilder>{};
    final body = _page == null
        ? DashboardScreen(c: c, role: _role, pages: pages, onOpen: _openPage)
        : (builders[_page] ?? (ctx, cc) => ListView(
            padding: const EdgeInsets.all(14),
            children: [SectionCard(title: _page!, child: const Text('Coming soon.'))],
          ))(context, c);

    return Column(
      children: [
        _brandBar(c),
        _roleTabs(),
        _scopeRow(c, s),
        if (c.message != null || c.error != null) _statusBar(c),
        Expanded(child: Stack(children: [
          body,
          if (c.busy) const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator()),
        ])),
        _bottomNav(pages),
      ],
    );
  }

  Widget _brandBar(AppController c) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
    child: Row(children: [
      Container(
        width: 44, height: 44,
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF4F46E5), Color(0xFFC026D3)]),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(Icons.auto_stories, color: Colors.white),
      ),
      const SizedBox(width: 10),
      const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text('SmartSchool OS', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kInk)),
        Text('Flutter + Java + free AI (local/Ollama) · sample data',
            style: TextStyle(fontSize: 11, color: kMuted)),
      ])),
      Icon(c.api.online ? Icons.cloud_done : Icons.cloud_off,
          color: c.api.online ? kOk : kBad, size: 20),
      const SizedBox(width: 4),
      Text(c.api.online ? 'online' : 'offline',
          style: TextStyle(fontSize: 11, color: c.api.online ? kOk : kBad)),
    ]),
  );

  Widget _roleTabs() => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 10),
    child: Row(children: _pages.keys.map((r) {
      final selected = r == _role;
      final color = kHue[r]!;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 3),
        child: ChoiceChip(
          label: Text(r),
          selected: selected,
          selectedColor: color,
          labelStyle: TextStyle(color: selected ? Colors.white : kInk, fontWeight: FontWeight.w700),
          onSelected: (_) => _switchRole(r),
        ),
      );
    }).toList()),
  );

  Widget _scopeRow(AppController c, SchoolState s) => Padding(
    padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
    child: Row(children: [
      Expanded(child: DropdownButtonFormField<String>(
        value: _schools.contains(s.school) ? s.school : _schools.first,
        decoration: const InputDecoration(isDense: true, border: OutlineInputBorder(),
            contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 8)),
        items: _schools.map((v) => DropdownMenuItem(value: v, child: Text(v, overflow: TextOverflow.ellipsis))).toList(),
        onChanged: (v) { if (v != null) c.run(() => c.api.scope(v, s.academicYear)); },
      )),
      const SizedBox(width: 8),
      DropdownButton<String>(
        value: _years.contains(s.academicYear) ? s.academicYear : _years.first,
        items: _years.map((v) => DropdownMenuItem(value: v, child: Text(v))).toList(),
        onChanged: (v) { if (v != null) c.run(() => c.api.scope(s.school, v)); },
      ),
    ]),
  );

  Widget _statusBar(AppController c) => Container(
    width: double.infinity,
    margin: const EdgeInsets.fromLTRB(12, 4, 12, 0),
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
    decoration: BoxDecoration(
      color: c.error != null ? kBad.withOpacity(0.1) : kOk.withOpacity(0.08),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(children: [
      Expanded(child: Text(c.error ?? c.message ?? '',
          style: TextStyle(color: c.error != null ? kBad : kOk, fontWeight: FontWeight.w700))),
      InkWell(onTap: () { c.error = null; c.message = null; c.notifyListeners(); },
          child: const Icon(Icons.close, size: 16)),
    ]),
  );

  Widget _bottomNav(List<String> pages) {
    final quick = pages.take(3).toList();
    return Container(
      decoration: const BoxDecoration(color: Colors.white,
          border: Border(top: BorderSide(color: kLine))),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem('Start', Icons.home, _page == null, () => setState(() => _page = null)),
          ...quick.map((p) => _navItem(p, DashboardScreen.pageIcons[p] ?? Icons.star,
              _page == p, () => _openPage(p))),
        ],
      ),
    );
  }

  Widget _navItem(String label, IconData icon, bool selected, VoidCallback onTap) {
    final color = selected ? (kHue[_role] ?? kInk) : kMuted;
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(10),
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: color, fontSize: 11,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500)),
        ])));
  }
}
