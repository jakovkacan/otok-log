import 'package:flutter/cupertino.dart';
import 'package:forui/forui.dart';

void showToast(
  BuildContext context, {
  required String message,
  bool isError = false,
  VoidCallback? onPress,
  String? buttonText,
}) {
  final colors = context.theme.colors;
  showFToast(
    context: context,
    swipeToDismiss: [.down, .right, .left],
    alignment: FToastAlignment.bottomCenter,
    icon: Icon(
      isError ? FIcons.circleX : FIcons.info,
      color: isError ? colors.destructive : colors.primary,
    ),
    title: isError
        ? Text(
            message,
            style: context.theme.typography.xs.copyWith(
              color: colors.destructive,
            ),
          )
        : Text(message),
  );
}
