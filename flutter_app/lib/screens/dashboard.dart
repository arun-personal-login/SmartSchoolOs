import 'package:flutter/material.dart';
import '../widgets/ui.dart';
import 'app_controller.dart';

class DashboardScreen extends StatelessWidget {
  final AppController c;
  final String role;
  final List<String> pages;
  final void Function(String page) onOpen;
  const DashboardScreen({super.key, required this.c, required this.role,
    required this.pages, required this.onOpen});

  static const Map<String, IconData> pageIcons = {
    'Today': Icons.home, 'Home': Icons.home, 'Register': Icons.checklist,
    'Fees': Icons.payments, 'Billing': Icons.payments, 'Staff': Icons.people,
    'Admissions': Icons.person_add, 'Me': Icons.person, 'Plans': Icons.bar_chart,
    'Scan': Icons.document_scanner, 'Remedial': Icons.auto_stories,
    'Practice': Icons.auto_stories, 'Report': Icons.assessment,
    'Timetable': Icons.calendar_month, 'Bus': Icons.directions_bus,
    'Transport': Icons.directions_bus, 'Holiday': Icons.event,
    'Leave': Icons.event_busy, 'Alerts': Icons.notifications,
    'Homework': Icons.assignment, 'Circulars': Icons.campaign,
    'Library': Icons.menu_book, 'Meetings': Icons.handshake,
    'Ask school': Icons.question_answer, 'Child leave': Icons.event_note,
    'Exams': Icons.grade, 'Periods': Icons.fact_check, 'Marks': Icons.score,
    'Lifecycle': Icons.account_tree, 'Academics': Icons.school,
    'Ledger': Icons.receipt_long, 'Structure': Icons.money,
    'Counter': Icons.point_of_sale, 'Brief': Icons.insights,
    'Approvals': Icons.approval, 'Audit': Icons.history,
    'Organisation': Icons.account_tree, 'My classes': Icons.class_,
    'My team': Icons.groups, 'My students': Icons.school,
    'Routes': Icons.route, 'Manifest': Icons.directions_bus,
    'Gate pass': Icons.confirmation_number, 'Schools': Icons.business,
    'Roles': Icons.admin_panel_settings,
    'AI notice': Icons.auto_awesome, 'AI remarks': Icons.auto_awesome,
    'Profile': Icons.person,
    'Plans ': Icons.bar_chart,
  };

  @override
  Widget build(BuildContext context) {
    final s = c.state;
    final presentPct = s.students.isEmpty ? 0
        : (100 * s.presentCount / s.students.length).round();
    final feesPct = s.totalDue == 0 ? 100 : 0;
    final avg = (List<int> a) => a.isEmpty ? 0
        : (a.reduce((x, y) => x + y) / a.length).round();
    final topicAvg = List.generate(s.topics.length, (i) => avg(s.students
        .map((k) => i < k.marks.length ? k.marks[i] : 0).toList()));
    final mastery = avg(topicAvg);
    final onTrack = s.students.where((k) => c.state.risk(k) < 2).length;
    final onTrackPct = s.students.isEmpty ? 0 : (100 * onTrack / s.students.length).round();

    List<(int, String, Color)> rings;
    List<(String, String)> nums;
    List<(String, int)> bars;

    if (role == 'Admin') {
      rings = [
        (presentPct, 'Present today', const Color(0xFF8B5CF6)),
        (feesPct, 'Fees collected', const Color(0xFF10A37F)),
        (onTrackPct, 'On track', const Color(0xFFE8920C)),
      ];
      nums = [
        (s.inr(s.totalDue), 'fees due'),
        ('${s.applications.length}', 'applications'),
        ('${s.leaves.where((l) => l.status == 'Pending').length}', 'leave pending'),
      ];
      bars = [
        ('Thu', 88), ('Fri', 92), ('Mon', 85), ('Tue', 90), ('Today', presentPct),
      ];
    } else if (role == 'Teacher') {
      rings = [
        (presentPct, 'Present today', const Color(0xFF8B5CF6)),
        (mastery, 'Class mastery', const Color(0xFF10A37F)),
        (s.remedialSent ? 100 : s.remedialCreated ? 50 : 0, 'Remedial done', const Color(0xFFE8920C)),
      ];
      nums = [
        ('${s.students.length}', 'students'),
        ('${s.students.where((k) => s.weakTopics(k).isNotEmpty).length}', 'need practice'),
        (s.examPublished ? 'Yes' : 'No', 'reports out'),
      ];
      bars = List.generate(s.topics.length, (i) => (s.topics[i], topicAvg[i]));
    } else {
      final a = s.anu;
      final m = a == null ? <int>[] : a.marks;
      rings = [
        (92, 'Attendance', const Color(0xFF8B5CF6)),
        (avg(m), 'Mastery', const Color(0xFF10A37F)),
        (a == null || a.due > 0 ? 0 : 100, 'Fees paid', const Color(0xFFE8920C)),
      ];
      nums = [
        (a != null && a.present ? 'Yes' : 'No', 'at school'),
        (s.inr(a?.due ?? 0), 'fees due'),
        ('${s.alerts.length}', 'alerts'),
      ];
      bars = List.generate(s.topics.length,
          (i) => (s.topics[i], i < m.length ? m[i] : 0));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
      children: [
        SectionCard(
          title: 'Overview',
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: rings.map((r) => Expanded(
                child: RingStat(value: r.$1, label: r.$2, color: r.$3))).toList(),
          ),
        ),
        SectionCard(
          title: 'Key numbers',
          child: StatsGrid(tiles: nums.map((n) => StatTile(value: n.$1, label: n.$2)).toList()),
        ),
        BarChartCard(
          title: role == 'Admin' ? 'Attendance this week'
              : role == 'Teacher' ? 'Mastery by topic' : 'Anu\'s topic scores',
          data: bars,
        ),
        SectionCard(
          title: 'Open',
          child: MenuGrid(items: pages.map((p) => (
            p,
            pageIcons[p] ?? Icons.star,
            () => onOpen(p),
          )).toList()),
        ),
        const Center(child: Text('Stored in Supabase (Postgres + 1GB file storage).',
            style: TextStyle(fontSize: 11, color: kMuted))),
      ],
    );
  }
}
