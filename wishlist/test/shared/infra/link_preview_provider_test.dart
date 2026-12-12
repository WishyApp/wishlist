import 'dart:convert';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/app_language.dart';
import 'package:wishlist/shared/infra/link_preview_provider.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';

void main() {
  group('linkPreviewDataProvider', () {
    Future<String?> sentLocale({
      required String? language,
      required Locale device,
    }) async {
      Map<String, dynamic>? body;
      final client = SupabaseClient(
        'http://localhost',
        'key',
        httpClient: MockClient((request) async {
          body = jsonDecode(request.body) as Map<String, dynamic>;
          return http.Response(
            '{}',
            200,
            headers: {
              'content-type': 'application/json',
            },
          );
        }),
      );
      addTearDown(client.dispose);
      final container = ProviderContainer(
        overrides: [
          supabaseClientProvider.overrideWithValue(client),
          initialAppLanguageProvider.overrideWithValue(language),
          deviceLocalesProvider.overrideWithValue([device]),
        ],
      );
      addTearDown(container.dispose);

      await container.read(linkPreviewDataProvider('https://a.b').future);

      return body?['locale'] as String?;
    }

    test('sends the language picked in the app with the phone country',
        () async {
      expect(
        await sentLocale(language: 'en', device: const Locale('fr', 'FR')),
        'en-FR',
      );
    });

    test('sends the phone locale when the phone language is chosen', () async {
      expect(
        await sentLocale(language: null, device: const Locale('fr', 'FR')),
        'fr-FR',
      );
    });

    test('keeps a loaded preview when the language changes', () async {
      var requests = 0;
      final client = SupabaseClient(
        'http://localhost',
        'key',
        httpClient: MockClient((request) async {
          requests++;
          return http.Response(
            '{}',
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.dispose);
      final container = ProviderContainer(
        overrides: [
          supabaseClientProvider.overrideWithValue(client),
          initialAppLanguageProvider.overrideWithValue('fr'),
          deviceLocalesProvider.overrideWithValue([const Locale('fr', 'FR')]),
        ],
      );
      addTearDown(container.dispose);
      final preview = linkPreviewDataProvider('https://a.b');
      final subscription = container.listen(preview, (_, __) {});
      addTearDown(subscription.close);
      await container.read(preview.future);

      await container.read(appLanguageProvider.notifier).set('en');
      await Future<void>.delayed(Duration.zero);

      expect(requests, 1);
      expect(container.read(preview).hasValue, isTrue);
      expect(container.read(preview).isLoading, isFalse);
    });
  });
}
