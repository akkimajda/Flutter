import 'dart:convert';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import '../models/construction.dart';

class ExportService {
  static Future<String> exportToCSV(List<Construction> constructions) async {
    if (constructions.isEmpty) return '';

    final csvData = StringBuffer();
    csvData.writeln('ID,Type,Adresse,Contact,Surface (m²),Latitude,Longitude,Date,Notes');

    for (var construction in constructions) {
      final surface = construction.calculateSurface();
      final notes = construction.notes?.replaceAll(',', ';') ?? '';

      csvData.writeln(
          '${construction.id},'
              '${construction.typeConstruction},'
              '"${construction.adresse}",'
              '${construction.contact},'
              '${surface.toStringAsFixed(2)},'
              '${construction.latitude},'
              '${construction.longitude},'
              '${_formatDate(construction.dateReleve)},'
              '"$notes"'
      );
    }

    // Sauvegarder dans le dossier Documents du téléphone
    final directory = await getExternalStorageDirectory();
    final path = '${directory!.path}/constructions_${DateTime.now().millisecondsSinceEpoch}.csv';
    final file = File(path);
    await file.writeAsString(csvData.toString());

    print('✅ Fichier CSV sauvegardé: $path');
    return path;
  }

  static String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  static Future<String> exportToGeoJSON(List<Construction> constructions) async {
    if (constructions.isEmpty) return '';

    final features = constructions.map((construction) {
      final coordinates = construction.polygonPoints
          .map((point) => [point['lng'], point['lat']])
          .toList();

      // Fermer le polygone
      coordinates.add([
        construction.polygonPoints.first['lng']!,
        construction.polygonPoints.first['lat']!
      ]);

      return {
        'type': 'Feature',
        'properties': {
          'id': construction.id,
          'adresse': construction.adresse,
          'contact': construction.contact,
          'type': construction.typeConstruction,
          'surface': construction.calculateSurface(),
          'notes': construction.notes,
          'date': construction.dateReleve.toIso8601String(),
        },
        'geometry': {
          'type': 'Polygon',
          'coordinates': [coordinates]
        }
      };
    }).toList();

    final geoJson = {
      'type': 'FeatureCollection',
      'features': features
    };

    final jsonString = jsonEncode(geoJson);

    // Sauvegarder
    final directory = await getExternalStorageDirectory();
    final path = '${directory!.path}/constructions_${DateTime.now().millisecondsSinceEpoch}.geojson';
    final file = File(path);
    await file.writeAsString(jsonString);

    print('✅ Fichier GeoJSON sauvegardé: $path');
    return path;
  }
}