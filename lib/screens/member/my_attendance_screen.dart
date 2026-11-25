import 'package:flutter/material.dart';

import '../../churches.dart';
import '../../data/db.dart';
import '../../models/attendance.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../../widgets/pressable.dart';

class MyAttendanceScreen extends StatefulWidget {
  const MyAttendanceScreen({super.key, required this.uid});

  final String uid;

  @override
  State<MyAttendanceScreen> createState() => _MyAttendanceScreenState();
}

class _MyAttendanceScreenState extends State<MyAttendanceScreen> {
  late final Stream<List<Attendance>> _records = Db.watchForMember(widget.uid);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My attendance')),
      body: _list(context),
    );
  }

  Widget _list(BuildContext context) {
    return StreamBuilder<List<Attendance>>(
      stream: _records,
      builder: (context, snap) {
        if (snap.hasError) return ErrorView(error: snap.error);
        if (!snap.hasData) return const LoadingView();
        final records = snap.data!;
        if (records.isEmpty) {
          return const EmptyState(
            icon: Icons.event_busy,
            message: 'No check-ins yet.\n'
                'Scan the QR code at a service to record your attendance.',
          );
        }
        final visits = records.where((r) => r.isVisit).length;
        return ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          itemCount: records.length + 1,
          itemBuilder: (context, i) {
            if (i == 0) {
              final theme = Theme.of(context);
              return Padding(
                padding: const EdgeInsets.fromLTRB(4, 12, 4, 12),
                child: Text(
                  '${records.length} service${records.length == 1 ? '' : 's'}'
                  ' attended'
                  '${visits > 0 ? ' · $visits at other churches' : ''}',
                  style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: theme.colorScheme.onSurfaceVariant),
                ),
              );
            }
            final r = records[i - 1];
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: AppTile(
                leading: IconBadge(
                    r.isVisit ? Icons.waving_hand_outlined : Icons.check),
                title: r.serviceName,
                subtitle: '${churchName(r.churchId)}\n'
                    '${dateTimeFormat.format(r.checkedInAt)}',
                trailing:
                    r.isVisit ? const StatusPill('Visitor', strong: true) : null,
              ),
            );
          },
        );
      },
    );
  }
}
