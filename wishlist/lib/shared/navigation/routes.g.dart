// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
      $homeRoute,
      $pseudoRoute,
      $authRoute,
    ];

RouteBase get $homeRoute => GoRouteData.$route(
      path: '/',
      hasOverriddenOnExit: false,
      factory: $HomeRoute._fromState,
      routes: [
        GoRouteData.$route(
          path: 'birthday',
          hasOverriddenOnExit: false,
          factory: $BirthdayStepRoute._fromState,
        ),
        GoRouteData.$route(
          path: 'profile',
          hasOverriddenOnExit: false,
          factory: $EditProfileRoute._fromState,
          routes: [
            GoRouteData.$route(
              path: 'change-pseudo',
              hasOverriddenOnExit: false,
              factory: $ChangePseudoRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'change-friend-name',
              hasOverriddenOnExit: false,
              factory: $ChangeFriendNameRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'change-birthday',
              hasOverriddenOnExit: false,
              factory: $ChangeBirthdayRoute._fromState,
            ),
          ],
        ),
        GoRouteData.$route(
          path: 'settings',
          hasOverriddenOnExit: false,
          factory: $SettingsRoute._fromState,
          routes: [
            GoRouteData.$route(
              path: 'change-password',
              hasOverriddenOnExit: false,
              factory: $ChangePasswordRoute._fromState,
            ),
          ],
        ),
        GoRouteData.$route(
          path: 'completed-wishes',
          hasOverriddenOnExit: false,
          factory: $CompletedWishesRoute._fromState,
        ),
        GoRouteData.$route(
          path: 'year-recap/:year',
          hasOverriddenOnExit: false,
          factory: $YearRecapRoute._fromState,
        ),
        GoRouteData.$route(
          path: 'wishlist/:wishlistId',
          hasOverriddenOnExit: false,
          factory: $WishlistRoute._fromState,
          routes: [
            GoRouteData.$route(
              path: 'create-wish',
              hasOverriddenOnExit: false,
              factory: $CreateWishRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'settings',
              hasOverriddenOnExit: false,
              factory: $WishlistSettingsRoute._fromState,
            ),
            GoRouteData.$route(
              path: 'wish/:wishId',
              hasOverriddenOnExit: false,
              factory: $ConsultWishRoute._fromState,
              routes: [
                GoRouteData.$route(
                  path: 'edit',
                  hasOverriddenOnExit: false,
                  factory: $EditWishRoute._fromState,
                ),
              ],
            ),
          ],
        ),
        GoRouteData.$route(
          path: 'friend/:friendId',
          hasOverriddenOnExit: false,
          factory: $FriendDetailsRoute._fromState,
          routes: [
            GoRouteData.$route(
              path: 'completed-wishes',
              hasOverriddenOnExit: false,
              factory: $FriendCompletedWishesRoute._fromState,
            ),
          ],
        ),
        GoRouteData.$route(
          path: 'add-wish',
          hasOverriddenOnExit: false,
          factory: $AddWishRoute._fromState,
        ),
      ],
    );

mixin $HomeRoute on GoRouteData {
  static HomeRoute _fromState(GoRouterState state) => HomeRoute();

  @override
  String get location => GoRouteData.$location(
        '/',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $BirthdayStepRoute on GoRouteData {
  static BirthdayStepRoute _fromState(GoRouterState state) =>
      BirthdayStepRoute();

  @override
  String get location => GoRouteData.$location(
        '/birthday',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $EditProfileRoute on GoRouteData {
  static EditProfileRoute _fromState(GoRouterState state) => EditProfileRoute();

  @override
  String get location => GoRouteData.$location(
        '/profile',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ChangePseudoRoute on GoRouteData {
  static ChangePseudoRoute _fromState(GoRouterState state) =>
      ChangePseudoRoute();

  @override
  String get location => GoRouteData.$location(
        '/profile/change-pseudo',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ChangeFriendNameRoute on GoRouteData {
  static ChangeFriendNameRoute _fromState(GoRouterState state) =>
      ChangeFriendNameRoute();

  @override
  String get location => GoRouteData.$location(
        '/profile/change-friend-name',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ChangeBirthdayRoute on GoRouteData {
  static ChangeBirthdayRoute _fromState(GoRouterState state) =>
      ChangeBirthdayRoute();

  @override
  String get location => GoRouteData.$location(
        '/profile/change-birthday',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $SettingsRoute on GoRouteData {
  static SettingsRoute _fromState(GoRouterState state) => SettingsRoute();

  @override
  String get location => GoRouteData.$location(
        '/settings',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ChangePasswordRoute on GoRouteData {
  static ChangePasswordRoute _fromState(GoRouterState state) =>
      ChangePasswordRoute();

  @override
  String get location => GoRouteData.$location(
        '/settings/change-password',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $CompletedWishesRoute on GoRouteData {
  static CompletedWishesRoute _fromState(GoRouterState state) =>
      CompletedWishesRoute();

  @override
  String get location => GoRouteData.$location(
        '/completed-wishes',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $YearRecapRoute on GoRouteData {
  static YearRecapRoute _fromState(GoRouterState state) => YearRecapRoute(
        year: int.parse(state.pathParameters['year']!),
      );

  YearRecapRoute get _self => this as YearRecapRoute;

  @override
  String get location => GoRouteData.$location(
        '/year-recap/${Uri.encodeComponent(_self.year.toString())}',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $WishlistRoute on GoRouteData {
  static WishlistRoute _fromState(GoRouterState state) => WishlistRoute(
        wishlistId: int.parse(state.pathParameters['wishlistId']!),
        receivedOn: state.uri.queryParameters['received-on'],
      );

  WishlistRoute get _self => this as WishlistRoute;

  @override
  String get location => GoRouteData.$location(
        '/wishlist/${Uri.encodeComponent(_self.wishlistId.toString())}',
        queryParams: {
          if (_self.receivedOn != null) 'received-on': _self.receivedOn,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $CreateWishRoute on GoRouteData {
  static CreateWishRoute _fromState(GoRouterState state) => CreateWishRoute(
        wishlistId: int.parse(state.pathParameters['wishlistId']!),
        name: state.uri.queryParameters['name'],
        link: state.uri.queryParameters['link'],
        description: state.uri.queryParameters['description'],
        price: state.uri.queryParameters['price'],
        currency: state.uri.queryParameters['currency'],
        isCopy: _$convertMapValue(
                'is-copy', state.uri.queryParameters, _$boolConverter) ??
            false,
        $extra: state.extra as String?,
      );

  CreateWishRoute get _self => this as CreateWishRoute;

  @override
  String get location => GoRouteData.$location(
        '/wishlist/${Uri.encodeComponent(_self.wishlistId.toString())}/create-wish',
        queryParams: {
          if (_self.name != null) 'name': _self.name,
          if (_self.link != null) 'link': _self.link,
          if (_self.description != null) 'description': _self.description,
          if (_self.price != null) 'price': _self.price,
          if (_self.currency != null) 'currency': _self.currency,
          if (_self.isCopy != false) 'is-copy': _self.isCopy.toString(),
        },
      );

  @override
  void go(BuildContext context) => context.go(location, extra: _self.$extra);

  @override
  Future<T?> push<T>(BuildContext context) =>
      context.push<T>(location, extra: _self.$extra);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location, extra: _self.$extra);

  @override
  void replace(BuildContext context) =>
      context.replace(location, extra: _self.$extra);
}

mixin $WishlistSettingsRoute on GoRouteData {
  static WishlistSettingsRoute _fromState(GoRouterState state) =>
      WishlistSettingsRoute(
        wishlistId: int.parse(state.pathParameters['wishlistId']!),
      );

  WishlistSettingsRoute get _self => this as WishlistSettingsRoute;

  @override
  String get location => GoRouteData.$location(
        '/wishlist/${Uri.encodeComponent(_self.wishlistId.toString())}/settings',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ConsultWishRoute on GoRouteData {
  static ConsultWishRoute _fromState(GoRouterState state) => ConsultWishRoute(
        int.parse(state.pathParameters['wishlistId']!),
        int.parse(state.pathParameters['wishId']!),
        wishIds: state.uri.queryParametersAll['wish-ids']
                ?.map(int.parse)
                .cast<int>()
                .toList() ??
            const [],
        showActions: _$convertMapValue(
                'show-actions', state.uri.queryParameters, _$boolConverter) ??
            true,
        quantityDisplay: _$convertMapValue(
                'quantity-display',
                state.uri.queryParameters,
                _$WishQuantityDisplayEnumMap._$fromName) ??
            WishQuantityDisplay.total,
        completedByUserId: state.uri.queryParameters['completed-by-user-id'],
        receivedOn: state.uri.queryParameters['received-on'],
      );

  ConsultWishRoute get _self => this as ConsultWishRoute;

  @override
  String get location => GoRouteData.$location(
        '/wishlist/${Uri.encodeComponent(_self.wishlistId.toString())}/wish/${Uri.encodeComponent(_self.wishId.toString())}',
        queryParams: {
          'wish-ids': _self.wishIds.map((e) => e.toString()).toList(),
          if (_self.showActions != true)
            'show-actions': _self.showActions.toString(),
          if (_self.quantityDisplay != WishQuantityDisplay.total)
            'quantity-display':
                _$WishQuantityDisplayEnumMap[_self.quantityDisplay],
          if (_self.completedByUserId != null)
            'completed-by-user-id': _self.completedByUserId,
          if (_self.receivedOn != null) 'received-on': _self.receivedOn,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

const _$WishQuantityDisplayEnumMap = {
  WishQuantityDisplay.total: 'total',
  WishQuantityDisplay.pending: 'pending',
  WishQuantityDisplay.booked: 'booked',
  WishQuantityDisplay.myBooked: 'my-booked',
  WishQuantityDisplay.completed: 'completed',
};

mixin $EditWishRoute on GoRouteData {
  static EditWishRoute _fromState(GoRouterState state) => EditWishRoute(
        wishlistId: int.parse(state.pathParameters['wishlistId']!),
        wishId: int.parse(state.pathParameters['wishId']!),
      );

  EditWishRoute get _self => this as EditWishRoute;

  @override
  String get location => GoRouteData.$location(
        '/wishlist/${Uri.encodeComponent(_self.wishlistId.toString())}/wish/${Uri.encodeComponent(_self.wishId.toString())}/edit',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $FriendDetailsRoute on GoRouteData {
  static FriendDetailsRoute _fromState(GoRouterState state) =>
      FriendDetailsRoute(
        state.pathParameters['friendId']!,
      );

  FriendDetailsRoute get _self => this as FriendDetailsRoute;

  @override
  String get location => GoRouteData.$location(
        '/friend/${Uri.encodeComponent(_self.friendId)}',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $FriendCompletedWishesRoute on GoRouteData {
  static FriendCompletedWishesRoute _fromState(GoRouterState state) =>
      FriendCompletedWishesRoute(
        state.pathParameters['friendId']!,
      );

  FriendCompletedWishesRoute get _self => this as FriendCompletedWishesRoute;

  @override
  String get location => GoRouteData.$location(
        '/friend/${Uri.encodeComponent(_self.friendId)}/completed-wishes',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $AddWishRoute on GoRouteData {
  static AddWishRoute _fromState(GoRouterState state) => AddWishRoute(
        name: state.uri.queryParameters['name'],
        link: state.uri.queryParameters['link'],
        description: state.uri.queryParameters['description'],
        price: state.uri.queryParameters['price'],
        currency: state.uri.queryParameters['currency'],
      );

  AddWishRoute get _self => this as AddWishRoute;

  @override
  String get location => GoRouteData.$location(
        '/add-wish',
        queryParams: {
          if (_self.name != null) 'name': _self.name,
          if (_self.link != null) 'link': _self.link,
          if (_self.description != null) 'description': _self.description,
          if (_self.price != null) 'price': _self.price,
          if (_self.currency != null) 'currency': _self.currency,
        },
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

T? _$convertMapValue<T>(
  String key,
  Map<String, String> map,
  T? Function(String) converter,
) {
  final value = map[key];
  return value == null ? null : converter(value);
}

bool _$boolConverter(String value) {
  switch (value) {
    case 'true':
      return true;
    case 'false':
      return false;
    default:
      throw UnsupportedError('Cannot convert "$value" into a bool.');
  }
}

extension<T extends Enum> on Map<T, String> {
  T? _$fromName(String? value) =>
      entries.where((element) => element.value == value).firstOrNull?.key;
}

RouteBase get $pseudoRoute => GoRouteData.$route(
      path: '/pseudo',
      hasOverriddenOnExit: false,
      factory: $PseudoRoute._fromState,
    );

mixin $PseudoRoute on GoRouteData {
  static PseudoRoute _fromState(GoRouterState state) => PseudoRoute();

  @override
  String get location => GoRouteData.$location(
        '/pseudo',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $authRoute => GoRouteData.$route(
      path: '/auth',
      hasOverriddenOnExit: false,
      factory: $AuthRoute._fromState,
      routes: [
        GoRouteData.$route(
          path: 'forgot-password',
          hasOverriddenOnExit: false,
          factory: $ForgotPasswordRoute._fromState,
        ),
        GoRouteData.$route(
          path: 'reset-password',
          hasOverriddenOnExit: false,
          factory: $ResetPasswordRoute._fromState,
        ),
      ],
    );

mixin $AuthRoute on GoRouteData {
  static AuthRoute _fromState(GoRouterState state) => AuthRoute();

  @override
  String get location => GoRouteData.$location(
        '/auth',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ForgotPasswordRoute on GoRouteData {
  static ForgotPasswordRoute _fromState(GoRouterState state) =>
      ForgotPasswordRoute();

  @override
  String get location => GoRouteData.$location(
        '/auth/forgot-password',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

mixin $ResetPasswordRoute on GoRouteData {
  static ResetPasswordRoute _fromState(GoRouterState state) =>
      ResetPasswordRoute();

  @override
  String get location => GoRouteData.$location(
        '/auth/reset-password',
      );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}
