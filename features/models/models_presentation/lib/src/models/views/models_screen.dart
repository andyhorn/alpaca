import 'package:material_ui/material_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:models_domain/models_domain.dart';

import '../bloc/models.dart';
import 'models_view.dart';

/// Entry point for the models feature: builds its bloc from [repository].
class ModelsScreen extends StatelessWidget {
  const ModelsScreen({
    super.key,
    required this.repository,
    this.catalogRepository,
  });

  final ModelRepository repository;

  /// Enables browsing Hugging Face for models to pull.
  final ModelCatalogRepository? catalogRepository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ModelsBloc(
        listModels: ListModels(repository),
        pullModel: PullModel(repository),
        pullCatalogModel: PullCatalogModel(repository),
        deleteModel: DeleteModel(repository),
        loadModel: LoadModel(repository),
        unloadModel: UnloadModel(repository),
        changeModelContext: ChangeModelContext(repository),
        capabilities: repository.capabilities,
      )..add(const ModelsLoadRequested()),
      child: ModelsView(catalogRepository: catalogRepository),
    );
  }
}
