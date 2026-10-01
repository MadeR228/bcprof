import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/models.dart';

abstract interface class SessionStore {
  Future<Session?> read();

  Future<void> write(Session session);

  Future<void> clear();
}

class SecureSessionStore implements SessionStore {
  SecureSessionStore({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'bc_profession_session_v1';

  final FlutterSecureStorage _storage;

  @override
  Future<Session?> read() async {
    final encoded = await _storage.read(key: _key);
    if (encoded == null || encoded.isEmpty) return null;

    try {
      final value = jsonDecode(encoded);
      if (value is! Map<String, dynamic>) throw const FormatException();
      final token = value['token'];
      final user = value['user'];
      if (token is! String || token.isEmpty || user is! Map<String, dynamic>) {
        throw const FormatException();
      }
      final parsedUser = AppUser.fromJson(user);
      if (parsedUser.id.isEmpty ||
          parsedUser.login.isEmpty ||
          parsedUser.roles.isEmpty) {
        throw const FormatException();
      }
      return Session(token: token, user: parsedUser);
    } catch (_) {
      await clear();
      return null;
    }
  }

  @override
  Future<void> write(Session session) => _storage.write(
    key: _key,
    value: jsonEncode({
      'token': session.token,
      'user': _userToJson(session.user),
    }),
  );

  @override
  Future<void> clear() => _storage.delete(key: _key);
}

class MemorySessionStore implements SessionStore {
  Session? value;

  @override
  Future<Session?> read() async => value;

  @override
  Future<void> write(Session session) async {
    value = session;
  }

  @override
  Future<void> clear() async {
    value = null;
  }
}

Map<String, Object?> _userToJson(AppUser user) => {
  'id': user.id,
  'login': user.login,
  'email': user.email,
  'firstName': user.firstName,
  'lastName': user.lastName,
  'roles': user.roles,
  'phone': user.phone,
  'city': user.city,
  'address': user.address,
  'isHome': user.isHome,
  'homeMonthlyFeeMinor': user.homeMonthlyFeeMinor,
  'avatarUrl': user.avatarUrl,
  'workplaceId': user.workplaceId,
  'workplaceName': user.workplaceName,
  'routeId': user.routeId,
  'routeName': user.routeName,
  'employmentStartedOn': user.employmentStartedOn,
  'locale': user.locale,
  'theme': user.theme,
  'hourlyRateMinor': user.hourlyRateMinor,
  if (user.fixedMonthlySalaryMinor != null)
    'fixedMonthlySalaryMinor': user.fixedMonthlySalaryMinor,
  'active': user.active,
};
