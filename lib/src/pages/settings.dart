import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../api/api_repository.dart';
import '../app_controller.dart';
import '../localization/app_localizations.dart';
import '../models/models.dart';
import '../widgets/language_picker.dart';
import '../widgets/page_widgets.dart';
import '../widgets/theme/surface_theme.dart';
import '../widgets/theme/theme.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String? _requestedAvatarUrl;
  bool _enablingNotifications = false;

  AppController get controller => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadAvatar());
  }

  @override
  void didUpdateWidget(covariant SettingsPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (controller.currentUser?.avatarUrl != _requestedAvatarUrl) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _loadAvatar());
    }
  }

  Future<void> _loadAvatar({bool force = false}) async {
    final avatarUrl = controller.currentUser?.avatarUrl;
    _requestedAvatarUrl = avatarUrl;
    if (avatarUrl == null || avatarUrl.isEmpty) return;
    await controller.loadCurrentUserAvatar(force: force);
  }

  Future<void> _pickAvatar() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['jpg', 'jpeg', 'png', 'webp'],
      // ignore: deprecated_member_use
      withData: true,
    );
    if (!mounted || files.isEmpty) return;
    if (files.length != 1) {
      _showMessage(S.of(context).m422);
      return;
    }
    final file = files.single;
    final mimeType = switch (file.extension?.toLowerCase()) {
      'jpg' || 'jpeg' => 'image/jpeg',
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => null,
    };
    if (mimeType == null) {
      _showMessage(S.of(context).m423);
      return;
    }
    final bytes = await file.readAsBytes();
    if (!mounted) return;
    if (bytes.isEmpty || bytes.length > maxFileBytes) {
      _showMessage(S.of(context).m424);
      return;
    }
    final saved = await controller.uploadCurrentUserAvatar(bytes, mimeType);
    if (!mounted) return;
    if (!saved) {
      _showMessage(controller.error ?? S.of(context).m425);
      return;
    }
    _requestedAvatarUrl = controller.currentUser?.avatarUrl;
    final loaded = await controller.loadCurrentUserAvatar(force: true);
    if (!mounted) return;
    _showMessage(loaded ? S.of(context).m426 : S.of(context).m427);
  }

  Future<void> _deleteAvatar() async {
    final deleted = await controller.deleteCurrentUserAvatar();
    if (!mounted) return;
    if (!deleted) {
      _showMessage(controller.error ?? S.of(context).m428);
      return;
    }
    _requestedAvatarUrl = null;
    _showMessage(S.of(context).m429);
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final user = controller.currentUser!;
    final hasAvatar = user.avatarUrl?.isNotEmpty == true;
    return Theme(
      data: compactSurfaceTheme(Theme.of(context)),
      child: Builder(builder: (context) => _settings(context, user, hasAvatar)),
    );
  }

  Future<void> _chooseLanguage(BuildContext context) async {
    final language = await showLanguagePicker(
      context,
      selectedLanguage: controller.language,
    );
    if (language == null || !context.mounted) return;
    final saved = await controller.setLanguage(language);
    if (!saved && context.mounted) {
      _showMessage(controller.error ?? S.of(context).saveError);
    }
  }

  Future<void> _enableNotifications() async {
    if (_enablingNotifications) return;
    setState(() => _enablingNotifications = true);
    await controller.notifications.enableDeviceNotifications();
    if (!mounted) return;
    setState(() => _enablingNotifications = false);
  }

  /// With a photo the camera badge offers a new one or removing it.
  Future<void> _changeAvatar(bool hasAvatar) async {
    if (!hasAvatar) return _pickAvatar();
    final s = S.of(context);
    final choice = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                key: const ValueKey('avatar-upload-new'),
                leading: const Icon(Icons.photo_camera_outlined),
                title: Text(s.avatarUploadNew),
                onTap: () => Navigator.pop(sheetContext, 'upload'),
              ),
              ListTile(
                key: const ValueKey('avatar-delete'),
                leading: Icon(
                  Icons.delete_outline,
                  color: Theme.of(sheetContext).colorScheme.error,
                ),
                title: Text(
                  s.avatarDelete,
                  style: TextStyle(
                    color: Theme.of(sheetContext).colorScheme.error,
                  ),
                ),
                onTap: () => Navigator.pop(sheetContext, 'delete'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'upload') await _pickAvatar();
    if (choice == 'delete') await _deleteAvatar();
  }

  Widget _section(BuildContext context, String title) {
    final theme = Theme.of(context);
    // The page centres its children: a section title stays at the left edge.
    return Container(
      alignment: AlignmentDirectional.centerStart,
      padding: const EdgeInsets.only(top: 18, bottom: 10),
      child: Text(
        title.toUpperCase(),
        style: theme.textTheme.labelMedium?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
          fontWeight: FontWeight.w600,
          letterSpacing: .5,
        ),
      ),
    );
  }

  /// The tinted square behind a row's icon.
  Widget _rowIcon(BuildContext context, IconData icon, {Color? color}) {
    final theme = Theme.of(context);
    final tint =
        color ??
        (theme.brightness == Brightness.dark
            ? theme.colorScheme.primary
            : BcPalette.brandPurple);
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: 18, color: tint),
    );
  }

  Widget _settings(BuildContext context, AppUser user, bool hasAvatar) {
    final s = S.of(context);
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final disabled = controller.actionLoading || controller.avatarLoading;
    const soft = Color(0xFFDDD6FE);
    return PageLayout(
      title: s.settings,
      consistentStyle: true,
      children: [
        // The profile, in the brand colour with the monogram in the corner.
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: ColoredBox(
            color: const Color(0xFF4C1D95),
            child: Stack(
              children: [
                Positioned(
                  right: -14,
                  bottom: -44,
                  child: ExcludeSemantics(
                    child: Text(
                      'BC',
                      textScaler: TextScaler.noScaling,
                      style: TextStyle(
                        fontSize: 150,
                        height: 1,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -8,
                        color: Colors.white.withValues(alpha: .07),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 74,
                        height: 74,
                        child: Stack(
                          children: [
                            _ProfileAvatar(user: user, controller: controller),
                            Positioned(
                              right: -8,
                              bottom: -8,
                              child: IconButton(
                                key: const ValueKey('avatar-upload'),
                                tooltip: hasAvatar ? s.m434 : s.m435,
                                onPressed: disabled
                                    ? null
                                    : () => _changeAvatar(hasAvatar),
                                icon: Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFF4C1D95),
                                      width: 2,
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.photo_camera_outlined,
                                    size: 15,
                                    color: Color(0xFF4C1D95),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.displayName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleLarge?.copyWith(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              '@${user.login}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(color: soft, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        _section(context, s.settingsAppearance),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Two halves of one control.
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: colors.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      for (final mode in [ThemeMode.light, ThemeMode.dark]) ...[
                        if (mode == ThemeMode.dark) const SizedBox(width: 4),
                        Expanded(
                          child: Builder(
                            builder: (context) {
                              final selected = controller.themeMode == mode;
                              final fill = !selected
                                  ? Colors.transparent
                                  : dark
                                  ? const Color(0xFF4C1D95)
                                  : colors.surface;
                              final ink = !selected
                                  ? colors.onSurfaceVariant
                                  : dark
                                  ? Colors.white
                                  : const Color(0xFF4C1D95);
                              return Material(
                                key: ValueKey('settings-theme-${mode.name}'),
                                color: fill,
                                elevation: selected && !dark ? 1 : 0,
                                borderRadius: BorderRadius.circular(11),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: controller.preferencesSaving
                                      ? null
                                      : () async {
                                          final saved = await controller
                                              .setTheme(mode);
                                          if (!saved && context.mounted) {
                                            _showMessage(
                                              controller.error ?? s.saveError,
                                            );
                                          }
                                        },
                                  child: SizedBox(
                                    height: 48,
                                    child: Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          mode == ThemeMode.light
                                              ? Icons.light_mode_outlined
                                              : Icons.dark_mode_outlined,
                                          size: 18,
                                          color: ink,
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            mode == ThemeMode.light
                                                ? s.lightTheme
                                                : s.darkTheme,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: theme.textTheme.labelLarge
                                                ?.copyWith(
                                                  color: ink,
                                                  fontWeight: selected
                                                      ? FontWeight.w600
                                                      : FontWeight.w500,
                                                ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                InkWell(
                  key: const ValueKey('settings-language-picker'),
                  borderRadius: BorderRadius.circular(12),
                  onTap: controller.preferencesSaving
                      ? null
                      : () => _chooseLanguage(context),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 52),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          _rowIcon(context, Icons.language_outlined),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              s.language,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Sits at the right edge, next to the arrow.
                          ConstrainedBox(
                            key: const ValueKey('settings-language-value'),
                            constraints: const BoxConstraints(maxWidth: 150),
                            child: Text(
                              languageNames(s)[controller.language] ??
                                  controller.language,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 20,
                            color: colors.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        _section(context, s.notificationsTitle),
        ListenableBuilder(
          listenable: controller.notifications,
          builder: (context, _) {
            final notifications = controller.notifications;
            final enabled = notifications.deviceEnabled;
            return Card(
              key: const ValueKey('settings-notifications'),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        _rowIcon(context, Icons.notifications_none_rounded),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.settingsDeviceNotifications,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                enabled
                                    ? s.settingsNotificationsHint
                                    : s.settingsNotificationsOff,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Switch.adaptive(
                          key: const ValueKey('settings-notifications-enable'),
                          value: enabled,
                          onChanged: _enablingNotifications
                              ? null
                              : (value) => value
                                    ? _enableNotifications()
                                    : notifications
                                          .disableDeviceNotifications(),
                        ),
                      ],
                    ),
                    if (notifications.permissionDenied) ...[
                      const SizedBox(height: 10),
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: Text(
                          s.notificationsPermission,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.error,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        ),
        _section(context, s.settingsAccount),
        Card(
          child: InkWell(
            key: const ValueKey('settings-logout'),
            onTap: controller.logout,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 56),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    _rowIcon(
                      context,
                      Icons.logout_rounded,
                      color: colors.error,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        s.logoutAccount,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                          color: colors.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProfileAvatar extends StatelessWidget {
  const _ProfileAvatar({required this.user, required this.controller});

  final AppUser user;
  final AppController controller;

  @override
  Widget build(BuildContext context) {
    final initials = user.initials.isEmpty ? 'BC' : user.initials;
    final image = controller.avatarBytes;
    final fallback = Center(
      child: Text(
        initials,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          color: const Color(0xFF4C1D95),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
    return SizedBox(
      width: 68,
      height: 68,
      child: ClipOval(
        child: ColoredBox(
          color: const Color(0xFFDDD6FE),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (image == null)
                fallback
              else
                Image.memory(
                  image,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => fallback,
                ),
              if (controller.avatarLoading)
                ColoredBox(
                  color: Theme.of(
                    context,
                  ).colorScheme.surface.withValues(alpha: .72),
                  child: const Center(
                    child: SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
