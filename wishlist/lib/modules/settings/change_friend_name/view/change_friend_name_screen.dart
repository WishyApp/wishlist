import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/infra/app_exception.dart';
import 'package:wishlist/shared/infra/friend_names_provider.dart';
import 'package:wishlist/shared/infra/repositories/user/user_streams_providers.dart';
import 'package:wishlist/shared/infra/user_service.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/utils/app_snackbar.dart';
import 'package:wishlist/shared/widgets/error_page_with_back.dart';
import 'package:wishlist/shared/widgets/page_layout.dart';

/// Longest name for friends, as the pseudo (checked by the database too).
const friendNameMaxLength = 50;

/// The name the current user's accepted friends see instead of their pseudo.
/// Optional: without one, everyone sees the pseudo.
class ChangeFriendNameScreen extends ConsumerStatefulWidget {
  const ChangeFriendNameScreen({super.key});

  @override
  ConsumerState<ChangeFriendNameScreen> createState() =>
      _ChangeFriendNameScreenState();
}

class _ChangeFriendNameScreenState
    extends ConsumerState<ChangeFriendNameScreen> {
  @override
  void initState() {
    super.initState();
    // Once per failure: showing it from the error branch would stack a new
    // snackbar on every rebuild
    ref.listenManual(
      currentUserFriendNameProvider,
      (previous, next) {
        if (!mounted) {
          return;
        }
        if (next.hasError && !(previous?.hasError ?? false)) {
          showGenericError(context, error: next.error);
        }
      },
      fireImmediately: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final friendName = ref.watch(currentUserFriendNameProvider);

    return friendName.when(
      loading: () => Scaffold(
        body: PageLayout(
          title: l10n.changeFriendNameScreenTitle,
          child: const Center(
            child: CircularProgressIndicator(),
          ),
        ),
      ),
      error: (error, stackTrace) => ErrorPageWithBack.failure(
        error: error,
        onRetry: () => ref.refresh(currentUserFriendNameProvider.future),
        isRetrying: friendName.isLoading,
      ),
      data: (friendName) => Scaffold(
        body: PageLayout(
          title: l10n.changeFriendNameScreenTitle,
          child: _ChangeFriendNameForm(friendName: friendName),
        ),
      ),
    );
  }
}

class _ChangeFriendNameForm extends ConsumerStatefulWidget {
  const _ChangeFriendNameForm({required this.friendName});

  /// Null when the user did not set one yet.
  final String? friendName;

  @override
  ConsumerState<_ChangeFriendNameForm> createState() =>
      _ChangeFriendNameFormState();
}

class _ChangeFriendNameFormState extends ConsumerState<_ChangeFriendNameForm> {
  final _formKey = GlobalKey<FormState>();
  late final _controller = TextEditingController(text: widget.friendName);

  /// Read once: the provider reloads after a save or a removal, possibly while
  /// the page is leaving, and the Remove button must not change in it.
  late final bool _hadFriendName = widget.friendName != null;

  bool _isSaving = false;
  bool _isRemoving = false;

  bool get _isBusy => _isSaving || _isRemoving;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onSuccess(String message) {
    // The callers checked `mounted`
    // The container outlives this State: the edit profile line, and every
    // place that shows the user, get the new value
    final container = ProviderScope.containerOf(context);
    showAppSnackBar(
      context,
      message,
      type: SnackBarType.success,
    );
    context.pop();
    container
      ..invalidate(currentUserFriendNameProvider)
      ..invalidate(visibleFriendNamesProvider);
  }

  void _onError(AppException appException) {
    if (mounted) {
      setState(() {
        _isSaving = false;
        _isRemoving = false;
      });
      showGenericError(context, error: appException);
    }
  }

  Future<void> _onSave() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isSaving = true;
    });

    try {
      await ref
          .read(userServiceProvider)
          .saveCurrentUserFriendName(_controller.text);

      if (mounted) {
        _onSuccess(context.l10n.changeFriendNameSuccess);
      }
    } on AppException catch (appException) {
      _onError(appException);
    }
  }

  Future<void> _onRemove() async {
    setState(() {
      _isRemoving = true;
    });

    try {
      // A blank name removes it
      await ref.read(userServiceProvider).saveCurrentUserFriendName('');

      if (mounted) {
        _onSuccess(context.l10n.changeFriendNameRemoved);
      }
    } on AppException catch (appException) {
      _onError(appException);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final pseudo = ref.watch(watchCurrentUserProfileProvider).value?.pseudo;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Gap(16),
          Text(
            l10n.changeFriendNameExplanation,
            style: AppTextStyles.smaller,
          ),
          const Gap(16),
          TextFormField(
            controller: _controller,
            decoration: InputDecoration(
              label: Text(l10n.friendNameField),
              hintText: l10n.friendNameHint,
            ),
            maxLength: friendNameMaxLength,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            autofocus: !_hadFriendName,
            enabled: !_isBusy,
            onFieldSubmitted: (_) => _isBusy ? null : _onSave(),
            validator: (value) =>
                (value ?? '').trim().isEmpty ? l10n.friendNameRequired : null,
          ),
          if (pseudo != null) ...[
            const Gap(8),
            // What each side sees, updated while typing
            ValueListenableBuilder(
              valueListenable: _controller,
              builder: (context, value, child) {
                final typed = value.text.trim();
                return _Preview(
                  friendsSee: typed.isEmpty ? pseudo : typed,
                  othersSee: pseudo,
                );
              },
            ),
          ],
          const Gap(32),
          PrimaryButton(
            text: l10n.changeFriendNameConfirm,
            onPressed: _isBusy ? null : _onSave,
            isLoading: _isSaving,
            style: BaseButtonStyle.large,
          ),
          if (_hadFriendName) ...[
            const Gap(16),
            SecondaryButton(
              text: l10n.changeFriendNameRemove,
              onPressed: _isBusy ? null : _onRemove,
              isLoading: _isRemoving,
              style: BaseButtonStyle.large,
            ),
          ],
        ],
      ),
    );
  }
}

class _Preview extends StatelessWidget {
  const _Preview({required this.friendsSee, required this.othersSee});

  final String friendsSee;
  final String othersSee;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final style = AppTextStyles.smaller.copyWith(color: AppColors.makara);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(l10n.changeFriendNamePreviewFriends(friendsSee), style: style),
        Text(l10n.changeFriendNamePreviewOthers(othersSee), style: style),
      ],
    );
  }
}
