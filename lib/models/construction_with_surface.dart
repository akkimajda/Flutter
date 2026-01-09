class Construction {
  int? id;
  String adresse;
  String contact;
  String typeConstruction;
  double latitude;
  double longitude;
  List<Map<String, double>> polygonPoints;
  String? notes;
  DateTime dateReleve;

  Construction({
    this.id,
    required this.adresse,
    required this.contact,
    required this.typeConstruction,
    required this.latitude,
    required this.longitude,
    required this.polygonPoints,
    this.notes,
    DateTime? dateReleve,
  }) : dateReleve = dateReleve ?? DateTime.now();

  // Calculer la surface du polygone en m²
  double calculateSurface() {
    if (polygonPoints.length < 3) return 0.0;

    double area = 0.0;
    for (int i = 0; i < polygonPoints.length; i++) {
      int j = (i + 1) % polygonPoints.length;
      area += polygonPoints[i]['lat']! * polygonPoints[j]['lng']!;
      area -= polygonPoints[j]['lat']! * polygonPoints[i]['lng']!;
    }
    area = (area.abs() / 2.0);

    // Conversion approximative en m² (à la latitude de Casablanca ~33°)
    // 1 degré de latitude ≈ 111.32 km
    // 1 degré de longitude à 33° ≈ 93.4 km
    const double latMetersPerDegree = 111320.0;
    const double lngMetersPerDegree = 93400.0; // À 33° de latitude
    
    return area * latMetersPerDegree * lngMetersPerDegree;
  }

  // Obtenir la surface formatée
  String getFormattedSurface() {
    final surface = calculateSurface();
    if (surface < 1000) {
      return '${surface.toStringAsFixed(1)} m²';
    } else {
      return '${(surface / 10000).toStringAsFixed(2)} ha';
    }
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'adresse': adresse,
      'contact': contact,
      'typeConstruction': typeConstruction,
      'latitude': latitude,
      'longitude': longitude,
      'polygonPoints': _encodePolygon(polygonPoints),
      'notes': notes,
      'dateReleve': dateReleve.toIso8601String(),
    };
  }

  factory Construction.fromMap(Map<String, dynamic> map) {
    return Construction(
      id: map['id'],
      adresse: map['adresse'],
      contact: map['contact'],
      typeConstruction: map['typeConstruction'],
      latitude: map['latitude'],
      longitude: map['longitude'],
      polygonPoints: _decodePolygon(map['polygonPoints']),
      notes: map['notes'],
      dateReleve: DateTime.parse(map['dateReleve']),
    );
  }

  static String _encodePolygon(List<Map<String, double>> points) {
    return points.map((p) => '${p['lat']},${p['lng']}').join(';');
  }

  static List<Map<String, double>> _decodePolygon(String encoded) {
    return encoded.split(';').map((point) {
      final coords = point.split(',');
      return {
        'lat': double.parse(coords[0]),
        'lng': double.parse(coords[1]),
      };
    }).toList();
  }

  static String getColorByType(String type) {
    switch (type.toLowerCase()) {
      case 'résidentiel':
        return '#FF6B6B';
      case 'commercial':
        return '#4ECDC4';
      case 'industriel':
        return '#FFBE0B';
      case 'public':
        return '#95E1D3';
      default:
        return '#808080';
    }
  }
}
