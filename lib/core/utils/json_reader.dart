/// Lectura tolerante de JSON: los números pueden llegar como `int` o
/// `double`, y `null` se conserva como dato desconocido (no se convierte en 0).
extension JsonReader on Map<String, dynamic> {
  String str(String key) => '${this[key]}';

  String? strOrNull(String key) => this[key] as String?;

  int integer(String key) => (this[key] as num).toInt();

  int? intOrNull(String key) => (this[key] as num?)?.toInt();

  double number(String key) => (this[key] as num).toDouble();

  double? numberOrNull(String key) => (this[key] as num?)?.toDouble();

  bool boolean(String key, {bool fallback = false}) =>
      this[key] as bool? ?? fallback;

  List<Map<String, dynamic>> objects(String key) =>
      ((this[key] as List<dynamic>?) ?? const []).cast<Map<String, dynamic>>();

  List<String> strings(String key) =>
      ((this[key] as List<dynamic>?) ?? const []).map((e) => '$e').toList();
}
