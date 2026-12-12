import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/gen/assets.gen.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/modules/auth/view/widgets/signup_step_layout.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/auth_service.dart';
import 'package:wishlist/shared/infra/non_null_extensions/go_true_client_non_null_getter_user_extension.dart';
import 'package:wishlist/shared/infra/supabase_client_provider.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/models/profile.dart';
import 'package:wishlist/shared/navigation/pseudo_creation_marker.dart';
import 'package:wishlist/shared/navigation/redirect_target.dart';
import 'package:wishlist/shared/navigation/routes.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/widgets/text_form_fields/validators/pseudo_validator.dart';

class PseudoScreen extends ConsumerStatefulWidget {
  const PseudoScreen({
    super.key,
    this.redirectTo,
  });

  final String? redirectTo;

  @override
  ConsumerState<PseudoScreen> createState() => _PseudoScreenState();
}

class _PseudoScreenState extends ConsumerState<PseudoScreen> {
  final _formKey = GlobalKey<FormState>();
  final _pseudoController = TextEditingController();
  bool _isLoading = false;
  bool _isSigningOut = false;

  /// Height of the step's area (safe area and keyboard removed, scaled by the
  /// text size) below which the sign-out link scrolls with the step instead
  /// of being anchored.
  static const _minHeightForAnchoredSignOut = 400.0;

  void onSuccess() {
    if (mounted) {
      setState(() {
        _isLoading = false;
      });

      // Normally the router redirect gets there first (creating the profile
      // refreshes the session, and consumes the marker): this is the fallback,
      // skipped when that redirect already left this route. The optional step
      // carries the deep link the user came from.
      if (ModalRoute.of(context)?.isCurrent ?? false) {
        pseudoCreationMarker.clear();
        context.go(
          locationWithRedirectTo(
            BirthdayStepRoute().location,
            sanitizeRedirectTarget(widget.redirectTo),
          ),
        );
      }
    }
  }

  void onError(AppException appException) {
    if (mounted) {
      setState(() {
        _isLoading = false;
      });
      showGenericError(context, error: appException);
    }
  }

  Future<void> onPressed() async {
    // The keyboard's OK can be pressed again while the profile is created: a
    // second creation would fail and skip the birthday step
    if (_isLoading) {
      return;
    }
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true;
      });

      // Read by the router redirect, which runs when the session is refreshed
      pseudoCreationMarker.mark();

      try {
        await ref.read(userServiceProvider).createUserProfile(
              Profile(
                id: ref.read(supabaseClientProvider).auth.currentUserNonNull.id,
                pseudo: _pseudoController.text,
              ),
            );

        onSuccess();
      } on AppException catch (appException) {
        pseudoCreationMarker.clear();
        onError(appException);
      }
    }
  }

  /// The way out of the step (a wrong Google account...): the same sign-out as
  /// the settings, Google included. The redirect then leads to the sign-in.
  Future<void> _onSignOut() async {
    setState(() => _isSigningOut = true);
    try {
      await ref.read(authServiceProvider).signOut(context);
      if (mounted) {
        AuthRoute().go(context);
      }
    } catch (error, stackTrace) {
      if (mounted) {
        setState(() => _isSigningOut = false);
        showGenericError(context, error: error, stackTrace: stackTrace);
      }
    }
  }

  @override
  void dispose() {
    _pseudoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final signOut = TextButton(
      onPressed: _isLoading || _isSigningOut ? null : _onSignOut,
      child: Text(
        l10n.pseudoStepSignOut,
        style: AppTextStyles.small.copyWith(color: AppColors.makara),
      ),
    );

    final field = Form(
      key: _formKey,
      child: TextFormField(
        controller: _pseudoController,
        // The only action of the step: the keyboard comes up right away
        autofocus: true,
        // iOS has no key to close the keyboard but OK, which submits
        onTapOutside: (_) => FocusScope.of(context).unfocus(),
        decoration: InputDecoration(
          labelText: l10n.pseudoField,
        ),
        textCapitalization: TextCapitalization.sentences,
        textInputAction: TextInputAction.done,
        onFieldSubmitted: (_) => onPressed(),
        validator: (value) => pseudoValidator(value, l10n),
      ),
    );

    // Same frame as the birthday step that follows, without the app title of
    // the sign-in screen
    return SignupStepLayout(
      illustration: Assets.svg.pseudo,
      title: l10n.pseudoStepTitle,
      explanation: l10n.pseudoStepExplanation,
      input: field,
      primaryAction: PrimaryButton(
        onPressed: onPressed,
        text: l10n.savePseudo,
        style: BaseButtonStyle.large,
        isLoading: _isLoading,
      ),
      // Anchored with the button when there is room. Short of room (small
      // phones with the keyboard open, landscape), above the header: it
      // scrolls with the step (reached by scrolling up) and, unlike under the
      // field, leaves the scrolling the keyboard does as it was, so the
      // illustration stays in sight
      secondaryAction: signOut,
      secondaryActionOnTopBelowHeight: _minHeightForAnchoredSignOut,
    );
  }
}
