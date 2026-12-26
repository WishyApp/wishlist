import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:wishlist/shared/infra/app_language.dart';
import 'package:wishlist/shared/infra/link_preview_client.dart';
import 'package:wishlist/shared/infra/link_preview_provider.dart';
import 'package:wishlist/shared/infra/native_link_preview.dart';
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

      final preview = linkPreviewDataProvider('https://a.b');
      container.listen(preview, (_, __) {});
      await container.read(preview.future);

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

  group('linkPreviewDataProvider with the phone preview', () {
    final nativeImage = File('native.jpg');

    /// Every preview sent, in order, until [count] have arrived.
    Future<List<LinkPreviewData>> previews({
      required int count,
      required Map<String, dynamic> server,
      required NativeLinkPreviewFetcher native,
    }) async {
      final client = SupabaseClient(
        'http://localhost',
        'key',
        httpClient: MockClient(
          (request) async => http.Response(
            jsonEncode(server),
            200,
            headers: {'content-type': 'application/json'},
          ),
        ),
      );
      addTearDown(client.dispose);
      final container = ProviderContainer(
        overrides: [
          supabaseClientProvider.overrideWithValue(client),
          initialAppLanguageProvider.overrideWithValue('fr'),
          deviceLocalesProvider.overrideWithValue([const Locale('fr', 'FR')]),
          nativeLinkPreviewProvider.overrideWithValue(native),
        ],
      );
      addTearDown(container.dispose);
      final sent = <LinkPreviewData>[];
      final done = Completer<void>();
      container.listen(linkPreviewDataProvider('https://a.b'), (_, next) {
        if (next.hasValue) {
          sent.add(next.requireValue);
          if (sent.length == count) {
            done.complete();
          }
        }
      });
      await done.future.timeout(const Duration(seconds: 5));
      return sent;
    }

    test('sends the server title and price before the phone answers', () async {
      final sent = await previews(
        count: 1,
        server: {'title': 'Serveur', 'price': 10, 'currency': 'EUR'},
        native: (_) => Completer<LinkPreviewData>().future,
      );
      expect(sent.single.title, 'Serveur');
      expect(sent.single.price, 10);
      expect(sent.single.currency, 'EUR');
      expect(sent.single.image, isNull);
      expect(sent.single.isImagePending, isTrue);
    });

    test('fills the image and title the server did not find', () async {
      String? asked;
      final sent = await previews(
        count: 2,
        server: {'title': null, 'imageUrl': null},
        native: (url) async {
          asked = url;
          return LinkPreviewData(image: nativeImage, title: 'Téléphone');
        },
      );
      final result = sent.last;
      expect(result.isImagePending, isFalse);
      expect(asked, 'https://a.b');
      expect(result.image, nativeImage);
      expect(result.title, 'Téléphone');
    });

    test('keeps the server title and price', () async {
      final sent = await previews(
        count: 2,
        server: {'title': 'Serveur', 'price': 10, 'currency': 'EUR'},
        native: (_) async =>
            LinkPreviewData(image: nativeImage, title: 'Téléphone'),
      );
      final result = sent.last;
      expect(result.isImagePending, isFalse);
      expect(result.image, nativeImage);
      expect(result.title, 'Serveur');
      expect(result.price, 10);
      expect(result.currency, 'EUR');
    });

    test('keeps the server preview when the phone preview fails', () async {
      final sent = await previews(
        count: 2,
        server: {'title': 'Serveur'},
        native: (_) async => throw Exception('boom'),
      );
      final result = sent.last;
      expect(result.isImagePending, isFalse);
      expect(result.title, 'Serveur');
      expect(result.image, isNull);
    });
  });
}
