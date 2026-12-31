import 'package:flutter/material.dart';

const Color kInk = Color(0xFF1B1F3B);
const Color kMuted = Color(0xFF596080);
const Color kLine = Color(0xFFE0E4F1);
const Color kBg = Color(0xFFF5F6FB);
const Color kOk = Color(0xFF107A4D);
const Color kBad = Color(0xFFBD3128);

const Map<String, Color> kHue = {
  'Admin': Color(0xFF4F46E5),
  'Teacher': Color(0xFF047857),
  'Parent': Color(0xFFBE185D),
  'Student': Color(0xFF0369A1),
  'Principal': Color(0xFF7C2D92),
  'HOD': Color(0xFF115E59),
  'Accountant': Color(0xFF92400E),
  'Transport': Color(0xFFA16207),
  'Super Admin': Color(0xFF334155),
};

const Map<String, Color> kHue2 = {
  'Admin': Color(0xFF9333EA),
  'Teacher': Color(0xFF0891B2),
  'Parent': Color(0xFFE11D48),
  'Student': Color(0xFF4F46E5),
  'Principal': Color(0xFFBE185D),
  'HOD': Color(0xFF1D4ED8),
  'Accountant': Color(0xFFC2410C),
  'Transport': Color(0xFFB45309),
  'Super Admin': Color(0xFF4F46E5),
};

class SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  final Color? accent;
  const SectionCard({super.key, required this.title, required this.child, this.accent});

  @override
  Widget build(BuildContext context) {
    final c = accent ?? Theme.of(context).colorScheme.primary;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border(top: BorderSide(color: c.withOpacity(0.7), width: 4)),
        boxShadow: [
          BoxShadow(color: kInk.withOpacity(0.07), blurRadius: 20, offset: const Offset(0, 8)),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kInk)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class RowLine extends StatelessWidget {
  final Widget label;
  final Widget? trailing;
  const RowLine({super.key, required this.label, this.trailing});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: label),
            if (trailing != null) ...[
              const SizedBox(width: 8),
              Flexible(child: trailing!),
            ],
          ],
        ),
      );
}

class StatTile extends StatelessWidget {
  final String value;
  final String label;
  const StatTile({super.key, required this.value, required this.label});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: BoxDecoration(
          color: kBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kLine),
        ),
        child: Column(
          children: [
            Text(value, textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800,
                    color: Theme.of(context).colorScheme.primary)),
            const SizedBox(height: 3),
            Text(label, textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 11, color: kMuted)),
          ],
        ),
      );
}

class StatsGrid extends StatelessWidget {
  final List<StatTile> tiles;
  const StatsGrid({super.key, required this.tiles});

  @override
  Widget build(BuildContext context) => GridView.count(
        crossAxisCount: tiles.length.clamp(1, 3),
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1.45,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        children: tiles,
      );
}

class PillButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool selected;
  final Color? color;
  const PillButton(
      {super.key, required this.label, required this.onPressed, this.selected = false, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? Theme.of(context).colorScheme.primary;
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: selected ? c : kLine,
        foregroundColor: selected ? Colors.white : kInk,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
      ),
      child: Text(label),
    );
  }
}

class ActionButton extends StatelessWidget {
  final String label;
  final VoidCallback onPressed;
  final bool done;
  final String doneLabel;
  const ActionButton({super.key, required this.label, required this.onPressed,
    this.done = false, this.doneLabel = 'Done'});

  @override
  Widget build(BuildContext context) => done
      ? Text(doneLabel, style: const TextStyle(color: kOk, fontWeight: FontWeight.w800))
      : ElevatedButton(
          onPressed: onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.primary,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          child: Text(label),
        );
}

class RingStat extends StatelessWidget {
  final int value;
  final String label;
  final Color color;
  const RingStat({super.key, required this.value, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0, 100);
    return Column(
      children: [
        SizedBox(
          width: 84,
          height: 84,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.rotate(
                angle: -1.5708,
                child: CircularProgressIndicator(
                  value: v / 100,
                  strokeWidth: 10,
                  backgroundColor: kLine,
                  color: color,
                ),
              ),
              Text('$v%', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: kInk)),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Text(label, textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: kMuted)),
      ],
    );
  }
}

class BarChartCard extends StatelessWidget {
  final String title;
  final List<(String, int)> data;
  const BarChartCard({super.key, required this.title, required this.data});

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.primary;
    return SectionCard(
      title: title,
      child: SizedBox(
        height: 155,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: data.map((entry) {
            final v = entry.$2.clamp(0, 100);
            return Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Text('$v%', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Container(
                    height: (v * 0.95).toDouble(),
                    width: 26,
                    decoration: BoxDecoration(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(8)),
                      gradient: LinearGradient(
                          begin: Alignment.bottomCenter, end: Alignment.topCenter,
                          colors: [c, c.withOpacity(0.55)]),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(entry.$1, textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 10, color: kMuted)),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}

class HeatmapCard extends StatelessWidget {
  final List<String> topics;
  final List<({String name, List<int> marks})> rows;
  const HeatmapCard({super.key, required this.topics, required this.rows});

  @override
  Widget build(BuildContext context) {
    return SectionCard(
      title: 'Topic mastery',
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columnSpacing: 12,
          headingRowHeight: 34,
          dataRowHeight: 44,
          columns: [
            const DataColumn(label: Text('Student')),
            ...topics.map((t) => DataColumn(label: Text(t))),
          ],
          rows: rows.map((r) => DataRow(cells: [
            DataCell(Text(r.name, style: const TextStyle(fontWeight: FontWeight.w700))),
            ...r.marks.map((v) => DataCell(Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 26, height: 26,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Theme.of(context).colorScheme.primary, width: 2),
                        color: kInk.withOpacity(v / 100),
                      ),
                    ),
                    Text('$v%', style: TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w700,
                        color: v < 50 ? kBad : kMuted)),
                  ],
                ))),
          ])).toList(),
        ),
      ),
    );
  }
}

class MenuGrid extends StatelessWidget {
  final List<(String label, IconData icon, VoidCallback onTap)> items;
  const MenuGrid({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme.primary;
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2, childAspectRatio: 2.4, mainAxisSpacing: 8, crossAxisSpacing: 8),
      itemCount: items.length,
      itemBuilder: (context, i) {
        final it = items[i];
        return InkWell(
          onTap: it.$3,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: c.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: kLine),
            ),
            child: Row(children: [
              CircleAvatar(backgroundColor: c, radius: 17, child: Icon(it.$2, color: Colors.white, size: 19)),
              const SizedBox(width: 10),
              Expanded(child: Text(it.$1, style: const TextStyle(fontWeight: FontWeight.w700, color: kInk))),
              const Icon(Icons.chevron_right, color: kMuted),
            ]),
          ),
        );
      },
    );
  }
}

class AiDraftBox extends StatefulWidget {
  final String kind;
  final String hint;
  final Future<String> Function(String prompt) onGenerate;
  const AiDraftBox({super.key, required this.kind, required this.hint, required this.onGenerate});

  @override
  State<AiDraftBox> createState() => _AiDraftBoxState();
}

class _AiDraftBoxState extends State<AiDraftBox> {
  final _controller = TextEditingController();
  String? _draft;
  bool _busy = false;
  String? _error;

  Future<void> _generate() async {
    if (_controller.text.trim().isEmpty) {
      setState(() => _error = 'Write a few facts first');
      return;
    }
    setState(() { _busy = true; _error = null; });
    try {
      final draft = await widget.onGenerate(_controller.text.trim());
      setState(() { _draft = draft; _busy = false; });
    } catch (e) {
      setState(() { _busy = false; _error = e.toString(); });
    }
  }

  @override
  Widget build(BuildContext context) => SectionCard(
        title: 'Free AI draft',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _controller,
              decoration: InputDecoration(hintText: widget.hint, border: const OutlineInputBorder()),
              maxLines: 2,
            ),
            const SizedBox(height: 10),
            PillButton(label: _busy ? 'Writing draft…' : 'Write draft', onPressed: _busy ? () {} : _generate),
            if (_error != null) Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(_error!, style: const TextStyle(color: kBad)),
            ),
            if (_draft != null) ...[
              const SizedBox(height: 12),
              const Text('AI Draft. Review before publishing.',
                  style: TextStyle(fontWeight: FontWeight.w800, color: kOk)),
              const SizedBox(height: 6),
              Text(_draft!),
              const SizedBox(height: 8),
              const Text('Powered by local Ollama / free-tier AI with offline fallback.',
                  style: TextStyle(fontSize: 11, color: kMuted)),
            ],
          ],
        ),
      );
}
