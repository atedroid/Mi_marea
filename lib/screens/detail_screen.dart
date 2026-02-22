import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:url_launcher/url_launcher.dart'; // AÑADIDO: Para abrir la web de la cámara
import '../services/weather_service.dart';
import '../services/favorites_service.dart';

class DetailScreen extends StatefulWidget {
  final Map<String, dynamic> playa;
  const DetailScreen({super.key, required this.playa});

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {
  Map<String, dynamic>? datosMar;
  bool isLoading = true;
  bool isFav = false;
  int diaSeleccionado = 0;

  @override
  void initState() {
    super.initState();
    _cargarDatos();
    _checkFavorito();
  }

  Future<void> _checkFavorito() async {
    bool fav = await FavoritesService.esFavorito(widget.playa['nombre']);
    if (mounted) {
      setState(() => isFav = fav);
    }
  }

  Future<void> _cargarDatos() async {
    try {
      final datos = await WeatherService.getDatosMaritimos(
        widget.playa['lat'],
        widget.playa['lng'],
      );
      if (mounted) {
        setState(() {
          datosMar = datos;
          isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  // --- AÑADIDO: EL MOTOR INTELIGENTE DE LAS WEBCAMS ---
  Future<void> _abrirWebcam() async {
    // Si tienes el link exacto lo usa, si no, lo busca automáticamente en Google
    final String urlString =
        widget.playa['webcam'] ??
        'https://www.google.com/search?q=webcam+en+directo+playa+${widget.playa['nombre']}';
    final Uri url = Uri.parse(urlString);

    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw Exception('No se pudo abrir el navegador');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo abrir la cámara'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    }
  }

  String _formatearFecha(String fechaIso) {
    try {
      DateTime dt = DateTime.parse(fechaIso);
      List<String> dias = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
      return '${dias[dt.weekday - 1]} ${dt.day}';
    } catch (e) {
      return fechaIso;
    }
  }

  List<FlSpot> _obtenerPuntosMarea() {
    if (diaSeleccionado == 0) {
      return const [
        FlSpot(0, 2.0),
        FlSpot(6, 4.2),
        FlSpot(12, 1.8),
        FlSpot(18, 0.5),
        FlSpot(24, 2.2),
      ];
    }
    if (diaSeleccionado == 1) {
      return const [
        FlSpot(0, 1.5),
        FlSpot(7, 4.0),
        FlSpot(13, 2.0),
        FlSpot(19, 0.8),
        FlSpot(24, 1.8),
      ];
    }
    return const [
      FlSpot(0, 1.0),
      FlSpot(8, 3.8),
      FlSpot(14, 2.2),
      FlSpot(20, 1.0),
      FlSpot(24, 1.5),
    ];
  }

  double _calcularAlturaMareaActual() {
    final now = DateTime.now();
    final double currentHour = now.hour + (now.minute / 60.0);
    final spots = _obtenerPuntosMarea();
    for (int i = 0; i < spots.length - 1; i++) {
      if (currentHour >= spots[i].x && currentHour <= spots[i + 1].x) {
        final x0 = spots[i].x,
            y0 = spots[i].y,
            x1 = spots[i + 1].x,
            y1 = spots[i + 1].y;
        return y0 + (currentHour - x0) * ((y1 - y0) / (x1 - x0));
      }
    }
    return spots.first.y;
  }

  String _obtenerFondoPorOlas(double olas) {
    if (isLoading) {
      return "";
    }
    if (olas < 1.0) {
      return 'https://images.unsplash.com/photo-1505118380757-91f5f5632de0?auto=format&fit=crop&w=800&q=80';
    }
    if (olas < 2.0) {
      return 'assets/fondo_playa.jpg';
    }
    return 'https://images.unsplash.com/photo-1525609004556-c46c7d6cf023?auto=format&fit=crop&w=800&q=80';
  }

  Widget _construirFondoSeguro(double olas) {
    String path = _obtenerFondoPorOlas(olas);
    if (path.isEmpty) {
      return Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF001F3F), Color(0xFF003366)],
          ),
        ),
      );
    }
    if (path.startsWith('assets/')) {
      return Image.asset(
        path,
        key: ValueKey<String>(path),
        fit: BoxFit.cover,
        width: double.infinity,
        height: double.infinity,
      );
    }
    return Image.network(
      path,
      key: ValueKey<String>(path),
      fit: BoxFit.cover,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (c, e, s) => Container(color: const Color(0xFF001F3F)),
    );
  }

  Widget _buildGlassContainer({
    required Widget child,
    double padding = 10,
    bool isHighlighted = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isHighlighted
            ? Colors.cyanAccent.withValues(alpha: 0.2)
            : Colors.black.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isHighlighted
              ? Colors.cyanAccent
              : Colors.white.withValues(alpha: 0.1),
          width: 1.5,
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(15),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Padding(padding: EdgeInsets.all(padding), child: child),
        ),
      ),
    );
  }

  int _calcularPuntuacionPlaya(
    double temp,
    double viento,
    double olas,
    String clima,
  ) {
    double score = 10.0;
    if (temp < 18) {
      score -= 3;
    } else if (temp < 22) {
      score -= 1;
    }
    if (viento > 25) {
      score -= 3;
    } else if (viento > 15) {
      score -= 1.5;
    }
    if (olas > 2.0) {
      score -= 2;
    }
    if (clima.contains("Lluvia") || clima.contains("Nublado")) {
      score -= 2.5;
    }
    if (score < 1) {
      score = 1;
    }
    return score.round();
  }

  String _limpiarEmojis(String texto) {
    return texto.replaceAll(RegExp(r'[☀️⛅🌧️☁️]'), '').trim();
  }

  @override
  Widget build(BuildContext context) {
    String vientoText = "-",
        dirViento = "-",
        amanecer = "-",
        ocaso = "-",
        tempAire = "-",
        tempAgua = "-";
    double olasNum = 0.0, vientoNum = 0.0, uvNum = 0.0;
    String tituloEstado = "CARGANDO...", climaLimpio = "";
    int score = 0;

    final now = DateTime.now();
    final double currentHourDecimal = now.hour + (now.minute / 60.0);
    final double currentTideHeight = _calcularAlturaMareaActual();

    if (datosMar != null &&
        datosMar!['pronostico'] != null &&
        datosMar!['ahora'] != null) {
      final ahora = datosMar!['ahora'];
      final pronostico = datosMar!['pronostico'];
      final diaData = pronostico[diaSeleccionado];

      amanecer = diaData['amanecer'] ?? "-";
      ocaso = diaData['ocaso'] ?? "-";

      if (diaSeleccionado == 0) {
        olasNum = (ahora['olas'] as num?)?.toDouble() ?? 0.0;
        vientoNum = (ahora['viento'] as num?)?.toDouble() ?? 0.0;
        vientoText = vientoNum.toString();
        dirViento = ahora['viento_dir'] ?? "-";
        tempAire = ahora['temp_aire']?.toString() ?? "-";
        tempAgua = ahora['temp_agua']?.toString() ?? "-";
        uvNum = (ahora['uv'] as num?)?.toDouble() ?? 0.0;
        climaLimpio = _limpiarEmojis(ahora['clima_actual'] ?? "");
        tituloEstado = "AHORA MISMO • $climaLimpio";
        score = _calcularPuntuacionPlaya(
          (ahora['temp_aire'] as num?)?.toDouble() ?? 20.0,
          vientoNum,
          olasNum,
          climaLimpio,
        );
      } else {
        olasNum = (diaData['ola_promedio'] as num?)?.toDouble() ?? 0.0;
        vientoNum = (diaData['viento_max'] as num?)?.toDouble() ?? 0.0;
        vientoText = vientoNum.toString();
        dirViento = diaData['viento_dir'] ?? "-";
        tempAire = "${diaData['temp_min']}°/${diaData['temp_max']}";
        tempAgua = diaData['temp_agua']?.toString() ?? "-";
        uvNum = (diaData['uv'] as num?)?.toDouble() ?? 0.0;
        climaLimpio = _limpiarEmojis(diaData['clima'] ?? "");
        tituloEstado =
            "${_formatearFecha(diaData['fecha']).toUpperCase()} • $climaLimpio";
        score = _calcularPuntuacionPlaya(
          (diaData['temp_max'] as num?)?.toDouble() ?? 20.0,
          vientoNum,
          olasNum,
          climaLimpio,
        );
      }
    }

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(
          widget.playa['nombre'],
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
        actions: [
          // --- AÑADIDO: BOTÓN WEBCAM ---
          IconButton(
            icon: const Icon(
              Icons.videocam_outlined,
              color: Colors.black,
              size: 28,
            ),
            tooltip: 'Ver Webcam',
            onPressed: _abrirWebcam,
          ),
          IconButton(
            icon: Icon(
              isFav ? Icons.star : Icons.star_border,
              color: Colors.amberAccent,
              size: 28,
            ),
            onPressed: () async {
              await FavoritesService.toggleFavorito(widget.playa['nombre']);
              _checkFavorito();
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 800),
              child: _construirFondoSeguro(olasNum),
            ),
          ),
          SafeArea(
            child: isLoading
                ? const Center(
                    child: CircularProgressIndicator(color: Colors.cyanAccent),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 0,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildGlassContainer(
                          padding: 10,
                          child: Column(
                            children: [
                              Text(
                                tituloEstado,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  _buildMetric(
                                    Icons.waves,
                                    "$olasNum m",
                                    "Olas",
                                  ),
                                  _buildAnimatedWindMetric(
                                    vientoNum,
                                    "$vientoText km/h",
                                    "Viento",
                                  ),
                                  _buildMetric(
                                    Icons.explore_outlined,
                                    dirViento,
                                    "Dirección",
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceEvenly,
                                children: [
                                  _buildMetric(
                                    Icons.thermostat,
                                    "$tempAire°C",
                                    "Aire",
                                  ),
                                  _buildMetric(
                                    Icons.water_drop,
                                    "$tempAgua°C",
                                    "Agua",
                                  ),
                                  _buildMetric(
                                    Icons.wb_twilight,
                                    "$amanecer / $ocaso",
                                    "Sol",
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: Text(
                            "Mareas",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        _buildGlassContainer(
                          padding: 6,
                          child: SizedBox(
                            height: 90,
                            child: LineChart(
                              LineChartData(
                                minY: 0.0,
                                maxY: 6.0,
                                gridData: FlGridData(
                                  show: true,
                                  drawVerticalLine: false,
                                  getDrawingHorizontalLine: (value) =>
                                      const FlLine(
                                        color: Colors.white10,
                                        strokeWidth: 1,
                                      ),
                                ),
                                titlesData: _buildChartTitles(),
                                borderData: FlBorderData(show: false),
                                lineBarsData: [
                                  LineChartBarData(
                                    spots: _obtenerPuntosMarea(),
                                    isCurved: true,
                                    color: Colors.cyanAccent,
                                    barWidth: 3,
                                    belowBarData: BarAreaData(
                                      show: true,
                                      gradient: LinearGradient(
                                        colors: [
                                          Colors.cyanAccent.withValues(
                                            alpha: 0.4,
                                          ),
                                          Colors.transparent,
                                        ],
                                        begin: Alignment.topCenter,
                                        end: Alignment.bottomCenter,
                                      ),
                                    ),
                                    dotData: const FlDotData(show: true),
                                  ),
                                  if (diaSeleccionado == 0)
                                    LineChartBarData(
                                      spots: [
                                        FlSpot(
                                          currentHourDecimal,
                                          currentTideHeight,
                                        ),
                                      ],
                                      isCurved: false,
                                      color: Colors.redAccent,
                                      barWidth: 0,
                                      dotData: FlDotData(
                                        show: true,
                                        getDotPainter:
                                            (spot, percent, barData, index) =>
                                                FlDotCirclePainter(
                                                  radius: 5,
                                                  color: Colors.redAccent,
                                                  strokeWidth: 2,
                                                  strokeColor: Colors.white,
                                                ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Padding(
                          padding: EdgeInsets.only(left: 4),
                          child: Text(
                            "Previsión",
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ),
                        const SizedBox(height: 2),
                        if (datosMar != null && datosMar!['pronostico'] != null)
                          ...List.generate(datosMar!['pronostico'].length, (
                            index,
                          ) {
                            final dia = datosMar!['pronostico'][index];
                            bool isSelected = diaSeleccionado == index;
                            String climaClean = _limpiarEmojis(
                              dia['clima'] ?? "",
                            );

                            return GestureDetector(
                              onTap: () =>
                                  setState(() => diaSeleccionado = index),
                              child: Padding(
                                padding: const EdgeInsets.only(bottom: 4),
                                child: _buildGlassContainer(
                                  isHighlighted: isSelected,
                                  padding: 8,
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            _formatearFecha(
                                              dia['fecha'],
                                            ).toUpperCase(),
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              fontSize: 12,
                                              color: isSelected
                                                  ? Colors.cyanAccent
                                                  : Colors.white,
                                            ),
                                          ),
                                          Text(
                                            climaClean,
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            "🌊 ${dia['ola_promedio']}m   💨 ${dia['viento_max']} km/h",
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 11,
                                            ),
                                          ),
                                          Text(
                                            "🌡️ ${dia['temp_min']}°/${dia['temp_max']}°   💧 ${dia['temp_agua']}°",
                                            style: const TextStyle(
                                              color: Colors.white70,
                                              fontSize: 10,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        const Spacer(),
                        if (datosMar != null)
                          _buildGlassContainer(
                            padding: 8,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                Column(
                                  children: [
                                    const Text(
                                      "DÍA IDEAL",
                                      style: TextStyle(
                                        color: Colors.white54,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      "$score/10",
                                      style: TextStyle(
                                        color: score >= 7
                                            ? Colors.greenAccent
                                            : (score >= 5
                                                  ? Colors.amberAccent
                                                  : Colors.redAccent),
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  width: 1,
                                  height: 25,
                                  color: Colors.white24,
                                ),
                                Column(
                                  children: [
                                    const Text(
                                      "ÍNDICE UV",
                                      style: TextStyle(
                                        color: Colors.white54,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 1,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      "${uvNum.toInt()}",
                                      style: TextStyle(
                                        color: uvNum > 5
                                            ? Colors.redAccent
                                            : (uvNum >= 3
                                                  ? Colors.amber
                                                  : Colors.greenAccent),
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        const SizedBox(height: 6),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetric(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, size: 22, color: Colors.white),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 9)),
      ],
    );
  }

  Widget _buildAnimatedWindMetric(
    double velocidad,
    String value,
    String label,
  ) {
    return Column(
      children: [
        AnimatedWindIcon(velocidad: velocidad),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 9)),
      ],
    );
  }

  FlTitlesData _buildChartTitles() {
    return FlTitlesData(
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          reservedSize: 22,
          interval: 2.0,
          getTitlesWidget: (value, meta) {
            if (value == 0 || value == 6) {
              return const SizedBox.shrink();
            }
            return Text(
              '${value.toInt()}m',
              style: const TextStyle(color: Colors.white70, fontSize: 9),
            );
          },
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          interval: 6,
          getTitlesWidget: (value, meta) {
            if (value == 24) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(top: 2.0),
              child: Text(
                '${value.toInt()}:00',
                style: const TextStyle(color: Colors.white70, fontSize: 9),
              ),
            );
          },
        ),
      ),
    );
  }
}

class AnimatedWindIcon extends StatefulWidget {
  final double velocidad;
  const AnimatedWindIcon({super.key, required this.velocidad});
  @override
  State<AnimatedWindIcon> createState() => _AnimatedWindIconState();
}

class _AnimatedWindIconState extends State<AnimatedWindIcon>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: widget.velocidad > 20
            ? 800
            : (widget.velocidad > 10 ? 2000 : 4000),
      ),
    )..repeat();
  }

  @override
  void didUpdateWidget(AnimatedWindIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.velocidad != widget.velocidad) {
      _controller.duration = Duration(
        milliseconds: widget.velocidad > 20
            ? 800
            : (widget.velocidad > 10 ? 2000 : 4000),
      );
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: const Icon(Icons.cyclone, size: 22, color: Colors.cyanAccent),
    );
  }
}
