import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:taqm_mobile/core/widgets/tailor_widgets.dart';
import 'package:taqm_mobile/l10n/app_localizations.dart';
import 'package:taqm_mobile/providers/app_providers.dart';

class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();
  bool _isRegister = false;
  UserGender _registerGender = UserGender.male;

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final notifier = ref.read(authProvider.notifier);
    if (_isRegister) {
      await ref.read(preferencesProvider.notifier).setGender(_registerGender, syncRemote: false);
      await notifier.register(
        _emailCtrl.text.trim(),
        _passwordCtrl.text,
        _nameCtrl.text.trim(),
        gender: _registerGender,
      );
    } else {
      await notifier.login(_emailCtrl.text.trim(), _passwordCtrl.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = ref.watch(authProvider);
    final prefs = ref.watch(preferencesProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 20),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const TaqmBrandCrest(size: 56, useFullCrest: true),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            tooltip: l10n.themeLabel,
                            onPressed: () => ref
                                .read(preferencesProvider.notifier)
                                .toggleDarkMode(Theme.of(context).brightness),
                            icon: Icon(
                              Theme.of(context).brightness == Brightness.dark
                                  ? Icons.light_mode_outlined
                                  : Icons.dark_mode_outlined,
                            ),
                          ),
                          const SizedBox(width: 4),
                          OutlinedButton.icon(
                            onPressed: () {
                              final next = prefs.locale.languageCode == 'ar'
                                  ? const Locale('en')
                                  : const Locale('ar');
                              ref.read(preferencesProvider.notifier).setLocale(next);
                            },
                            icon: const Icon(Icons.translate_rounded, size: 18),
                            label: Text(prefs.locale.languageCode == 'ar' ? 'English' : 'العربية'),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(l10n.signInTitle, style: Theme.of(context).textTheme.displayLarge),
                  const SizedBox(height: 6),
                  Text(
                    l10n.signInSubtitle,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 20),
                  PaperPatternCard(
                    showStitchBorder: true,
                    padding: const EdgeInsets.all(20),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SegmentedButton<bool>(
                            segments: [
                              ButtonSegment(value: false, label: Text(l10n.login)),
                              ButtonSegment(value: true, label: Text(l10n.register)),
                            ],
                            selected: {_isRegister},
                            onSelectionChanged: (v) => setState(() => _isRegister = v.first),
                          ),
                          const SizedBox(height: 16),
                          if (_isRegister) ...[
                            TextFormField(
                              controller: _nameCtrl,
                              decoration: InputDecoration(
                                labelText: l10n.displayName,
                                prefixIcon: const Icon(Icons.person_outline_rounded),
                              ),
                              validator: (v) => (v == null || v.trim().length < 2) ? l10n.displayName : null,
                            ),
                            const SizedBox(height: 12),
                            Text(l10n.genderLabel, style: Theme.of(context).textTheme.labelMedium),
                            const SizedBox(height: 6),
                            SegmentedButton<UserGender>(
                              segments: [
                                ButtonSegment(
                                  value: UserGender.male,
                                  icon: const Icon(Icons.male_rounded, size: 17),
                                  label: Text(l10n.genderMale),
                                ),
                                ButtonSegment(
                                  value: UserGender.female,
                                  icon: const Icon(Icons.female_rounded, size: 17),
                                  label: Text(l10n.genderFemale),
                                ),
                              ],
                              selected: {_registerGender},
                              onSelectionChanged: (s) => setState(() => _registerGender = s.first),
                            ),
                            const SizedBox(height: 12),
                          ],
                          TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: l10n.email,
                              prefixIcon: const Icon(Icons.mail_outline_rounded),
                            ),
                            validator: (v) => (v == null || !v.contains('@')) ? l10n.email : null,
                          ),
                          const SizedBox(height: 12),
                          TextFormField(
                            controller: _passwordCtrl,
                            obscureText: true,
                            decoration: InputDecoration(
                              labelText: l10n.password,
                              prefixIcon: const Icon(Icons.lock_outline_rounded),
                            ),
                            validator: (v) => (v == null || v.length < 8) ? l10n.password : null,
                          ),
                          if (auth.error != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              auth.error!,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.error),
                            ),
                          ],
                          const SizedBox(height: 18),
                          FilledButton(
                            onPressed: auth.isBusy ? null : _submit,
                            child: auth.isBusy
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Text(_isRegister ? l10n.register : l10n.login),
                          ),
                          const StitchDivider(height: 26, showCenterPin: true),
                          OutlinedButton.icon(
                            onPressed: auth.isBusy
                                ? null
                                : () => ref.read(authProvider.notifier).signInWithGoogle(),
                            icon: const Icon(Icons.g_mobiledata_rounded, size: 26),
                            label: Text(l10n.continueWithGoogle),
                          ),
                          const SizedBox(height: 10),
                          TextButton(
                            onPressed: auth.isBusy
                                ? null
                                : () => ref.read(authProvider.notifier).enterOfflineGuest(),
                            child: Text(l10n.continueOffline),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
