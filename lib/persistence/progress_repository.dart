import 'progress_state.dart';

abstract interface class ProgressRepository {
  Future<ProgressState> load();

  Future<void> save(ProgressState progress);
}
