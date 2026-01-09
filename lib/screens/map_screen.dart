import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';
import '../services/database_service.dart';
import '../models/construction.dart';
import '../services/auth_service.dart';
import '../utils/app_theme.dart';
import 'form_screen.dart';
import 'list_screen.dart';
import 'login_screen.dart';
import 'dashboard_screen.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({Key? key}) : super(key: key);

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final MapController _mapController = MapController();
  List<Construction> _constructions = [];
  bool _isLoading = true;

  final LatLng _initialPosition = LatLng(33.5731, -7.5898);

  @override
  void initState() {
    super.initState();
    _loadConstructions();
  }

  Future<void> _loadConstructions() async {
    setState(() => _isLoading = true);
    final constructions = await DatabaseService.instance.getAllConstructions();
    setState(() {
      _constructions = constructions;
      _isLoading = false;
    });
  }

  void _logout() {
    Provider.of<AuthService>(context, listen: false).logout();
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  Color _getColorFromHex(String hexColor) {
    hexColor = hexColor.replaceAll('#', '');
    return Color(int.parse('FF$hexColor', radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: Stack(
        children: [
          // Carte
          _isLoading
              ? const CustomLoadingIndicator()
              : FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _initialPosition,
              initialZoom: 13.0,
              maxZoom: 18.0,
              minZoom: 5.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.sigmobile.app',
              ),
              PolygonLayer(
                polygons: _constructions.map((construction) {
                  return Polygon(
                    points: construction.polygonPoints
                        .map((p) => LatLng(p['lat']!, p['lng']!))
                        .toList(),
                    color: _getColorFromHex(
                      Construction.getColorByType(construction.typeConstruction),
                    ).withOpacity(0.3),
                    borderColor: _getColorFromHex(
                      Construction.getColorByType(construction.typeConstruction),
                    ),
                    borderStrokeWidth: 3,
                    isFilled: true,
                  );
                }).toList(),
              ),
              MarkerLayer(
                markers: _constructions.map((construction) {
                  return Marker(
                    point: LatLng(construction.latitude, construction.longitude),
                    width: 40,
                    height: 40,
                    child: GestureDetector(
                      onTap: () => _showConstructionDetails(construction),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.2),
                              blurRadius: 8,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          Icons.location_on,
                          color: _getColorFromHex(
                            Construction.getColorByType(construction.typeConstruction),
                          ),
                          size: 32,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),

          // AppBar personnalisée moderne
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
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
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      // Logo
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.map,
                          color: Colors.white,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'SIG Mobile',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      // Bouton Dashboard
                      _buildAppBarButton(Icons.dashboard, () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const DashboardScreen()),
                        );
                      }),
                      const SizedBox(width: 8),
                      // Bouton Liste
                      _buildAppBarButton(Icons.list_alt, () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => const ListScreen()),
                        );
                        _loadConstructions();
                      }),
                      const SizedBox(width: 8),
                      // Bouton Refresh
                      _buildAppBarButton(Icons.refresh, _loadConstructions),
                      const SizedBox(width: 8),
                      // Bouton Déconnexion
                      _buildAppBarButton(Icons.logout, _logout),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Stats Card en bas
          if (_constructions.isNotEmpty)
            Positioned(
              bottom: 100,
              left: 16,
              right: 16,
              child: _buildStatsCard(),
            ),
        ],
      ),

      // FAB moderne SANS animation
      floatingActionButton: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.primaryGradient,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: AppTheme.primaryColor.withOpacity(0.4),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: FloatingActionButton.extended(
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const FormScreen()),
            );
            _loadConstructions();
          },
          backgroundColor: Colors.transparent,
          elevation: 0,
          icon: const Icon(Icons.add_location, size: 28, color: Colors.white),
          label: const Text(
            'Nouveau Relevé',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  Widget _buildAppBarButton(IconData icon, VoidCallback onPressed) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: IconButton(
        icon: Icon(icon, color: Colors.white, size: 22),
        onPressed: onPressed,
        padding: const EdgeInsets.all(8),
        constraints: const BoxConstraints(),
      ),
    );
  }

  Widget _buildStatsCard() {
    final total = _constructions.length;
    final types = <String, int>{};

    for (var c in _constructions) {
      types[c.typeConstruction] = (types[c.typeConstruction] ?? 0) + 1;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem(Icons.business, 'Total', '$total', AppTheme.primaryColor),
          _buildStatItem(Icons.home, 'Résid.', '${types['Résidentiel'] ?? 0}', AppTheme.residentialColor),
          _buildStatItem(Icons.store, 'Comm.', '${types['Commercial'] ?? 0}', AppTheme.commercialColor),
          _buildStatItem(Icons.factory, 'Indus.', '${types['Industriel'] ?? 0}', AppTheme.industrialColor),
        ],
      ),
    );
  }

  Widget _buildStatItem(IconData icon, String label, String value, Color color) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, color: color, size: 20),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  void _showConstructionDetails(Construction construction) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(30),
              topRight: Radius.circular(30),
            ),
          ),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Indicateur
              Center(
                child: Container(
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // En-tête
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: _getColorFromHex(
                        Construction.getColorByType(construction.typeConstruction),
                      ).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      Icons.home_work,
                      color: _getColorFromHex(
                        Construction.getColorByType(construction.typeConstruction),
                      ),
                      size: 32,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          construction.typeConstruction,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'ID: ${construction.id}',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Détails
              _buildDetailRow(Icons.location_on, 'Adresse', construction.adresse),
              const SizedBox(height: 16),
              _buildDetailRow(Icons.phone, 'Contact', construction.contact),
              const SizedBox(height: 16),
              _buildDetailRow(Icons.square_foot, 'Surface', construction.getFormattedSurface()),
              if (construction.notes != null && construction.notes!.isNotEmpty) ...[
                const SizedBox(height: 16),
                _buildDetailRow(Icons.note, 'Notes', construction.notes!),
              ],
              const SizedBox(height: 24),

              // Bouton fermer
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Fermer',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 20, color: AppTheme.primaryColor),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}