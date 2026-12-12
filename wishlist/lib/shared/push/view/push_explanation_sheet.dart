import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/l10n/l10n.dart';
import 'package:wishlist/shared/push/push_permission.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/theme/widgets/buttons.dart';
import 'package:wishlist/shared/widgets/app_bottom_sheet.dart';

/// Completes with true when the user taps "Activer", false or null otherwise.
Future<bool?> showPushExplanationSheet(
  BuildContext context, {
  required PushAskReason reason,
  String? pseudo,
}) async {
  bool? choice;
  await showAppBottomSheet(
    context,
    expandToFillHeight: false,
    body: PushExplanationSheet(
      reason: reason,
      pseudo: pseudo,
      onChoice: ({required activate}) => choice = activate,
    ),
  );
  return choice;
}

class PushExplanationSheet extends StatelessWidget {
  const PushExplanationSheet({
    super.key,
    required this.reason,
    required this.onChoice,
    this.pseudo,
  });

  final PushAskReason reason;
  final String? pseudo;
  final void Function({required bool activate}) onChoice;

  String _text(BuildContext context) {
    final l10n = context.l10n;
    final name = pseudo;
    final hasName = name != null && name.isNotEmpty;
    return switch (reason) {
      PushAskReason.friendRequestSent => hasName
          ? l10n.pushAskFriendRequestSent(name)
          : l10n.pushAskFriendRequestSentNoPseudo,
      PushAskReason.friendRequestAccepted => l10n.pushAskFriendRequestAccepted,
      PushAskReason.wishBooked => l10n.pushAskWishBooked,
      PushAskReason.collaboratorInvited => hasName
          ? l10n.pushAskCollaboratorInvited(name)
          : l10n.pushAskCollaboratorInvitedNoPseudo,
      PushAskReason.invitationAccepted => l10n.pushAskInvitationAccepted,
      PushAskReason.receiptRequested => hasName
          ? l10n.pushAskReceiptRequested(name)
          : l10n.pushAskReceiptRequestedNoPseudo,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l10n.pushAskTitle, style: AppTextStyles.titleSmall),
          const Gap(8),
          Text(_text(context), style: AppTextStyles.small),
          const Gap(24),
          PrimaryButton(
            style: BaseButtonStyle.medium,
            text: l10n.pushAskActivate,
            onPressed: () {
              onChoice(activate: true);
              Navigator.of(context).pop();
            },
            isStretched: true,
          ),
          const Gap(8),
          SecondaryButton(
            style: BaseButtonStyle.medium,
            text: l10n.pushAskLater,
            onPressed: () {
              onChoice(activate: false);
              Navigator.of(context).pop();
            },
            isStretched: true,
          ),
        ],
      ),
    );
  }
}
