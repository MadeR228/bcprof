import 'package:flutter/material.dart';

import '../../app_controller.dart';
import '../../localization/app_localizations.dart';
import '../../widgets/driver/driver_tracking.dart';
import '../../widgets/page_widgets.dart';

class AdminTrackingPage extends StatelessWidget {
  const AdminTrackingPage({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) => PageLayout(
    title: S.of(context).m358,
    subtitle: S.of(context).m359,
    children: [DriverTrackingMapCard(controller: controller)],
  );
}
