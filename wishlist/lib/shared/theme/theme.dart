import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wishlist/gen/fonts.gen.dart';
import 'package:wishlist/shared/theme/colors.dart';
import 'package:wishlist/shared/theme/text_styles.dart';

ThemeData get theme => ThemeData(
      scaffoldBackgroundColor: AppColors.background,
      primaryColor: AppColors.primary,
      primaryColorDark: const Color.fromRGBO(223, 115, 61, 1),
      tabBarTheme: TabBarThemeData(
        labelColor: AppColors.primary,
        unselectedLabelColor: AppColors.background,
        dividerColor: Colors.transparent,
        indicatorColor: AppColors.primary,
        // No tap splash, but keep the focus and hover overlays (accessibility)
        splashFactory: NoSplash.splashFactory,
        overlayColor: WidgetStateProperty.resolveWith(
          (states) =>
              states.contains(WidgetState.pressed) ? Colors.transparent : null,
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.primary,
      ),
      cupertinoOverrideTheme: const CupertinoThemeData(
        // Necessary for setting the selectionHandleColor
        primaryColor: AppColors.makara,
      ),
      snackBarTheme: SnackBarThemeData(
        showCloseIcon: true,
        closeIconColor: AppColors.background,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        dismissDirection: DismissDirection.horizontal,
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.darkGrey,
        contentTextStyle: const TextStyle(
          fontFamily: FontFamily.plusJakartaSans,
          fontFamilyFallback: appFontFamilyFallback,
          color: AppColors.background,
          fontSize: 16,
          fontWeight: FontWeight.w500,
        ),
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: AppColors.primary,
        selectionHandleColor: AppColors.primary,
        selectionColor: AppColors.primary.withValues(alpha: 0.3),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        floatingLabelStyle: TextStyle(
          fontFamily: FontFamily.plusJakartaSans,
          fontFamilyFallback: appFontFamilyFallback,
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: AppColors.darkGrey,
        ),
        labelStyle: TextStyle(
          fontFamily: FontFamily.plusJakartaSans,
          fontFamilyFallback: appFontFamilyFallback,
          fontSize: 16,
          fontWeight: FontWeight.w400,
          color: AppColors.darkGrey,
        ),
        focusedBorder: UnderlineInputBorder(
          borderSide: BorderSide(
            color: AppColors.primary,
            width: 2,
          ),
        ),
        suffixIconColor: AppColors.darkGrey,
      ),
    );
