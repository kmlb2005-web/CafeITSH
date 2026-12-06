import 'resumen_ia.dart';

class RespuestaChatIa {
  final String respuesta;
  final ResumenIa? resumenContexto;
  final String generadoEn;

  const RespuestaChatIa({
    required this.respuesta,
    required this.resumenContexto,
    required this.generadoEn,
  });

  factory RespuestaChatIa.desdeJson(Map<String, dynamic> json) {
    final resumen = json['resumenContexto'];
    return RespuestaChatIa(
      respuesta: json['respuesta']?.toString() ?? '',
      resumenContexto: resumen is Map<String, dynamic>
          ? ResumenIa.desdeJson(resumen)
          : null,
      generadoEn: json['generadoEn']?.toString() ?? '',
    );
  }
}
