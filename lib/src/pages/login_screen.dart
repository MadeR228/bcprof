import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../localization/app_localizations.dart';
import '../widgets/bc_logo.dart';
import '../widgets/language_picker.dart';
import '../widgets/theme/theme.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({
    super.key,
    required this.controller,
    required this.demoMode,
  });

  final AppController controller;
  final bool demoMode;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _login = TextEditingController(
    text: widget.demoMode ? 'admin' : '',
  );
  late final _password = TextEditingController(
    text: widget.demoMode ? 'Admin123!' : '',
  );
  bool _hidePassword = true;

  @override
  void dispose() {
    _login.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;
    await widget.controller.login(_login.text, _password.text);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final desktop = constraints.maxWidth >= 900;
          final form = _LoginForm(
            showBrand: !desktop,
            formKey: _formKey,
            login: _login,
            password: _password,
            hidePassword: _hidePassword,
            demoMode: widget.demoMode,
            controller: widget.controller,
            onTogglePassword: () =>
                setState(() => _hidePassword = !_hidePassword),
            onSubmit: _submit,
          );

          if (!desktop) {
            final theme = Theme.of(context);
            final dark = theme.brightness == Brightness.dark;
            // The same soft brand glow as the desktop panel, kept subtle so
            // the form stays the focus on small screens.
            return Stack(
              children: [
                Positioned(
                  right: -120,
                  top: -140,
                  child: IgnorePointer(
                    child: _Glow(
                      size: 320,
                      color: (dark ? Colors.white : theme.colorScheme.primary)
                          .withValues(alpha: dark ? .05 : .04),
                    ),
                  ),
                ),
                SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - 48,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: form,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          }

          return Row(
            children: [
              const Expanded(flex: 11, child: _BrandPanel()),
              Expanded(
                flex: 9,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 64,
                    vertical: 48,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 440),
                      child: form,
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final foreground = dark ? Colors.white : colors.onSurface;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: dark ? BcPalette.brandPurple : colors.surfaceContainerLow,
        gradient: dark
            ? null
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [colors.surfaceContainerLow, colors.primaryContainer],
              ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -100,
            top: -120,
            child: _Glow(
              size: 340,
              color: (dark ? Colors.white : colors.primary).withValues(
                alpha: dark ? .08 : .04,
              ),
            ),
          ),
          Positioned(
            left: -140,
            bottom: -140,
            child: _Glow(
              size: 420,
              color: (dark ? Colors.black : const Color(0xFFE2B98C)).withValues(
                alpha: dark ? .08 : .10,
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(64),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(12),
                      child: BcLogo(size: 52),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    S.of(context).m470,
                    style: Theme.of(context).textTheme.displaySmall?.copyWith(
                      color: foreground,
                      fontSize: 48,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    S.of(context).m471,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: dark
                          ? Colors.white.withValues(alpha: .82)
                          : colors.onSurfaceVariant,
                      height: 1.55,
                    ),
                  ),
                  const SizedBox(height: 48),
                  _BrandBenefit(
                    icon: Icons.schedule_rounded,
                    text: S.of(context).m472,
                  ),
                  const SizedBox(height: 16),
                  _BrandBenefit(
                    icon: Icons.directions_bus_rounded,
                    text: S.of(context).m473,
                  ),
                  const Spacer(),
                  Text(
                    'BC Profession · Czech Republic',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: dark
                          ? Colors.white.withValues(alpha: .66)
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Logo plate styled like the app's cards and the desktop brand plate.
class _MobileBrand extends StatelessWidget {
  const _MobileBrand();

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return DecoratedBox(
      key: const ValueKey('login-mobile-brand'),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: const Padding(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: BcLogo(size: 40),
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

class _BrandBenefit extends StatelessWidget {
  const _BrandBenefit({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final accent = dark ? Colors.white : theme.colorScheme.primary;
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: dark ? .14 : .08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: accent),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: dark ? Colors.white : theme.colorScheme.onSurface,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _LoginForm extends StatelessWidget {
  const _LoginForm({
    required this.showBrand,
    required this.formKey,
    required this.login,
    required this.password,
    required this.hidePassword,
    required this.demoMode,
    required this.controller,
    required this.onTogglePassword,
    required this.onSubmit,
  });

  /// Mobile layouts have no brand panel, so the form carries the logo.
  final bool showBrand;
  final GlobalKey<FormState> formKey;
  final TextEditingController login;
  final TextEditingController password;
  final bool hidePassword;
  final bool demoMode;
  final AppController controller;
  final VoidCallback onTogglePassword;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = S.of(context);

    return AutofillGroup(
      child: Form(
        key: formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (showBrand) ...[
              const Align(alignment: Alignment.center, child: _MobileBrand()),
              const SizedBox(height: 32),
            ] else
              const SizedBox(height: 48),
            Text(
              l10n.welcome,
              style: theme.textTheme.headlineMedium,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              S.of(context).m474,
              style: theme.textTheme.bodyLarge?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),
            TextFormField(
              key: const ValueKey('login-username'),
              controller: login,
              autofillHints: const [AutofillHints.username],
              keyboardType: TextInputType.text,
              textInputAction: TextInputAction.next,
              autocorrect: false,
              decoration: InputDecoration(
                labelText: l10n.login,
                hintText: S.of(context).m475,
                prefixIcon: Icon(Icons.person_outline_rounded),
              ),
              validator: (value) {
                final text = value?.trim() ?? '';
                if (text.isEmpty) return S.of(context).m476;
                if (!RegExp(
                  r'^[a-zA-Z0-9][a-zA-Z0-9._-]{1,62}[a-zA-Z0-9]$',
                ).hasMatch(text)) {
                  return S.of(context).m121;
                }
                return null;
              },
            ),
            const SizedBox(height: 18),
            TextFormField(
              key: const ValueKey('login-password'),
              controller: password,
              obscureText: hidePassword,
              autofillHints: const [AutofillHints.password],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => onSubmit(),
              decoration: InputDecoration(
                labelText: l10n.password,
                prefixIcon: const Icon(Icons.lock_outline_rounded),
                suffixIcon: IconButton(
                  tooltip: hidePassword
                      ? S.of(context).m128
                      : S.of(context).m129,
                  onPressed: onTogglePassword,
                  icon: Icon(
                    hidePassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                  ),
                ),
              ),
              validator: (value) =>
                  (value?.isEmpty ?? true) ? S.of(context).m477 : null,
            ),
            if (controller.error != null) ...[
              const SizedBox(height: 16),
              Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.errorContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.error_outline_rounded,
                        color: theme.colorScheme.onErrorContainer,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          controller.error!,
                          style: TextStyle(
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 24),
            FilledButton(
              key: const ValueKey('login-submit'),
              onPressed: controller.loading ? null : onSubmit,
              child: controller.loading
                  ? const SizedBox.square(
                      dimension: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: Colors.white,
                      ),
                    )
                  : Text(l10n.signIn),
            ),
            const SizedBox(height: 20),
            Text(
              l10n.noPublicRegistration,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.45,
              ),
            ),
            if (demoMode) ...[
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  S.of(context).m478,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Flexible(
                  child: TextButton.icon(
                    key: const ValueKey('login-language-picker'),
                    icon: const Icon(Icons.language_outlined, size: 20),
                    label: Text(
                      languageNames(l10n)[controller.language] ??
                          controller.language,
                    ),
                    onPressed:
                        controller.preferencesSaving || controller.loading
                        ? null
                        : () async {
                            final language = await showLanguagePicker(
                              context,
                              selectedLanguage: controller.language,
                            );
                            if (language == null || !context.mounted) return;
                            final saved = await controller.setLanguage(
                              language,
                            );
                            if (!saved && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    controller.error ?? l10n.saveError,
                                  ),
                                ),
                              );
                            }
                          },
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  tooltip: controller.themeMode == ThemeMode.dark
                      ? S.of(context).m479
                      : S.of(context).m480,
                  onPressed: () => controller.setTheme(
                    controller.themeMode == ThemeMode.dark
                        ? ThemeMode.light
                        : ThemeMode.dark,
                  ),
                  icon: Icon(
                    controller.themeMode == ThemeMode.dark
                        ? Icons.light_mode_outlined
                        : Icons.dark_mode_outlined,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
