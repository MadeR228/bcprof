import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../api/api_repository.dart';
import '../app_controller.dart';
import '../localization/app_localizations.dart';
import '../models/models.dart';
import '../widgets/language_picker.dart';
import '../widgets/page_widgets.dart';
import '../widgets/theme/surface_theme.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String? _requestedAvatarUrl;
  bool _enablingNotifications = false;
  bool _notificationsEnabled = false;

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
    final notifications = controller.notifications;
    final userId = notifications.userId;
    setState(() => _enablingNotifications = true);
    final allowed = await notifications.enableDeviceNotifications();
    if (!mounted) return;
    setState(() {
      _enablingNotifications = false;
      if (notifications.userId == userId) {
        _notificationsEnabled = allowed;
      }
    });
  }

  Widget _settings(BuildContext context, AppUser user, bool hasAvatar) {
    final s = S.of(context);
    final disabled = controller.actionLoading || controller.avatarLoading;
    return PageLayout(
      title: s.settings,
      subtitle: s.settingsSubtitle,
      consistentStyle: true,
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    _ProfileAvatar(user: user, controller: controller),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            user.displayName,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          Text(
                            '@${user.login}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      key: const ValueKey('avatar-upload'),
                      tooltip: hasAvatar ? s.m434 : s.m435,
                      onPressed: disabled ? null : _pickAvatar,
                      icon: const Icon(Icons.photo_camera_outlined, size: 20),
                    ),
                    if (hasAvatar)
                      IconButton(
                        key: const ValueKey('avatar-delete'),
                        tooltip: s.m59,
                        onPressed: disabled ? null : _deleteAvatar,
                        icon: const Icon(Icons.delete_outline, size: 20),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.appTheme, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final mode in [ThemeMode.light, ThemeMode.dark]) ...[
                      if (mode == ThemeMode.dark) const SizedBox(width: 8),
                      Expanded(
                        child: ChoiceChip(
                          key: ValueKey('settings-theme-${mode.name}'),
                          showCheckmark: false,
                          avatar: Icon(
                            mode == ThemeMode.light
                                ? Icons.light_mode_outlined
                                : Icons.dark_mode_outlined,
                            size: 18,
                          ),
                          label: Text(
                            mode == ThemeMode.light
                                ? s.lightTheme
                                : s.darkTheme,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          selected: controller.themeMode == mode,
                          onSelected: controller.preferencesSaving
                              ? null
                              : (_) async {
                                  final saved = await controller.setTheme(mode);
                                  if (!saved && context.mounted) {
                                    _showMessage(
                                      controller.error ?? s.saveError,
                                    );
                                  }
                                },
                        ),
                      ),
                    ],
                  ],
                ),
                const Divider(height: 24),
                ListTile(
                  key: const ValueKey('settings-language-picker'),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.language_outlined),
                  title: Text(s.language),
                  subtitle: Text(
                    languageNames(s)[controller.language] ??
                        controller.language,
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: controller.preferencesSaving
                      ? null
                      : () => _chooseLanguage(context),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        ListenableBuilder(
          listenable: controller.notifications,
          builder: (context, _) => Card(
            key: const ValueKey('settings-notifications'),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    s.notificationsTitle,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const ValueKey('settings-notifications-enable'),
                    icon: Icon(
                      _notificationsEnabled
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_none,
                    ),
                    label: Text(
                      _notificationsEnabled
                          ? s.notificationsEnabled
                          : s.notificationsEnable,
                      textAlign: TextAlign.center,
                    ),
                    onPressed: _enablingNotifications
                        ? null
                        : _enableNotifications,
                  ),
                  if (controller.notifications.permissionDenied) ...[
                    const SizedBox(height: 8),
                    Text(
                      s.notificationsPermission,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: controller.logout,
            icon: const Icon(Icons.logout_rounded, size: 20),
            label: Text(s.logoutAccount),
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
      child: Text(initials, style: Theme.of(context).textTheme.titleMedium),
    );
    return SizedBox(
      width: 56,
      height: 56,
      child: ClipOval(
        child: ColoredBox(
          color: Theme.of(context).colorScheme.secondaryContainer,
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
