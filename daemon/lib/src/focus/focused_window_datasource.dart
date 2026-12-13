import 'focused_window_entity.dart';

abstract interface class FocusedWindowDatasource {
  Future<FocusedWindowEntity?> getFocusedWindow();
}
