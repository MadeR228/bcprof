import '../localization/app_localizations.dart';
import 'notification_models.dart';

String notificationMessage(S s, AppNotification item) {
  if (item.kind == 'transport_delay') {
    return [
      if (item.payload['delayMinutes'] is num)
        s.driverDelayMinutes(item.payload['delayMinutes']),
      if (item.message?.isNotEmpty ?? false) item.message!,
    ].join(' · ');
  }
  return item.message ?? '';
}

String notificationTitle(S s, String kind) => switch (kind) {
  'transport_delay' => s.driverDelayNotification,
  'driver_handover_requested' => s.driverHandoverRequested,
  'driver_handover_accepted' => s.driverHandoverAccepted,
  'driver_handover_rejected' => s.driverHandoverRejected,
  'admin_announcement' => s.announcementNotificationTitle,
  'sick_leave_pending' => s.notificationSickPending,
  'sick_leave_approved' => s.notificationSickApproved,
  'sick_leave_rejected' => s.notificationSickRejected,
  'advance_pending' => s.notificationAdvancePending,
  'advance_approved' => s.notificationAdvanceApproved,
  'advance_rejected' => s.notificationAdvanceRejected,
  'extra_pending' => s.notificationExtraPending,
  'extra_approved' => s.notificationExtraApproved,
  'extra_rejected' => s.notificationExtraRejected,
  'extra_cancelled' => s.notificationExtraCancelled,
  'schedule_changed' => s.notificationSchedule,
  'overtime_changed' => s.notificationOvertime,
  'overtime_request_pending' => s.notificationOvertimePending,
  'overtime_request_approved' => s.notificationOvertimeApproved,
  'overtime_request_rejected' => s.notificationOvertimeRejected,
  'overtime_cancelled' => s.notificationOvertimeCancelled,
  'transport_changed' => s.notificationTransport,
  'trip_cancelled' => s.notificationTripCancelled,
  'trip_started' => s.notificationTripStarted,
  'trip_completed' => s.notificationTripCompleted,
  'stop_changed' => s.notificationStop,
  'account_changed' => s.notificationAccount,
  'account_created' => s.notificationAccountCreated,
  'account_deleted' => s.notificationAccountDeleted,
  'password_changed' => s.notificationPassword,
  'pay_changed' => s.notificationPay,
  'payment_date_set' => s.notificationPaymentDateSet,
  'payment_date_removed' => s.notificationPaymentDateRemoved,
  'agency_pay_changed' => s.notificationAgencyPay,
  'salary_deducted' => s.notificationSalaryDeducted,
  'salary_deduction_cancelled' => s.notificationSalaryDeductionCancelled,
  'salary_added' => s.notificationSalaryAdded,
  'salary_addition_cancelled' => s.notificationSalaryAdditionCancelled,
  'role_changed' => s.notificationRole,
  'workplace_changed' => s.notificationWorkplace,
  'workday_changed' => s.notificationWorkday,
  _ => s.notificationUpdate,
};
