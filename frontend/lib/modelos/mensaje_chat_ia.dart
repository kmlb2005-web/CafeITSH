class MensajeChatIa {
  final String rol;
  final String contenido;

  const MensajeChatIa({required this.rol, required this.contenido});

  Map<String, dynamic> aJson() => <String, dynamic>{
    'rol': rol,
    'contenido': contenido,
  };
}
