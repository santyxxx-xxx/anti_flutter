import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GPS Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0B0B0F),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF38BDF8),   // Celeste
          secondary: Color(0xFF10B981), // Verde Neón
          error: Color(0xFFEF4444),     // Rojo Neón
        ),
      ),
      home: const GPSHomeScreen(),
    );
  }
}

class GPSHomeScreen extends StatefulWidget {
  const GPSHomeScreen({super.key});

  @override
  State<GPSHomeScreen> createState() => _GPSHomeScreenState();
}

class _GPSHomeScreenState extends State<GPSHomeScreen> with SingleTickerProviderStateMixin {
  Position? _currentPosition;
  bool _isLoading = false;
  bool _isTracking = false;
  String? _errorMessage;
  StreamSubscription<Position>? _positionStreamSubscription;
  late AnimationController _animationController;

  @override
  void initState() {
    super.initState();
    // Controlador de animación para hacer pulsar el icono de GPS
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    );
  }

  @override
  void dispose() {
    _positionStreamSubscription?.cancel();
    _animationController.dispose();
    super.dispose();
  }

  // Obtener Ubicación Única
  Future<void> _getCurrentLocation() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      await _checkPermissions();

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _currentPosition = position;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception:', '').trim();
        _isLoading = false;
      });
    }
  }

  // Alternar el estado de rastreo en tiempo real
  Future<void> _toggleTracking() async {
    setState(() {
      _errorMessage = null;
    });

    if (_isTracking) {
      _stopTracking();
    } else {
      await _startTracking();
    }
  }

  Future<void> _startTracking() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _checkPermissions();

      setState(() {
        _isTracking = true;
        _isLoading = false;
      });
      _animationController.repeat(reverse: true);

      // Inicia el flujo de escucha de coordenadas
      const LocationSettings locationSettings = LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 2, // Se actualiza cada 2 metros recorridos
      );

      _positionStreamSubscription = Geolocator.getPositionStream(
        locationSettings: locationSettings,
      ).listen(
        (Position position) {
          setState(() {
            _currentPosition = position;
          });
        },
        onError: (error) {
          setState(() {
            _errorMessage = error.toString();
            _stopTracking();
          });
        },
      );
    } catch (e) {
      setState(() {
        _errorMessage = e.toString().replaceAll('Exception:', '').trim();
        _isTracking = false;
        _isLoading = false;
      });
      _animationController.stop();
    }
  }

  void _stopTracking() {
    _positionStreamSubscription?.cancel();
    _positionStreamSubscription = null;
    setState(() {
      _isTracking = false;
    });
    _animationController.stop();
    _animationController.reset();
  }

  // Verificar y solicitar permisos de geolocalización
  Future<void> _checkPermissions() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Los servicios de ubicación (GPS) están desactivados.');
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Permiso de ubicación denegado.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      throw Exception('Los permisos de ubicación están denegados permanentemente.');
    }
  }

  // Abrir en Google Maps
  Future<void> _openGoogleMaps() async {
    if (_currentPosition == null) return;
    final url = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${_currentPosition!.latitude},${_currentPosition!.longitude}',
    );
    try {
      if (await canLaunchUrl(url)) {
        await launchUrl(url, mode: LaunchMode.externalApplication);
      } else {
        throw 'No se puede lanzar el mapa';
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error al abrir Google Maps: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'GPS Tracker',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF121218).withOpacity(0.85),
        elevation: 0,
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // Destello celeste en el fondo
          Positioned(
            top: -50,
            left: MediaQuery.of(context).size.width / 2 - 125,
            child: Container(
              width: 250,
              height: 250,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    theme.colorScheme.primary.withOpacity(0.12),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Título principal
                  Column(
                    children: [
                      Text(
                        'Mis Coordenadas',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.w800,
                          foreground: Paint()
                            ..shader = const LinearGradient(
                              colors: [Colors.white, Color(0xFFA5F3FC)],
                            ).createShader(const Rect.fromLTWH(0.0, 0.0, 200.0, 70.0)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Obtén tu ubicación GPS exacta en tiempo real',
                        style: TextStyle(fontSize: 14, color: Color(0xFFA0AEC0)),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  
                  // Tarjeta Glassmorphic
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(24.0),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.06),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: Colors.white.withOpacity(0.1)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.4),
                            blurRadius: 32,
                            offset: const Offset(0, 8),
                          )
                        ],
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Animación de latido en el icono GPS
                          AnimatedBuilder(
                            animation: _animationController,
                            builder: (context, child) {
                              double scale = 1.0;
                              if (_isTracking || _isLoading) {
                                scale = 1.0 + (_animationController.value * 0.12);
                              }
                              return Transform.scale(
                                scale: scale,
                                child: Container(
                                  width: 72,
                                  height: 72,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: theme.colorScheme.primary.withOpacity(0.1),
                                    border: Border.all(
                                      color: theme.colorScheme.primary.withOpacity(0.2),
                                    ),
                                    boxShadow: _isTracking || _isLoading
                                        ? [
                                            BoxShadow(
                                              color: theme.colorScheme.primary.withOpacity(0.3),
                                              blurRadius: _animationController.value * 15,
                                              spreadRadius: _animationController.value * 2,
                                            )
                                          ]
                                        : null,
                                  ),
                                  child: Icon(
                                    Icons.location_on,
                                    size: 32,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(height: 16),
                          
                          // Badge del Estado Actual
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              color: _isTracking
                                  ? theme.colorScheme.secondary.withOpacity(0.1)
                                  : Colors.white.withOpacity(0.05),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _isTracking
                                    ? theme.colorScheme.secondary.withOpacity(0.2)
                                    : Colors.white.withOpacity(0.08),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: _isTracking
                                        ? theme.colorScheme.secondary
                                        : const Color(0xFFA0AEC0),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _isTracking ? 'Rastreando en tiempo real' : 'Inactivo',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: _isTracking
                                        ? theme.colorScheme.secondary
                                        : const Color(0xFFA0AEC0),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 24),
                          
                          // Grid de Latitud y Longitud
                          Row(
                            children: [
                              Expanded(
                                child: _buildCoordBox(
                                  'Latitud',
                                  _currentPosition != null
                                      ? _currentPosition!.latitude.toStringAsFixed(6)
                                      : '--',
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: _buildCoordBox(
                                  'Longitud',
                                  _currentPosition != null
                                      ? _currentPosition!.longitude.toStringAsFixed(6)
                                      : '--',
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 24),
                          
                          // Lista detallada de ubicación
                          if (_currentPosition != null) ...[
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.02),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.white.withOpacity(0.04)),
                              ),
                              child: Column(
                                children: [
                                  _buildDetailItem(
                                    'Precisión',
                                    '${_currentPosition!.accuracy.toStringAsFixed(1)} m',
                                  ),
                                  const Divider(color: Colors.white10),
                                  _buildDetailItem(
                                    'Altitud',
                                    '${_currentPosition!.altitude.toStringAsFixed(1)} m',
                                  ),
                                  const Divider(color: Colors.white10),
                                  _buildDetailItem(
                                    'Velocidad',
                                    '${(_currentPosition!.speed * 3.6).toStringAsFixed(1)} km/h',
                                  ),
                                  const Divider(color: Colors.white10),
                                  _buildDetailItem(
                                    'Última actualización',
                                    '${_currentPosition!.timestamp.hour.toString().padLeft(2, '0')}:${_currentPosition!.timestamp.minute.toString().padLeft(2, '0')}:${_currentPosition!.timestamp.second.toString().padLeft(2, '0')}',
                                  ),
                                ],
                              ),
                            ),
                          ],
                          
                          // Banner de error (si existe)
                          if (_errorMessage != null) ...[
                            const SizedBox(height: 16),
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: theme.colorScheme.error.withOpacity(0.1),
                                border: Border.all(color: theme.colorScheme.error.withOpacity(0.2)),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.error_outline, color: theme.colorScheme.error),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      _errorMessage!,
                                      style: TextStyle(
                                        color: theme.colorScheme.error.withOpacity(0.8),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                          
                          // Cargando Spinner
                          if (_isLoading) ...[
                            const SizedBox(height: 16),
                            CircularProgressIndicator(
                              valueColor: AlwaysStoppedAnimation<Color>(theme.colorScheme.primary),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Botón: Ubicación Única
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _getCurrentLocation,
                    icon: const Icon(Icons.my_location),
                    label: const Text('Obtener Ubicación Única'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: theme.colorScheme.primary,
                      foregroundColor: Colors.black,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Botón: Tiempo Real
                  ElevatedButton.icon(
                    onPressed: _isLoading ? null : _toggleTracking,
                    icon: Icon(_isTracking ? Icons.stop : Icons.play_arrow),
                    label: Text(_isTracking ? 'Detener Rastreo' : 'Rastrear en Tiempo Real'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _isTracking
                          ? theme.colorScheme.error
                          : theme.colorScheme.secondary,
                      foregroundColor: Colors.white,
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Botón: Google Maps
                  TextButton.icon(
                    onPressed: _currentPosition == null ? null : _openGoogleMaps,
                    icon: const Icon(Icons.map),
                    label: const Text('Ver en Google Maps'),
                    style: TextButton.styleFrom(
                      foregroundColor: theme.colorScheme.primary,
                      minimumSize: const Size.fromHeight(52),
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

  Widget _buildCoordBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.03),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.05)),
      ),
      child: Column(
        children: [
          Text(
            label.toUpperCase(),
            style: const TextStyle(
              fontSize: 11,
              letterSpacing: 1.0,
              color: Color(0xFFA0AEC0),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              fontFamily: 'monospace',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailItem(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(color: Color(0xFFA0AEC0), fontSize: 13),
          ),
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w600, color: Colors.white, fontSize: 13),
          ),
        ],
      ),
    );
  }
}