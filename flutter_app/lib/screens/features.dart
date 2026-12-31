import 'package:flutter/material.dart';
import '../models/school_state.dart';
import '../widgets/ui.dart';
import 'app_controller.dart';

typedef PageBuilder = Widget Function(BuildContext context, AppController c);

/// Reusable small form field with its own controller so rebuilds keep typed text.
class PromptInput extends StatefulWidget {
  final String hint;
  final String buttonLabel;
  final Future<void> Function(String value) onSubmit;
  final TextInputType keyboardType;
  final int maxLines;
  final bool obscureText;
  const PromptInput({super.key, required this.hint, required this.buttonLabel,
    required this.onSubmit, this.keyboardType = TextInputType.text,
    this.maxLines = 1, this.obscureText = false});

  @override
  State<PromptInput> createState() => _PromptInputState();
}

class _PromptInputState extends State<PromptInput> {
  final _c = TextEditingController();

  @override
  void dispose() { _c.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) => Column(
        children: [
          TextField(
            controller: _c,
            keyboardType: widget.keyboardType,
            maxLines: widget.maxLines,
            obscureText: widget.obscureText,
            decoration: InputDecoration(
              hintText: widget.hint,
              isDense: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: PillButton(
              label: widget.buttonLabel,
              onPressed: () => widget.onSubmit(_c.text.trim()),
            ),
          ),
        ],
      );
}

String _ddmmyyyy(String iso) {
  final p = iso.split('-');
  return p.length == 3 ? '${p[2]}-${p[1]}-${p[0]}' : iso;
}

String grade(double v) => v >= 45 ? 'A+' : v >= 40 ? 'A' : v >= 30 ? 'B' : v >= 20 ? 'C' : 'Needs support';

Widget _notices(SchoolState s) => SectionCard(
      title: 'Notices',
      child: s.notices.isEmpty
          ? const Text('No notices yet.', style: TextStyle(color: kMuted))
          : Column(children: s.notices.map((n) => RowLine(label: Text(n))).toList()),
    );

Widget _alerts(SchoolState s) => SectionCard(
      title: 'Notifications',
      child: s.alerts.isEmpty
          ? const Text('No alerts yet.', style: TextStyle(color: kMuted))
          : Column(children: s.alerts.map((a) => RowLine(label: Text(a))).toList()),
    );

Widget _audit(SchoolState s) => SectionCard(
      title: 'Audit log (read only)',
      child: s.audit.isEmpty
          ? const Text('No actions yet.', style: TextStyle(color: kMuted))
          : Column(children: s.audit.take(30).map((a) => RowLine(label: Text(a))).toList()),
    );

Widget _busCard(AppController c) {
  final s = c.state;
  return SectionCard(
    title: 'Route 1',
    child: Column(
      children: [
        ...List.generate(s.stops.length, (i) => RowLine(
          label: Text(s.stops[i]),
          trailing: i == s.busIndex
              ? const Text('Bus is here', style: TextStyle(fontWeight: FontWeight.w800, color: kOk))
              : i < s.busIndex ? const Text('Passed', style: TextStyle(color: kMuted)) : null,
        )),
        const SizedBox(height: 8),
        ActionButton(label: 'Move bus to next stop', onPressed: () => c.run(() => c.api.nextBus())),
      ],
    ),
  );
}

Widget _timetableCard() => SectionCard(
      title: 'Thursday, 31 December',
      child: Column(children: [
        RowLine(label: const Text('9:00'), trailing: const Text('Maths')),
        RowLine(label: const Text('10:00'), trailing: const Text('English')),
        RowLine(label: const Text('11:15'), trailing: const Text('Science')),
        RowLine(label: const Text('12:15'), trailing: const Text('Tamil')),
      ]),
    );

Widget _libraryCard() => SectionCard(
      title: 'Library',
      child: Column(children: [
        RowLine(label: const Text('Science Atlas, available'),
            trailing: const Text('Available', style: TextStyle(color: kOk))),
        RowLine(label: const Text('Tamil Stories, 4 days late, fine â‚¹8'),
            trailing: const Text('Fine â‚¹8', style: TextStyle(color: kBad))),
      ]),
    );

Widget _circularsCard(AppController c) {
  final read = c.state.audit.any((a) => a.contains('Circular read'));
  return SectionCard(
    title: 'Circulars',
    child: RowLine(
      label: const Text('Annual day circular\n23-01-2027'),
      trailing: ActionButton(
        label: 'Mark as read',
        done: read,
        doneLabel: 'Read',
        onPressed: () => c.run(Future.value(c.state), 'Circular read'),
      ),
    ),
  );
}

Widget _meetingsCard(AppController c) => SectionCard(
      title: 'Book a teacher meeting',
      child: Column(children: [
        RowLine(label: const Text('09-01-2027, 10:00'),
            trailing: const Text('Booked', style: TextStyle(color: kOk, fontWeight: FontWeight.w800))),
        RowLine(label: const Text('09-01-2027, 10:20'),
            trailing: const Text('Booked', style: TextStyle(color: kOk, fontWeight: FontWeight.w800))),
      ]),
    );

Widget _homeworkCard(AppController c, String role) {
  final s = c.state;
  return Column(children: [
    if (role == 'Teacher') SectionCard(
      title: 'New homework',
      child: PromptInput(
        hint: 'Title, e.g. Fractions sheet',
        buttonLabel: 'Assign',
        onSubmit: (title) async {
          await c.run(() => c.api.assignHomework(title, '09-01-2027'), 'Homework assigned');
        },
      ),
    ),
    SectionCard(
      title: 'Homework',
      child: s.homework.isEmpty
          ? const Text('No homework.', style: TextStyle(color: kMuted))
          : Column(children: s.homework.map((h) => RowLine(
              label: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(h.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text('Due ${h.dueDate}', style: const TextStyle(fontSize: 12, color: kMuted)),
              ]),
              trailing: role == 'Teacher'
                  ? (h.submitted
                      ? (h.grade.isNotEmpty
                          ? Text('Graded ${h.grade}', style: const TextStyle(color: kOk))
                          : PromptInput(
                              hint: 'Grade',
                              buttonLabel: 'Save grade',
                              onSubmit: (g) => c.run(() => c.api.gradeHomework(h.id, g), 'Grade saved'),
                            ))
                      : const Text('Awaiting', style: TextStyle(color: kMuted)))
                  : (h.submitted
                      ? Text('Submitted ${h.grade}', style: const TextStyle(color: kOk))
                      : ActionButton(
                          label: 'Submit',
                          onPressed: () => c.run(() => c.api.submitHomework(h.id), 'Submitted'),
                        )),
            )).toList()),
    ),
  ]);
}

Widget _feeStructureCard(AppController c) {
  final s = c.state;
  const tuition = 12000, scholarship = 1200;
  return SectionCard(
    title: 'Fee structure, per term',
    child: Column(children: [
      RowLine(label: const Text('Tuition'), trailing: Text(s.inr(tuition))),
      RowLine(label: const Text('Instalments'), trailing: Text('2 of ${s.inr((tuition - scholarship) / 2)}')),
      RowLine(label: const Text('Sibling scholarship 10%'),
          trailing: const Text('âˆ’â‚¹1,200', style: TextStyle(color: kOk))),
      RowLine(label: const Text('Total'),
          trailing: Text(s.inr(tuition - scholarship),
              style: const TextStyle(fontWeight: FontWeight.w800))),
    ]),
  );
}

Widget _ledgerCard(AppController c) {
  final s = c.state;
  final status = (Student k) => k.due > 0 ? 'Overdue' : 'Paid';
  return SectionCard(
    title: 'Invoices',
    child: Column(children: [
      ...s.students.map((k) => RowLine(
        label: Text('INV-${k.id}  ${k.name}'),
        trailing: Row(mainAxisSize: MainAxisSize.min, children: [
          Text(status(k), style: TextStyle(
              color: k.due > 0 ? kBad : kOk, fontWeight: FontWeight.w700)),
          const SizedBox(width: 8),
          ActionButton(
            label: k.due > 0 ? 'Remind' : 'Receipt',
            onPressed: () => k.due > 0
                ? c.run(Future.value(s), 'Reminder sent to ${k.name}')
                : c.run(Future.value(s), 'Receipt INV-${k.id}, paid in full'),
          ),
        ]),
      )),
    ]),
  );
}

Widget _orgTree(SchoolState s, {int? onlyHod}) {
  final hods = (s.org['hods'] as List? ?? []).cast<String>();
  final teachers = (s.org['teachers'] as List? ?? []).cast<Map<String, dynamic>>();
  final classTeachers = Map<String, dynamic>.from(s.org['classTeachers'] as Map? ?? {});
  final pupils = (s.org['students'] as List? ?? []).cast<Map<String, dynamic>>();
  return Column(children: List.generate(hods.length, (hi) {
    if (onlyHod != null && onlyHod != hi) return const SizedBox.shrink();
    final mine = teachers.asMap().entries.where((e) => e.value['hod'].toString() == '$hi');
    return SectionCard(title: 'HOD: ${hods[hi]}', child: Column(
      children: mine.map((entry) {
        final ti = entry.key;
        final classes = classTeachers.entries.where((e) => e.value.toString() == '$ti');
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(entry.value['name'].toString(),
                style: const TextStyle(fontWeight: FontWeight.w800)),
            ...classes.map((ce) => Text('Class ${ce.key}: ' +
                (pupils.where((p) => p['class'] == ce.key)
                    .map((p) => p['name']).join(', ')),
                style: const TextStyle(fontSize: 12, color: kMuted))),
            if (classes.isEmpty) const Text('No class assigned',
                style: TextStyle(fontSize: 12, color: kMuted)),
          ]),
        );
      }).toList(),
    ));
  }));
}

// Note: a full CRUD org editor would call dedicated backend endpoints.
// This read-only org view uses the same sample structure as the prototype.
Widget _organisationManager(AppController c) => _orgTree(c.state);

/// Role-specific page builders. Pages not listed fall back to shared cards.
Map<String, Map<String, PageBuilder>> rolePages() {
  final admin = <String, PageBuilder>{
    'Today': (context, c) {
      final s = c.state;
      return ListView(padding: const EdgeInsets.all(14), children: [
        SectionCard(title: 'Today', child: StatsGrid(tiles: [
          StatTile(value: '${s.presentCount}/${s.students.length}', label: 'present'),
          StatTile(value: s.inr(s.totalDue), label: 'fees due'),
        ])),
        SectionCard(
          title: 'Needs attention',
          child: Column(children: (s.students.where((k) => s.risk(k) > 0).toList()
                ..sort((a, b) => s.risk(b).compareTo(s.risk(a))))
              .map((k) => RowLine(
                label: Text(k.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                trailing: Text([
                  if (s.weakTopics(k).isNotEmpty) 'weak in ${s.weakTopics(k).join(', ')}',
                  if (!k.present) 'absent',
                  if (k.due > 0) 'fees due',
                ].join('; '), textAlign: TextAlign.right,
                    style: const TextStyle(fontSize: 12, color: kMuted)),
              )).toList()),
        ),
      ]);
    },
    'Fees': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Term fees', child: Column(
        children: c.state.students.map((k) => RowLine(
          label: Text(k.name, style: const TextStyle(fontWeight: FontWeight.w700)),
          trailing: k.due > 0
              ? Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(s_inr(c.state, k.due), style: const TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(width: 8),
                  ActionButton(label: 'Record payment',
                      onPressed: () => c.run(() => c.api.payFees(k.id), 'Demo payment recorded')),
                ])
              : const Text('Paid', style: TextStyle(color: kOk, fontWeight: FontWeight.w800)),
        )).toList(),
      )),
    ]),
    'Staff': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Leave request', child: Column(
        children: c.state.leaves.map((l) => RowLine(
          label: Text('${l.person}, ${_ddmmyyyy(l.date)}'),
          trailing: l.status == 'Pending'
              ? Row(mainAxisSize: MainAxisSize.min, children: [
                  ActionButton(label: 'Approve',
                      onPressed: () => c.run(() => c.api.leaveDecision(l.id, 'Approved'))),
                  const SizedBox(width: 6),
                  PillButton(label: 'Reject', color: kBad,
                      onPressed: () => c.run(() => c.api.leaveDecision(l.id, 'Rejected'))),
                ])
              : Text(l.status, style: const TextStyle(fontWeight: FontWeight.w800)),
        )).toList(),
      )),
    ]),
    'Plans': (context, c) {
      final s = c.state;
      return ListView(padding: const EdgeInsets.all(14), children: [
        SectionCard(title: 'Per-student subscription', child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Students: ${s.studentsCount}'),
            Slider(value: s.studentsCount.toDouble(), min: 100, max: 3000, divisions: 58,
                onChanged: (v) => c.run(() => c.api.pricing(v.toInt(), s.price, s.cost))),
            Text('Your price per student per month: ${s.inr(s.price)}'),
            Slider(value: s.price.toDouble(), min: 5, max: 150, divisions: 29,
                onChanged: (v) => c.run(() => c.api.pricing(s.studentsCount, v.toInt(), s.cost))),
            Text('Your running cost per student per month: ${s.inr(s.cost)}'),
            Slider(value: s.cost.toDouble(), min: 1, max: 60, divisions: 59,
                onChanged: (v) => c.run(() => c.api.pricing(s.studentsCount, s.price, v.toInt()))),
            const SizedBox(height: 8),
            StatsGrid(tiles: [
              StatTile(value: s.inr(s.studentsCount * s.price), label: 'monthly revenue'),
              StatTile(value: s.inr(s.studentsCount * s.price * 12), label: 'yearly revenue'),
              StatTile(value: s.inr(s.studentsCount * (s.price - s.cost)), label: 'monthly margin'),
            ]),
            const SizedBox(height: 8),
            const Text('Example figures, before tax, sales and support staff. Not market rates.',
                style: TextStyle(fontSize: 11, color: kMuted)),
          ],
        )),
        SectionCard(title: 'Plan ideas', child: Column(children: [
          RowLine(label: const Text('Basic'), trailing: const Text('Attendance, fees, parent updates')),
          RowLine(label: const Text('Plus'), trailing: const Text('Basic, leave and payroll')),
          RowLine(label: const Text('AI'), trailing: const Text('Plus, scanning and remedial plans')),
        ])),
      ]);
    },
    'Admissions': (context, c) {
      const stages = ['Enquiry', 'Visit', 'Documents', 'Admitted'];
      return ListView(padding: const EdgeInsets.all(14), children: [
        SectionCard(title: 'Applications', child: Column(
          children: [
            ...List.generate(c.state.applications.length, (i) {
              final parts = c.state.applications[i].split('|');
              final stage = int.tryParse(parts.last) ?? 0;
              return RowLine(
                label: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(parts.first),
                  Text(stages[stage.clamp(0, 3)], style: const TextStyle(fontSize: 11, color: kMuted)),
                ]),
                trailing: stage < 3
                    ? ActionButton(label: 'Move to ${stages[stage + 1]}',
                        onPressed: () => c.run(() => c.api.advanceAdmission(i)))
                    : const Text('Done', style: TextStyle(color: kOk, fontWeight: FontWeight.w800)),
              );
            }),
            const SizedBox(height: 10),
            PromptInput(hint: 'Child and class', buttonLabel: 'Add enquiry',
                onSubmit: (v) => c.run(() => c.api.admit(v, 0))),
          ],
        )),
      ]);
    },
    'Transport': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [_busCard(c)]),
    'Billing': (context, c) {
      final s = c.state;
      return ListView(padding: const EdgeInsets.all(14), children: [
        SectionCard(title: 'School subscription', child: Column(children: [
          RowLine(label: const Text('Students'), trailing: Text('${s.studentsCount}')),
          RowLine(label: const Text('Per student per month'), trailing: Text(s.inr(s.price))),
          RowLine(label: const Text('Invoice total'),
              trailing: Text(s.inr(s.studentsCount * s.price),
                  style: const TextStyle(fontWeight: FontWeight.w800))),
          const SizedBox(height: 8),
          if (s.subscriptionActive)
            const Text('Demo subscription active. No charge made.',
                style: TextStyle(color: kOk, fontWeight: FontWeight.w700))
          else ActionButton(label: 'Start subscription (demo)', onPressed: () => c.run(() => c.api.subscribe())),
        ])),
      ]);
    },
    'Holiday': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Declare a holiday', child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          PromptInput(hint: 'From date (YYYY-MM-DD)', buttonLabel: 'Declare holiday',
            keyboardType: TextInputType.datetime,
            onSubmit: (from) async {
              // Simple two-step form: "from|to|reason"
              final parts = from.split('|');
              if (parts.length != 3) {
                c.notify('Enter as: YYYY-MM-DD|YYYY-MM-DD|reason');
                return;
              }
              await c.run(() => c.api.declareHoliday(parts[0], parts[1], parts[2]), 'Parents notified');
            }),
          const SizedBox(height: 8),
          const Text('Format: from date | to date | reason', style: TextStyle(fontSize: 11, color: kMuted)),
          ...c.state.notices.map((n) => Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(n, style: const TextStyle(color: kOk)),
          )),
        ],
      )),
    ]),
    'Lifecycle': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Admission of Kavin', child: Column(children: [
        RowLine(label: const Text('1. Online application'),
            trailing: const Text('Submitted', style: TextStyle(color: kOk))),
        RowLine(label: const Text('2. Birth certificate'),
            trailing: const Text('Uploaded', style: TextStyle(color: kOk))),
        RowLine(label: const Text('3. Verify document'),
            trailing: const Text('Verified', style: TextStyle(color: kOk))),
      ])),
      SectionCard(title: 'Student records', child: Column(children: [
        RowLine(label: const Text('Link Anu and sibling Arun'),
            trailing: const Text('Linked', style: TextStyle(color: kOk))),
        RowLine(label: const Text('Promote Class 6 to 7'),
            trailing: const Text('Promoted', style: TextStyle(color: kOk))),
      ])),
      SectionCard(title: 'Transfer certificate, Anu', child: c.state.anu != null && c.state.anu!.due > 0
          ? Text('Blocked: ${c.state.inr(c.state.anu!.due)} dues pending. Clear fees first.',
              style: const TextStyle(color: kBad, fontWeight: FontWeight.w700))
          : const Text('TC-001 generated', style: TextStyle(color: kOk, fontWeight: FontWeight.w700))),
    ]),
    'Academics': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Classes and allocation', child: Column(children: [
        RowLine(label: const Text('Class 6, sections A and B'),
            trailing: const Text('Created', style: TextStyle(color: kOk))),
        RowLine(label: const Text('Maths to Meena'),
            trailing: const Text('Allocated', style: TextStyle(color: kOk))),
      ])),
      SectionCard(title: 'Timetable builder', child: PromptInput(
        hint: 'Period number 1 to 8', buttonLabel: 'Assign Meena to 6B Monday',
        keyboardType: TextInputType.number,
        onSubmit: (v) async {
          final n = int.tryParse(v);
          if (n == null || n < 1 || n > 8) c.notify('Enter a period from 1 to 8');
          else if (n == 1) c.notify('Conflict: Meena already teaches 6A then');
          else c.notify('6B Monday period $n saved');
        },
      )),
    ]),
    'Ledger': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [_ledgerCard(c)]),
    'Structure': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [_feeStructureCard(c)]),
    'Circulars': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Announcement', child: PromptInput(
        hint: 'What should parents know?', buttonLabel: 'Send by push, SMS and WhatsApp',
        onSubmit: (v) => c.run(() => c.api.declareHoliday(
            '2027-01-23', '2027-01-23', v), 'Announcement sent'),
      )),
      _notices(c.state),
    ]),
    'AI notice': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      AiDraftBox(
        kind: 'notice',
        hint: 'What should parents know?',
        onGenerate: (prompt) => c.api.aiDraft('notice', prompt, c.state.language),
      ),
    ]),
  };

  final teacher = <String, PageBuilder>{
    'Register': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Class attendance', child: Column(
        children: c.state.students.map((k) => RowLine(
          label: Text(k.name),
          trailing: PillButton(
            label: k.present ? 'Present' : 'Absent',
            selected: k.present,
            color: kOk,
            onPressed: () => c.run(() => c.api.attendance(k.id, !k.present)),
          ),
        )).toList(),
      )),
    ]),
    'Scan': (context, c) {
      final s = c.state;
      return ListView(padding: const EdgeInsets.all(14), children: [
        SectionCard(title: 'Answer sheets', child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.scanned ? '4 sample sheets read.' : 'Scan a unit test to see who is stuck.',
                style: TextStyle(color: s.scanned ? kOk : kMuted)),
            const SizedBox(height: 10),
            ActionButton(label: 'Scan sample test',
                done: s.scanned, doneLabel: 'Scanned',
                onPressed: () => c.run(() => c.api.scanSampleTest(), 'Sample scan complete')),
          ],
        )),
        HeatmapCard(topics: s.topics, rows: s.students
            .map((k) => (name: k.name, marks: k.marks)).toList()),
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text('Red scores are below 50%.', style: TextStyle(fontSize: 12, color: kMuted)),
        ),
      ]);
    },
    'Remedial': (context, c) {
      final s = c.state;
      final weak = s.anu == null ? <String>[] : s.weakTopics(s.anu!);
      return ListView(padding: const EdgeInsets.all(14), children: [
        SectionCard(title: 'Practice plan', child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (s.remedialCreated) ...s.students.where((k) => s.weakTopics(k).isNotEmpty)
                .map((k) => RowLine(
                  label: Text(k.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                  trailing: Text(s.weakTopics(k).join(', ')),
                )),
            const SizedBox(height: 8),
            if (!s.remedialCreated)
              ActionButton(label: 'Create remedial work', onPressed: () => c.run(() => c.api.createRemedial()))
            else ActionButton(
              label: s.remedialSent ? 'Sent to parents' : 'Send to parents',
              done: s.remedialSent,
              doneLabel: 'Sent to parents',
              onPressed: () => c.run(() => c.api.sendRemedial(), 'Practice plan sent (simulated)'),
            ),
          ],
        )),
        AiDraftBox(kind: 'remedial',
            hint: 'Weak topics, e.g. ${weak.join(', ')}',
            onGenerate: (p) => c.api.aiDraft('remedial', p, s.language)),
      ]);
    },
    'Me': (context, c) {
      final s = c.state;
      return ListView(padding: const EdgeInsets.all(14), children: [
        SectionCard(title: 'My leave', child: Column(children:
            s.leaves.map((l) => RowLine(label: Text(_ddmmyyyy(l.date)),
                trailing: Text(l.status))).toList())),
        SectionCard(title: 'Payslip, sample month', child: Column(children: [
          RowLine(label: const Text('Salary'), trailing: Text(s.inr(30000))),
          RowLine(label: const Text('Deduction'), trailing: Text(s.inr(0))),
          RowLine(label: const Text('Net pay'),
              trailing: Text(s.inr(30000), style: const TextStyle(fontWeight: FontWeight.w800))),
          const Text('One leave day a month is paid.', style: TextStyle(fontSize: 11, color: kMuted)),
        ])),
        _notices(s),
      ]);
    },
    'Exams': (context, c) {
      final s = c.state;
      return ListView(padding: const EdgeInsets.all(14), children: [
        SectionCard(title: 'Unit test marks, out of 50', child: Column(
          children: [
            ...List.generate(s.students.length, (i) => RowLine(
              label: Text(s.students[i].name),
              trailing: Text('${s.examMarks[i]}  ${grade(s.examMarks[i].toDouble())}',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
            )),
            const SizedBox(height: 8),
            ActionButton(
              label: s.examPublished ? 'Published' : 'Publish report cards',
              done: s.examPublished, doneLabel: 'Published',
              onPressed: () => c.run(() => c.api.publishExam(s.examMarks), 'Report card is ready'),
            ),
          ],
        )),
      ]);
    },
    'Timetable': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [_timetableCard()]),
    'Leave': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Apply for leave', child: PromptInput(
        hint: 'Date (YYYY-MM-DD)|Reason', buttonLabel: 'Send request',
        onSubmit: (v) async {
          final parts = v.split('|');
          if (parts.length != 2) { c.notify('Enter as: YYYY-MM-DD|reason'); return; }
          await c.run(() => c.api.applyLeave('Meena', parts[0], parts[1]), 'Leave request sent');
        },
      )),
    ]),
    'Periods': (context, c) {
      final s = c.state;
      return ListView(padding: const EdgeInsets.all(14), children: [
        SectionCard(title: 'Period 1 attendance', child: Column(children: [
          Text(c.api.online ? 'Online, synced' : 'Offline, changes pending',
              style: TextStyle(color: c.api.online ? kOk : kBad, fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            ActionButton(label: 'Mark all present', onPressed: () async {
              for (final k in s.students) await c.api.periodAttendance(k.id, 'P');
              await c.run(() async => c.state, 'All present');
            }),
          ]),
          ...s.students.map((k) => RowLine(
            label: Text(k.name),
            trailing: Wrap(spacing: 4, children: ['P', 'A', 'L', 'H'].map((code) => InkWell(
              onTap: () => c.run(() => c.api.periodAttendance(k.id, code)),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: s.periodAttendance[k.id] == code ? Colors.amber : kLine,
                      width: s.periodAttendance[k.id] == code ? 3 : 1),
                ),
                child: Text(code, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            )).toList()),
          )),
          const Text('P present, A absent, L late, H half day',
              style: TextStyle(fontSize: 11, color: kMuted)),
        ])),
        SectionCard(title: 'Approvals and logs', child: Column(children: [
          RowLine(label: const Text('Anu leave, 04-01-2027: class teacher'),
              trailing: const Text('Approved', style: TextStyle(color: kOk))),
          RowLine(label: const Text('RFID: Anu in at 08:52'),
              trailing: const Text('Seen', style: TextStyle(color: kOk))),
        ])),
      ]);
    },
    'Marks': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Marks (out of 50)', child: Column(
        children: c.state.students.map((k) => RowLine(
          label: Text(k.name),
          trailing: Text('${c.state.examMarks[c.state.students.indexOf(k)]}'),
        )).toList(),
      )),
      SectionCard(title: 'Report card preview', child: Column(
        children: c.state.students.map((k) => RowLine(
          label: Text(k.name),
          trailing: Text('${(100 * c.state.examMarks[c.state.students.indexOf(k)] / 50).round()}%'),
        )).toList(),
      )),
    ]),
    'Homework': (context, c) => ListView(padding: const EdgeInsets.all(14),
        children: [_homeworkCard(c, 'Teacher')]),
    'AI remarks': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      AiDraftBox(kind: 'remark', hint: 'Facts about the student',
          onGenerate: (p) => c.api.aiDraft('remark', p, c.state.language)),
    ]),
    'My classes': (context, c) => ListView(padding: const EdgeInsets.all(14),
        children: [_orgTree(c.state)]),
  };

  final parent = <String, PageBuilder>{
    'Today': (context, c) {
      final s = c.state;
      final k = s.anu;
      final w = k == null ? <String>[] : s.weakTopics(k);
      final ta = s.language == 'à®¤à®®à®¿à®´à¯';
      final names = {
        'Fractions': 'à®ªà®¿à®©à¯à®©à®™à¯à®•à®³à¯', 'Algebra': 'à®‡à®¯à®±à¯à®•à®£à®¿à®¤à®®à¯',
        'Decimals': 'à®¤à®šà®®à®™à¯à®•à®³à¯', 'Geometry': 'à®µà®Ÿà®¿à®µà®¿à®¯à®²à¯',
      };
      final text = ta
          ? '${k != null && k.present ? 'à®…à®©à¯ à®‡à®©à¯à®±à¯ à®ªà®³à¯à®³à®¿à®•à¯à®•à¯ à®µà®¨à¯à®¤à¯à®³à¯à®³à®¾à®°à¯.' : 'à®…à®©à¯ à®‡à®©à¯à®±à¯ à®ªà®³à¯à®³à®¿à®•à¯à®•à¯ à®µà®°à®µà®¿à®²à¯à®²à¯ˆ.'} '
              '${w.isNotEmpty ? 'à®ªà®¯à®¿à®±à¯à®šà®¿ à®¤à¯‡à®µà¯ˆ: ${w.map((x) => names[x] ?? x).join(', ')}' : ''}'
          : 'Anu is ${k != null && k.present ? 'at school' : 'absent'} today. '
              '${w.isNotEmpty ? 'Needs practice in ${w.join(' and ')}.' : ''}';
      return ListView(padding: const EdgeInsets.all(14), children: [
        SectionCard(title: 'Anu\'s day', child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(spacing: 8, children: [
              PillButton(label: 'English', selected: !ta,
                  onPressed: () => c.run(() => c.api.setLanguage('English'))),
              PillButton(label: 'à®¤à®®à®¿à®´à¯', selected: ta,
                  onPressed: () => c.run(() => c.api.setLanguage('தமிழ்'))),
]),
            const SizedBox(height: 10),
            Text(text),
          ],
        )),
        _notices(s),
      ]);
    },
    'Practice': (context, c) {
      final s = c.state;
      final weak = s.anu == null ? <String>[] : s.weakTopics(s.anu!);
      return ListView(padding: const EdgeInsets.all(14), children: [
        SectionCard(title: 'At home', child: s.remedialSent
            ? Column(children: weak.map((t) => RowLine(
                label: Text(t), trailing: const Text('15 minutes'))).toList())
            : const Text('Nothing yet. The teacher sends this after a test.',
                style: TextStyle(color: kMuted))),
      ]);
    },
    'Fees': (context, c) {
      final k = c.state.anu;
      return ListView(padding: const EdgeInsets.all(14), children: [
        SectionCard(title: 'Term fee', child: k == null || k.due == 0
            ? const Text('Paid. Demo receipt R-001.',
                style: TextStyle(color: kOk, fontWeight: FontWeight.w700))
            : RowLine(
                label: Text(c.state.inr(k.due), style: const TextStyle(fontWeight: FontWeight.w800)),
                trailing: ActionButton(label: 'Pay (demo)',
                    onPressed: () => c.run(() => c.api.payFees(k.id), 'Fee payment received (demo)')),
              )),
      ]);
    },
    'Report': (context, c) {
      final s = c.state;
      final k = s.anu;
      return ListView(padding: const EdgeInsets.all(14), children: [
        SectionCard(title: 'Anu\'s report card', child: !s.examPublished || k == null
            ? const Text('Not published yet.', style: TextStyle(color: kMuted))
            : Column(children: [
                RowLine(label: const Text('Unit test'),
                    trailing: Text('${s.examMarks.first}/50, grade ${grade(s.examMarks.first.toDouble())}')),
                ...List.generate(s.topics.length, (i) => RowLine(
                    label: Text(s.topics[i]), trailing: Text('${k.marks[i]}%'))),
              ])),
      ]);
    },
    'Timetable': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [_timetableCard()]),
    'Bus': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [_busCard(c)]),
    'Alerts': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [_alerts(c.state)]),
    'Homework': (context, c) => ListView(padding: const EdgeInsets.all(14),
        children: [_homeworkCard(c, 'Parent')]),
    'Circulars': (context, c) => ListView(padding: const EdgeInsets.all(14),
        children: [_circularsCard(c), _notices(c.state)]),
    'Library': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [_libraryCard()]),
    'Meetings': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [_meetingsCard(c)]),
    'Ask school': (context, c) {
      String answer = 'Ask about the school circulars. Try: annual day';
      String source = '';
      return StatefulBuilder(builder: (context, setLocal) => ListView(
        padding: const EdgeInsets.all(14),
        children: [
          SectionCard(title: 'Ask about circulars', child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PromptInput(hint: 'Try: annual day', buttonLabel: 'Ask', onSubmit: (q) async {
                final res = await c.api.askSchool(q);
                setLocal(() { answer = res['answer'].toString(); source = (res['source'] ?? '').toString(); });
              }),
              const SizedBox(height: 10),
              Text(answer),
              if (source.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text('Source: $source', style: const TextStyle(fontSize: 11, color: kMuted)),
              ],
            ],
          )),
        ],
      ));
    },
    'Child leave': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Request leave', child: PromptInput(
        hint: 'Date (YYYY-MM-DD)|Reason', buttonLabel: 'Send',
        onSubmit: (v) async {
          final parts = v.split('|');
          if (parts.length != 2) { c.notify('Enter as: YYYY-MM-DD|reason'); return; }
          await c.run(() => c.api.applyLeave('Anu', parts[0], parts[1]), 'Leave request sent');
        },
      )),
      ...c.state.leaves.where((l) => l.person == 'Anu')
          .map((l) => SectionCard(title: l.date,
              child: Text('${l.reason} â€” ${l.status}'))),
    ]),
  };

  final student = <String, PageBuilder>{
    'Homework': parent['Homework']!,
    'Timetable': parent['Timetable']!,
    'Library': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [_libraryCard()]),
    'Circulars': parent['Circulars']!,
  };

  final principal = <String, PageBuilder>{
    'Brief': (context, c) {
      final s = c.state;
      final low = s.students.where((k) => !k.present || s.weakTopics(k).length > 1).map((k) => k.name);
      final due = s.students.where((k) => k.due > 0).length;
      return ListView(padding: const EdgeInsets.all(14), children: [
        SectionCard(title: 'Executive brief', child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('AI Draft. Review before publishing.',
                style: TextStyle(fontWeight: FontWeight.w800, color: kOk)),
            const SizedBox(height: 8),
            Text('${low.length} students need follow up: ${low.isEmpty ? 'none' : low.join(', ')}. '
                '$due accounts have pending fees. Call the families this week.'),
            const SizedBox(height: 8),
            const Text('Risk rules: absent, weak in 2 topics, fees due.',
                style: TextStyle(fontSize: 11, color: kMuted)),
          ],
        )),
        AiDraftBox(kind: 'brief', hint: 'Facts for the brief',
            onGenerate: (p) => c.api.aiDraft('brief', p, s.language)),
      ]);
    },
    'Approvals': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Waiting for you', child: Column(
        children: c.state.leaves.map((l) => RowLine(
          label: Text('${l.person} leave, ${_ddmmyyyy(l.date)}'),
          trailing: l.status == 'Pending'
              ? ActionButton(label: 'Approve',
                  onPressed: () => c.run(() => c.api.leaveDecision(l.id, 'Approved')))
              : Text(l.status, style: const TextStyle(color: kOk)),
        )).toList(),
      )),
    ]),
    'Audit': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [_audit(c.state)]),
    'Organisation': (context, c) => ListView(padding: const EdgeInsets.all(14),
        children: [_orgTree(c.state)]),
  };

  final hod = <String, PageBuilder>{
    'My team': (context, c) => ListView(padding: const EdgeInsets.all(14),
        children: [_orgTree(c.state, onlyHod: 0)]),
    'My students': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Students under my teachers', child: Column(
        children: c.state.students.map((k) => RowLine(
            label: Text(k.name), trailing: const Text('Class 6A'))).toList(),
      )),
    ]),
    'Approvals': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Waiting for HOD', child: RowLine(
        label: const Text('Meena leave, first step'),
        trailing: ActionButton(label: 'Approve',
            onPressed: () => c.run(() => c.api.leaveDecision('L1', 'Approved'))),
      )),
    ]),
  };

  final accountant = <String, PageBuilder>{
    'Ledger': admin['Ledger']!,
    'Structure': admin['Structure']!,
    'Counter': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Counter payment', child: PromptInput(
        hint: 'Cash or challan reference', buttonLabel: 'Record offline payment',
        onSubmit: (r) => c.run(() => c.api.payFees('S1'), 'Recorded $r')),
      ),
    ]),
  };

  final transport = <String, PageBuilder>{
    'Routes': admin['Transport']!,
    'Manifest': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Driver: Kumar, Route 1', child: Column(children: [
        RowLine(label: const Text('Anu, Anu\'s stop'),
            trailing: const Text('On bus', style: TextStyle(color: kOk))),
        RowLine(label: const Text('Bala, Lake View'),
            trailing: const Text('On bus', style: TextStyle(color: kOk))),
      ])),
    ]),
    'Gate pass': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Gate passes', child: RowLine(
        label: const Text('Divya, early pickup by mother'),
        trailing: const Text('GP-001 issued', style: TextStyle(color: kOk)),
      )),
    ]),
  };

  final superAdmin = <String, PageBuilder>{
    'Schools': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Schools', child: Column(children: [
        RowLine(label: Text(c.state.school),
            trailing: const Text('Active', style: TextStyle(color: kOk))),
        RowLine(label: Text('Academic year ${c.state.academicYear}'),
            trailing: const Text('Created', style: TextStyle(color: kOk))),
        const SizedBox(height: 8),
        ActionButton(label: 'Reset sample school',
            onPressed: () => c.run(() => c.api.reset(), 'Sample school restored')),
      ])),
    ]),
    'Roles': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [
      SectionCard(title: 'Role changes', child: Column(children: [
        RowLine(label: const Text('Make Ravi an accountant'),
            trailing: const Text('Role updated', style: TextStyle(color: kOk))),
        RowLine(label: const Text('Require MFA for admins'),
            trailing: const Text('MFA on', style: TextStyle(color: kOk))),
      ])),
    ]),
    'Audit': (context, c) => ListView(padding: const EdgeInsets.all(14), children: [_audit(c.state)]),
  };

  return {
    'Admin': admin, 'Teacher': teacher, 'Parent': parent, 'Student': student,
    'Principal': principal, 'HOD': hod, 'Accountant': accountant,
    'Transport': transport, 'Super Admin': superAdmin,
  };
}

String s_inr(SchoolState s, num v) => s.inr(v);
