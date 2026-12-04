import 'dart:math';

/// Вероятность, что кот с рейтингом [a] победит кота с рейтингом [b].
double expectedScore(double a, double b) => 1 / (1 + pow(10, (b - a) / 400));

/// Сколько очков получает победитель и теряет проигравший.
/// Победа над сильным даёт много, над слабым почти ничего.
double eloDelta({
  required double winner,
  required double loser,
  double k = 32,
}) => k * (1 - expectedScore(winner, loser));
