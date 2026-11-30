import 'package:material_ui/material_ui.dart';

/// App-wide [Actions]: tapping anywhere outside a focused text field closes
/// the keyboard.
///
/// Flutter's default keeps the keyboard open on touch devices (it only
/// unfocuses for mouse clicks), which leaves no way to close it on screens
/// without a "done" key. Taps still reach whatever was tapped, so buttons
/// work as before.
final Map<Type, Action<Intent>> kAppActions = {
  ...WidgetsApp.defaultActions,
  EditableTextTapOutsideIntent: CallbackAction<EditableTextTapOutsideIntent>(
    onInvoke: (intent) {
      intent.focusNode.unfocus();
      return null;
    },
  ),
};

/// App-wide scroll behaviour: dragging any list or scroll view closes the
/// keyboard, as in most iOS and Android apps.
final ScrollBehavior kAppScrollBehavior = const MaterialScrollBehavior()
    .copyWith(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
    );
