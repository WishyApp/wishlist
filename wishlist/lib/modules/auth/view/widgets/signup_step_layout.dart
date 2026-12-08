import 'package:gap/gap.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/modules/auth/view/widgets/auth_illustration.dart';
import 'package:wishlist/shared/theme/text_styles.dart';
import 'package:wishlist/shared/widgets/illustrated_header.dart';

/// Shared frame of the signup steps (pseudo, birthday), in two blocks: the
/// header (illustration, title, explanation) at the top, the input at the
/// bottom, right above the actions; the free space goes between the two. The
/// actions stay anchored at the bottom of the screen, above the keyboard when
/// it is open, and the blocks scroll when they no longer fit.
class SignupStepLayout extends StatelessWidget {
  const SignupStepLayout({
    required this.illustration,
    required this.title,
    required this.explanation,
    required this.input,
    required this.primaryAction,
    this.secondaryAction,
    this.secondaryActionOnTopBelowHeight,
    super.key,
  });

  /// Asset of the illustration (`Assets.svg.*`).
  final String illustration;

  final String title;
  final String explanation;

  /// The field or picker of the step.
  final Widget input;

  /// The main button, at the very bottom.
  final Widget primaryAction;

  /// Optional button, right above the main one; it moves above the header
  /// when the step is shorter than [secondaryActionOnTopBelowHeight].
  final Widget? secondaryAction;

  /// Height of the step's area (inside the safe area, above the keyboard),
  /// scaled by the text size, below which [secondaryAction] moves above the
  /// header, on the right, scrolling with it: it no longer takes room from the
  /// blocks (small phones with the keyboard open, landscape). Null: it always
  /// stays above the main button.
  final double? secondaryActionOnTopBelowHeight;

  /// Below this visible height (scaled by the text size), the actions would
  /// leave no room for the blocks: they scroll with them instead of staying
  /// anchored (landscape with the keyboard open, very large text).
  static const _minAnchoredHeight = 250.0;

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 3.0);

    // Read above the Scaffold, which removes the keyboard from its children
    final screenHeight = MediaQuery.sizeOf(context).height -
        MediaQuery.viewInsetsOf(context).bottom;

    final header = IllustratedHeader(
      illustration: AuthIllustration(
        asset: illustration,
        screenHeight: screenHeight,
      ),
      title: title,
      titleStyle: AppTextStyles.titleSmall,
      description: explanation,
      descriptionStyle: AppTextStyles.smaller,
      illustrationGap: 16,
      crossAxisAlignment: CrossAxisAlignment.stretch,
    );

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isAnchored =
                constraints.maxHeight >= _minAnchoredHeight * textScale;
            // The space the step really has: safe area and keyboard removed
            final isSecondaryOnTop = switch (secondaryActionOnTopBelowHeight) {
              final minHeight? => constraints.maxHeight < minHeight * textScale,
              null => false,
            };
            final topAction = isSecondaryOnTop ? secondaryAction : null;
            final bottomSecondary = isSecondaryOnTop ? null : secondaryAction;
            final actions = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (bottomSecondary != null) ...[
                  bottomSecondary,
                  const SizedBox(height: 8),
                ],
                primaryAction,
              ],
            );

            return Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      // At least the visible height, so that spaceBetween has
                      // room to spread; more when the blocks do not fit. The
                      // padding goes inside: around the sliver, it would be
                      // added to that height and make a screen that fits
                      // scroll.
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(32, 32, 32, 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              // Together, so that spaceBetween does not
                              // open a gap between the action and the
                              // header. Same structure whether the action
                              // is there or not: the header keeps its state
                              // (the illustration is not remounted) when the
                              // action moves, during the keyboard animation.
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (topAction != null)
                                    Align(
                                      alignment: AlignmentDirectional.centerEnd,
                                      child: topAction,
                                    ),
                                  header,
                                ],
                              ),
                              // Minimum gap between the blocks when space is
                              // short
                              const Gap(24),
                              // Same structure anchored or not: the input
                              // is not remounted (it keeps its state) when
                              // the height crosses the threshold.
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  input,
                                  if (!isAnchored) ...[
                                    const Gap(24),
                                    actions,
                                  ],
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (isAnchored)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(32, 0, 32, 16),
                    child: actions,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
