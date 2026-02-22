import 'dart:async';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../data/playas_cantabrico.dart';
import '../services/favorites_service.dart';
import '../services/beaches_storage.dart'; // AÑADIDO: Para poder guardar en el disco duro
import 'detail_screen.dart';
import 'map_screen.dart'; // Importamos el mapa

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<String> misFavoritos = [];
  Timer? _observadorPlayas;
  int _cantidadActual = 0;

  @override
  void initState() {
    super.initState();
    _cantidadActual = playasCantabrico.length;
    _cargarFavoritos();

    _observadorPlayas = Timer.periodic(const Duration(milliseconds: 300), (_) {
      if (playasCantabrico.length != _cantidadActual) {
        if (mounted) {
          setState(() {
            _cantidadActual = playasCantabrico.length;
          });
        }
      }
    });
  }

  @override
  void dispose() {
    _observadorPlayas?.cancel();
    super.dispose();
  }

  Future<void> _cargarFavoritos() async {
    final favs = await FavoritesService.getFavoritos();
    if (mounted) {
      setState(() {
        misFavoritos = favs;
      });
    }
  }

  void _ordenarPorFavoritos() {
    setState(() {
      playasCantabrico.sort((a, b) {
        bool isAFav = misFavoritos.contains(a['nombre']);
        bool isBFav = misFavoritos.contains(b['nombre']);
        if (isAFav && !isBFav) return -1;
        if (!isAFav && isBFav) return 1;
        return 0;
      });
    });
    // AÑADIDO: Guardamos el orden automático en el disco duro
    BeachesStorage.guardar(playasCantabrico);
  }

  Widget _buildGlassContainer({
    required Widget child,
    required Key key,
    bool isFav = false,
  }) {
    return Container(
      key: key,
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isFav
              ? Colors.amberAccent.withValues(alpha: 0.6)
              : Colors.white.withValues(alpha: 0.15),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: child,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset('assets/fondo_playa.jpg', fit: BoxFit.cover),
          ),

          SafeArea(
            child: ReorderableListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              header: Padding(
                padding: const EdgeInsets.only(
                  bottom: 15,
                  left: 5,
                  right: 5,
                  top: 10,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Explorar playas",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    // AQUÍ ESTÁ EL CAMBIO: Los dos botones juntos
                    Row(
                      children: [
                        // BOTÓN DEL MAPA
                        Container(
                          margin: const EdgeInsets.only(
                            right: 8,
                          ), // Separación entre los dos botones
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: IconButton(
                            icon: const Icon(
                              Icons.map_outlined,
                              color: Colors.cyanAccent,
                            ),
                            tooltip: "Ver Mapa",
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) => const MapScreen(),
                                ),
                              );
                            },
                          ),
                        ),
                        // BOTÓN DE LA ESTRELLA (Favoritos)
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.black45,
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(color: Colors.white24),
                          ),
                          child: IconButton(
                            icon: const Icon(
                              Icons.star,
                              color: Colors.amberAccent,
                            ),
                            tooltip: "Ordenar por Favoritos",
                            onPressed: _ordenarPorFavoritos,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              itemCount: playasCantabrico.length,
              onReorder: (oldIndex, newIndex) {
                setState(() {
                  if (newIndex > oldIndex) newIndex -= 1;
                  final playa = playasCantabrico.removeAt(oldIndex);
                  playasCantabrico.insert(newIndex, playa);
                });
                // AÑADIDO: Guardamos el orden manual en el disco duro
                BeachesStorage.guardar(playasCantabrico);
              },
              itemBuilder: (context, index) {
                final playa = playasCantabrico[index];
                bool isFav = misFavoritos.contains(playa['nombre']);

                return _buildGlassContainer(
                  key: ValueKey(playa['nombre']),
                  isFav: isFav,
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 2,
                    ),
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isFav
                            ? Colors.amberAccent.withValues(alpha: 0.2)
                            : Colors.cyanAccent.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        isFav ? Icons.star : Icons.surfing,
                        color: isFav ? Colors.amberAccent : Colors.cyanAccent,
                        size: 20,
                      ),
                    ),
                    title: Row(
                      children: [
                        Flexible(
                          child: Text(
                            playa['nombre'],
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Colors.white,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isFav) ...[
                          const SizedBox(width: 5),
                          const Icon(
                            Icons.star,
                            color: Colors.amberAccent,
                            size: 16,
                          ),
                        ],
                      ],
                    ),
                    subtitle: Text(
                      '${playa['municipio']}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    trailing: const Icon(
                      Icons.drag_handle,
                      color: Colors.white54,
                      size: 20,
                    ),
                    onTap: () async {
                      await Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => DetailScreen(playa: playa),
                        ),
                      );
                      _cargarFavoritos();
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
