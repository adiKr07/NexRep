import 'package:flutter/material.dart';

Future<void> showMemeOverlay(
  BuildContext context, {
  required String imageAsset,
}) async {
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Dismiss meme',
    barrierColor: Colors.black,
    pageBuilder: (context, animation, secondaryAnimation) => Material(
      color: Colors.black,
      child: SizedBox.expand(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => Navigator.of(context).pop(),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Image.asset(
                imageAsset,
                key: const ValueKey('meme-overlay-image'),
                width: MediaQuery.sizeOf(context).width - 48,
                height: MediaQuery.sizeOf(context).height - 48,
                fit: BoxFit.contain,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
