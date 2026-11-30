import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'json_global_store.dart';

mixin SeenFlagStore on JsonGlobalStore<bool> {
  @override
  Object? encode(bool value) => value;

  @override
  bool decode(Object? json) => json as bool;
}

abstract class SeenFlagNotifier<T extends JsonGlobalStore<bool>>
    extends AsyncNotifier<bool> {
  Provider<T> get repositoryProvider;

  T get store => ref.read(repositoryProvider);

  @override
  Future<bool> build() async => await store.load() ?? false;

  Future<void> markSeen() async {
    await store.save(true);
    state = const AsyncData(true);
  }

  Future<void> reset() async {
    await store.clear();
    state = const AsyncData(false);
  }
}
