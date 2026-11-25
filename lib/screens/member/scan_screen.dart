import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../churches.dart';
import '../../data/db.dart';
import '../../models/app_user.dart';
import '../../models/church_service.dart';
import '../../models/service_qr.dart';
import '../../utils.dart';
import '../../widgets/common.dart';
import '../../widgets/pressable.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key, required this.user});

  final AppUser user;

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );

  bool _busy = false;

  /// Set after a successful check-in, when this page is closing.
  bool _done = false;
  String? _lastRaw;
  DateTime _lastHandledAt = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onDetect(BarcodeCapture capture) async {
    if (_busy || capture.barcodes.isEmpty) return;
    final raw = capture.barcodes.first.rawValue;

    // Ignore the same code for a few seconds after handling it, so a QR
    // still in front of the camera doesn't trigger again right away.
    final recent =
        DateTime.now().difference(_lastHandledAt) < const Duration(seconds: 3);
    if (raw == _lastRaw && recent) return;
    _lastRaw = raw;
    _lastHandledAt = DateTime.now();

    final serviceId = ServiceQr.parse(raw);
    if (serviceId == null) {
      showSnack(context, "This isn't a J146 attendance QR code.");
      return;
    }

    _busy = true;
    try {
      await _controller.stop();
      final service = await Db.getService(serviceId);
      final already = service != null &&
          await Db.hasCheckedIn(service.id, widget.user.uid);
      if (!mounted) return;

      final confirmed = await showModalBottomSheet<bool>(
        context: context,
        showDragHandle: true,
        builder: (_) =>
            _ConfirmSheet(
          service: service,
          alreadyCheckedIn: already,
          homeChurchId: widget.user.churchId,
        ),
      );

      if (confirmed == true && service != null) {
        await Db.checkIn(service, widget.user);
        if (mounted) {
          _done = true;
          showSnack(context, 'Checked in to ${service.name}');
          Navigator.of(context).pop(true);
        }
      }
    } catch (e) {
      if (mounted) showSnack(context, 'Check-in failed: $e');
    } finally {
      _lastHandledAt = DateTime.now();
      _busy = false;
      if (mounted && !_done) await _controller.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan to check in')),
      body: _scanner(context),
    );
  }

  Widget _scanner(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        MobileScanner(
          controller: _controller,
          onDetect: _onDetect,
          errorBuilder: (context, error) => _ScannerError(error: error),
        ),
        IgnorePointer(
          child: Center(
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.white, width: 3),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        Positioned(
          left: 16,
          right: 16,
          bottom: 24,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Point your camera at the service QR code',
                  style: TextStyle(color: Colors.white),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton.filledTonal(
                    tooltip: 'Toggle flashlight',
                    icon: const Icon(Icons.flashlight_on),
                    onPressed: _controller.toggleTorch,
                  ),
                  const SizedBox(width: 24),
                  IconButton.filledTonal(
                    tooltip: 'Switch camera',
                    icon: const Icon(Icons.cameraswitch),
                    onPressed: _controller.switchCamera,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ConfirmSheet extends StatelessWidget {
  const _ConfirmSheet({
    required this.service,
    required this.alreadyCheckedIn,
    required this.homeChurchId,
  });

  final ChurchService? service;
  final bool alreadyCheckedIn;

  /// The member's church originated; any church's service can be attended.
  final String homeChurchId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = service;

    final String? problem;
    if (s == null) {
      problem = 'This service no longer exists. Ask an admin for the '
          'current QR code.';
    } else if (alreadyCheckedIn) {
      problem = "You've already checked in to this service.";
    } else if (!s.active) {
      problem = 'Check-in for this service is closed.';
    } else {
      problem = null;
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (s != null) ...[
              Text('Check in to', style: theme.textTheme.labelLarge),
              const SizedBox(height: 4),
              Text(s.name, style: theme.textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text('${churchName(s.churchId)} · '
                  '${dateTimeFormat.format(s.startsAt)}'),
              if (s.churchId != homeChurchId && homeChurchId.isNotEmpty) ...[
                const SizedBox(height: 10),
                StatusPill('Visiting from ${churchName(homeChurchId)}',
                    strong: true, icon: Icons.waving_hand_outlined),
              ],
            ],
            if (problem != null) ...[
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.info_outline, size: 20),
                  const SizedBox(width: 8),
                  Expanded(child: Text(problem)),
                ],
              ),
            ],
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(problem == null ? 'Cancel' : 'Close'),
                  ),
                ),
                if (problem == null) ...[
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text('Check in'),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerError extends StatelessWidget {
  const _ScannerError({required this.error});

  final MobileScannerException error;

  @override
  Widget build(BuildContext context) {
    final message = error.errorCode == MobileScannerErrorCode.permissionDenied
        ? 'Camera access is off. Allow camera access for J146 in your '
            'phone settings to scan QR codes.'
        : 'The camera could not start. ${error.errorDetails?.message ?? ''}';
    return ColoredBox(
      color: Colors.black,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.no_photography, color: Colors.white, size: 48),
              const SizedBox(height: 16),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
