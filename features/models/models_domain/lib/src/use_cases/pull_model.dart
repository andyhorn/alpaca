import '../models/pull_progress.dart';
import '../repositories/model_repository.dart';

class PullModel {
  final ModelRepository repository;

  const PullModel(this.repository);

  /// Streams download progress for [name] until the pull completes.
  Stream<PullProgress> call(String name) {
    return repository.pullModel(name);
  }
}
