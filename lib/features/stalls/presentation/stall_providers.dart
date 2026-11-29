import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/menu_repository.dart';
import '../data/stall_repository.dart';
import '../domain/menu_item.dart';
import '../domain/stall.dart';

part 'stall_providers.g.dart';

@riverpod
Stream<List<Stall>> stalls(Ref ref) =>
    ref.watch(stallRepositoryProvider).watchAll();

@riverpod
Stream<List<MenuItem>> stallMenu(Ref ref, String stallId) =>
    ref.watch(menuRepositoryProvider).watchStall(stallId);
