/// Status untuk menangani 4 kondisi standar UI: Loading, Success, Empty, Error.
enum ViewStatus { initial, loading, success, empty, error }

/// Wrapper state generik untuk Controller/Provider agar UI mudah merender
/// 4 kondisi (Loading, Success, Empty, Error) plus field-level error Laravel (422).
class UiState<T> {
  final ViewStatus status;
  final T? data;
  final String? errorMessage;
  final Map<String, String> fieldErrors;

  const UiState({
    this.status = ViewStatus.initial,
    this.data,
    this.errorMessage,
    this.fieldErrors = const {},
  });

  const UiState.initial() : this(status: ViewStatus.initial);

  const UiState.loading({T? previousData})
      : this(status: ViewStatus.loading, data: previousData);

  const UiState.success(T data)
      : this(status: ViewStatus.success, data: data);

  const UiState.empty({T? data})
      : this(status: ViewStatus.empty, data: data);

  const UiState.error(
    String message, {
    Map<String, String> fieldErrors = const {},
    T? previousData,
  }) : this(
          status: ViewStatus.error,
          errorMessage: message,
          fieldErrors: fieldErrors,
          data: previousData,
        );

  bool get isInitial => status == ViewStatus.initial;
  bool get isLoading => status == ViewStatus.loading;
  bool get isSuccess => status == ViewStatus.success;
  bool get isEmpty => status == ViewStatus.empty;
  bool get isError => status == ViewStatus.error;
  bool get hasData => data != null;
}

