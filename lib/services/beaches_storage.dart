import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/playas_cantabrico.dart';

class BeachesStorage {
  // Al arrancar, lee el teléfono a ver si habías ordenado, añadido o borrado playas
  static Future<void> inicializar() async {
    final prefs = await SharedPreferences.getInstance();
    final String? guardado = prefs.getString('playas_guardadas');

    if (guardado != null) {
      List<dynamic> lista = json.decode(guardado);
      playasCantabrico.clear(); // Vaciamos la lista por defecto
      playasCantabrico.addAll(
        lista.map((e) => Map<String, dynamic>.from(e)),
      ); // Metemos tu lista personalizada
    }
  }

  // Cada vez que muevas o borres una, llamaremos a esta función para guardar el cambio
  static Future<void> guardar(List<Map<String, dynamic>> playas) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('playas_guardadas', json.encode(playas));
  }
}
