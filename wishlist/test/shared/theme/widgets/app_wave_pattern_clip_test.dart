import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:wishlist/modules/friends/view/widgets/base_avatar_pill.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_app_bar.dart';
import 'package:wishlist/modules/wishlists/view/widgets/wishlist_settings_app_bar.dart';
import 'package:wishlist/modules/wishs/view/widgets/wish_form_app_bar.dart';
import 'package:wishlist/shared/theme/widgets/app_wave_pattern.dart';
import 'package:wishlist/shared/theme/widgets/enhanced_wave_painter.dart';
import 'package:wishlist/shared/widgets/wishlist_card.dart';

import '../../../fixtures/fake_data.dart';
import '../../../fixtures/fake_providers.dart';
import '../../../pump_app.dart';

/// Régression : sous Impeller, un clip rectangulaire (Clip.hardEdge) imbriqué
/// dans le ClipRRect de la forme laissait passer une colonne d'un pixel du
/// motif au bord droit des cartes, pendant l'étirement Android en overscroll.
/// Le motif ne doit être découpé que par un seul clip, celui de la forme.
void main() {
  final wavePaint = find.byWidgetPredicate(
    (widget) => widget is CustomPaint && widget.painter is EnhancedWavePainter,
  );

  /// Les clips actifs entre le motif et le render object de [root] inclus.
  ///
  /// Seuls les render objects qui découpent toujours sont comptés : un Stack
  /// ou un Flex ne découpe que si ses enfants débordent.
  List<RenderObject> clipsAroundWave(WidgetTester tester, Finder root) {
    final top = tester.renderObject(root);
    final clips = <RenderObject>[];
    RenderObject? node = tester.renderObject(wavePaint);
    while (node != null) {
      if (_clips(node)) {
        clips.add(node);
      }
      if (identical(node, top)) {
        return clips;
      }
      node = node.parent;
    }
    fail('$root is not an ancestor of the wave pattern');
  }

  group('AppWavePattern', () {
    Future<void> pump(
      WidgetTester tester, {
      BorderRadius? borderRadius,
      VoidCallback? onTap,
    }) {
      return tester.pumpWidget(
        MaterialApp(
          home: Center(
            child: AppWavePattern(
              backgroundColor: Colors.blue,
              height: 100,
              width: 200,
              borderRadius: borderRadius,
              rotationType: WaveRotationType.deterministic,
              deterministicId: 1,
              onTap: onTap,
              child: const Text('hi'),
            ),
          ),
        ),
      );
    }

    for (final (label, onTap) in [
      ('without onTap', null),
      ('with onTap', () {}),
    ]) {
      testWidgets('$label, a radius gives a single rounded clip', (
        tester,
      ) async {
        final radius = BorderRadius.circular(16);
        await pump(tester, borderRadius: radius, onTap: onTap);

        final clips = clipsAroundWave(tester, find.byType(AppWavePattern));
        expect(clips, hasLength(1));
        expect(clips.single, isA<RenderClipRRect>());
        expect((clips.single as RenderClipRRect).borderRadius, radius);
      });

      testWidgets('$label, no radius gives a single rectangular clip', (
        tester,
      ) async {
        await pump(tester, onTap: onTap);

        final clips = clipsAroundWave(tester, find.byType(AppWavePattern));
        expect(clips, hasLength(1));
        expect(clips.single, isA<RenderClipRect>());
      });
    }
  });

  group('AppWavePattern call sites clip the pattern once', () {
    const appBarRadius = BorderRadius.vertical(bottom: Radius.circular(32));

    void expectSingleRoundedClip(
      WidgetTester tester,
      Finder root,
      BorderRadius radius,
    ) {
      final clips = clipsAroundWave(tester, root);
      expect(clips, hasLength(1));
      expect(clips.single, isA<RenderClipRRect>());
      expect((clips.single as RenderClipRRect).borderRadius, radius);
    }

    testWidgets('WishlistAppBar', (tester) async {
      await tester.pumpApp(
        Scaffold(
          appBar: WishlistAppBar(
            title: 'Noël',
            wishlistTheme: ThemeData(),
            isMyWishlist: true,
            canShareWishlist: true,
            shareParams: () => ShareParams(text: 'Noël'),
            onShareError: (_) {},
            onSettings: () {},
          ),
        ),
      );
      expectSingleRoundedClip(
        tester,
        find.byType(WishlistAppBar),
        appBarRadius,
      );
    });

    testWidgets('WishlistSettingsAppBar', (tester) async {
      await tester.pumpApp(
        const Scaffold(
          appBar: WishlistSettingsAppBar(
            wishlistName: 'Noël',
            backgroundColor: Colors.blue,
          ),
        ),
      );
      expectSingleRoundedClip(
        tester,
        find.byType(WishlistSettingsAppBar),
        appBarRadius,
      );
    });

    testWidgets('WishFormAppBar', (tester) async {
      await tester.pumpApp(
        Scaffold(
          appBar: WishFormAppBar(
            title: 'Vélo',
            backgroundColor: Colors.blue,
            isFavourite: false,
            onFavouriteTap: ({required isLiked}) async => !isLiked,
          ),
        ),
      );
      expectSingleRoundedClip(
        tester,
        find.byType(WishFormAppBar),
        appBarRadius,
      );
    });

    testWidgets('WishlistCard', (tester) async {
      await tester.pumpApp(
        Center(
          child: SizedBox.square(
            dimension: 180,
            child: WishlistCard(wishlist: fakeWishlist1, color: Colors.blue),
          ),
        ),
        overrides: [supabaseClientOverride(userId: fakeCurrentUserId)],
      );
      expectSingleRoundedClip(
        tester,
        find.byType(WishlistCard),
        BorderRadius.circular(36),
      );
    });

    testWidgets('BaseAvatarPill', (tester) async {
      await tester.pumpApp(
        Center(
          child: BaseAvatarPill(
            backgroundColor: Colors.blue,
            avatarBorderColor: Colors.white,
            onTap: () {},
            child: const Text('Léa'),
          ),
        ),
        overrides: [supabaseClientOverride()],
      );
      expectSingleRoundedClip(
        tester,
        find.byType(BaseAvatarPill),
        const BorderRadius.all(Radius.circular(50)),
      );
    });
  });
}

/// Un render object qui découpe toujours ses enfants.
bool _clips(RenderObject node) => switch (node) {
      RenderClipRect(:final clipBehavior) ||
      RenderClipRRect(:final clipBehavior) ||
      RenderClipOval(:final clipBehavior) ||
      RenderClipPath(:final clipBehavior) ||
      RenderPhysicalModel(:final clipBehavior) ||
      RenderPhysicalShape(:final clipBehavior) =>
        clipBehavior != Clip.none,
      _ => false,
    };
