import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:injectable/injectable.dart';
import 'package:pharmacy/domain/usecase/catalog/read_catalog_product_use_case.dart';
import 'package:pharmacy/domain/usecase/catalog/search_catalog_use_case.dart';
import 'package:pharmacy/presentation/features/catalog/bloc/catalog_event.dart';
import 'package:pharmacy/presentation/features/catalog/bloc/catalog_state.dart';

/// Browses the pharmacy catalog. Search and category stay on the server.
@injectable
class CatalogBloc extends Bloc<CatalogEvent, CatalogState> {
  CatalogBloc(this._searchCatalog, this._readProduct)
    : super(const CatalogState()) {
    on<CatalogSearchRequested>(_onSearch);
    on<CatalogProductOpened>(_onOpen);
    on<CatalogStepBack>(_onBack);
  }

  final SearchCatalogUseCase _searchCatalog;
  final ReadCatalogProductUseCase _readProduct;

  Future<void> _onSearch(
    CatalogSearchRequested event,
    Emitter<CatalogState> emit,
  ) async {
    emit(
      state.copyWith(
        surface: CatalogSurface.results,
        search: event.search,
        category: event.category,
        clearCategory: event.category == null,
        isLoading: true,
        clearError: true,
        clearProduct: true,
      ),
    );
    final result = await _searchCatalog(
      search: event.search,
      category: event.category,
      offset: event.offset,
    );
    result.fold(
      (failure) =>
          emit(state.copyWith(isLoading: false, error: failure.message)),
      (page) =>
          emit(state.copyWith(isLoading: false, page: page, clearError: true)),
    );
  }

  Future<void> _onOpen(
    CatalogProductOpened event,
    Emitter<CatalogState> emit,
  ) async {
    emit(
      state.copyWith(
        surface: CatalogSurface.detail,
        isLoading: true,
        clearError: true,
        clearProduct: true,
      ),
    );
    final result = await _readProduct(event.id);
    result.fold(
      (failure) =>
          emit(state.copyWith(isLoading: false, error: failure.message)),
      (product) => emit(
        state.copyWith(isLoading: false, product: product, clearError: true),
      ),
    );
  }

  void _onBack(CatalogStepBack event, Emitter<CatalogState> emit) {
    if (state.surface == CatalogSurface.detail) {
      emit(
        state.copyWith(
          surface: CatalogSurface.results,
          clearProduct: true,
          clearError: true,
          isLoading: false,
        ),
      );
      return;
    }
    emit(const CatalogState());
  }
}
