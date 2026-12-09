import 'focused_window.dart';

abstract interface class FocusedWindowDatasource {
  Future<FocusedWindow?> getFocusedWindow();
}
