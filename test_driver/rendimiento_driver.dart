import 'package:integration_test/integration_test_driver.dart';

/// Escribe los tiempos de cuadro en build/rendimiento.json.
Future<void> main() => integrationDriver(
  responseDataCallback: (data) =>
      writeResponseData(data, testOutputFilename: 'rendimiento'),
);
