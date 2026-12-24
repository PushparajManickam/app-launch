import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/project.dart';

/// The store shown on every /app/ screen, so links between them agree.
class StoreCubit extends Cubit<Store> {
  StoreCubit(super.initial);

  void pick(Store store) => emit(store);
}
