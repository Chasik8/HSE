import 'breed.dart';

class Cat {
  const Cat({
    required this.id,
    required this.imageUrl,
    this.breed,
    this.aspectRatio = 1,
  });

  factory Cat.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final url = json['url'];
    if (id is! String || url is! String || url.isEmpty) {
      throw const FormatException('cat without id or url');
    }
    final breeds = json['breeds'];
    final first = breeds is List && breeds.isNotEmpty ? breeds.first : null;
    final width = json['width'];
    final height = json['height'];
    return Cat(
      id: id,
      imageUrl: url,
      aspectRatio: width is num && height is num && width > 0 && height > 0
          ? width / height
          : 1,
      breed: first is Map<String, dynamic> ? _tryBreed(first) : null,
    );
  }

  final String id;
  final String imageUrl;

  /// null, если API не прислал породу.
  final Breed? breed;

  /// Ширина к высоте, чтобы в деталях фото было без обрезки.
  final double aspectRatio;

  /// Битая порода не повод терять кота: покажем его как "Порода неизвестна".
  static Breed? _tryBreed(Map<String, dynamic> json) {
    try {
      return Breed.fromJson(json);
    } on FormatException {
      return null;
    }
  }
}
