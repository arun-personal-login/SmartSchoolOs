import 'package:flutter/material.dart';
import '../models/school_state.dart';
import '../widgets/ui.dart';
import 'app_controller.dart';
import 'user_management_screen.dart';

typedef PageBuilder = Widget Function(BuildContext context, AppController c);

class PromptInput extends StatefulWidget {
  final String hint;
  final String buttonLabel;
  final Future<void> Function(String value) onSubmit;
  final TextInputType keyboardType;
  final int maxLines;
  final bool obscureText;
  const PromptInput({super.key, required this.hint, required this.buttonLabel, required this.onSubmit,
    this.keyboardType = TextInputType.text, this.maxLines = 1, this.obscureText = false});
  @override
  State<PromptInput> createState() => _PromptInputState();
}
class _PromptInputState extends State<PromptInput> {
  final _c = TextEditingController();
  @override
  void dispose() { _c.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Column(children: [
    TextField(controller: _c, keyboardType: widget.keyboardType, maxLines: widget.maxLines,
      obscureText: widget.obscureText,
      decoration: InputDecoration(hintText: widget.hint, isDense: true, border: const OutlineInputBorder())),
    const SizedBox(height: 8),
    Align(alignment: Alignment.centerRight, child: PillButton(label: widget.buttonLabel,
      onPressed: () => widget.onSubmit(_c.text.trim()))),
  ]);
}

/// Persistent one-time action backed by /api/flags.
Widget onceButton(AppController c, String key, String label, String doneLabel,
    [Future<SchoolState> Function()? action]) {
  return c.state.flag(key)
      ? Text(doneLabel, style: const TextStyle(color: kOk, fontWeight: FontWeight.w800))
      : ActionButton(label: label,
          onPressed: () => c.run(action ?? (() => c.api.setFlag(key)), doneLabel));
}

/// Date + reason form used by teacher and child leave requests.
class LeaveForm extends StatefulWidget {
  final AppController c;
  final String person;
  const LeaveForm({super.key, required this.c, required this.person});
  @override
  State<LeaveForm> createState() => _LeaveFormState();
}
class _LeaveFormState extends State<LeaveForm> {
  final _date = TextEditingController();
  final _reason = TextEditingController();
  @override
  void dispose() { _date.dispose(); _reason.dispose(); super.dispose(); }
  @override
  Widget build(BuildContext context) => Column(children: [
    Field(controller: _date, label: 'Date (YYYY-MM-DD)', keyboardType: TextInputType.datetime),
    Field(controller: _reason, label: 'Reason'),
    Align(alignment: Alignment.centerRight, child: PillButton(label: 'Send request', onPressed: () {
      if (_date.text.trim().isEmpty || _reason.text.trim().isEmpty) {
        widget.c.notify('Enter date and reason');
        return;
      }
      widget.c.run(() => widget.c.api.applyLeave(widget.person, _date.text.trim(), _reason.text.trim()),
          'Leave request sent');
      _reason.clear();
    })),
  ]);
}

/// Full change-password form (current, new, confirm).
class PasswordForm extends StatefulWidget {
  final AppController c;
  const PasswordForm({super.key, required this.c});
  @override
  State<PasswordForm> createState() => _PasswordFormState();
}
class _PasswordFormState extends State<PasswordForm> {
  final _current = TextEditingController();
  final _next = TextEditingController();
  final _confirm = TextEditingController();
  @override
  void dispose() { _current.dispose(); _next.dispose(); _confirm.dispose(); super.dispose(); }
  Future<void> _submit() async {
    if (_current.text.isEmpty || _next.text.length < 6 || _next.text != _confirm.text) {
      widget.c.notify('Check your current password and confirm the new one (min 6 characters)');
      return;
    }
    try {
      await widget.c.api.changePassword(_current.text, _next.text);
      _current.clear(); _next.clear(); _confirm.clear();
      widget.c.notify('Password updated');
    } catch (e) {
      widget.c.notify('Error: $e');
    }
  }
  @override
  Widget build(BuildContext context) => Column(children: [
    Field(controller: _current, label: 'Current password', obscureText: true),
    Field(controller: _next, label: 'New password (min 6 chars)', obscureText: true),
    Field(controller: _confirm, label: 'Confirm new password', obscureText: true),
    Align(alignment: Alignment.centerRight,
        child: PillButton(label: 'Change password', onPressed: _submit)),
  ]);
}

String _ddmmyyyy(String iso) { final p = iso.split('-'); return p.length == 3 ? '${p[2]}-${p[1]}-${p[0]}' : iso; }
String grade(double v) => v >= 45 ? 'A+' : v >= 40 ? 'A' : v >= 30 ? 'B' : v >= 20 ? 'C' : 'Needs support';

Widget _notices(SchoolState s) => SectionCard(title: 'Notices', icon: Icons.campaign, child: s.notices.isEmpty
  ? const Text('No notices yet.', style: TextStyle(color: kMuted))
  : Column(children: s.notices.map((n) => RowLine(label: Text(n))).toList()));
Widget _alerts(SchoolState s) => SectionCard(title: 'Notifications', icon: Icons.notifications, child: s.alerts.isEmpty
  ? const Text('No alerts yet.', style: TextStyle(color: kMuted))
  : Column(children: s.alerts.map((a) => RowLine(label: Text(a))).toList()));
Widget _audit(SchoolState s) => SectionCard(title: 'Audit log (read only)', icon: Icons.history, child: s.audit.isEmpty
  ? const Text('No actions yet.', style: TextStyle(color: kMuted))
  : Column(children: s.audit.take(30).map((a) => RowLine(label: Text(a))).toList()));

Widget _busCard(AppController c) {
  final s = c.state;
  return SectionCard(title: 'Route 1', icon: Icons.directions_bus, child: Column(children: [
    ...List.generate(s.stops.length, (i) => RowLine(label: Text(s.stops[i]),
      trailing: i == s.busIndex ? const Text('Bus is here', style: TextStyle(fontWeight: FontWeight.w800, color: kOk))
        : i < s.busIndex ? const Text('Passed', style: TextStyle(color: kMuted)) : null)),
    const SizedBox(height: 8),
    ActionButton(label: 'Move bus to next stop', onPressed: () => c.run(() => c.api.nextBus())),
  ]));
}

Widget _timetableCard() => SectionCard(title: 'Thursday, 31 December', icon: Icons.calendar_month,
  child: Column(children: const [
  RowLine(label: Text('9:00'), trailing: Text('Maths')),
  RowLine(label: Text('10:00'), trailing: Text('English')),
  RowLine(label: Text('11:15'), trailing: Text('Science')),
  RowLine(label: Text('12:15'), trailing: Text('Tamil')),
]));

Widget _libraryCard(AppController c) {
  final s = c.state;
  return SectionCard(title: 'Library', icon: Icons.menu_book, child: Column(children: [
    RowLine(label: const Text('Science Atlas, available'), trailing: s.flag('libraryIssued')
      ? const Text('Issued, due 13-01-2027', style: TextStyle(color: kOk, fontWeight: FontWeight.w800))
      : ActionButton(label: 'Issue', onPressed: () => c.run(() => c.api.libraryIssue('Science Atlas'), 'Issued'))),
    RowLine(label: const Text('Tamil Stories, 4 days late, fine Rs 8'), trailing: s.flag('libraryReturned')
      ? const Text('Returned', style: TextStyle(color: kOk, fontWeight: FontWeight.w800))
      : ActionButton(label: 'Return', onPressed: () => c.run(() => c.api.libraryReturn('Tamil Stories'), 'Returned'))),
  ]));
}

Widget _circularsCard(AppController c) => SectionCard(title: 'Circulars', icon: Icons.campaign,
  child: RowLine(
    label: const Text('Annual day circular\n23-01-2027'),
    trailing: onceButton(c, 'circularRead', 'Mark as read', 'Read', () => c.api.readCircular()),
  ));

Widget _homeworkCard(AppController c, String role) {
  final s = c.state;
  return Column(children: [
    if (role == 'Teacher') SectionCard(title: 'New homework', icon: Icons.edit, child: PromptInput(
      hint: 'Title, e.g. Fractions sheet', buttonLabel: 'Assign',
      onSubmit: (title) async { await c.run(() => c.api.assignHomework(title, '09-01-2027'), 'Homework assigned'); })),
    SectionCard(title: 'Homework', icon: Icons.assignment, child: s.homework.isEmpty
      ? const Text('No homework.', style: TextStyle(color: kMuted))
      : Column(children: s.homework.map((h) => RowLine(
      label: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(h.title, style: const TextStyle(fontWeight: FontWeight.w700)),
        Text('Due ${h.dueDate}', style: const TextStyle(fontSize: 12, color: kMuted)),
      ]),
      trailing: role == 'Teacher'
        ? (h.submitted ? (h.grade.isNotEmpty
            ? Text('Graded ${h.grade}', style: const TextStyle(color: kOk))
            : SizedBox(width: 180, child: PromptInput(hint: 'Grade', buttonLabel: 'Save grade',
                onSubmit: (g) => c.run(() => c.api.gradeHomework(h.id, g), 'Grade saved'))))
            : const Text('Awaiting', style: TextStyle(color: kMuted)))
        : (h.submitted ? Text('Submitted ${h.grade}', style: const TextStyle(color: kOk))
            : ActionButton(label: 'Submit', onPressed: () => c.run(() => c.api.submitHomework(h.id), 'Submitted'))),
    )).toList())),
  ]);
}

Widget _feeStructureCard(AppController c) {
  final s = c.state;
  const tuition = 12000;
  final sch = s.flag('scholarshipApplied');
  final late = s.flag('lateFeeApplied');
  final total = tuition - (sch ? 1200 : 0) + (late ? 100 : 0);
  return SectionCard(title: 'Fee structure, per term', icon: Icons.money, child: Column(children: [
    RowLine(label: const Text('Tuition'), trailing: Text(s.inr(tuition))),
    RowLine(label: const Text('Instalments'), trailing: Text('2 of ${s.inr((tuition - (sch ? 1200 : 0)) / 2)}')),
    RowLine(label: const Text('Sibling scholarship 10%'),
      trailing: onceButton(c, 'scholarshipApplied', 'Apply', '- ${s.inr(1200)}',
          () => c.api.feeStructure(true, late))),
    RowLine(label: const Text('Late fee after due date'),
      trailing: onceButton(c, 'lateFeeApplied', 'Apply rule', '+ ${s.inr(100)}',
          () => c.api.feeStructure(sch, true))),
    RowLine(label: const Text('Total', style: TextStyle(fontWeight: FontWeight.w800)),
      trailing: Text(s.inr(total), style: const TextStyle(fontWeight: FontWeight.w800))),
  ]));
}

class _LedgerCard extends StatefulWidget {
  final AppController c;
  const _LedgerCard({required this.c});
  @override
  State<_LedgerCard> createState() => _LedgerCardState();
}
class _LedgerCardState extends State<_LedgerCard> {
  final _search = TextEditingController();
  String _query = '';
  String _receipt = '';
  String _csv = '';

  @override
  void dispose() { _search.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final s = widget.c.state;
    final waived = s.flag('waive');
    final rows = [
      ('INV-1', 'Anu', (s.anu?.due ?? 0) > 0 ? 'Overdue' : 'Paid'),
      ('INV-2', 'Bala', 'Paid'),
      ('INV-3', 'Divya', waived ? 'Waived' : 'Partial'),
      ('INV-4', 'Farid', 'Paid'),
    ];
    final matched = rows.where((r) => '${r.$1} ${r.$2} ${r.$3}'.toLowerCase().contains(_query.toLowerCase())).toList();
    return Column(children: [
      SectionCard(title: 'Invoices', icon: Icons.receipt_long, child: Column(children: [
        Field(controller: _search, label: 'Search name or status'),
        Row(children: [
          PillButton(label: 'Filter', onPressed: () => setState(() => _query = _search.text.trim())),
          const SizedBox(width: 8),
          if (_query.isNotEmpty) PillButton(label: 'Clear', selected: true,
            onPressed: () { _search.clear(); setState(() => _query = ''); }),
        ]),
        ...matched.map((r) => RowLine(
          label: Text('${r.$1}  ${r.$2}'),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            Text(r.$3, style: TextStyle(color: r.$3 == 'Paid' || r.$3 == 'Waived' ? kOk : kBad,
                fontWeight: FontWeight.w700)),
            const SizedBox(width: 6),
            if (r.$3 == 'Paid' || r.$3 == 'Waived')
              ActionButton(label: 'Receipt', onPressed: () => setState(() =>
                  _receipt = '${r.$1} (${r.$2}), paid in full (PDF not included in prototype)'))
            else onceButton(widget.c, 'rem${r.$1}', 'Remind', 'Reminder sent',
                () => widget.c.api.setFlag('rem${r.$1}', true)),
          ]),
        )),
        if (matched.isEmpty) const Text('No invoices match.', style: TextStyle(color: kMuted)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          onceButton(widget.c, 'bulk', 'Send all reminders', 'All reminders sent'),
          PillButton(label: 'Export CSV', onPressed: () => setState(() => _csv =
              'invoice,student,status\n' + rows.map((r) => '${r.$1},${r.$2},${r.$3}').join('\n'))),
        ]),
        if (_receipt.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 10),
          child: Text('Receipt preview: $_receipt', style: const TextStyle(fontWeight: FontWeight.w700))),
        if (_csv.isNotEmpty) ...[
          const SizedBox(height: 10),
          Container(width: double.infinity, padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: kBg, borderRadius: BorderRadius.circular(12)),
            child: SelectableText(_csv, style: const TextStyle(fontSize: 12, fontFamily: 'monospace'))),
        ],
      ])),
    ]);
  }
}

Widget _ledgerCard(AppController c) => _LedgerCard(c: c);

Widget _orgTree(SchoolState s, {int? onlyHod}) {
  final hods = (s.org['hods'] as List? ?? []).map((e) => e.toString()).toList();
  final teachers = (s.org['teachers'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  final classTeachers = Map<String, dynamic>.from(s.org['classTeachers'] as Map? ?? {});
  final pupils = (s.org['students'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  return Column(children: List.generate(hods.length, (hi) {
    if (onlyHod != null && onlyHod != hi) return const SizedBox.shrink();
    final mine = teachers.asMap().entries.where((e) => e.value['hod'].toString() == '$hi');
    return SectionCard(title: 'HOD: ${hods[hi]}', icon: Icons.account_tree, child: Column(children: mine.map((entry) {
      final ti = entry.key;
      final classes = classTeachers.entries.where((e) => e.value.toString() == '$ti');
      return Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(entry.value['name'].toString(), style: const TextStyle(fontWeight: FontWeight.w800)),
        ...classes.map((ce) => Text('Class ${ce.key}: ${pupils.where((p) => p['class'] == ce.key).map((p) => p['name']).join(', ')}',
            style: const TextStyle(fontSize: 12, color: kMuted))),
        if (classes.isEmpty) const Text('No class assigned', style: TextStyle(fontSize: 12, color: kMuted)),
      ]));
    }).toList()));
  }));
}

Widget _myClassesCard(SchoolState s) {
  final teachers = (s.org['teachers'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  final classTeachers = Map<String, dynamic>.from(s.org['classTeachers'] as Map? ?? {});
  final pupils = (s.org['students'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  final mine = classTeachers.entries.where((e) => e.value.toString() == '0').map((e) => e.key).toList();
  if (mine.isEmpty) return SectionCard(title: 'My classes', icon: Icons.class_,
    child: const Text('No class assigned yet.', style: TextStyle(color: kMuted)));
  return Column(children: mine.map((c) => SectionCard(
    title: 'Class $c (class teacher: ${teachers.isNotEmpty ? teachers[0]['name'] : ''})',
    icon: Icons.class_,
    child: Column(children: pupils.where((p) => p['class'] == c).map((p) =>
      RowLine(label: Text(p['name'].toString()))).toList()),
  )).toList());
}

/// Full Principal/Admin organisation editor with validation on the backend.
class OrgManager extends StatefulWidget {
  final AppController c;
  const OrgManager({super.key, required this.c});
  @override
  State<OrgManager> createState() => _OrgManagerState();
}
class _OrgManagerState extends State<OrgManager> {
  final _hod = TextEditingController();
  final _teacher = TextEditingController();
  final _class = TextEditingController();
  final _student = TextEditingController();
  String? _studentClass;

  @override
  void dispose() { _hod.dispose(); _teacher.dispose(); _class.dispose(); _student.dispose(); super.dispose(); }

  List<String> get _hods => (widget.c.state.org['hods'] as List? ?? []).map((e) => e.toString()).toList();
  List<Map<String, dynamic>> get _teachers =>
      (widget.c.state.org['teachers'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  Map<String, dynamic> get _classTeachers => Map<String, dynamic>.from(widget.c.state.org['classTeachers'] as Map? ?? {});
  List<Map<String, dynamic>> get _pupils =>
      (widget.c.state.org['students'] as List? ?? []).map((e) => Map<String, dynamic>.from(e as Map)).toList();

  Future<void> _save(Map<String, dynamic> org) =>
      widget.c.run(() => widget.c.api.updateOrg(org), 'Saved');
  Map<String, dynamic> _copy() => Map<String, dynamic>.from(widget.c.state.org);

  Future<void> _rename(BuildContext context, String title, String current, void Function(String) apply) async {
    final ctrl = TextEditingController(text: current);
    final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Field(controller: ctrl, label: 'Name'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        PillButton(label: 'Save', onPressed: () => Navigator.pop(ctx, true)),
      ],
    ));
    if (ok == true && ctrl.text.trim().isNotEmpty) apply(ctrl.text.trim());
    ctrl.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hods = _hods;
    final teachers = _teachers;
    final classTeachers = _classTeachers;
    final pupils = _pupils;
    final classes = classTeachers.keys.toList();
    final hodItems = hods.isEmpty
        ? [const DropdownMenuItem<int>(value: 0, child: Text('None'))]
        : List.generate(hods.length, (i) => DropdownMenuItem(value: i, child: Text(hods[i])));
    final classItems = classes.map((c) => DropdownMenuItem<String>(value: c, child: Text(c))).toList();

    return Column(children: [
      SectionCard(title: 'Overview', icon: Icons.account_tree,
        child: Text('Oversees ${hods.length} HODs, ${teachers.length} teachers and ${pupils.length} students.')),
      SectionCard(title: 'HODs', icon: Icons.groups, child: Column(children: [
        ...List.generate(hods.length, (i) => RowLine(
          label: Text(hods[i]),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            IconButton(icon: const Icon(Icons.edit, size: 18), onPressed: () => _rename(context, 'Rename HOD', hods[i], (v) {
              final org = _copy(); final list = List<String>.from(hods); list[i] = v; org['hods'] = list; _save(org);
            })),
            IconButton(icon: const Icon(Icons.delete, size: 18, color: kBad), onPressed: () {
              if (teachers.any((t) => t['hod'].toString() == '$i')) {
                widget.c.notify('Move this HOD\'s teachers first'); return;
              }
              final org = _copy(); final list = List<String>.from(hods);
              list.removeAt(i); org['hods'] = list;
              org['teachers'] = teachers.map((t) => {
                final m = Map<String, dynamic>.from(t);
                final h = int.tryParse('${m['hod']}') ?? 0;
                if (h > i) m['hod'] = h - 1;
                return m;
              }).toList();
              _save(org);
            }),
          ]),
        )),
        Field(controller: _hod, label: 'New HOD and department'),
        Align(alignment: Alignment.centerRight, child: PillButton(label: 'Add HOD', onPressed: () {
          final v = _hod.text.trim(); if (v.isEmpty) return widget.c.notify('Enter a name first');
          final org = _copy(); org['hods'] = [...hods, v]; _save(org); _hod.clear();
        })),
      ])),
      SectionCard(title: 'Teachers and their HOD', icon: Icons.person, child: Column(children: [
        ...List.generate(teachers.length, (i) => RowLine(
          label: Row(children: [
            Expanded(child: Text(teachers[i]['name'].toString(), overflow: TextOverflow.ellipsis)),
            IconButton(icon: const Icon(Icons.edit, size: 18), onPressed: () => _rename(context, 'Rename teacher',
              teachers[i]['name'].toString(), (v) {
                final org = _copy(); final list = teachers.map((m) => Map<String, dynamic>.from(m)).toList();
                list[i]['name'] = v; org['teachers'] = list; _save(org);
              })),
          ]),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            DropdownButton<int>(
              value: int.tryParse('${teachers[i]['hod']}') ?? 0,
              items: hodItems,
              onChanged: (v) { if (v == null) return;
                final org = _copy(); final list = teachers.map((m) => Map<String, dynamic>.from(m)).toList();
                list[i]['hod'] = v; org['teachers'] = list; _save(org); },
            ),
            IconButton(icon: const Icon(Icons.delete, size: 18, color: kBad), onPressed: () {
              final org = _copy(); org['classTeachers'] = classTeachers.map((k, v) =>
                  MapEntry(k, v.toString() == '$i' ? '' : (int.tryParse('$v') != null && int.parse('$v') > i
                      ? '${int.parse('$v') - 1}' : v)));
              org['teachers'] = teachers.asMap().entries.where((e) => e.key != i).map((e) {
                final m = Map<String, dynamic>.from(e.value);
                final h = int.tryParse('${m['hod']}') ?? 0;
                if (h > i) m['hod'] = h - 1;
                return m;
              }).toList();
              _save(org);
            }),
          ]),
        )),
        Field(controller: _teacher, label: 'New teacher name'),
        Align(alignment: Alignment.centerRight, child: PillButton(label: 'Add teacher', onPressed: () {
          final v = _teacher.text.trim(); if (v.isEmpty || hods.isEmpty) return widget.c.notify('Enter a name and add an HOD first');
          final org = _copy(); org['teachers'] = [...teachers, {'name': v, 'hod': 0}]; _save(org); _teacher.clear();
        })),
      ])),
      SectionCard(title: 'Class teachers', icon: Icons.class_, child: Column(children: [
        ...classes.map((c) => RowLine(label: Text('Class $c'), trailing: DropdownButton<String>(
          value: classTeachers[c].toString().isEmpty ? '' : classTeachers[c].toString(),
          items: [const DropdownMenuItem(value: '', child: Text('Not assigned')),
            ...List.generate(teachers.length, (i) => DropdownMenuItem(value: '$i', child: Text(teachers[i]['name'].toString())))],
          onChanged: (v) {
            if (v != null && v.isNotEmpty) {
              final load = classTeachers.values.where((x) => x.toString() == v).length;
              if (load >= 2) { widget.c.notify('${teachers[int.parse(v)]['name']} already has 2 classes'); return; }
            }
            final org = _copy(); final map = Map<String, dynamic>.from(classTeachers); map[c] = v ?? '';
            org['classTeachers'] = map; _save(org);
          },
        ))),
        Field(controller: _class, label: 'New class, e.g. 8A'),
        Align(alignment: Alignment.centerRight, child: PillButton(label: 'Add class', onPressed: () {
          final v = _class.text.trim().toUpperCase();
          if (v.isEmpty || classTeachers.containsKey(v)) return widget.c.notify('Enter a new class name');
          final org = _copy(); final map = Map<String, dynamic>.from(classTeachers); map[v] = '';
          org['classTeachers'] = map; _save(org); _class.clear();
        })),
        const Text('A teacher can hold up to 2 classes.', style: TextStyle(fontSize: 11, color: kMuted)),
      ])),
      SectionCard(title: 'Students', icon: Icons.school, child: Column(children: [
        ...List.generate(pupils.length, (i) => RowLine(
          label: Row(children: [
            Expanded(child: Text(pupils[i]['name'].toString(), overflow: TextOverflow.ellipsis)),
            IconButton(icon: const Icon(Icons.edit, size: 18), onPressed: () => _rename(context, 'Rename student',
              pupils[i]['name'].toString(), (v) {
                final org = _copy(); final list = pupils.map((m) => Map<String, dynamic>.from(m)).toList();
                list[i]['name'] = v; org['students'] = list; _save(org);
              })),
          ]),
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            DropdownButton<String>(
              value: classItems.any((e) => e.value == pupils[i]['class'].toString())
                  ? pupils[i]['class'].toString() : null,
              hint: const Text('Class'),
              items: classItems,
              onChanged: (v) { if (v == null) return;
                final org = _copy(); final list = pupils.map((m) => Map<String, dynamic>.from(m)).toList();
                list[i]['class'] = v; org['students'] = list; _save(org); },
            ),
            IconButton(icon: const Icon(Icons.delete, size: 18, color: kBad), onPressed: () {
              final org = _copy(); org['students'] = pupils.asMap().entries.where((e) => e.key != i)
                  .map((e) => e.value).toList(); _save(org);
            }),
          ]),
        )),
        Field(controller: _student, label: 'New student name'),
        if (classes.isNotEmpty) DropdownButtonFormField<String>(
          value: _studentClass != null && classes.contains(_studentClass) ? _studentClass : classes.first,
          decoration: const InputDecoration(isDense: true, border: OutlineInputBorder()),
          items: classItems,
          onChanged: (v) => setState(() => _studentClass = v),
        ),
        const SizedBox(height: 8),
        Align(alignment: Alignment.centerRight, child: PillButton(label: 'Add student', onPressed: () {
          final v = _student.text.trim();
          if (v.isEmpty || classes.isEmpty) return widget.c.notify('Enter a name and add a class first');
          final org = _copy();
          org['students'] = [...pupils, {'name': v, 'class': _studentClass ?? classes.first}];
          _save(org); _student.clear();
        })),
      ])),
      _orgTree(widget.c.state),
    ]);
  }
}

class _PeriodsCard extends StatefulWidget {
  final AppController c;
  const _PeriodsCard({required this.c});
  @override
  State<_PeriodsCard> createState() => _PeriodsCardState();
}
class _PeriodsCardState extends State<_PeriodsCard> {
  bool _offline = false;
  int _queue = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.state;
    return Column(children: [
      SectionCard(title: 'Period 1 attendance', icon: Icons.fact_check, child: Column(children: [
        Text(_offline ? 'Offline, $_queue waiting to sync' : 'Online, synced',
            style: TextStyle(color: _offline ? kBad : kOk, fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, children: [
          PillButton(label: _offline ? 'Go online' : 'Go offline',
            onPressed: () => setState(() {
              if (_offline) { c.notify('$_queue changes synced'); _queue = 0; }
              _offline = !_offline;
            })),
          ActionButton(label: 'Mark all present', onPressed: () {
            if (_offline) _queue++;
            c.run(() => c.api.markAllPresent(), 'Marked all present');
          }),
        ]),
        const SizedBox(height: 8),
        ...s.students.map((k) => RowLine(label: Text(k.name), trailing: Wrap(spacing: 4, children:
          ['P','A','L','H'].map((code) => InkWell(onTap: () {
            if (_offline) _queue++;
            c.run(() => c.api.periodAttendance(k.id, code));
          }, child: Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(8),
              border: Border.all(color: s.periodAttendance[k.id] == code ? Colors.amber : kLine,
                  width: s.periodAttendance[k.id] == code ? 3 : 1)),
            child: Text(code, style: const TextStyle(fontWeight: FontWeight.w700))))).toList()))),
        const Text('P present, A absent, L late, H half day', style: TextStyle(fontSize: 11, color: kMuted)),
      ])),
      SectionCard(title: 'Approvals and logs', icon: Icons.approval, child: Column(children: [
        RowLine(label: const Text('Anu leave, 04-01-2027: class teacher'),
          trailing: onceButton(c, 'l1', 'Approve', 'Approved')),
        RowLine(label: const Text('RFID: Anu in at 08:52'),
          trailing: onceButton(c, 'rfid', 'Acknowledge', 'Seen')),
        RowLine(label: const Text('Backdated edit, Bala 28-12-2026'),
          trailing: onceButton(c, 'back', 'Send for approval', 'Waiting for principal')),
      ])),
    ]);
  }
}

class _MarksCard extends StatefulWidget {
  final AppController c;
  const _MarksCard({required this.c});
  @override
  State<_MarksCard> createState() => _MarksCardState();
}
class _MarksCardState extends State<_MarksCard> {
  final _max = TextEditingController();
  final _weightage = TextEditingController();
  final _csv = TextEditingController();
  final _reason = TextEditingController();

  @override
  void dispose() { _max.dispose(); _weightage.dispose(); _csv.dispose(); _reason.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final s = c.state;
    final max = s.flagInt('examMax', 50);
    final wt = s.flagInt('examWeightage', 20);
    final locked = s.flag('markSheetLocked');
    return Column(children: [
      SectionCard(title: 'Exam setup', icon: Icons.settings, child: Column(children: [
        Field(controller: _max, label: 'Maximum marks', keyboardType: TextInputType.number),
        Field(controller: _weightage, label: 'Weightage %', keyboardType: TextInputType.number),
        Align(alignment: Alignment.centerRight, child: ActionButton(
          label: 'Save exam',
          done: locked, doneLabel: 'Locked',
          onPressed: () => c.run(() => c.api.examSetup(
              int.tryParse(_max.text.trim()) ?? max,
              int.tryParse(_weightage.text.trim()) ?? wt), 'Exam setup saved'))),
        const SizedBox(height: 8),
        Text('Max $max, weightage $wt%, percentage grading. ${locked ? 'Locked' : 'Version ${s.flagInt('examVersion', 1)}'}',
            style: const TextStyle(fontSize: 12, color: kMuted)),
      ])),
      SectionCard(title: 'Marks', icon: Icons.score, child: Column(children: [
        ...List.generate(s.students.length, (i) => RowLine(
          label: Text(s.students[i].name),
          trailing: Text('${i < s.examMarks.length ? s.examMarks[i] : 0}', style: const TextStyle(fontWeight: FontWeight.w700)))),
        const SizedBox(height: 8),
        Field(controller: _csv, label: 'CSV lines: Anu,45', maxLines: 3),
        Align(alignment: Alignment.centerRight, child: PillButton(label: 'Import CSV', onPressed: () =>
          c.run(() => c.api.examImport(_csv.text), 'Marks imported'))),
        const SizedBox(height: 10),
        Field(controller: _reason, label: 'Reason for grace marks'),
        Wrap(spacing: 8, children: [
          ActionButton(label: 'Add 2 grace marks to Anu', done: locked, doneLabel: 'Locked',
            onPressed: () => c.run(() => c.api.examGrace(_reason.text.trim(), s.students.isNotEmpty ? s.students.first.name : 'Anu'),
                'Grace marks added')),
          ActionButton(label: 'Lock mark sheet', done: locked, doneLabel: 'Locked',
            onPressed: () => c.run(() => c.api.examLock(), 'Mark sheet locked')),
        ]),
      ])),
      SectionCard(title: 'Report card preview', icon: Icons.assessment, child: locked
        ? Column(children: List.generate(s.students.length, (i) => RowLine(
            label: Text(s.students[i].name),
            trailing: Text('${max == 0 ? 0 : (100 * (i < s.examMarks.length ? s.examMarks[i] : 0) / max).round()}%'))))
        : const Text('Lock the mark sheet first.', style: TextStyle(color: kMuted))),
    ]);
  }
}

String s_inr(SchoolState s, num v) => s.inr(v);

Map<String, Map<String, PageBuilder>> rolePages() {
  PageBuilder profile = (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
    SectionCard(title: 'My profile', icon: Icons.person, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(c.api.currentUser?.name ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      const SizedBox(height: 4),
      Text(c.api.currentUser?.email ?? '', style: const TextStyle(color: kMuted)),
      Text('Role: ${c.api.currentUser?.role ?? ''}', style: const TextStyle(color: kMuted)),
      const SizedBox(height: 12),
      const Text('Change password', style: TextStyle(fontWeight: FontWeight.w800)),
      const SizedBox(height: 8),
      PasswordForm(c: c),
    ])),
    SectionCard(title: 'Storage', icon: Icons.cloud,
      child: Text('Backend: ${c.state.storageType}\nSupabase Storage: ${c.state.supabaseStorage} (bucket: ${c.state.storageBucket})',
          style: const TextStyle(color: kMuted))),
  ]);
  PageBuilder usersPage = (context, c) => UserManagementScreen(c: c);

  final admin = <String, PageBuilder>{
    'Profile': profile,
    'Users': usersPage,
    'Today': (context, c) { final s = c.state; return ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Today', icon: Icons.home, child: StatsGrid(tiles: [
        StatTile(value: '${s.presentCount}/${s.students.length}', label: 'present'),
        StatTile(value: s.inr(s.totalDue), label: 'fees due')])),
      SectionCard(title: 'Needs attention', icon: Icons.warning, child: Column(children:
        (s.students.where((k) => s.risk(k) > 0).toList()..sort((a,b)=>s.risk(b).compareTo(s.risk(a))))
          .map((k) => RowLine(label: Text(k.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            trailing: Text([if (s.weakTopics(k).isNotEmpty) 'weak in ${s.weakTopics(k).join(', ')}',
              if (!k.present) 'absent', if (k.due > 0) 'fees due'].join('; '),
              textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, color: kMuted)))).toList())),
    ]); },
    'Fees': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Term fees', icon: Icons.payments, child: Column(children: c.state.students.map((k) =>
        RowLine(label: Text(k.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          trailing: k.due > 0 ? Row(mainAxisSize: MainAxisSize.min, children: [
            Text(s_inr(c.state, k.due), style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(width: 8),
            ActionButton(label: 'Record payment', onPressed: () => c.run(() => c.api.payFees(k.id), 'Payment recorded'))])
            : const Text('Paid', style: TextStyle(color: kOk, fontWeight: FontWeight.w800)))).toList()))]),
    'Staff': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Leave requests', icon: Icons.people, child: Column(children: c.state.leaves.map((l) =>
        RowLine(label: Text('${l.person}, ${_ddmmyyyy(l.date)}'),
          trailing: l.status == 'Pending' ? Row(mainAxisSize: MainAxisSize.min, children: [
            ActionButton(label: 'Approve', onPressed: () => c.run(() => c.api.leaveDecision(l.id, 'Approved'))),
            const SizedBox(width: 6),
            PillButton(label: 'Reject', color: kBad, onPressed: () => c.run(() => c.api.leaveDecision(l.id, 'Rejected')))])
            : Text(l.status, style: const TextStyle(fontWeight: FontWeight.w800)))).toList()))]),
    'Plans': (context, c) { final s=c.state; return ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title:'Per-student subscription', icon: Icons.bar_chart, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
        Text('Students: ${s.studentsCount}'),
        Slider(value:s.studentsCount.toDouble(), min:100, max:3000, divisions:58,
          onChanged:(v)=>c.run(()=>c.api.pricing(v.toInt(), s.price, s.cost))),
        Text('Price per student per month: ${s.inr(s.price)}'),
        Slider(value:s.price.toDouble(), min:5, max:150, divisions:29,
          onChanged:(v)=>c.run(()=>c.api.pricing(s.studentsCount, v.toInt(), s.cost))),
        Text('Running cost per student per month: ${s.inr(s.cost)}'),
        Slider(value:s.cost.toDouble(), min:1, max:60, divisions:59,
          onChanged:(v)=>c.run(()=>c.api.pricing(s.studentsCount, s.price, v.toInt()))),
        const SizedBox(height:8),
        StatsGrid(tiles:[StatTile(value:s.inr(s.studentsCount*s.price), label:'monthly revenue'),
          StatTile(value:s.inr(s.studentsCount*s.price*12), label:'yearly revenue'),
          StatTile(value:s.inr(s.studentsCount*(s.price-s.cost)), label:'monthly margin')])]))]); },
    'Admissions': (context, c) { const stages=['Enquiry','Visit','Documents','Admitted']; return ListView(
      padding: const EdgeInsets.all(14), children:[SectionCard(title:'Applications', icon: Icons.person_add, child: Column(children:[
        ...List.generate(c.state.applications.length,(i){
          final parts=c.state.applications[i].split('|');
          final stage=int.tryParse(parts.last)??0;
          return RowLine(label: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
            Text(parts.first), Text(stages[stage.clamp(0,3)], style: const TextStyle(fontSize:11,color:kMuted))]),
            trailing: stage<3 ? ActionButton(label:'Move to ${stages[stage+1]}',
              onPressed:()=>c.run(()=>c.api.advanceAdmission(i))) : const Text('Done', style: TextStyle(color:kOk,fontWeight:FontWeight.w800)));
        }),
        const SizedBox(height:10),
        PromptInput(hint:'Child and class', buttonLabel:'Add enquiry', onSubmit:(v)=>c.run(()=>c.api.admit(v,0))) ]))]); },
    'Transport': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_busCard(c)]),
    'Billing': (context, c) { final s=c.state; return ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'School subscription', icon: Icons.payments, child: Column(children:[
        RowLine(label: const Text('Students'), trailing: Text('${s.studentsCount}')),
        RowLine(label: const Text('Per student per month'), trailing: Text(s.inr(s.price))),
        RowLine(label: const Text('Invoice total'), trailing: Text(s.inr(s.studentsCount*s.price),
          style: const TextStyle(fontWeight: FontWeight.w800))),
        const SizedBox(height:8),
        if (s.subscriptionActive) const Text('Demo subscription active.', style: TextStyle(color:kOk,fontWeight:FontWeight.w700))
        else ActionButton(label:'Start subscription (demo)', onPressed:()=>c.run(()=>c.api.subscribe()))]))]); },
    'Holiday': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Declare a holiday', icon: Icons.event, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
        PromptInput(hint:'YYYY-MM-DD|YYYY-MM-DD|reason', buttonLabel:'Declare holiday', onSubmit:(v) async {
          final parts=v.split('|'); if(parts.length!=3){ c.notify('Enter as: from|to|reason'); return; }
          await c.run(()=>c.api.declareHoliday(parts[0].trim(), parts[1].trim(), parts[2].trim()), 'Parents notified');
        }),
        const SizedBox(height:8), const Text('Format: from date | to date | reason', style: TextStyle(fontSize:11,color:kMuted)),
        ...c.state.notices.map((n)=>Padding(padding: const EdgeInsets.only(top:8), child: Text(n, style: const TextStyle(color:kOk))))]))]),
    'Lifecycle': (context, c) { final s = c.state; final due = s.anu?.due ?? 0;
      return ListView(padding: const EdgeInsets.all(14), children:[
        SectionCard(title:'Admission of Kavin', icon: Icons.account_tree, child: Column(children:[
          RowLine(label: const Text('1. Online application'), trailing: onceButton(c,'app','Submit','Submitted')),
          RowLine(label: const Text('2. Birth certificate'), trailing: onceButton(c,'doc','Upload','Uploaded')),
          RowLine(label: const Text('3. Verify document'), trailing: onceButton(c,'ver','Verify','Verified')),
        ])),
        SectionCard(title:'Enrolment', icon: Icons.badge, child: s.flag('ver')
          ? RowLine(label: const Text('Roll number'), trailing: onceButton(c,'roll','Enrol','6A-014'))
          : const Text('Verify the document first.', style: TextStyle(color:kMuted))),
        SectionCard(title:'Student records', icon: Icons.school, child: Column(children:[
          RowLine(label: const Text('Link Anu and sibling Arun'), trailing: onceButton(c,'sib','Link','Linked')),
          RowLine(label: const Text('Promote Class 6 to 7'), trailing: onceButton(c,'pro','Promote','Promoted')),
          RowLine(label: const Text('Move Bala to section B'), trailing: onceButton(c,'sec','Transfer','Moved')),
          RowLine(label: const Text('Archive Class 12 leavers'), trailing: onceButton(c,'alum','Archive','In alumni')),
        ])),
        SectionCard(title:'Transfer certificate, Anu', icon: Icons.description, child: due > 0
          ? Text('Blocked: ${s.inr(due)} dues pending. Clear fees first.', style: const TextStyle(color:kBad,fontWeight:FontWeight.w700))
          : onceButton(c,'tc','Generate TC','TC-001 generated')),
      ]); },
    'Academics': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Classes and allocation', icon: Icons.school, child: Column(children:[
        RowLine(label: const Text('Class 6, sections A and B'), trailing: onceButton(c,'cls','Create','Created')),
        RowLine(label: const Text('Maths to Meena'), trailing: onceButton(c,'al','Allocate','Allocated')),
        RowLine(label: const Text('Elective: Computer or Art'), trailing: onceButton(c,'el','Open choice','Open')),
      ])),
      SectionCard(title:'Timetable builder', icon: Icons.calendar_month, child: Column(children:[
        PromptInput(hint:'Period number 1 to 8', buttonLabel:'Assign Meena to 6B Monday',
          keyboardType: TextInputType.number,
          onSubmit: (v) async {
            final n = int.tryParse(v) ?? 0;
            if (n < 1 || n > 8) { c.notify('Enter a period from 1 to 8'); return; }
            if (n == 1) { c.notify('Conflict: Meena already teaches 6A then'); return; }
            await c.run(() => c.api.setFlag('ttSlot', n), 'Saved');
          }),
        RowLine(label: const Text('Meena already teaches 6A in period 1'), trailing: const SizedBox.shrink()),
        if (c.state.flags.containsKey('ttSlot'))
          RowLine(label: Text('6B Monday period ${c.state.flags['ttSlot']}'),
            trailing: const Text('Saved', style: TextStyle(color: kOk))),
      ])),
      SectionCard(title:'Substitution', icon: Icons.swap_horiz, child: RowLine(
        label: const Text('Ravi absent, period 3'),
        trailing: onceButton(c,'subst','Assign Meena','Meena assigned'))),
    ]),
    'Organisation': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[OrgManager(c: c)]),
    'Ledger': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_ledgerCard(c)]),
    'Structure': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_feeStructureCard(c)]),
    'Circulars': (context, c) { final s = c.state; return ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Announcement', icon: Icons.campaign, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
        PromptInput(hint:'What should parents know?', buttonLabel:'Send by push, SMS and WhatsApp',
          onSubmit:(v)=>c.run(()=>c.api.sendAnnouncement(v), 'Announcement sent')),
        if (s.flag('announcementSent')) ...[
          const SizedBox(height: 8),
          const RowLine(label: Text('Push'), trailing: Text('4 of 4 delivered', style: TextStyle(color: kOk))),
          const RowLine(label: Text('SMS'), trailing: Text('3 of 4, 1 failed')),
          const RowLine(label: Text('WhatsApp'), trailing: Text('4 of 4 delivered', style: TextStyle(color: kOk))),
          RowLine(label: const Text('Read receipts'),
            trailing: Text('${s.flag('circularRead') ? 1 : 0} of 4')),
        ],
      ])),
      _notices(s),
    ]); },
    'AI notice': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[
      AiDraftBox(kind:'notice', hint:'What should parents know?',
        onGenerate:(prompt)=>c.api.aiDraft('notice', prompt, c.state.language),
        approved: c.state.flag('aiApproved_note'),
        onApprove: ()=>c.run(()=>c.api.setFlag('aiApproved_note'), 'Approved')),
    ]),
  };

  final teacher = <String, PageBuilder>{
    'Profile': profile,
    'Register': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:"Today's attendance", icon: Icons.checklist, child: Column(children:
        c.state.students.map((s)=>RowLine(label: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          trailing: Wrap(spacing:6, children:[
            ActionButton(label:'Present', done:s.present, doneLabel:'Present', onPressed:()=>c.run(()=>c.api.attendance(s.id,true))),
            ActionButton(label:'Absent', done:!s.present, doneLabel:'Absent', onPressed:()=>c.run(()=>c.api.attendance(s.id,false)))]))).toList()))]),
    'Scan': (context, c) { final s=c.state; return ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Answer sheets', icon: Icons.document_scanner, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
        Text(s.scanned?'4 sample sheets read.':'Scan a unit test to see who is stuck.', style: TextStyle(color:s.scanned?kOk:kMuted)),
        const SizedBox(height:10),
        ActionButton(label:'Scan sample test', done:s.scanned, doneLabel:'Scanned', onPressed:()=>c.run(()=>c.api.scanSampleTest(),'Sample scan complete'))])),
      HeatmapCard(topics:s.topics, rows:s.students.map((k)=>(name:k.name, marks:k.marks)).toList())]); },
    'Remedial': (context, c) { final s=c.state; final weak=s.anu==null?<String>[]:s.weakTopics(s.anu!);
      return ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Practice plan', icon: Icons.auto_stories, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
        if (s.remedialCreated) ...s.students.where((k)=>s.weakTopics(k).isNotEmpty).map((k)=>
          RowLine(label: Text(k.name, style: const TextStyle(fontWeight: FontWeight.w700)),
            trailing: Text(s.weakTopics(k).join(', ')))),
        const SizedBox(height:8),
        if(!s.remedialCreated) ActionButton(label:'Create remedial work', onPressed:()=>c.run(()=>c.api.createRemedial()))
        else ActionButton(label:s.remedialSent?'Sent to parents':'Send to parents', done:s.remedialSent,
          doneLabel:'Sent to parents', onPressed:()=>c.run(()=>c.api.sendRemedial(),'Practice plan sent'))])),
      AiDraftBox(kind:'remedial', hint:'Weak topics, e.g. ${weak.join(', ')}',
        onGenerate:(p)=>c.api.aiDraft('remedial', p, s.language),
        approved: s.flag('aiApproved_rem'),
        onApprove: ()=>c.run(()=>c.api.setFlag('aiApproved_rem'), 'Approved'))]); },
    'Me': (context, c) { final s=c.state; return ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'My leave', icon: Icons.event_busy, child: Column(children:
        s.leaves.map((l)=>RowLine(label: Text(_ddmmyyyy(l.date)), trailing: Text(l.status))).toList())),
      SectionCard(title:'Payslip, sample month', icon: Icons.payments, child: Column(children:[
        RowLine(label: const Text('Salary'), trailing: Text(s.inr(30000))),
        RowLine(label: const Text('Deduction'), trailing: Text(s.inr(0))),
        RowLine(label: const Text('Net pay'), trailing: Text(s.inr(30000), style: const TextStyle(fontWeight: FontWeight.w800))),
        const Text('One leave day a month is paid.', style: TextStyle(fontSize: 11, color: kMuted))])),
      _notices(s)]); },
    'Exams': (context, c) { final s=c.state; final max = s.flagInt('examMax', 50);
      return ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Unit test marks, out of $max', icon: Icons.grade, child: Column(children:[
        ...List.generate(s.students.length,(i)=>RowLine(label: Text(s.students[i].name),
          trailing: Text('${i < s.examMarks.length ? s.examMarks[i] : 0}  ${grade((s.examMarks[i] * max / 50).toDouble())}',
            style: const TextStyle(fontWeight: FontWeight.w700)))),
        const SizedBox(height:8),
        ActionButton(label: s.examPublished?'Published':'Publish report cards', done:s.examPublished,
          doneLabel:'Published', onPressed:()=>c.run(()=>c.api.publishExam(s.examMarks),'Report cards published'))]))]); },
    'Timetable': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_timetableCard()]),
    'Leave': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Apply for leave', icon: Icons.event_busy,
        child: LeaveForm(c: c, person: c.api.currentUser?.name ?? 'Teacher'))]),
    'Periods': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_PeriodsCard(c: c)]),
    'Marks': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_MarksCard(c: c)]),
    'Homework': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_homeworkCard(c,'Teacher')]),
    'AI remarks': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[
      AiDraftBox(kind:'remark', hint:'Facts about the student',
        onGenerate:(p)=>c.api.aiDraft('remark', p, c.state.language),
        approved: c.state.flag('aiApproved_remark'),
        onApprove: ()=>c.run(()=>c.api.setFlag('aiApproved_remark'), 'Approved'))]),
    'My classes': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_myClassesCard(c.state)]),
  };

  final parent = <String, PageBuilder>{
    'Profile': profile,
    'Today': (context, c) { final s=c.state; final k=s.anu; final w=k==null?<String>[]:s.weakTopics(k);
      final text='Anu is ${k!=null && k.present?'at school':'absent'} today. ${w.isNotEmpty?'Needs practice in ${w.join(' and ')}.':''}';
      return ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:"Anu's day", icon: Icons.home, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
        Wrap(spacing:8, children:[PillButton(label:'English', selected:s.language!='தமிழ்',
          onPressed:()=>c.run(()=>c.api.setLanguage('English'))),
          PillButton(label:'தமிழ்', selected:s.language=='தமிழ்',
            onPressed:()=>c.run(()=>c.api.setLanguage('தமிழ்')))]),
        const SizedBox(height:10), Text(text)])), _notices(s)]); },
    'Practice': (context, c) { final s=c.state; final weak=s.anu==null?<String>[]:s.weakTopics(s.anu!);
      return ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'At home', icon: Icons.auto_stories, child: s.remedialSent
        ? Column(children: weak.map((t)=>RowLine(label: Text(t),
            trailing: const Text('15 minutes'))).toList())
        : const Text('Nothing yet. The teacher sends this after a test.', style: TextStyle(color:kMuted)))]); },
    'Fees': (context, c) { final s = c.state; final k=s.anu;
      return ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Term fee', icon: Icons.payments, child: k==null || k.due==0
        ? const Text('Paid. Demo receipt R-001.', style: TextStyle(color:kOk,fontWeight:FontWeight.w700))
        : s.flag('feeCheckout')
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
              const Text('Test checkout. No money moves.', style: TextStyle(color:kMuted)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children:[
                ActionButton(label:'UPI', onPressed:()=>c.run(()=>c.api.payFees(k.id),'Fee payment received (demo)')),
                ActionButton(label:'Card', onPressed:()=>c.run(()=>c.api.payFees(k.id),'Fee payment received (demo)')),
              ])])
          : RowLine(label: Text(s.inr(k.due), style: const TextStyle(fontWeight: FontWeight.w800)),
              trailing: ActionButton(label:'Pay online',
                onPressed:()=>c.run(()=>c.api.setFlag('feeCheckout', true),'Choose a payment method'))))]); },
    'Report': (context, c) { final s=c.state; final k=s.anu; final max = s.flagInt('examMax', 50);
      return ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:"Anu's report card", icon: Icons.assessment, child: !s.examPublished || k==null
        ? const Text('Not published yet.', style: TextStyle(color:kMuted))
        : Column(children:[
            RowLine(label: const Text('Unit test'),
              trailing: Text('${s.examMarks.first}/$max, grade ${grade(s.examMarks.first * max / 50.0)}')),
            ...List.generate(s.topics.length,(i)=>RowLine(label: Text(s.topics[i]),
              trailing: Text('${i < k.marks.length ? k.marks[i] : 0}%')))]))]); },
    'Timetable': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_timetableCard()]),
    'Bus': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_busCard(c)]),
    'Alerts': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_alerts(c.state)]),
    'Homework': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_homeworkCard(c,'Parent')]),
    'Circulars': (context, c) => ListView(padding: const EdgeInsets.all(14),
      children:[_circularsCard(c), _notices(c.state)]),
    'Library': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_libraryCard(c)]),
    'Meetings': (context, c) { final s = c.state; return ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Book a teacher meeting', icon: Icons.handshake, child: Column(children:[
        RowLine(label: const Text('09-01-2027, 10:00'), trailing: onceButton(c,'p1','Book','Booked',
          () => c.api.bookMeeting('09-01-2027, 10:00'))),
        RowLine(label: const Text('09-01-2027, 10:20'), trailing: onceButton(c,'p2','Book','Booked',
          () => c.api.bookMeeting('09-01-2027, 10:20'))),
        if (s.flag('meetingBooked')) Padding(padding: const EdgeInsets.only(top:8),
          child: Text('Booked: ${s.flagStr('meetingSlot')}', style: const TextStyle(color:kOk, fontSize:12))),
      ]))]); },
    'Ask school': (context, c) { String answer='Ask about the school circulars. Try: annual day'; String source='';
      return StatefulBuilder(builder:(context,setLocal)=>ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Ask about circulars', icon: Icons.question_answer, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
        PromptInput(hint:'Try: annual day', buttonLabel:'Ask', onSubmit:(q) async {
          final res=await c.api.askSchool(q);
          c.setState(() { if (res['state'] is Map) c.state = SchoolState.fromJson(Map<String,dynamic>.from(res['state'] as Map)); });
          setLocal((){ answer=res['answer'].toString(); source=(res['source']??'').toString(); });
        }),
        const SizedBox(height:10), Text(answer),
        if(source.isNotEmpty) ...[const SizedBox(height:8),
          Text('Source: $source', style: const TextStyle(fontSize:11,color:kMuted))]]))])); },
    'Child leave': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Request leave', icon: Icons.event_note, child: LeaveForm(c: c, person: 'Anu'))]),
  };

  final student = <String, PageBuilder>{
    'Profile': profile,
    'Homework': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_homeworkCard(c,'Parent')]),
    'Timetable': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_timetableCard()]),
    'Library': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_libraryCard(c)]),
    'Circulars': (context, c) => ListView(padding: const EdgeInsets.all(14),
      children:[_circularsCard(c), _notices(c.state)]),
  };

  final principal = <String, PageBuilder>{
    'Profile': profile,
    'Brief': (context, c) { final s=c.state; final low=s.students.where((k)=>!k.present || s.weakTopics(k).length>1).map((k)=>k.name);
      final due=s.students.where((k)=>k.due>0).length;
      return ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Executive brief', icon: Icons.insights, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children:[
        const Text('AI Draft. Review before publishing.', style: TextStyle(fontWeight: FontWeight.w800, color:kOk)),
        const SizedBox(height:8),
        Text('${low.length} students need follow up: ${low.isEmpty?'none':low.join(', ')}. $due accounts have pending fees.'),
        const SizedBox(height:8),
        const Text('Risk rules: absent, weak in 2 topics, fees due.', style: TextStyle(fontSize:11,color:kMuted))]))]); },
    'Approvals': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Waiting for you', icon: Icons.approval, child: Column(children:[
        RowLine(label: const Text('Backdated attendance edit'),
          trailing: onceButton(c,'back2','Approve','Approved')),
        RowLine(label: const Text('Meena leave, second step'),
          trailing: onceButton(c,'l2','Approve','Approved')),
        RowLine(label: const Text('Transfer certificate request'),
          trailing: onceButton(c,'tcr','Approve','Approved')),
        ...c.state.leaves.where((l)=>l.status=='Pending').map((l)=>RowLine(
          label: Text('${l.person} leave, ${_ddmmyyyy(l.date)}'),
          trailing: ActionButton(label:'Approve',
            onPressed:()=>c.run(()=>c.api.leaveDecision(l.id,'Approved'))))),
      ]))]),
    'Audit': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_audit(c.state)]),
    'Organisation': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_orgTree(c.state)]),
  };

  final hod = <String, PageBuilder>{
    'Profile': profile,
    'My team': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_orgTree(c.state, onlyHod:0)]),
    'My students': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Students under my teachers', icon: Icons.school, child: Column(children:
        c.state.students.map((k)=>RowLine(label: Text(k.name),
          trailing: const Text('Class 6A'))).toList()))]),
    'Approvals': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Waiting for HOD', icon: Icons.approval, child: Column(children:[
        RowLine(label: const Text('Meena leave, first step'),
          trailing: onceButton(c,'hl','Approve','Approved')),
        ...c.state.leaves.where((l)=>l.status=='Pending').map((l)=>RowLine(
          label: Text('${l.person} leave, ${_ddmmyyyy(l.date)}'),
          trailing: ActionButton(label:'Approve',
            onPressed:()=>c.run(()=>c.api.leaveDecision(l.id,'Approved'))))),
      ]))]),
  };

  final accountant = <String, PageBuilder>{
    'Profile': profile,
    'Ledger': admin['Ledger']!,
    'Structure': admin['Structure']!,
    'Counter': (context, c) { final s = c.state; return ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Counter payment', icon: Icons.point_of_sale, child: Column(children:[
        PromptInput(hint:'Cash or challan reference', buttonLabel:'Record offline payment',
          onSubmit:(r)=>c.run(()=>c.api.counterPayment(r),'Recorded ${s.flagStr('offlinePaymentRef')}')),
        if (s.flags.containsKey('offlinePaymentRef'))
          Padding(padding: const EdgeInsets.only(top:8),
            child: Text('Recorded ${s.flagStr('offlinePaymentRef')}', style: const TextStyle(color:kOk,fontWeight:FontWeight.w700))),
      ])),
      SectionCard(title:'Adjustments', icon: Icons.tune, child: Column(children:[
        RowLine(label: const Text('Divya, balance'), trailing: onceButton(c,'waive','Waive','Waived')),
        RowLine(label: const Text('Credit note Rs 500 for Bala'),
          trailing: onceButton(c,'cn','Issue','Credit note CN-1 issued')),
      ])),
    ]); },
  };

  final transport = <String, PageBuilder>{
    'Profile': profile,
    'Routes': admin['Transport']!,
    'Manifest': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Driver: Kumar, Route 1', icon: Icons.directions_bus, child: Column(children:[
        RowLine(label: const Text('Anu, Anu\'s stop'), trailing: onceButton(c,'b1','Board','On bus')),
        RowLine(label: const Text('Bala, Lake View'), trailing: onceButton(c,'b2','Board','On bus')),
      ]))]),
    'Gate pass': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Gate passes', icon: Icons.confirmation_number,
        child: RowLine(label: const Text('Divya, early pickup by mother'),
          trailing: onceButton(c,'gp','Issue','GP-001 issued')))]),
  };

  final superAdmin = <String, PageBuilder>{
    'Profile': profile,
    'Users': usersPage,
    'Schools': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Schools', icon: Icons.business, child: Column(children:[
        RowLine(label: Text(c.state.school), trailing: onceButton(c,'s1','Activate','Active')),
        RowLine(label: Text('Academic year ${c.state.academicYear}'),
          trailing: onceButton(c,'yr','Create','Created')),
        const SizedBox(height:8),
        ActionButton(label:'Reset sample school', onPressed:()=>c.run(()=>c.api.reset(),'Sample school restored')),
      ]))]),
    'Roles': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[
      SectionCard(title:'Role changes', icon: Icons.admin_panel_settings, child: Column(children:[
        RowLine(label: const Text('Make Ravi an accountant'),
          trailing: onceButton(c,'roleUpdate','Apply','Role updated', () => c.api.setFlag('roleUpdate', true))),
        RowLine(label: const Text('Require MFA for admins'),
          trailing: onceButton(c,'mfa','Turn on','MFA on', () => c.api.setFlag('mfa', true))),
      ]))]),
    'Audit': (context, c) => ListView(padding: const EdgeInsets.all(14), children:[_audit(c.state)]),
  };

  return {'Admin':admin,'Teacher':teacher,'Parent':parent,'Student':student,'Principal':principal,
    'HOD':hod,'Accountant':accountant,'Transport':transport,'Super Admin':superAdmin};
}
