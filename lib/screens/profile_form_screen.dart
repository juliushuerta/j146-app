import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../churches.dart';
import '../data/db.dart';
import '../models/app_user.dart';
import '../utils.dart';
import '../widgets/common.dart';
import '../widgets/pressable.dart';
import '../widgets/user_avatar.dart';
import 'login_screen.dart' show authErrorMessage;

enum _Mode { signup, complete, edit }

/// Sign-up form; also used to finish a missing profile and to edit one.
class ProfileFormScreen extends StatefulWidget {
  /// New account: photo, email, password and profile details.
  const ProfileFormScreen.signup({super.key})
      : _mode = _Mode.signup,
        existing = null,
        uid = null,
        email = null;

  /// Signed in, but the profile was never saved.
  const ProfileFormScreen.complete({
    super.key,
    required String this.uid,
    required String this.email,
  })  : _mode = _Mode.complete,
        existing = null;

  /// Edit an existing profile. Church and email can't be changed here.
  ProfileFormScreen.edit({super.key, required AppUser this.existing})
      : _mode = _Mode.edit,
        uid = existing.uid,
        email = existing.email;

  final _Mode _mode;
  final AppUser? existing;
  final String? uid;
  final String? email;

  @override
  State<ProfileFormScreen> createState() => _ProfileFormScreenState();
}

class _ProfileFormScreenState extends State<ProfileFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _first = TextEditingController(text: widget.existing?.firstName);
  late final _last = TextEditingController(text: widget.existing?.lastName);
  late final _phone = TextEditingController(text: widget.existing?.phone);
  late final _email = TextEditingController(text: widget.email);
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _dobText = TextEditingController();
  late DateTime? _dob = widget.existing?.dateOfBirth;
  late String? _churchId = widget.existing?.churchId.isNotEmpty == true
      ? widget.existing!.churchId
      : null;

  /// The photo shown; [_newPhoto] is set only when the user picked one now.
  late Uint8List? _photo = widget.existing?.photo;
  Uint8List? _newPhoto;
  bool _photoMissing = false;
  bool _busy = false;

  bool get _isSignup => widget._mode == _Mode.signup;
  bool get _isEdit => widget._mode == _Mode.edit;

  @override
  void initState() {
    super.initState();
    if (_dob != null) _dobText.text = dateFormat.format(_dob!);
  }

  @override
  void dispose() {
    for (final c in [
      _first,
      _last,
      _phone,
      _email,
      _password,
      _confirm,
      _dobText,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Profile picture',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 16),
              AppTile(
                leading: const IconBadge(Icons.photo_camera),
                title: 'Take a photo',
                onTap: () => Navigator.pop(context, ImageSource.camera),
              ),
              const SizedBox(height: 8),
              AppTile(
                leading: const IconBadge(Icons.photo_library),
                title: 'Choose from gallery',
                onTap: () => Navigator.pop(context, ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null) return;
    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 320,
        maxHeight: 320,
        imageQuality: 72,
        preferredCameraDevice: CameraDevice.front,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 200 * 1024) {
        if (mounted) showSnack(context, 'That photo is too large. Try another.');
        return;
      }
      setState(() {
        _photo = bytes;
        _newPhoto = bytes;
        _photoMissing = false;
      });
    } catch (e) {
      if (mounted) showSnack(context, 'Could not get the photo: $e');
    }
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 18, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: now,
      initialEntryMode: DatePickerEntryMode.calendarOnly,
      helpText: 'Date of birth',
    );
    if (picked == null) return;
    setState(() {
      _dob = picked;
      _dobText.text = dateFormat.format(picked);
    });
  }

  /// The church can't be changed later, so confirm it once.
  Future<bool> _confirmChurch() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const IconBadge(Icons.church, size: 56),
        title: const Text('Confirm your church'),
        content: Text(
          'You chose ${churchName(_churchId!)}.\n\n'
          "This can't be changed later. Only an admin can change it.",
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Go back'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _save() async {
    final formOk = _formKey.currentState!.validate();
    final photoOk = _isEdit || _photo != null;
    setState(() => _photoMissing = !photoOk);
    if (!formOk || !photoOk) {
      if (!photoOk) showSnack(context, 'Add a profile picture to continue.');
      return;
    }
    if (!_isEdit && !await _confirmChurch()) return;
    if (!mounted) return;

    setState(() => _busy = true);
    try {
      if (_isEdit) {
        await Db.updateProfile(
          uid: widget.uid!,
          firstName: _first.text,
          lastName: _last.text,
          phone: _phone.text,
          dateOfBirth: _dob!,
          newPhoto: _newPhoto,
        );
        if (!mounted) return;
        showSnack(context, 'Profile saved');
        Navigator.of(context).pop();
        return;
      }

      final email = _email.text.trim().toLowerCase();
      var uid = widget.uid;
      if (_isSignup) {
        // Firebase allows only one account per email address; a reused
        // email fails here with 'email-already-in-use'.
        final cred = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(email: email, password: _password.text);
        uid = cred.user!.uid;
      }
      await Db.createProfile(
        uid: uid!,
        firstName: _first.text,
        lastName: _last.text,
        email: email,
        phone: _phone.text,
        dateOfBirth: _dob!,
        churchId: _churchId!,
        photo: _photo!,
      );
      if (!mounted) return;
      if (_isSignup) {
        // Back to the root, where AuthGate now shows the home screen.
        Navigator.of(context).popUntil((r) => r.isFirst);
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) showSnack(context, authErrorMessage(e));
    } catch (e) {
      if (mounted) showSnack(context, 'Could not save your profile: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final title = switch (widget._mode) {
      _Mode.signup => 'Create account',
      _Mode.complete => 'Complete your profile',
      _Mode.edit => 'Edit profile',
    };
    final age = _dob == null ? null : ageOn(_dob!, DateTime.now());

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (widget._mode == _Mode.complete)
            TextButton(
              onPressed: FirebaseAuth.instance.signOut,
              child: const Text('Sign out'),
            ),
        ],
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              // Profile picture
              Center(
                child: Pressable(
                  onTap: _busy ? null : _pickPhoto,
                  child: Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _photoMissing
                                ? scheme.error
                                : scheme.primary,
                            width: 2.5,
                          ),
                        ),
                        child: _photo == null
                            ? Container(
                                width: 112,
                                height: 112,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: scheme.primaryContainer,
                                ),
                                child: Icon(Icons.person,
                                    size: 56, color: scheme.primary),
                              )
                            : UserAvatar(
                                name: _first.text, photo: _photo, size: 112),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: scheme.primary,
                            shape: BoxShape.circle,
                            border: Border.all(color: scheme.surface, width: 3),
                          ),
                          child: const Icon(Icons.photo_camera,
                              size: 18, color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                _photo == null
                    ? 'Add a profile picture (required)'
                    : 'Tap to change photo',
                textAlign: TextAlign.center,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: _photoMissing ? scheme.error : scheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 24),

              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _first,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.givenName],
                      decoration:
                          const InputDecoration(labelText: 'First name'),
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? 'Enter your first name'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _last,
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      autofillHints: const [AutofillHints.familyName],
                      decoration:
                          const InputDecoration(labelText: 'Last name'),
                      validator: (v) => (v ?? '').trim().isEmpty
                          ? 'Enter your last name'
                          : null,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _phone,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.telephoneNumber],
                decoration: const InputDecoration(
                  labelText: 'Phone number',
                  hintText: 'e.g. 0917 123 4567',
                  prefixIcon: Icon(Icons.phone_outlined),
                ),
                validator: (v) {
                  final s = (v ?? '').trim();
                  if (s.isEmpty) return 'Enter your phone number';
                  if (!isValidPhone(s)) return 'Enter a valid phone number';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _email,
                enabled: _isSignup,
                keyboardType: TextInputType.emailAddress,
                autocorrect: false,
                autofillHints: const [AutofillHints.email],
                decoration: InputDecoration(
                  labelText: 'Email',
                  helperText: _isSignup
                      ? 'One account per email address'
                      : null,
                  suffixIcon:
                      _isSignup ? null : const Icon(Icons.lock_outline),
                ),
                validator: (v) {
                  final s = (v ?? '').trim();
                  if (s.isEmpty) return 'Enter your email';
                  if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(s)) {
                    return 'Enter a valid email';
                  }
                  return null;
                },
              ),
              if (_isSignup) ...[
                const SizedBox(height: 14),
                TextFormField(
                  controller: _password,
                  obscureText: true,
                  autofillHints: const [AutofillHints.newPassword],
                  decoration: const InputDecoration(
                    labelText: 'Password',
                    helperText: 'At least 6 characters',
                  ),
                  validator: (v) => (v ?? '').length < 6
                      ? 'Use at least 6 characters'
                      : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _confirm,
                  obscureText: true,
                  decoration:
                      const InputDecoration(labelText: 'Confirm password'),
                  validator: (v) =>
                      v != _password.text ? 'Passwords do not match' : null,
                ),
              ],
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 3,
                    child: TextFormField(
                      controller: _dobText,
                      readOnly: true,
                      onTap: _pickDob,
                      decoration: const InputDecoration(
                        labelText: 'Date of birth',
                        suffixIcon: Icon(Icons.calendar_today),
                      ),
                      validator: (_) =>
                          _dob == null ? 'Pick your date of birth' : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Age',
                        enabled: false,
                      ),
                      child: Text(age?.toString() ?? '—'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (_isEdit)
                InputDecorator(
                  decoration: const InputDecoration(
                    labelText: 'Church originated',
                    helperText: 'Set when you signed up. Ask an admin to '
                        'change it.',
                    suffixIcon: Icon(Icons.lock_outline),
                    enabled: false,
                  ),
                  child: Text(churchName(_churchId ?? '')),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: _churchId,
                  decoration: const InputDecoration(
                    labelText: 'Church originated',
                    helperText: "Choose carefully: this can't be changed "
                        'later.',
                  ),
                  items: [
                    for (final c in churches)
                      DropdownMenuItem(value: c.id, child: Text(c.name)),
                  ],
                  onChanged: (v) => setState(() => _churchId = v),
                  validator: (v) => v == null ? 'Choose your church' : null,
                ),
              const SizedBox(height: 28),
              FilledButton(
                onPressed: _busy ? null : _save,
                child: _busy
                    ? const SizedBox.square(
                        dimension: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white))
                    : Text(_isSignup ? 'Create account' : 'Save'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
