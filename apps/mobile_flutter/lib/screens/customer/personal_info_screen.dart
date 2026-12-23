import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:gifts_and_more/widgets/curved_header.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';
import 'package:gifts_and_more/widgets/smart_image.dart';

class PersonalInfoScreen extends StatefulWidget {
  const PersonalInfoScreen({super.key});

  @override
  State<PersonalInfoScreen> createState() => _PersonalInfoScreenState();
}

class _PersonalInfoScreenState extends State<PersonalInfoScreen> {
  final _fullNameCtrl = TextEditingController(text: 'Shilley User');
  final _usernameCtrl = TextEditingController(text: 'shilley_24');
  final _emailCtrl = TextEditingController(text: 'user@example.com');
  final _mobileCtrl = TextEditingController(text: '+234 800 000 0000');
  final _genderCtrl = TextEditingController(text: 'Female');
  final _maritalCtrl = TextEditingController(text: 'Single');
  final _dobCtrl = TextEditingController(text: '1995-05-15');
  final _cityCtrl = TextEditingController(text: 'Lagos');
  final _countryCtrl = TextEditingController(text: 'Nigeria');
  bool _saving = false;

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _usernameCtrl.dispose();
    _emailCtrl.dispose();
    _mobileCtrl.dispose();
    _genderCtrl.dispose();
    _maritalCtrl.dispose();
    _dobCtrl.dispose();
    _cityCtrl.dispose();
    _countryCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() => _saving = false);
    await showFeedbackDialog(
      context,
      title: 'Success',
      message: 'Profile updated successfully',
      type: FeedbackType.success,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: Column(
        children: [
          CurvedHeader(
            radius: 20,
            padding: const EdgeInsets.fromLTRB(8, 10, 20, 20),
            child: Column(
              children: [
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => context.go('/profile'),
                    ),
                    const Text(
                      'My Personal Info',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 22,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    ClipOval(
                      child: const SmartImage(
                        url: 'https://api.dicebear.com/7.x/avataaars/png?seed=shilley',
                        width: 96,
                        height: 96,
                      ),
                    ),
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: scheme.surface,
                      child: IconButton(
                        icon: Icon(Icons.camera_alt,
                            size: 18, color: scheme.primary),
                        onPressed: () {},
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24)),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Basic Information',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 16),
                        TextField(
                          controller: _fullNameCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Full Name'),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _usernameCtrl,
                          decoration:
                              const InputDecoration(labelText: 'Username'),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _emailCtrl,
                          enabled: false,
                          decoration: const InputDecoration(
                              labelText: 'Email (Read-only)'),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _mobileCtrl,
                          keyboardType: TextInputType.phone,
                          decoration:
                              const InputDecoration(labelText: 'Mobile Number'),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _genderCtrl,
                                decoration:
                                    const InputDecoration(labelText: 'Gender'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _maritalCtrl,
                                decoration: const InputDecoration(
                                    labelText: 'Marital Status'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Location & Dates',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _dobCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Date of Birth',
                            hintText: 'YYYY-MM-DD',
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _cityCtrl,
                                decoration:
                                    const InputDecoration(labelText: 'City'),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: TextField(
                                controller: _countryCtrl,
                                decoration:
                                    const InputDecoration(labelText: 'Country'),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: _saving ? null : _save,
                          child: _saving
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Text('Save Changes'),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
