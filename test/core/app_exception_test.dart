import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' show ClientException;
import 'package:qgo/core/errors/app_exception.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  group('network failures show the offline message', () {
    test('web: http ClientException "Failed to fetch"', () {
      expect(
        friendlyError(
          ClientException('Failed to fetch', Uri.parse('http://x')),
        ),
        kOfflineMessage,
      );
    });

    test('auth wraps fetch failures in AuthRetryableFetchException', () {
      expect(
        friendlyError(
          AuthRetryableFetchException(message: 'ClientException: Failed'),
        ),
        kOfflineMessage,
      );
    });

    test('mobile: SocketException', () {
      expect(friendlyError(const SocketException('no route')), kOfflineMessage);
    });
  });

  test('known auth codes get specific copy', () {
    expect(
      friendlyError(
        const AuthException('Invalid login', code: 'invalid_credentials'),
      ),
      contains('don’t match'),
    );
  });

  test('unknown auth errors never leak raw server text', () {
    final msg = friendlyError(
      const AuthException('pq: internal stack trace', code: 'weird'),
    );
    expect(msg, isNot(contains('pq:')));
  });

  test('SQL function codes are mapped', () {
    expect(
      friendlyError(const PostgrestException(message: 'invalid_invite')),
      contains('isn’t valid'),
    );
  });

  test('unknown errors get a generic message', () {
    expect(friendlyError(StateError('boom')), isNot(contains('boom')));
  });
}
