import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

/// Hace que TalkBack lea [texto] cada vez que cambia, sin mover el foco
/// (RNF6). Por ejemplo "Mensaje enviado: ¿Dónde quedamos?" o "3 materiales
/// encontrados".
///
/// Es una "live region" puesta encima de [child]:
/// - Empieza vacía, así que al abrir la pantalla no dice nada. Antes el número
///   de resultados de Buscar se leía nada más entrar, antes que el título
///   (prueba con TalkBack de la semana 5).
/// - No se puede enfocar deslizando, así no se oye dos veces lo que ya está
///   escrito en la pantalla.
///
/// En Android es la forma recomendada de avisar de un cambio, porque los
/// anuncios sueltos (`SemanticsService.announce`) están obsoletos.
class AnuncioLector extends StatelessWidget {
  const AnuncioLector({super.key, required this.texto, required this.child});

  /// Lo que leerá TalkBack. Si está vacío, no dice nada.
  final String texto;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        Positioned.fill(
          child: Semantics(
            container: true,
            liveRegion: true,
            label: texto,
            accessibilityFocusBlockType: AccessibilityFocusBlockType.blockNode,
            child: const SizedBox.expand(),
          ),
        ),
      ],
    );
  }
}
