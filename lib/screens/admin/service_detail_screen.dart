import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../churches.dart';
import '../../data/db.dart';
import '../../models/attendance.dart';
import '../../models/church_service.dart';
import '../../models/service_qr.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../../widgets/pressable.dart';

/// A service's QR code, check-in switch and the list of who attended.
class ServiceDetailScreen extends StatefulWidget {
  const ServiceDetailScreen({super.key, required this.serviceId});

  final String serviceId;

  @override
  State<ServiceDetailScreen> createState() => _ServiceDetailScreenState();
}

class _ServiceDetailScreenState extends State<ServiceDetailScreen> {
  late final _service = Db.watchService(widget.serviceId);
  late final _attendees = Db.watchForService(widget.serviceId);
  List<Attendance> _latest = const [];

  Future<void> _copyCsv(ChurchService service) async {
    final rows = [
      [
        'Name',
        'Phone',
        'Email',
        'Church originated',
        'Attended at',
        'Visitor',
        'Checked in at',
      ],
      for (final a in _latest)
        [
          a.memberName,
          a.memberPhone,
          a.memberEmail,
          churchName(a.memberChurchId),
          churchName(a.churchId),
          a.isVisit ? 'Yes' : 'No',
          dateTimeFormat.format(a.checkedInAt),
        ],
    ];
    final csv = rows.map((r) => r.map(csvCell).join(',')).join('\n');
    await Clipboard.setData(ClipboardData(text: csv));
    if (mounted) {
      showSnack(context,
          'Copied ${_latest.length} rows. Paste into a spreadsheet or email.');
    }
  }

  Future<void> _setActive(bool active) async {
    try {
      await Db.setServiceActive(widget.serviceId, active);
    } catch (e) {
      if (mounted) showSnack(context, 'Could not update: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<ChurchService?>(
      stream: _service,
      builder: (context, snap) {
        final service = snap.data;
        return Scaffold(
          appBar: AppBar(
            title: Text(service?.name ?? 'Service'),
            actions: [
              if (service != null)
                IconButton(
                  tooltip: 'Copy attendance as CSV',
                  icon: const Icon(Icons.copy_all),
                  onPressed: () => _copyCsv(service),
                ),
            ],
          ),
          body: snap.hasError
              ? ErrorView(error: snap.error)
              : snap.connectionState == ConnectionState.waiting
                  ? const LoadingView()
                  : service == null
                      ? const EmptyState(
                          icon: Icons.event_busy,
                          message: 'This service was deleted.')
                      : _body(context, service),
        );
      },
    );
  }

  Widget _body(BuildContext context, ChurchService service) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return StreamBuilder<List<Attendance>>(
      stream: _attendees,
      builder: (context, snap) {
        final attendees = snap.data ?? const <Attendance>[];
        final visitors = attendees.where((a) => a.isVisit).length;
        _latest = attendees;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          children: [
            // Hero: the QR code on a white card (QR codes need white).
            Container(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                borderRadius: BorderRadius.circular(28),
              ),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: QrImageView(
                      data: ServiceQr.encode(service.id),
                      version: QrVersions.auto,
                      size: 240,
                      backgroundColor: Colors.white,
                      eyeStyle: const QrEyeStyle(
                          eyeShape: QrEyeShape.square,
                          color: Color(0xFF0B1220)),
                      dataModuleStyle: const QrDataModuleStyle(
                          dataModuleShape: QrDataModuleShape.square,
                          color: Color(0xFF0B1220)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(service.name,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 4),
                  Text(
                      '${churchName(service.churchId)} · '
                      '${dateTimeFormat.format(service.startsAt)}',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(color: scheme.onSurfaceVariant)),
                  const SizedBox(height: 12),
                  StatusPill(
                    service.active ? 'Open for check-in' : 'Check-in closed',
                    strong: service.active,
                    icon: service.active ? Icons.lock_open : Icons.lock,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Show this on a screen or screenshot it to print.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: scheme.surfaceContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: SwitchListTile(
                contentPadding: const EdgeInsets.fromLTRB(14, 4, 12, 4),
                secondary: IconBadge(
                    service.active ? Icons.qr_code_scanner : Icons.block),
                title: const Text('Open for check-in'),
                subtitle: Text(service.active
                    ? 'Members can scan this code now'
                    : 'Scanning this code is blocked'),
                value: service.active,
                onChanged: _setActive,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: Text(
                    snap.hasData
                        ? '${attendees.length} attended'
                            '${visitors > 0 ? ' · $visitors visitor${visitors == 1 ? '' : 's'}' : ''}'
                        : 'Loading attendees…',
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                if (attendees.isNotEmpty)
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 40)),
                    onPressed: () => _copyCsv(service),
                    icon: const Icon(Icons.copy_all, size: 18),
                    label: const Text('Copy list'),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (snap.hasError)
              Text('Could not load attendees: ${snap.error}'),
            if (snap.hasData && attendees.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Text('No one has checked in yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: scheme.onSurfaceVariant)),
              ),
            for (final (i, a) in attendees.indexed) ...[
              AppTile(
                leading: Container(
                  width: 44,
                  height: 44,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: scheme.primaryContainer,
                  ),
                  child: Text('${i + 1}',
                      style: TextStyle(
                          color: scheme.primary,
                          fontWeight: FontWeight.w800)),
                ),
                title: a.memberName,
                subtitle: '${a.isVisit ? 'From ' : ''}'
                    '${churchName(a.memberChurchId)} · '
                    '${timeFormat.format(a.checkedInAt)}',
                trailing:
                    a.isVisit ? const StatusPill('Visitor', strong: true) : null,
              ),
              const SizedBox(height: 8),
            ],
          ],
        );
      },
    );
  }
}
