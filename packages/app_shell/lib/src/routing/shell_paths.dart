/// Route paths shared by both apps.
abstract final class ShellPaths {
  static const splash = '/splash';
  static const update = '/update';

  /// Shorebird patch downloaded: restart to continue (D-29).
  static const patch = '/patch';

  /// One-time language choice on phone and tablet (D-30).
  static const language = '/language';
  static const home = '/home';
  static const history = '/history';

  /// `/history/:id`, one work order.
  static String workOrder(String id) => '$history/${Uri.encodeComponent(id)}';
  static const profile = '/profile';
  static const attendance = '/attendance';
}
