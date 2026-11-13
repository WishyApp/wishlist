import 'package:flutter/widgets.dart';

/// Saves the new favourite value. Resolves to false when the change failed
/// (the error is already shown), so the heart rolls back. It should not
/// throw: a throw also rolls back, and is reported as an unexpected error.
typedef FavouriteChanged = Future<bool> Function({required bool isFavourite});

/// Shows a favourite value that flips on tap instead of waiting for the
/// realtime stream, and ignores taps while a request runs.
class OptimisticFavourite extends StatefulWidget {
  const OptimisticFavourite({
    super.key,
    required this.isFavourite,
    required this.onChanged,
    required this.builder,
  });

  /// The saved value, from the realtime stream.
  final bool isFavourite;

  /// Null where the heart is a plain indicator: the builder then gets a null
  /// onPressed.
  final FavouriteChanged? onChanged;

  final Widget Function(
    BuildContext context, {
    required bool isFavourite,
    required VoidCallback? onPressed,
  }) builder;

  @override
  State<OptimisticFavourite> createState() => _OptimisticFavouriteState();
}

class _OptimisticFavouriteState extends State<OptimisticFavourite> {
  /// Value shown until the realtime stream confirms it.
  bool? _optimisticValue;
  bool _isSaving = false;

  bool get _isFavourite => _optimisticValue ?? widget.isFavourite;

  @override
  void didUpdateWidget(OptimisticFavourite oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Confirmed, or changed elsewhere (another device) once our save is
    // done: the stream wins.
    if (widget.isFavourite == _optimisticValue ||
        (!_isSaving && widget.isFavourite != oldWidget.isFavourite)) {
      _optimisticValue = null;
    }
  }

  Future<void> _onPressed(FavouriteChanged onChanged) async {
    // One request at a time: a tap computed on a value not yet saved would
    // be lost or reverse the previous one.
    if (_isSaving) {
      return;
    }
    final target = !_isFavourite;
    setState(() {
      _optimisticValue = target;
      _isSaving = true;
    });
    var succeeded = false;
    try {
      succeeded = await onChanged(isFavourite: target);
    } catch (error, stackTrace) {
      // Nobody awaits onPressed: rethrowing would make it an unhandled
      // async error. Reported like a build error (Sentry included).
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'wishlist',
          context: ErrorDescription('while saving a favourite'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
          // Back to the saved value: nothing left to wait for.
          if (!succeeded || widget.isFavourite == _optimisticValue) {
            _optimisticValue = null;
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final onChanged = widget.onChanged;
    return widget.builder(
      context,
      isFavourite: _isFavourite,
      onPressed: onChanged == null ? null : () => _onPressed(onChanged),
    );
  }
}
