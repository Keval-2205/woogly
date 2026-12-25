import 'package:awesome_snackbar_content/awesome_snackbar_content.dart';
import 'package:material_ui/material_ui.dart';

import 'legacy_host.dart';

/// Green message on success, red on failure.
void showMessage(BuildContext context, String message, {bool success = false}) {
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        elevation: 0,
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        // A tap anywhere on the message closes it
        content: Listener(
          onPointerUp: (_) => messenger.hideCurrentSnackBar(),
          child: LegacyHost(
            child: AwesomeSnackbarContent(
              title: success ? 'Success' : 'Sorry',
              message: message,
              contentType: success ? ContentType.success : ContentType.failure,
            ),
          ),
        ),
      ),
    );
}
