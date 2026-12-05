class Breed {
  const Breed({
    required this.id,
    required this.name,
    this.description,
    this.origin,
    this.temperament,
    this.group,
    this.history,
    this.altNames,
    this.lifeSpan,
    this.weightKg,
    this.heightCm,
    this.imageUrl,
  });

  factory Breed.fromJson(Map<String, dynamic> json) {
    final id = json['id'];
    final name = json['name'];
    if (id is! String || name is! String || name.trim().isEmpty) {
      throw const FormatException('breed without id or name');
    }
    final weight = json['weight'];
    final height = json['height'];
    final image = json['image'];
    return Breed(
      id: id,
      name: name,
      description: _text(json['description']),
      origin: _text(json['origin']),
      temperament: _text(json['temperament']),
      group: _text(json['breed_group']),
      history: _text(json['history']),
      altNames: _text(json['alt_names']),
      lifeSpan: _text(json['life_span']),
      weightKg: weight is Map ? _text(weight['metric']) : null,
      heightCm: height is Map ? _text(height['metric']) : null,
      imageUrl: image is Map ? _text(image['url']) : null,
    );
  }

  final String id;
  final String name;
  final String? description;
  final String? origin;
  final String? temperament;
  final String? group;
  final String? history;
  final String? altNames;
  final String? lifeSpan;
  final String? weightKg;
  final String? heightCm;
  final String? imageUrl;

  static String? _text(Object? value) =>
      value is String && value.trim().isNotEmpty ? value.trim() : null;
}
