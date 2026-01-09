import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../models/construction.dart';
import '../services/database_service.dart';
import '../utils/app_theme.dart';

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

  void _undoLastPoint() {
    if (_polygonPoints.isNotEmpty) {
      setState(() {
        _polygonPoints.removeLast();
      });
    }
  }

  LatLng _calculateCentroid() {
    if (_polygonPoints.isEmpty) return _initialPosition;
    
    double lat = 0;
    double lng = 0;
    
    for (var point in _polygonPoints) {
      lat += point.latitude;
      lng += point.longitude;
    }
    
    return LatLng(lat / _polygonPoints.length, lng / _polygonPoints.length);
  }

  double _calculateArea() {
    if (_polygonPoints.length < 3) return 0.0;

    double area = 0.0;
    for (int i = 0; i < _polygonPoints.length; i++) {
      int j = (i + 1) % _polygonPoints.length;
      area += _polygonPoints[i].latitude * _polygonPoints[j].longitude;
      area -= _polygonPoints[j].latitude * _polygonPoints[i].longitude;
    }
    area = (area.abs() / 2.0);

    const double metersPerDegree = 111320.0;
    return area * metersPerDegree * metersPerDegree;
  }

  Future<void> _saveConstruction() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (_polygonPoints.length < 3) {
      _showSnackBar('Veuillez dessiner un polygone (minimum 3 points)', Colors.orange);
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
        _showSnackBar('Construction enregistrée avec succès !', Colors.green);
        await Future.delayed(const Duration(milliseconds: 500));
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar('Erreur: $e', Colors.red);
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              color == Colors.green ? Icons.check_circle : Icons.error_outline,
              color: Colors.white,
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  Color _getColorFromHex(String hexColor) {
    hexColor = hexColor.replaceAll('#', '');
    return Color(int.parse('FF$hexColor', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final area = _calculateArea();
    
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Column(
        children: [
          // AppBar moderne
          Container(
            decoration: BoxDecoration(
              gradient: AppTheme.primaryGradient,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.primaryColor.withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Colors.white),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const Expanded(
                      child: Text(
                        'Nouveau Relevé',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  // Carte pour dessiner
                  Container(
                    height: 350,
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    clipBehavior: Clip.antiAlias,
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
                                    borderStrokeWidth: 3,
                                    isFilled: true,
                                  ),
                                ],
                              ),
                            MarkerLayer(
                              markers: _polygonPoints.asMap().entries.map((entry) {
                                return Marker(
                                  point: entry.value,
                                  width: 30,
                                  height: 30,
                                  child: Container(
                                    decoration: BoxDecoration(
                                      color: AppTheme.primaryColor,
                                      shape: BoxShape.circle,
                                      border: Border.all(color: Colors.white, width: 3),
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withOpacity(0.2),
                                          blurRadius: 4,
                                        ),
                                      ],
                                    ),
                                    child: Center(
                                      child: Text(
                                        '${entry.key + 1}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 12,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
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
                              _buildMapButton(
                                _isDrawing ? Icons.stop : Icons.edit,
                                _isDrawing ? Colors.red : AppTheme.primaryColor,
                                () => setState(() => _isDrawing = !_isDrawing),
                              ),
                              const SizedBox(height: 8),
                              _buildMapButton(
                                Icons.undo,
                                Colors.orange,
                                _undoLastPoint,
                              ),
                              const SizedBox(height: 8),
                              _buildMapButton(
                                Icons.clear,
                                Colors.red.shade400,
                                _clearPolygon,
                              ),
                            ],
                          ),
                        ),
                        
                        // Indicateurs
                        if (_isDrawing)
                          Positioned(
                            bottom: 10,
                            left: 10,
                            right: 10,
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.black87,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  const Icon(Icons.touch_app, color: Colors.white, size: 20),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      '${_polygonPoints.length} point(s) - ${area > 0 ? "${area.toStringAsFixed(0)} m²" : "0 m²"}',
                                      style: const TextStyle(color: Colors.white, fontSize: 14),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  
                  // Formulaire
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        children: [
                          // Type de construction
                          _buildModernDropdown(),
                          const SizedBox(height: 16),

                          // Adresse
                          _buildModernTextField(
                            controller: _adresseController,
                            label: 'Adresse',
                            icon: Icons.location_on,
                            validator: (value) => value?.isEmpty ?? true ? 'Requis' : null,
                          ),
                          const SizedBox(height: 16),

                          // Contact
                          _buildModernTextField(
                            controller: _contactController,
                            label: 'Contact',
                            icon: Icons.phone,
                            keyboardType: TextInputType.phone,
                            validator: (value) => value?.isEmpty ?? true ? 'Requis' : null,
                          ),
                          const SizedBox(height: 16),

                          // Notes
                          _buildModernTextField(
                            controller: _notesController,
                            label: 'Notes (optionnel)',
                            icon: Icons.note,
                            maxLines: 3,
                          ),
                          const SizedBox(height: 24),

                          // Bouton Enregistrer
                          SizedBox(
                            width: double.infinity,
                            child: GradientButton(
                              text: 'Enregistrer',
                              icon: Icons.save,
                              onPressed: _saveConstruction,
                              isLoading: _isSaving,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapButton(IconData icon, Color color, VoidCallback onPressed) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: AppTheme.cardShadow,
      ),
      child: IconButton(
        icon: Icon(icon, color: color),
        onPressed: onPressed,
        padding: const EdgeInsets.all(12),
      ),
    );
  }

  Widget _buildModernDropdown() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 2),
        boxShadow: AppTheme.cardShadow,
      ),
      child: DropdownButtonFormField<String>(
        value: _typeConstruction,
        decoration: const InputDecoration(
          labelText: 'Type de Construction',
          prefixIcon: Icon(Icons.category, color: AppTheme.primaryColor),
          border: InputBorder.none,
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
                    color: _getColorFromHex(Construction.getColorByType(type)),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 12),
                Text(type),
              ],
            ),
          );
        }).toList(),
        onChanged: (value) => setState(() => _typeConstruction = value!),
      ),
    );
  }

  Widget _buildModernTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 2),
        boxShadow: AppTheme.cardShadow,
      ),
      child: TextFormField(
        controller: controller,
        keyboardType: keyboardType,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon, color: AppTheme.primaryColor),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.all(16),
        ),
        validator: validator,
      ),
    );
  }
}
