import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/construction.dart';
import '../services/database_service.dart';

class FormScreen extends StatefulWidget {
  const FormScreen({Key? key}) : super(key: key);

  @override
  State<FormScreen> createState() => _FormScreenState();
}

class _FormScreenState extends State<FormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _adresseController = TextEditingController();
  final _contactController = TextEditingController();
  final _notesController = TextEditingController();
  
  String _typeConstruction = 'Résidentiel';
  final List<String> _typesConstruction = [
    'Résidentiel',
    'Commercial',
    'Industriel',
    'Public',
  ];

  final MapController _mapController = MapController();
  final List<LatLng> _polygonPoints = [];
  final LatLng _initialPosition = LatLng(33.5731, -7.5898);
  
  bool _isDrawing = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _adresseController.dispose();
    _contactController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _addPoint(LatLng point) {
    setState(() {
      _polygonPoints.add(point);
    });
  }

  void _clearPolygon() {
    setState(() {
      _polygonPoints.clear();
    });
  }

  LatLng _calculateCentroid() {
    if (_polygonPoints.isEmpty) return _initialPosition;
    
    double lat = 0;
    double lng = 0;
    
    for (var point in _polygonPoints) {
      lat += point.latitude;
      lng += point.longitude;
    }
    
    return LatLng(
      lat / _polygonPoints.length,
      lng / _polygonPoints.length,
    );
  }

  Future<void> _saveConstruction() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_polygonPoints.length < 3) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez dessiner un polygone (minimum 3 points)'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    final centroid = _calculateCentroid();
    final construction = Construction(
      adresse: _adresseController.text,
      contact: _contactController.text,
      typeConstruction: _typeConstruction,
      latitude: centroid.latitude,
      longitude: centroid.longitude,
      polygonPoints: _polygonPoints.map((p) => {
        'lat': p.latitude,
        'lng': p.longitude,
      }).toList(),
      notes: _notesController.text.isEmpty ? null : _notesController.text,
    );

    try {
      await DatabaseService.instance.createConstruction(construction);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Construction enregistrée avec succès'),
            backgroundColor: Colors.green,
          ),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  Color _getColorFromHex(String hexColor) {
    hexColor = hexColor.replaceAll('#', '');
    return Color(int.parse('FF$hexColor', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouveau Relevé'),
        backgroundColor: Colors.blue.shade700,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Carte pour dessiner le polygone
            Container(
              height: 300,
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
              ),
              child: Stack(
                children: [
                  FlutterMap(
                    mapController: _mapController,
                    options: MapOptions(
                      initialCenter: _initialPosition,
                      initialZoom: 13.0,
                      onTap: (_, point) {
                        if (_isDrawing) {
                          _addPoint(point);
                        }
                      },
                    ),
                    children: [
                      TileLayer(
                        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                        userAgentPackageName: 'com.sigmobile.app',
                      ),
                      if (_polygonPoints.isNotEmpty)
                        PolygonLayer(
                          polygons: [
                            Polygon(
                              points: _polygonPoints,
                              color: _getColorFromHex(
                                Construction.getColorByType(_typeConstruction),
                              ).withOpacity(0.3),
                              borderColor: _getColorFromHex(
                                Construction.getColorByType(_typeConstruction),
                              ),
                              borderStrokeWidth: 2,
                              isFilled: true,
                            ),
                          ],
                        ),
                      MarkerLayer(
                        markers: _polygonPoints.map((point) {
                          return Marker(
                            point: point,
                            width: 20,
                            height: 20,
                            child: Container(
                              decoration: BoxDecoration(
                                color: Colors.blue.shade700,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                  
                  // Contrôles de dessin
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Column(
                      children: [
                        FloatingActionButton.small(
                          heroTag: 'draw',
                          onPressed: () {
                            setState(() => _isDrawing = !_isDrawing);
                          },
                          backgroundColor: _isDrawing ? Colors.red : Colors.blue.shade700,
                          child: Icon(_isDrawing ? Icons.stop : Icons.edit),
                        ),
                        const SizedBox(height: 8),
                        FloatingActionButton.small(
                          heroTag: 'clear',
                          onPressed: _clearPolygon,
                          backgroundColor: Colors.orange,
                          child: const Icon(Icons.clear),
                        ),
                      ],
                    ),
                  ),
                  
                  // Instructions
                  if (_isDrawing)
                    Positioned(
                      bottom: 10,
                      left: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black87,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Cliquez sur la carte pour ajouter des points (${_polygonPoints.length} points)',
                          style: const TextStyle(color: Colors.white),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            
            // Formulaire
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Type de construction
                    DropdownButtonFormField<String>(
                      value: _typeConstruction,
                      decoration: InputDecoration(
                        labelText: 'Type de Construction',
                        prefixIcon: const Icon(Icons.category),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: _typesConstruction.map((type) {
                        return DropdownMenuItem(
                          value: type,
                          child: Row(
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                decoration: BoxDecoration(
                                  color: _getColorFromHex(
                                    Construction.getColorByType(type),
                                  ),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(type),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() => _typeConstruction = value!);
                      },
                    ),
                    const SizedBox(height: 16),

                    // Adresse
                    TextFormField(
                      controller: _adresseController,
                      decoration: InputDecoration(
                        labelText: 'Adresse',
                        prefixIcon: const Icon(Icons.location_on),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer l\'adresse';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Contact
                    TextFormField(
                      controller: _contactController,
                      decoration: InputDecoration(
                        labelText: 'Contact',
                        prefixIcon: const Icon(Icons.phone),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      keyboardType: TextInputType.phone,
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Veuillez entrer un contact';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Notes
                    TextFormField(
                      controller: _notesController,
                      decoration: InputDecoration(
                        labelText: 'Notes (optionnel)',
                        prefixIcon: const Icon(Icons.note),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      maxLines: 3,
                    ),
                    const SizedBox(height: 24),

                    // Bouton Enregistrer
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _isSaving ? null : _saveConstruction,
                        icon: _isSaving
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.save),
                        label: Text(_isSaving ? 'Enregistrement...' : 'Enregistrer'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue.shade700,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
