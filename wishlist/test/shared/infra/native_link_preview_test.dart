import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/infra/link_preview_client.dart';
import 'package:wishlist/shared/infra/native_link_preview.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('cleanNativeTitle', () {
    for (final entry in <String, String>{
      'LEGO Star Wars Le Faucon Millenium : Amazon.fr: Jeux et Jouets':
          'LEGO Star Wars Le Faucon Millenium',
      'Amazon.fr : Casque Sony WH-1000XM5': 'Casque Sony WH-1000XM5',
      'Bouilloire Smeg | Amazon.co.uk': 'Bouilloire Smeg',
      '  Switch 2  ': 'Switch 2',
      'Kit cuisine : poêle et casserole': 'Kit cuisine : poêle et casserole',
    }.entries) {
      test('keeps "${entry.value}" from "${entry.key}"', () {
        expect(cleanNativeTitle(entry.key), entry.value);
      });
    }

    for (final raw in [
      null,
      '',
      '  ',
      'ab',
      'amazon.fr',
      'Amazon.fr',
      'product-12345',
    ]) {
      test('drops "$raw"', () {
        expect(cleanNativeTitle(raw), isNull);
      });
    }
  });

  group('nativeLinkPreviewFromResult', () {
    test('is empty without a result', () {
      final preview = nativeLinkPreviewFromResult(null);
      expect(preview.title, isNull);
      expect(preview.image, isNull);
    });

    test('reads the title and an existing image file', () {
      final dir = Directory.systemTemp.createTempSync('native_preview');
      addTearDown(() => dir.deleteSync(recursive: true));
      final file = File('${dir.path}/image.jpg')..writeAsBytesSync([1, 2, 3]);

      final preview = nativeLinkPreviewFromResult({
        'title': 'Casque audio',
        'imagePath': file.path,
      });

      expect(preview.title, 'Casque audio');
      expect(preview.image?.path, file.path);
      expect(preview.price, isNull);
    });

    test('ignores an image file that no longer exists', () {
      final preview = nativeLinkPreviewFromResult({
        'imagePath': '${Directory.systemTemp.path}/missing_native_preview.jpg',
      });
      expect(preview.image, isNull);
    });
  });

  group('fetchNativeLinkPreview', () {
    const channel = MethodChannel('com.raphtang.wishy/link_metadata');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('asks the platform for the url and reads its answer', () async {
      MethodCall? call;
      messenger.setMockMethodCallHandler(channel, (c) async {
        call = c;
        return {'title': 'Casque audio'};
      });

      final preview = await fetchNativeLinkPreview('https://amzn.eu/d/abc');

      expect(call?.method, 'fetch');
      expect(call?.arguments, {'url': 'https://amzn.eu/d/abc'});
      expect(preview.title, 'Casque audio');
    });

    test('is empty when the platform finds nothing', () async {
      messenger.setMockMethodCallHandler(channel, (_) async => null);
      final preview = await fetchNativeLinkPreview('https://a.b');
      expect(preview.title, isNull);
      expect(preview.image, isNull);
    });

    test('is empty when the platform fails', () async {
      messenger.setMockMethodCallHandler(
        channel,
        (_) async => throw PlatformException(code: 'boom'),
      );
      final preview = await fetchNativeLinkPreview('https://a.b');
      expect(preview.title, isNull);
    });

    test('is empty without the native channel', () async {
      final preview = await fetchNativeLinkPreview('https://a.b');
      expect(preview.title, isNull);
    });
  });

  group('mergeNativeLinkPreview', () {
    final serverImage = File('server.jpg');
    final nativeImage = File('native.jpg');

    test('keeps what the server found', () {
      final merged = mergeNativeLinkPreview(
        LinkPreviewData(
          image: serverImage,
          title: 'Serveur',
          price: 10,
          currency: 'EUR',
        ),
        LinkPreviewData(image: nativeImage, title: 'Téléphone'),
      );
      expect(merged.image, serverImage);
      expect(merged.title, 'Serveur');
      expect(merged.price, 10);
      expect(merged.currency, 'EUR');
    });

    test('fills what the server missed', () {
      final merged = mergeNativeLinkPreview(
        const LinkPreviewData(price: 10, currency: 'EUR'),
        LinkPreviewData(image: nativeImage, title: 'Téléphone'),
      );
      expect(merged.image, nativeImage);
      expect(merged.title, 'Téléphone');
      expect(merged.price, 10);
      expect(merged.currency, 'EUR');
    });
  });
}
