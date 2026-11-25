import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../churches.dart';
import '../../data/db.dart';
import '../../widgets/common.dart';
import 'service_detail_screen.dart';

class CreateServiceScreen extends StatefulWidget {
  const CreateServiceScreen({super.key, this.initialChurchId});

  final String? initialChurchId;

  @override
  State<CreateServiceScreen> createState() => _CreateServiceScreenState();
}

class _CreateServiceScreenState extends State<CreateServiceScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController(text: 'Sunday Service');
  late String? _churchId = widget.initialChurchId;
  DateTime _date = DateUtils.dateOnly(DateTime.now());
  TimeOfDay _time = TimeOfDay.now();
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  DateTime get _startsAt =>
      DateTime(_date.year, _date.month, _date.day, _time.hour, _time.minute);

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(context: context, initialTime: _time);
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _create() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      final id = await Db.createService(
        churchId: _churchId!,
        name: _name.text,
        startsAt: _startsAt,
      );
      if (!mounted) return;
      Navigator.of(context).pushReplacement(MaterialPageRoute(
          builder: (_) => ServiceDetailScreen(serviceId: id)));
    } catch (e) {
      if (mounted) {
        showSnack(context, 'Could not create the service: $e');
        setState(() => _busy = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New service')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<String>(
              initialValue: _churchId,
              decoration: const InputDecoration(
                labelText: 'Church',
                border: OutlineInputBorder(),
              ),
              items: [
                for (final c in churches)
                  DropdownMenuItem(value: c.id, child: Text(c.name)),
              ],
              onChanged: (v) => setState(() => _churchId = v),
              validator: (v) => v == null ? 'Choose a church' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Service name',
                hintText: 'e.g. Sunday Service, Youth Night',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  (v ?? '').trim().isEmpty ? 'Enter a name' : null,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickDate,
                    icon: const Icon(Icons.calendar_today),
                    label: Text(DateFormat('EEE, MMM d, y').format(_date)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _pickTime,
                    icon: const Icon(Icons.schedule),
                    label: Text(_time.format(context)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: _busy ? null : _create,
              icon: const Icon(Icons.qr_code_2),
              label: const Text('Create and show QR code'),
            ),
            const SizedBox(height: 12),
            const Text(
              'Check-in opens right away. Close it from the service page '
              'when the service ends.',
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
