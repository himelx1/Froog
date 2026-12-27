class DevicePreset {
  final String brand;
  final String name;
  final double width;
  final double height;
  final double cornerRadius;

  const DevicePreset({
    required this.brand,
    required this.name,
    required this.width,
    required this.height,
    this.cornerRadius = 0.0,
  });

  String get dimensionLabel => '${width.toInt()} × ${height.toInt()}';
}

class DevicePresets {
  DevicePresets._();

  static const List<String> brands = [
    'iPhone',
    'Tecno',
    'Vivo',
    'Oppo',
    'Tablet',
    'Web',
    'Icon',
  ];

  static const List<DevicePreset> all = [
    // iPhone models (SE → 16 Pro Max)
    DevicePreset(brand: 'iPhone', name: 'iPhone SE (3rd)', width: 375, height: 667, cornerRadius: 0),
    DevicePreset(brand: 'iPhone', name: 'iPhone 13 mini', width: 375, height: 812, cornerRadius: 44),
    DevicePreset(brand: 'iPhone', name: 'iPhone 13 / 14', width: 390, height: 844, cornerRadius: 47),
    DevicePreset(brand: 'iPhone', name: 'iPhone 14 Plus', width: 428, height: 926, cornerRadius: 53),
    DevicePreset(brand: 'iPhone', name: 'iPhone 15 / 16', width: 393, height: 852, cornerRadius: 55),
    DevicePreset(brand: 'iPhone', name: 'iPhone 15 / 16 Plus', width: 430, height: 932, cornerRadius: 55),
    DevicePreset(brand: 'iPhone', name: 'iPhone 16 Pro', width: 402, height: 874, cornerRadius: 55),
    DevicePreset(brand: 'iPhone', name: 'iPhone 16 Pro Max', width: 440, height: 956, cornerRadius: 55),

    // Tecno models
    DevicePreset(brand: 'Tecno', name: 'Tecno Spark 20', width: 360, height: 806, cornerRadius: 24),
    DevicePreset(brand: 'Tecno', name: 'Tecno Spark 20 Pro+', width: 393, height: 873, cornerRadius: 32),
    DevicePreset(brand: 'Tecno', name: 'Tecno Camon 30', width: 393, height: 876, cornerRadius: 32),
    DevicePreset(brand: 'Tecno', name: 'Tecno Camon 30 Pro', width: 412, height: 919, cornerRadius: 34),
    DevicePreset(brand: 'Tecno', name: 'Tecno Pova 6 Pro', width: 393, height: 876, cornerRadius: 30),

    // Vivo models
    DevicePreset(brand: 'Vivo', name: 'Vivo Y28 / Y17s', width: 360, height: 806, cornerRadius: 24),
    DevicePreset(brand: 'Vivo', name: 'Vivo Y100', width: 393, height: 873, cornerRadius: 32),
    DevicePreset(brand: 'Vivo', name: 'Vivo V30 / V40', width: 412, height: 915, cornerRadius: 36),
    DevicePreset(brand: 'Vivo', name: 'Vivo X100 Pro', width: 412, height: 924, cornerRadius: 38),

    // Oppo models
    DevicePreset(brand: 'Oppo', name: 'Oppo A38 / A58', width: 360, height: 804, cornerRadius: 24),
    DevicePreset(brand: 'Oppo', name: 'Oppo A78 / A98', width: 393, height: 873, cornerRadius: 30),
    DevicePreset(brand: 'Oppo', name: 'Oppo Reno 11 / 12', width: 393, height: 876, cornerRadius: 34),
    DevicePreset(brand: 'Oppo', name: 'Oppo Find X7', width: 412, height: 919, cornerRadius: 38),

    // Tablet
    DevicePreset(brand: 'Tablet', name: 'iPad mini', width: 744, height: 1133, cornerRadius: 24),
    DevicePreset(brand: 'Tablet', name: 'iPad Air / Pro 11"', width: 834, height: 1194, cornerRadius: 24),
    DevicePreset(brand: 'Tablet', name: 'Android Tablet 10"', width: 800, height: 1280, cornerRadius: 16),

    // Web / Desktop
    DevicePreset(brand: 'Web', name: 'Desktop 1440', width: 1440, height: 900, cornerRadius: 0),
    DevicePreset(brand: 'Web', name: 'Laptop 1280', width: 1280, height: 720, cornerRadius: 0),
    DevicePreset(brand: 'Web', name: 'Full HD 1920', width: 1920, height: 1080, cornerRadius: 0),
    DevicePreset(brand: 'Web', name: 'MacBook 1536', width: 1536, height: 864, cornerRadius: 0),
    DevicePreset(brand: 'Web', name: 'Small Web 1024', width: 1024, height: 768, cornerRadius: 0),

    // Icon & Social artboards
    DevicePreset(brand: 'Icon', name: 'App Icon 512', width: 512, height: 512, cornerRadius: 112),
    DevicePreset(brand: 'Icon', name: 'App Icon 1024', width: 1024, height: 1024, cornerRadius: 224),
    DevicePreset(brand: 'Icon', name: 'Icon Tile 128', width: 128, height: 128, cornerRadius: 16),
    DevicePreset(brand: 'Icon', name: 'Vector Icon 64', width: 64, height: 64, cornerRadius: 8),
  ];

  static List<DevicePreset> byBrand(String brand) =>
      all.where((p) => p.brand == brand).toList();
}
