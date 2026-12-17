import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../data/dtr.dart';
import '../data/models.dart';
import '../data/repo.dart';
import 'theme.dart';

String fmtDateKey(String key, {String pattern = 'EEE, MMM d'}) {
  final d = DateTime.tryParse(key);
  return d == null ? key : DateFormat(pattern).format(d);
}

/// Avatar + name header used at the top of both apps.
class UserHeader extends StatelessWidget {
  final AppUser me;
  final String subtitle;
  const UserHeader({super.key, required this.me, required this.subtitle});

  @override
  Widget build(BuildContext context) => Row(
    children: [
      CircleAvatar(
        radius: 22,
        backgroundColor: me.isAdmin ? const Color(0xFF1E3A8A) : TK.navy,
        child: Text(
          me.initials,
          style: TextStyle(
            color: me.isAdmin ? const Color(0xFFBFDBFE) : TK.cream,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              subtitle,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: TK.muted),
            ),
            Text(
              me.name,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
      me.isAdmin
          ? const TkPill('Admin', bg: Color(0xFFDBEAFE), fg: Color(0xFF1E3A8A))
          : const TkPill('Intern', bg: TK.tealSoft, fg: TK.tealInk),
    ],
  );
}

/// Status chip for one day: On time / Late / On the clock / No Time Out.
TkPill dayPill(DayRecord r, Program p) {
  final today = r.date == Repo.todayKey();
  if (r.timeIn == null) {
    return const TkPill('Absent', bg: TK.errBg, fg: TK.errInk);
  }
  if (r.timeOut == null) {
    return today
        ? const TkPill(
            'On the clock',
            bg: Color(0xFFE0F2FE),
            fg: Color(0xFF075985),
          )
        : const TkPill('No Time Out', bg: TK.errBg, fg: TK.errInk);
  }
  return p.isLate(r.timeIn!.at!)
      ? const TkPill('Late', bg: TK.amberSoft, fg: TK.amberInk)
      : const TkPill('On time', bg: TK.tealSoft, fg: TK.tealInk);
}

/// One DTR row: date, in, out, hours, status and where.
class DayTile extends StatelessWidget {
  final DayRecord r;
  final Program p;
  const DayTile(this.r, this.p, {super.key});

  @override
  Widget build(BuildContext context) {
    final hours = r.timeOut != null ? fmtDur(p.rendered(r)) : '—';
    final place = [
      if (r.timeIn != null) 'In: ${p.placeLabel(r.timeIn) ?? r.timeIn!.where}',
      if (r.timeOut != null)
        'Out: ${p.placeLabel(r.timeOut) ?? r.timeOut!.where}',
    ].join('  ·  ');
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: TK.line)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SizedBox(
                width: 96,
                child: Text(
                  fmtDateKey(r.date),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Expanded(
                child: Text(
                  '${fmtTime(r.timeIn?.at)} – ${r.timeOut != null ? fmtTime(r.timeOut!.at) : '…'}',
                  style: const TextStyle(color: TK.ink2),
                ),
              ),
              Text(hours, style: const TextStyle(fontWeight: FontWeight.w600)),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              dayPill(r, p),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  place,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: TK.muted),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Small number + label box.
class StatBox extends StatelessWidget {
  final String value;
  final String label;
  final Color color;
  final Color bg;
  final Color labelColor;
  const StatBox(
    this.value,
    this.label, {
    super.key,
    this.color = TK.ink,
    this.bg = Colors.white,
    this.labelColor = TK.muted,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: color,
          ),
        ),
        Text(label, style: TextStyle(fontSize: 12, color: labelColor)),
      ],
    ),
  );
}

/// Progress of rendered vs. required OJT hours.
class HoursBar extends StatelessWidget {
  final Duration rendered;
  final int required;
  const HoursBar({super.key, required this.rendered, required this.required});

  @override
  Widget build(BuildContext context) {
    final hrs = rendered.inMinutes / 60;
    final frac = required <= 0 ? 0.0 : (hrs / required).clamp(0.0, 1.0);
    final left = (required - hrs).clamp(0, required).ceil();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '${hrs.floor()} of $required hours',
              style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
            ),
            const Spacer(),
            Text(
              left == 0 ? 'Complete' : '$left to go',
              style: const TextStyle(color: TK.muted, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: frac,
            minHeight: 10,
            backgroundColor: TK.line,
            color: TK.teal,
          ),
        ),
      ],
    );
  }
}

/// Profile tab for both roles.
class ProfileTab extends StatelessWidget {
  final AppUser me;
  final Program? program;
  const ProfileTab({super.key, required this.me, required this.program});

  @override
  Widget build(BuildContext context) {
    Widget row(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(k, style: const TextStyle(color: TK.muted)),
          ),
          Expanded(
            child: Text(
              v.isEmpty ? '—' : v,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    final p = program;
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
      children: [
        TkCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const TkTitle('Profile'),
              const SizedBox(height: 8),
              row('Name', me.name),
              row('Email', me.email),
              row('Role', me.isAdmin ? 'Admin' : 'Intern'),
              if (me.isAdmin) ...[
                row('Company', me.company),
                row('Position', me.position),
              ] else ...[
                row('School', me.school),
                row('Course', me.course),
                row('Required hours', '${me.requiredHours} hrs'),
              ],
              if (p != null) ...[
                row('Program', p.name),
                row(
                  'Shift',
                  '${fmtMinutes(p.startMinutes)} – ${fmtMinutes(p.endMinutes)}',
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        FilledButton(
          onPressed: () => Repo.instance.logout(),
          child: const Text('Log out'),
        ),
      ],
    );
  }
}

String fmtMinutes(int m) => fmtTime(DateTime(2000, 1, 1, m ~/ 60, m % 60));

void toast(BuildContext context, String msg) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
