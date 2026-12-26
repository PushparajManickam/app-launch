import 'package:flutter_bloc/flutter_bloc.dart';

import '../../project/domain/project.dart';

class SetupState {
  const SetupState({
    this.step = 0,
    this.name = '',
    this.packageId = '',
    this.stores = const {Store.googlePlay, Store.appStore},
    this.ready = const {},
  });

  static const stepCount = 3;

  final int step;
  final String name;
  final String packageId;
  final Set<Store> stores;
  final Set<Ready> ready;

  bool get isLastStep => step == stepCount - 1;

  bool get canContinue => switch (step) {
    0 => name.trim().isNotEmpty && isValidPackageId(packageId),
    1 => stores.isNotEmpty,
    _ => true,
  };

  SetupState copyWith({
    int? step,
    String? name,
    String? packageId,
    Set<Store>? stores,
    Set<Ready>? ready,
  }) => SetupState(
    step: step ?? this.step,
    name: name ?? this.name,
    packageId: packageId ?? this.packageId,
    stores: stores ?? this.stores,
    ready: ready ?? this.ready,
  );
}

class SetupCubit extends Cubit<SetupState> {
  /// Starts from [saved] when the user comes back to edit.
  SetupCubit(this._saved) : super(_initial(_saved));

  final Project? _saved;

  /// Only a new project needs an id. It is the time, so it is never used twice
  /// and the projects sort by age.
  late final _newId = '${DateTime.now().microsecondsSinceEpoch}';

  bool get isNew => _saved == null;

  static SetupState _initial(Project? saved) => saved == null
      ? const SetupState()
      : SetupState(
          name: saved.name,
          packageId: saved.packageId,
          stores: saved.stores,
          ready: saved.ready,
        );

  void setName(String name) => emit(state.copyWith(name: name));

  void setPackageId(String id) => emit(state.copyWith(packageId: id));

  void toggleStore(Store store) =>
      emit(state.copyWith(stores: _toggled(state.stores, store)));

  void toggleReady(Ready item) =>
      emit(state.copyWith(ready: _toggled(state.ready, item)));

  void next() {
    if (state.canContinue && !state.isLastStep) {
      emit(state.copyWith(step: state.step + 1));
    }
  }

  void back() {
    if (state.step > 0) emit(state.copyWith(step: state.step - 1));
  }

  /// Editing keeps the listing text and progress already saved.
  Project get project =>
      (_saved ??
              Project(
                id: _newId,
                name: state.name,
                packageId: state.packageId,
                stores: state.stores,
              ))
          .copyWith(
            name: state.name.trim(),
            packageId: state.packageId,
            stores: state.stores,
            ready: state.ready,
          );

  static Set<T> _toggled<T>(Set<T> set, T item) =>
      set.contains(item) ? set.difference({item}) : {...set, item};
}
