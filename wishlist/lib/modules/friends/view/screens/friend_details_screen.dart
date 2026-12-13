import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/completed_wishes/view/widgets/completed_wish_image.dart';
import 'package:wishlist/modules/friends/view/widgets/friend_details_app_bar.dart';
import 'package:wishlist/modules/friends/view/widgets/friend_pill.dart';
import 'package:wishlist/modules/wishs/view/screens/consult_wish_screen.dart';
import 'package:wishlist/shared/infra/clock_provider.dart';
import 'package:wishlist/shared/infra/completed_wishes_realtime_provider.dart';
import 'package:wishlist/shared/infra/friend_details_realtime_provider.dart';
import 'package:wishlist/shared/infra/friend_names_provider.dart';
import 'package:wishlist/shared/infra/friendship_status_provider.dart';
import 'package:wishlist/shared/infra/visible_birthdays_provider.dart';
import 'package:wishlist/shared/models/app_user.dart';
import 'package:wishlist/shared/models/completed_wish_with_details/completed_wish_with_details.dart';
import 'package:wishlist/shared/models/friend_details/friend_details.dart';
import 'package:wishlist/shared/models/friendship/friendship.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/page_layout_error/page_layout_error.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/app_refresh_indicator.dart';
import 'package:wishlist/shared/utils/app_user_utils.dart';
import 'package:wishlist/shared/utils/relative_date_utils.dart';
import 'package:wishlist/shared/utils/retry_providers_extension.dart';
import 'package:wishlist/shared/widgets/avatar/app_avatar.dart';
import 'package:wishlist/shared/widgets/dialogs/create_dialog.dart';
import 'package:wishlist/shared/widgets/wishlists_grid.dart';

class FriendDetailsScreen extends ConsumerWidget {
  const FriendDetailsScreen({super.key, required this.friendId});
  final String friendId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final friendDetails = ref.watch(friendDetailsRealtimeProvider(friendId));

    Future<void> refreshFriendDetails() async {
      ref
        ..invalidate(friendDetailsRealtimeProvider(friendId))
        // A changed name for friends shows too
        ..invalidate(visibleFriendNamesProvider);

      // Attendre que le nouveau stream soit initialisé
      await ref.read(friendDetailsRealtimeProvider(friendId).future);
    }

    final loadedDetails = friendDetails.value;

    // The back button stays available whatever the state of the data
    return Scaffold(
      appBar: FriendDetailsAppBar(friend: loadedDetails?.appUser),
      body: friendDetails.when(
        data: (friendDetails) => SafeArea(
          // The list scrolls under the home indicator, its SliverSafeArea
          // keeps the last item clear of it
          bottom: false,
          child: _FriendDetailsScreen(
            friendDetails: friendDetails,
            onRefresh: refreshFriendDetails,
          ),
        ),
        loading: () => const SafeArea(
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (error, stack) => SafeArea(
          child: PageLayoutError(
            error: error,
            onRetry: () =>
                ref.retryFailed([friendDetailsRealtimeProvider(friendId)]),
            isRetrying:
                ref.isRetryingAny([friendDetailsRealtimeProvider(friendId)]),
          ),
        ),
      ),
    );
  }
}

const double _horizontalPadding = 30;

class _FriendDetailsScreen extends StatelessWidget {
  const _FriendDetailsScreen({
    required this.friendDetails,
    required this.onRefresh,
  });
  final FriendDetails friendDetails;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    return AppRefreshIndicator(
      onRefresh: onRefresh,
      child: CustomScrollView(
        slivers: [
          SliverSafeArea(
            top: false,
            left: false,
            right: false,
            sliver: SliverMainAxisGroup(
              slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    _horizontalPadding,
                    16,
                    _horizontalPadding,
                    0,
                  ),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      // Stats
                      _FriendStatsSection(friendDetails: friendDetails),
                      const Gap(24),

                      // Mutual friends
                      _MutualFriendsTitleAndSection(
                        friendDetails: friendDetails,
                      ),
                      const Gap(24),
                    ]),
                  ),
                ),

                // Completed wishes: the carousel runs edge to edge, so it
                // sits outside the horizontal padding
                SliverToBoxAdapter(
                  child: _FriendCompletedWishesSection(
                    friendId: friendDetails.appUser.user.id,
                  ),
                ),

                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(
                    _horizontalPadding,
                    0,
                    _horizontalPadding,
                    16,
                  ),
                  sliver: SliverMainAxisGroup(
                    slivers: [
                      const SliverToBoxAdapter(child: _WishlistsTitle()),
                      const SliverGap(12),
                      _WishlistsSection(friendDetails: friendDetails),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Creates a wishlist shared with the friend: they are invited right away.
/// Only for an accepted friend, the only users one can invite.
///
/// A small wishlist still to create, right of the profile: the shape of a
/// wishlist card, with a dashed outline. Inside, as a completed wish without
/// image on the same screen: the shared wishlists icon in place of the gift,
/// and a "+" in place of the check (an icon alone looked like adding the
/// friend).
class _CreateSharedWishlistTile extends ConsumerWidget {
  const _CreateSharedWishlistTile({required this.friend});
  final AppUser friend;

  static const _size = 72.0;

  /// The proportions of a wishlist card: 36 for about 146 wide
  static const _radius = _size / 4;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(friendshipStatusProvider(friend.user.id));
    if (status.value != FriendshipStatus.accepted) {
      return const SizedBox.shrink();
    }

    void create() => showCreateDialog(context, ref, inviteFriend: friend);

    return Padding(
      padding: const EdgeInsets.only(left: 12),
      // No room for a label: it is only for screen readers. Its own node (not
      // merged with the friend's name and stats), and its own tap: the label
      // replaces the semantics of the InkWell, its tap included
      child: Semantics(
        container: true,
        button: true,
        label: context.l10n.createSharedWishlist,
        onTap: create,
        excludeSemantics: true,
        child: Material(
          color: AppColors.gainsboro,
          borderRadius: BorderRadius.circular(_radius),
          child: InkWell(
            onTap: create,
            borderRadius: BorderRadius.circular(_radius),
            child: CustomPaint(
              foregroundPainter: _DashedBorderPainter(
                color: AppColors.makara.withValues(alpha: 0.5),
                radius: _radius,
              ),
              child: SizedBox.square(
                dimension: _size,
                child: Stack(
                  children: [
                    Center(
                      child: Icon(
                        Icons.people_alt,
                        size: _size / 2,
                        color: AppColors.makara.withValues(alpha: 0.3),
                      ),
                    ),
                    // As the check of a completed wish
                    Positioned(
                      top: 6,
                      right: 6,
                      child: Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.add,
                          color: Colors.white,
                          size: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A dashed rounded outline, inside the bounds.
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color, required this.radius});

  final Color color;
  final double radius;

  static const _dash = 5.0;
  static const _gap = 4.0;
  static const _strokeWidth = 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = _strokeWidth;
    final rect = (Offset.zero & size).deflate(_strokeWidth / 2);
    final outline = Path()
      ..addRRect(RRect.fromRectAndRadius(rect, Radius.circular(radius)));

    for (final metric in outline.computeMetrics()) {
      for (var start = 0.0; start < metric.length; start += _dash + _gap) {
        canvas.drawPath(
          metric.extractPath(start, min(start + _dash, metric.length)),
          paint,
        );
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.radius != radius;
}

class _FriendStatsSection extends ConsumerWidget {
  const _FriendStatsSection({required this.friendDetails});
  final FriendDetails friendDetails;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final nbWishlists = l10n.numberOfWishlists(friendDetails.nbWishlists);
    final nbWishs = l10n.numberOfWishs(friendDetails.nbWishs);
    final personalStats = '$nbWishlists | $nbWishs';
    const avatarSize = 80.0;
    final pseudo = friendDetails.appUser.profile.pseudo;
    final name = ref.watchDisplayName(friendDetails.appUser.user.id, pseudo);

    return Row(
      children: [
        AppAvatar(
          avatarUrl: friendDetails.appUser.profile.avatarUrl,
          size: avatarSize,
        ),
        const Gap(16),
        // Bounded, so that a long name wraps instead of overflowing
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                name,
                style: AppTextStyles.titleSmall,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              // The name for friends is free text, not unique: the pseudo
              // under it tells who it is
              if (name != pseudo)
                Text(
                  '@$pseudo',
                  style: AppTextStyles.smaller.copyWith(
                    color: AppColors.makara,
                    height: 0,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              Text(
                personalStats,
                style: AppTextStyles.smaller.copyWith(
                  color: AppColors.makara,
                  height: 0,
                ),
              ),
              _FriendBirthdayLine(friendId: friendDetails.appUser.user.id),
            ],
          ),
        ),
        _CreateSharedWishlistTile(friend: friendDetails.appUser),
      ],
    );
  }
}

/// Cake icon + "12 mars", or "12 mars · dans 5 j" within 30 days, nothing
/// without a visible birthday. With a countdown, the month is abbreviated
/// ("12 déc. · dans 16 j"): the shared wishlist tile leaves little room.
class _FriendBirthdayLine extends ConsumerWidget {
  const _FriendBirthdayLine({required this.friendId});
  final String friendId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final birthday = ref.watch(friendBirthdayProvider(friendId));
    if (birthday == null) {
      return const SizedBox.shrink();
    }

    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    // Read at build time: a screen left open past midnight updates on its
    // next rebuild.
    final days = birthday.upcomingIn(ref.watch(clockProvider)());
    final text = days == null
        ? birthday.format(locale)
        : l10n.friendDetailsBirthdayLine(birthday.formatShort(locale), days);

    return Row(
      children: [
        const Icon(
          Icons.cake_rounded,
          size: 16,
          color: AppColors.makara,
        ),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.smaller.copyWith(
              color: AppColors.makara,
            ),
          ),
        ),
      ],
    );
  }
}

class _MutualFriendsTitleAndSection extends ConsumerStatefulWidget {
  const _MutualFriendsTitleAndSection({required this.friendDetails});
  final FriendDetails friendDetails;

  @override
  ConsumerState<_MutualFriendsTitleAndSection> createState() =>
      _MutualFriendsTitleAndSectionState();
}

class _MutualFriendsTitleAndSectionState
    extends ConsumerState<_MutualFriendsTitleAndSection> {
  static const int _maxVisibleFriends = 3;
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    // Friends of the current user too: sorted by the name shown
    final mutualFriends = sortAppUsersByName(
      widget.friendDetails.mutualFriends,
      nameOf: (user) => ref.watchDisplayName(user.user.id, user.profile.pseudo),
    );
    final hasMoreFriends = mutualFriends.length > _maxVisibleFriends;
    final nbFriendsNotVisible = mutualFriends.length - _maxVisibleFriends;

    final seeAllAnimationDurationMs = nbFriendsNotVisible * 100;

    const hideAllAnimationDurationMs = 300;

    final animationDurationMs =
        _isExpanded ? seeAllAnimationDurationMs : hideAllAnimationDurationMs;

    final heightFactor = _isExpanded
        ? 1.0
        : min(_maxVisibleFriends, mutualFriends.length) / mutualFriends.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Title row with "See all" / "Hide" button
        Row(
          children: [
            RichText(
              text: TextSpan(
                children: [
                  TextSpan(
                    text: ' ${l10n.friendDetailsMutualFriendsTitle}',
                    style: AppTextStyles.small.copyWith(
                      color: AppColors.makara,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (nbFriendsNotVisible > 0) ...[
                    const WidgetSpan(child: SizedBox(width: 2)),
                    TextSpan(
                      text: '(${mutualFriends.length})',
                      style: AppTextStyles.smaller.copyWith(
                        color: AppColors.makara,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (hasMoreFriends) ...[
              const Spacer(),
              TextButton(
                onPressed: () => setState(() => _isExpanded = !_isExpanded),
                child: Text(
                  _isExpanded ? l10n.hide : l10n.seeAll,
                  style: AppTextStyles.smaller.copyWith(
                    color: AppColors.makara,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
        const Gap(12),
        // Mutual friends list
        if (mutualFriends.isEmpty)
          Center(
            child: Text(
              l10n.friendDetailsNoMutualFriends,
              style: AppTextStyles.smaller.copyWith(
                color: AppColors.makara,
              ),
            ),
          )
        else
          ClipRect(
            child: AnimatedAlign(
              duration: Duration(milliseconds: animationDurationMs),
              curve: Curves.easeInOutCubic,
              alignment: Alignment.topCenter,
              heightFactor: heightFactor,
              child: Column(
                children: [
                  for (final friend in mutualFriends)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: FriendPill(appUser: friend),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _WishlistsTitle extends StatelessWidget {
  const _WishlistsTitle();

  @override
  Widget build(BuildContext context) {
    return Text(
      context.l10n.friendDetailsWishlistsTitle,
      style: AppTextStyles.small.copyWith(
        color: AppColors.makara,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}

class _WishlistsSection extends StatelessWidget {
  const _WishlistsSection({required this.friendDetails});
  final FriendDetails friendDetails;

  @override
  Widget build(BuildContext context) {
    if (friendDetails.publicWishlists.isEmpty) {
      return SliverToBoxAdapter(
        child: Center(
          child: Text(
            context.l10n.noWishlist,
            style: AppTextStyles.smaller.copyWith(
              color: AppColors.makara,
            ),
          ),
        ),
      );
    }

    return WishlistsGrid(
      wishlists: friendDetails.publicWishlists.toList(),
    );
  }
}

class _FriendCompletedWishesSection extends ConsumerWidget {
  const _FriendCompletedWishesSection({required this.friendId});

  final String friendId;

  /// The most recent ones only: "See all" opens the whole list
  static const int _maxVisibleWishes = 10;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final completedWishesAsync =
        ref.watch(completedWishesByUserRealtimeProvider(friendId));

    return completedWishesAsync.when(
      loading: () => const SizedBox.shrink(),
      error: (_, __) => const SizedBox.shrink(),
      data: (completedWishes) {
        if (completedWishes.isEmpty) {
          return const SizedBox.shrink();
        }

        // Already the most recent first (the query sorts them)
        final recentWishes = completedWishes.take(_maxVisibleWishes).toList();

        return Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: _horizontalPadding,
                ),
                child: Row(
                  children: [
                    // The title only gives way to "See all" on narrow screens
                    Expanded(
                      child: Text(
                        l10n.friendCompletedWishesTitle,
                        style: AppTextStyles.small.copyWith(
                          color: AppColors.makara,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          FriendCompletedWishesRoute(friendId).push(
                        context,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            l10n.seeAllCompletedWishes,
                            style: AppTextStyles.smaller.copyWith(
                              color: AppColors.makara,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Icon(
                            Icons.chevron_right,
                            color: AppColors.makara,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const Gap(8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(
                  horizontal: _horizontalPadding,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (index, item) in recentWishes.indexed) ...[
                      if (index > 0) const Gap(12),
                      _FriendCompletedWishCard(item: item, friendId: friendId),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _FriendCompletedWishCard extends StatelessWidget {
  const _FriendCompletedWishCard({required this.item, required this.friendId});

  final CompletedWishWithDetails item;
  final String friendId;

  static const double _width = 112;
  static const double _imageBorderRadius = 18;

  @override
  Widget build(BuildContext context) {
    final wish = item.wish;

    return SizedBox(
      width: _width,
      child: Stack(
        // The quantity overflows the image, as on the completed wishes screen
        clipBehavior: Clip.none,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CompletedWishImage(
                iconUrl: wish.iconUrl,
                quantity: item.quantity,
                size: _width,
                borderRadius: _imageBorderRadius,
                showCompletedBadge: true,
              ),
              const Gap(8),
              Text(
                wish.name,
                style: AppTextStyles.smaller.copyWith(
                  fontWeight: FontWeight.bold,
                  height: 1.25,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const Gap(2),
              Text(
                formatRelativeDate(
                  context.l10n,
                  item.completedAt,
                  now: DateTime.now(),
                  locale: Localizations.localeOf(context).toString(),
                ),
                style: AppTextStyles.tiny.copyWith(color: AppColors.makara),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
          // Above the image, which is opaque: the ripple shows on the whole
          // card
          Positioned.fill(
            child: Material(
              type: MaterialType.transparency,
              child: InkWell(
                onTap: () => ConsultWishRoute(
                  wish.wishlistId,
                  wish.id,
                  wishIds: [wish.id],
                  showActions: false,
                  quantityDisplay: WishQuantityDisplay.completed,
                  completedByUserId: friendId,
                ).push(context),
                borderRadius: BorderRadius.circular(_imageBorderRadius),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
