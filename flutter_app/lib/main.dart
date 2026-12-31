import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models/school_state.dart';
import 'screens/app_controller.dart';
import 'screens/dashboard.dart';
import 'screens/features.dart';
import 'screens/login_screen.dart';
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
  Timer? _poll;
  bool _loading = true;
  bool _signedIn = false;
  bool _dark = false;
  String? _bootError;
  String _role = 'Admin';
  String? _page; // null = dashboard

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _toggleTheme() async {
    setState(() { _dark = !_dark; appDark = _dark; });
    final p = await SharedPreferences.getInstance();
    await p.setBool('theme_dark', _dark);
  }

  Future<void> _boot() async {
    setState(() { _loading = true; _bootError = null; });
    await _api.loadSession();
    final prefs = await SharedPreferences.getInstance();
    _dark = prefs.getBool('theme_dark') ?? false;
    appDark = _dark;
    if (_api.token == null) {
      setState(() { _loading = false; _signedIn = false; });
      return;
    }
    try {
      final user = await _api.me();
      _signedIn = true;
      _role = user.role;
      final state = await _api.bootstrap();
      _c = AppController(_api, state)..addListener(_onChange);
      _startPolling();
    } catch (e) {
      if (e is ApiException && e.status == 401) {
        await _api.clearSession();
        _signedIn = false;
        _bootError = null;
      } else {
        // Backend temporarily unreachable: keep the saved session and offer retry.
        _bootError = e.toString().replaceFirst('ApiException: ', '');
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  void _startPolling() {
    _poll?.cancel();
    _poll = Timer.periodic(const Duration(seconds: 10), (_) => _refresh());
  }

  Future<void> _afterLogin(AuthUser user) async {
    setState(() { _loading = true; _bootError = null; });
    try {
      _signedIn = true;
      _role = user.role;
      final state = await _api.bootstrap();
      _c?.removeListener(_onChange);
      _c = AppController(_api, state)..addListener(_onChange);
      _startPolling();
    } catch (e) {
      _bootError = e.toString();
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _refresh() async {
    final c = _c;
    if (c == null || c.busy) return;
    try {
      final next = await _api.bootstrap();
      c.state = next;
      c.api.online = true;
      c.notifyListeners();
    } catch (_) {
      c.api.online = false;
      c.notifyListeners();
    }
  }

  void _onChange() { if (mounted) setState(() {}); }

  Future<void> _logout() async {
    _poll?.cancel();
    await _api.clearSession();
    _c?.removeListener(_onChange);
    setState(() { _signedIn = false; _c = null; _page = null; _bootError = null; });
  }

  @override
  void dispose() {
    _poll?.cancel();
    _c?.removeListener(_onChange);
    super.dispose();
  }

  static const Map<String, List<String>> _pages = {
    'Admin': ['Today','Users','Fees','Staff','Plans','Admissions','Transport','Billing','Holiday','Lifecycle','Academics','Organisation','Ledger','Structure','Circulars','AI notice'],
    'Teacher': ['Register','Scan','Remedial','Me','Exams','Timetable','Leave','Periods','Marks','Homework','AI remarks','My classes'],
    'Parent': ['Today','Practice','Fees','Report','Timetable','Bus','Alerts','Homework','Circulars','Library','Meetings','Ask school','Child leave'],
    'Student': ['Homework','Timetable','Library','Circulars'],
    'Principal': ['Brief','Approvals','Audit','Organisation'],
    'HOD': ['My team','My students','Approvals'],
    'Accountant': ['Ledger','Structure','Counter'],
    'Transport': ['Routes','Manifest','Gate pass'],
    'Super Admin': ['Users','Schools','Roles','Audit'],
  };

  List<String> _allowedRoles() {
    final r = _api.currentUser?.role ?? _role;
    if (r == 'Super Admin') return _pages.keys.toList();
    return _pages.containsKey(r) ? [r] : const ['Admin'];
  }

  void _switchRole(String role) {
    if (!_allowedRoles().contains(role)) return;
    setState(() { _role = role; _page = null; });
  }
  void _openPage(String page) => setState(() => _page = page);

  @override
  Widget build(BuildContext context) {
    final c = _c;
    final hue = kHue[_role] ?? kHue['Admin']!;
    final hue2 = kHue2[_role] ?? kHue2['Admin']!;
    final brightness = _dark ? Brightness.dark : Brightness.light;
    final theme = ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: ColorScheme.fromSeed(seedColor: hue, primary: hue, secondary: hue2, brightness: brightness),
      scaffoldBackgroundColor: kOuterBg,
      appBarTheme: AppBarTheme(backgroundColor: hue, foregroundColor: Colors.white),
    );
    if (!_loading && !_signedIn) {
      return Theme(data: theme, child: LoginScreen(api: _api, onSignedIn: _afterLogin));
    }
    return Theme(
      data: theme,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: kBg,
                  borderRadius: BorderRadius.circular(30),
                  border: Border.all(color: kLine),
                  boxShadow: [BoxShadow(color: kInk.withOpacity(0.12), blurRadius: 40, offset: const Offset(0, 16))],
                ),
                child: _loading
                    ? const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
                    : _bootError != null
                        ? _bootErrorView()
                        : c == null
                            ? const SizedBox()
                            : _buildMain(c, hue, hue2),
              ),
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
        Text('Could not load data from ${_api.baseUrl}'),
        const SizedBox(height: 8),
        Text(_bootError ?? '', style: TextStyle(color: kBad)),
        const SizedBox(height: 12),
        const Text('Start the backend (see README), then retry.'),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          PillButton(label: 'Retry', onPressed: _boot),
          PillButton(label: 'Sign out', onPressed: _logout),
        ]),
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
            children: [SectionCard(title: _page!, child: const Text('This module is coming soon.'))],
          ))(context, c);

    return Column(
      children: [
        _header(c, hue, hue2),
        _roleTabs(),
        if (_api.currentUser?.role == 'Admin' || _api.currentUser?.role == 'Super Admin')
          _scopeRow(c, s),
        if (c.message != null || c.error != null) _statusBar(c),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
          child: HeroBanner(
            title: _page == null ? '$_role dashboard' : _page!,
            subtitle: '${_api.currentUser?.name ?? ''} • ${c.api.online ? 'Synced' : 'Offline'}',
            icon: _page == null ? Icons.auto_stories : (DashboardScreen.pageIcons[_page] ?? Icons.star),
            hue: hue, hue2: hue2,
            actions: [
              if (_page != null) InkWell(
                onTap: () => setState(() => _page = null),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                  child: const Text('Overview', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF17255A))),
                ),
              ),
            ],
          ),
        ),
        Expanded(child: Stack(children: [
          body,
          if (c.busy) const Positioned(top: 0, left: 0, right: 0, child: LinearProgressIndicator()),
        ])),
        _bottomNav(pages),
      ],
    );
  }

  Widget _header(AppController c, Color hue, Color hue2) => Container(
    width: double.infinity,
    padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
    decoration: BoxDecoration(
      gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [hue, hue2]),
    ),
    child: Row(children: [
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Good morning',
            style: TextStyle(color: Colors.white70, fontSize: 13, fontWeight: FontWeight.w600)),
        Text(_page == null ? _role : _page!,
            style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w800)),
      ])),
      IconButton(
        icon: Icon(_dark ? Icons.light_mode : Icons.dark_mode, color: Colors.white, size: 20),
        tooltip: _dark ? 'Light theme' : 'Dark theme',
        onPressed: _toggleTheme,
      ),
      Icon(c.api.online ? Icons.cloud_done : Icons.cloud_off, color: Colors.white70, size: 18),
      const SizedBox(width: 8),
      PopupMenuButton<String>(
        onSelected: (v) { if (v == 'logout') _logout(); if (v == 'profile') _openPage('Profile'); },
        itemBuilder: (_) => const [
          PopupMenuItem(value: 'profile', child: Text('Profile & password')),
          PopupMenuItem(value: 'logout', child: Text('Sign out')),
        ],
        child: CircleAvatar(
          backgroundColor: Colors.white,
          child: Text((_api.currentUser?.name ?? _role).substring(0, 1).toUpperCase(),
              style: const TextStyle(color: Color(0xFF1B1F3B), fontWeight: FontWeight.w800, fontSize: 18)),
        ),
      ),
    ]),
  );

  static const Map<String, IconData> _roleIcons = {
    'Admin': Icons.admin_panel_settings, 'Teacher': Icons.menu_book, 'Parent': Icons.family_restroom,
    'Student': Icons.school, 'Principal': Icons.business, 'HOD': Icons.groups,
    'Accountant': Icons.calculate, 'Transport': Icons.directions_bus, 'Super Admin': Icons.verified_user,
  };

  Widget _roleTabs() {
    final roles = _allowedRoles();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(children: roles.map((r) {
        final selected = r == _role;
        final color = kHue[r] ?? kInk;
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 3),
          child: ChoiceChip(
            avatar: Icon(_roleIcons[r] ?? Icons.star, size: 16,
                color: selected ? Colors.white : (kHue[r] ?? kInk)),
            label: Text(r),
            selected: selected,
            selectedColor: color,
            backgroundColor: kCard,
            side: BorderSide(color: color.withOpacity(0.3)),
            labelStyle: TextStyle(color: selected ? Colors.white : kInk, fontWeight: FontWeight.w700),
            onSelected: (_) => _switchRole(r),
          ),
        );
      }).toList()),
    );
  }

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
    const mainByRole = {
      'Admin': 'Admissions', 'Teacher': 'Scan', 'Parent': 'Fees',
    };
    final main = mainByRole[_role] ?? (pages.isEmpty ? '' : pages.first);
    final others = pages.where((p) => p != main).toList();
    final hue = kHue[_role] ?? kHue['Admin']!;
    final hue2 = kHue2[_role] ?? kHue2['Admin']!;
    return Container(
      decoration: BoxDecoration(color: kCard,
          border: Border(top: BorderSide(color: kLine))),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem('Start', Icons.home, _page == null, () => setState(() => _page = null)),
          if (others.isNotEmpty)
            _navItem(others.first, DashboardScreen.pageIcons[others.first] ?? Icons.star,
                _page == others.first, () => _openPage(others.first)),
          _navItem(main, DashboardScreen.pageIcons[main] ?? Icons.star,
              _page == main, () => _openPage(main), fab: true, hue: hue, hue2: hue2),
          if (others.length > 1)
            _navItem(others.last, DashboardScreen.pageIcons[others.last] ?? Icons.star,
                _page == others.last, () => _openPage(others.last)),
        ],
      ),
    );
  }

  Widget _navItem(String label, IconData icon, bool selected, VoidCallback onTap,
      {bool fab = false, Color? hue, Color? hue2}) {
    final color = selected ? (kHue[_role] ?? kInk) : kMuted;
    final iconWidget = fab
        ? Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [hue ?? kInk, hue2 ?? kInk]),
              boxShadow: [BoxShadow(color: kInk.withOpacity(0.25), blurRadius: 10, offset: const Offset(0, 4))],
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          )
        : Icon(icon, color: color, size: 22);
    return InkWell(onTap: onTap, borderRadius: BorderRadius.circular(12),
      child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          iconWidget,
          const SizedBox(height: 2),
          Text(label, style: TextStyle(color: color, fontSize: 11,
              fontWeight: selected ? FontWeight.w800 : FontWeight.w500)),
        ])));
  }
}
