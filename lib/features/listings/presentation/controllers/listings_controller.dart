import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/presentation/controllers/auth_controller.dart';
import '../../data/models/food_listing_model.dart';
import '../../data/repositories/food_listing_repository.dart';

final foodListingRepositoryProvider = Provider<FoodListingRepository>((ref) {
  return FoodListingRepository();
});

final allListingsProvider = StreamProvider<List<FoodListingModel>>((ref) {
  return ref.watch(foodListingRepositoryProvider).watchAllListings();
});

final donorListingsProvider = StreamProvider<List<FoodListingModel>>((ref) {
  final uid = ref.watch(currentAppUserProvider).value?.uid;
  if (uid == null) return Stream.value(const []);
  return ref.watch(foodListingRepositoryProvider).watchDonorListings(uid);
});

class ListingActionNotifier extends StateNotifier<AsyncValue<void>> {
  final FoodListingRepository _repo;

  ListingActionNotifier(this._repo) : super(const AsyncData(null));

  Future<bool> runAction(Future<void> Function() task) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(task);
    return !state.hasError;
  }
}

final listingActionProvider =
    StateNotifierProvider<ListingActionNotifier, AsyncValue<void>>((ref) {
  return ListingActionNotifier(ref.watch(foodListingRepositoryProvider));
});