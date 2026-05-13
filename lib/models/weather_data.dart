class WeatherData {
  final double? tempCelsius;
  final double? humidityPercent;
  final String? description;
  final double? windSpeed;

  const WeatherData({
    this.tempCelsius,
    this.humidityPercent,
    this.description,
    this.windSpeed,
  });

  factory WeatherData.fromJson(Map<String, dynamic> json) => WeatherData(
        tempCelsius: (json['temp_celsius'] as num?)?.toDouble(),
        humidityPercent: (json['humidity_percent'] as num?)?.toDouble(),
        description: json['description'] as String?,
        windSpeed: (json['wind_speed'] as num?)?.toDouble(),
      );

  Map<String, dynamic> toJson() => {
        'temp_celsius': tempCelsius,
        'humidity_percent': humidityPercent,
        'description': description,
        'wind_speed': windSpeed,
      };
}

