/// Ошибку показываем не раньше чем через полсекунды после начала загрузки.
/// Без сети запрос падает мгновенно, и "Повторить" выглядит как кнопка, которая ничего не делает.
Future<void> keepLoadingAtLeast(
  Stopwatch watch, {
  Duration minimum = const Duration(milliseconds: 500),
}) async {
  final rest = minimum - watch.elapsed;
  if (rest > Duration.zero) await Future<void>.delayed(rest);
}
