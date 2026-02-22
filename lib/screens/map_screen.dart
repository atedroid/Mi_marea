import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../data/playas_cantabrico.dart';
import '../services/beaches_storage.dart'; // Importamos la memoria

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  // Cuadro para confirmar borrado
  void _mostrarOpciones(Map<String, dynamic> playa) {
    showDialog(
      context: context,
      builder: (ctx) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: AlertDialog(
          backgroundColor: Colors.black.withValues(alpha: 0.6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.15),
              width: 1.5,
            ),
          ),
          title: Row(
            children: [
              const Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  playa['nombre'],
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          content: const Text(
            "¿Estás seguro de que deseas eliminar esta playa?",
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                "Cancelar",
                style: TextStyle(color: Colors.cyanAccent, fontSize: 16),
              ),
            ),
            TextButton(
              onPressed: () {
                setState(() => playasCantabrico.remove(playa));
                BeachesStorage.guardar(
                  playasCantabrico,
                ); // GUARDAMOS QUE LA HAS BORRADO
                Navigator.pop(ctx);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('${playa['nombre']} eliminada'),
                    backgroundColor: Colors.redAccent,
                  ),
                );
              },
              child: const Text(
                "Borrar",
                style: TextStyle(
                  color: Colors.redAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Cuadro para Añadir Nueva Playa pulsando el mapa
  void _mostrarDialogoAnadirPlaya(LatLng point) {
    TextEditingController nombreCtrl = TextEditingController();
    TextEditingController muniCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
        child: AlertDialog(
          backgroundColor: Colors.black.withValues(alpha: 0.6),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: Colors.white.withValues(alpha: 0.15),
              width: 1.5,
            ),
          ),
          title: const Row(
            children: [
              Icon(Icons.add_location_alt, color: Colors.cyanAccent),
              SizedBox(width: 10),
              Text(
                "Añadir Playa",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nombreCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: "Nombre",
                  labelStyle: const TextStyle(color: Colors.white70),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.cyanAccent),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: muniCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  labelText: "Municipio / Zona",
                  labelStyle: const TextStyle(color: Colors.white70),
                  enabledBorder: UnderlineInputBorder(
                    borderSide: BorderSide(
                      color: Colors.white.withValues(alpha: 0.3),
                    ),
                  ),
                  focusedBorder: const UnderlineInputBorder(
                    borderSide: BorderSide(color: Colors.cyanAccent),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text(
                "Cancelar",
                style: TextStyle(color: Colors.white54, fontSize: 16),
              ),
            ),
            TextButton(
              onPressed: () {
                if (nombreCtrl.text.isNotEmpty) {
                  setState(() {
                    playasCantabrico.add({
                      'nombre': nombreCtrl.text,
                      'municipio': muniCtrl.text.isEmpty
                          ? "Desconocido"
                          : muniCtrl.text,
                      'zona': 'Añadida',
                      'lat': point.latitude,
                      'lng': point.longitude,
                    });
                  });
                  BeachesStorage.guardar(
                    playasCantabrico,
                  ); // GUARDAMOS TU NUEVA PLAYA
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('${nombreCtrl.text} añadida al mapa'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              },
              child: const Text(
                "Guardar",
                style: TextStyle(
                  color: Colors.cyanAccent,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: const Text(
          "Mapa de Playas",
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: Colors.black45,
        elevation: 0,
        centerTitle: true,
      ),
      body: FlutterMap(
        options: MapOptions(
          initialCenter: const LatLng(43.5, -5.5),
          initialZoom: 8.0,
          // RECUPERAMOS EL AÑADIR CON LONG PRESS
          onLongPress: (tapPosition, point) =>
              _mostrarDialogoAnadirPlaya(point),
        ),
        children: [
          TileLayer(
            urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.app_mareas',
          ),
          MarkerLayer(
            markers: playasCantabrico.map((playa) {
              return Marker(
                point: LatLng(playa['lat'], playa['lng']),
                width: 50,
                height: 50,
                child: GestureDetector(
                  onTap: () => _mostrarOpciones(playa),
                  child: const Icon(
                    Icons.location_on,
                    color: Colors.red,
                    size: 45,
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}
