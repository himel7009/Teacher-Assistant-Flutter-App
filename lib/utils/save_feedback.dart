import 'package:flutter/material.dart';

/// Tells the user if a change could not be saved. Call it before closing a
/// sheet, because the message appears on the screen behind it.
void reportFailure(BuildContext context, Future<void> change) {
  final messenger = ScaffoldMessenger.of(context);
  change.catchError((Object _) {
    messenger.showSnackBar(
      const SnackBar(
        content: Text('That change could not be saved. Please try again.'),
        backgroundColor: Colors.redAccent,
      ),
    );
  });
}
