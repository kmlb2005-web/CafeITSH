class RespuestaHttp {
  final int codigo;
  final String cuerpo;

  const RespuestaHttp(this.codigo, this.cuerpo);

  bool get esCorrecta => codigo >= 200 && codigo < 300;
}
