import 'cat.dart';

/// Кот в режиме "Дуэль" со своим рейтингом Эло.
class RatedCat {
  RatedCat({
    required this.id,
    required this.imageUrl,
    this.breedName,
    this.rating = startRating,
    this.wins = 0,
    this.games = 0,
    this.matched = false,
  });

  factory RatedCat.fromCat(Cat cat) =>
      RatedCat(id: cat.id, imageUrl: cat.imageUrl, breedName: cat.breed?.name);

  factory RatedCat.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final url = json['url'];
    final breed = json['breed'];
    final rating = json['rating'];
    final wins = json['wins'];
    final games = json['games'];
    if (id is! String ||
        url is! String ||
        (breed != null && breed is! String) ||
        rating is! num ||
        wins is! int ||
        games is! int) {
      throw const FormatException('broken rated cat');
    }
    return RatedCat(
      id: id,
      imageUrl: url,
      breedName: breed as String?,
      rating: rating.toDouble(),
      wins: wins,
      games: games,
      matched: json['matched'] == true,
    );
  }

  static const startRating = 1000.0;

  final String id;
  final String imageUrl;
  final String? breedName;
  double rating;
  int wins;
  int games;
  bool matched;

  Map<String, Object?> toJson() => {
    'id': id,
    'url': imageUrl,
    'breed': breedName,
    'rating': rating,
    'wins': wins,
    'games': games,
    'matched': matched,
  };
}
