import 'package:shared_preferences/shared_preferences.dart';

class FavoritesService {
  static const String _key = 'playas_favoritas';

  // Guardar o quitar una playa de favoritos
  static Future<void> toggleFavorito(String nombrePlaya) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> favoritos = prefs.getStringList(_key) ?? [];

    if (favoritos.contains(nombrePlaya)) {
      favoritos.remove(nombrePlaya);
    } else {
      favoritos.add(nombrePlaya);
    }
    await prefs.setStringList(_key, favoritos);
  }

  // Comprobar si una playa es favorita
  static Future<bool> esFavorito(String nombrePlaya) async {
    final prefs = await SharedPreferences.getInstance();
    List<String> favoritos = prefs.getStringList(_key) ?? [];
    return favoritos.contains(nombrePlaya);
  }

  // Obtener toda la lista
  static Future<List<String>> getFavoritos() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key) ?? [];
  }
}
