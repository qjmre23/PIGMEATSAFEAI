import 'package:flutter/material.dart';

import '../models/weather_data.dart';

class WeatherCard extends StatelessWidget {
  final WeatherData? weather;
  final String climateRisk;

  const WeatherCard({super.key, required this.weather, required this.climateRisk});

  @override
  Widget build(BuildContext context) {
    final w = weather;
    final scheme = Theme.of(context).colorScheme;

    Color riskColor() => switch (climateRisk) {
          'HIGH' => Colors.red,
          'MODERATE' => Colors.orange,
          'LOW' => Colors.green,
          _ => scheme.outline,
        };

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Weather', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            if (w == null) ...[
              Text('Unavailable', style: TextStyle(color: scheme.outline)),
            ] else ...[
              Text('Temperature: ${w.tempCelsius?.toStringAsFixed(1) ?? '—'}°C'),
              Text('Humidity: ${w.humidityPercent?.toStringAsFixed(0) ?? '—'}%'),
              Text('Condition: ${w.description ?? '—'}'),
              if (w.windSpeed != null) Text('Wind: ${w.windSpeed!.toStringAsFixed(1)} m/s'),
            ],
            const SizedBox(height: 8),
            Row(
              children: [
                const Text('Climate Risk Level: '),
                Text(
                  climateRisk,
                  style: TextStyle(fontWeight: FontWeight.bold, color: riskColor()),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

