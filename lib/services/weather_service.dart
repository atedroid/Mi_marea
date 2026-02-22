import 'dart:convert';
import 'package:http/http.dart' as http;

class WeatherService {
  static Future<Map<String, dynamic>> getDatosMaritimos(
    double lat,
    double lng,
  ) async {
    // CAMBIO: forecast_days=5
    final urlMarine =
        'https://marine-api.open-meteo.com/v1/marine?latitude=$lat&longitude=$lng&hourly=wave_height&timezone=Europe%2FMadrid&forecast_days=5';

    // CAMBIO: forecast_days=5 y añadido temperature_2m_min
    final urlWind =
        'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lng&current=temperature_2m,wind_speed_10m,wind_direction_10m,weather_code&daily=weathercode,windspeed_10m_max,winddirection_10m_dominant,sunrise,sunset,temperature_2m_max,temperature_2m_min,uv_index_max&hourly=surface_temperature&timezone=Europe%2FMadrid&forecast_days=5';

    try {
      final responses = await Future.wait([
        http.get(Uri.parse(urlMarine)),
        http.get(Uri.parse(urlWind)),
      ]);

      if (responses[0].statusCode == 200 && responses[1].statusCode == 200) {
        final marineData = json.decode(responses[0].body);
        final windData = json.decode(responses[1].body);

        final current = windData['current'];
        Map<String, dynamic> datosAhora = {
          'temp_aire': current['temperature_2m'].round(),
          'viento': current['wind_speed_10m'],
          'viento_dir': _gradosALetras(current['wind_direction_10m']),
          'clima_actual': _traducirClima(current['weather_code']),
          'temp_agua':
              windData['hourly']['surface_temperature'][0]?.round() ?? "--",
          'olas': marineData['hourly']['wave_height'][0] ?? 0.0,
          'uv': windData['daily']['uv_index_max'][0] ?? 0.0,
        };

        // CAMBIO: Ahora el bucle da 5 vueltas en lugar de 3
        List<Map<String, dynamic>> pronostico5Dias = [];
        for (int i = 0; i < 5; i++) {
          String horaAmanecer = windData['daily']['sunrise'][i]
              .toString()
              .split('T')
              .last;
          String horaOcaso = windData['daily']['sunset'][i]
              .toString()
              .split('T')
              .last;

          pronostico5Dias.add({
            'fecha': windData['daily']['time'][i],
            'clima': _traducirClima(windData['daily']['weathercode'][i]),
            'viento_max': windData['daily']['windspeed_10m_max'][i],
            'temp_max': windData['daily']['temperature_2m_max'][i].round(),
            'temp_min': windData['daily']['temperature_2m_min'][i]
                .round(), // ¡Nuevo dato!
            'temp_agua':
                windData['hourly']['surface_temperature'][i * 24 + 12]
                    ?.round() ??
                "--",
            'ola_promedio':
                marineData['hourly']['wave_height'][i * 24 + 12] ?? 0.0,
            'uv': windData['daily']['uv_index_max'][i] ?? 0.0,
            'amanecer': horaAmanecer,
            'ocaso': horaOcaso,
          });
        }

        return {
          'ahora': datosAhora,
          'pronostico': pronostico5Dias, // Devolvemos 5 días
        };
      } else {
        throw Exception('Error en API');
      }
    } catch (e) {
      return {};
    }
  }

  static String _gradosALetras(int grados) {
    const direcciones = ['N', 'NE', 'E', 'SE', 'S', 'SO', 'O', 'NO'];
    int index = ((grados / 45) + 0.5).floor() % 8;
    return direcciones[index];
  }

  static String _traducirClima(int code) {
    if (code == 0) return "Despejado ☀️";
    if (code == 1 || code == 2 || code == 3) return "Parcial nublado ⛅";
    if (code >= 51 && code <= 67) return "Lluvia 🌧️";
    return "Nublado ☁️";
  }
}
