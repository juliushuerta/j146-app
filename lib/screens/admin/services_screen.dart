import 'package:flutter/material.dart';

import '../../churches.dart';
import '../../data/db.dart';
import '../../models/church_service.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../../widgets/pressable.dart';
import 'church_filter.dart';
import 'create_service_screen.dart';
import 'service_detail_screen.dart';

class ServicesScreen extends StatefulWidget {
  const ServicesScreen({super.key});

  @override
  State<ServicesScreen> createState() => _ServicesScreenState();
}

class _ServicesScreenState extends State<ServicesScreen> {
  final _services = Db.watchServices();
  String? _churchId;

  /// Bumped after returning from a service so attendee counts refetch.
  int _refresh = 0;

  Future<void> _open(ChurchService s) async {
    await Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => ServiceDetailScreen(serviceId: s.id)));
    if (mounted) setState(() => _refresh++);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          ChurchFilter(
            value: _churchId,
            onChanged: (v) => setState(() => _churchId = v),
          ),
          Expanded(
            child: StreamBuilder<List<ChurchService>>(
              stream: _services,
              builder: (context, snap) {
                if (snap.hasError) return ErrorView(error: snap.error);
                if (!snap.hasData) return const LoadingView();
                final list = snap.data!
                    .where((s) => _churchId == null || s.churchId == _churchId)
                    .toList();
                if (list.isEmpty) {
                  return const EmptyState(
                    icon: Icons.event_note,
                    message: 'No services yet.\n'
                        'Tap "New service" to create one and get its QR code.',
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
                  itemCount: list.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, i) => _ServiceCard(
                    service: list[i],
                    refresh: _refresh,
                    onTap: () => _open(list[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.of(context).push(MaterialPageRoute(
            builder: (_) => CreateServiceScreen(initialChurchId: _churchId))),
        icon: const Icon(Icons.add),
        label: const Text('New service'),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({
    required this.service,
    required this.refresh,
    required this.onTap,
  });

  final ChurchService service;
  final int refresh;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppTile(
      leading: IconBadge(Icons.event, size: 48, filled: service.active),
      title: service.name,
      subtitle: '${churchName(service.churchId)}\n'
          '${dateTimeFormat.format(service.startsAt)}',
      trailing: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _AttendeeCount(
              key: ValueKey('${service.id}-$refresh'), serviceId: service.id),
          const SizedBox(height: 6),
          StatusPill(service.active ? 'Open' : 'Closed',
              strong: service.active),
        ],
      ),
      onTap: onTap,
    );
  }
}

class _AttendeeCount extends StatefulWidget {
  const _AttendeeCount({super.key, required this.serviceId});

  final String serviceId;

  @override
  State<_AttendeeCount> createState() => _AttendeeCountState();
}

class _AttendeeCountState extends State<_AttendeeCount> {
  late final Future<int> _count = Db.countForService(widget.serviceId);

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<int>(
      future: _count,
      builder: (context, snap) {
        final scheme = Theme.of(context).colorScheme;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people, size: 18, color: scheme.primary),
            const SizedBox(width: 4),
            Text(snap.hasData ? '${snap.data}' : '…',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: scheme.onSurface)),
          ],
        );
      },
    );
  }
}
