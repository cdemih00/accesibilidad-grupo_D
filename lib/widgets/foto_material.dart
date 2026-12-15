import 'package:flutter/material.dart';

import '../datos/modelos.dart';
import '../tema/colores.dart';
import '../tema/tema.dart';

/// Foto de un anuncio en la ficha (P4). La descripción que escribió el dueño
/// se ve debajo y es lo que lee TalkBack: "Foto 1 de 2: cámara negra..."
/// (R7, RF4, RNF9).
class FotoMaterial extends StatelessWidget {
  const FotoMaterial({super.key, required this.foto, required this.numero, required this.total});

  final Foto foto;
  final int numero;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      image: true,
      label: 'Foto $numero de $total: ${foto.descripcion}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MarcoFoto(imagen: foto.imagen, alto: 176),
          const SizedBox(height: Espacio.s),
          Text(
            foto.descripcion,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: ColoresApp.textoSecundario),
          ),
        ],
      ),
    );
  }
}

/// La imagen de una foto, recortada para llenar el recuadro y con las esquinas
/// redondeadas. No se lee: quien lo usa decide qué tiene que leer TalkBack.
/// Si no hay imagen o no carga, se queda el recuadro gris con un icono.
class MarcoFoto extends StatelessWidget {
  const MarcoFoto({super.key, required this.imagen, this.alto = 176, this.ancho});

  final String? imagen;
  final double alto;
  final double? ancho;

  @override
  Widget build(BuildContext context) {
    final sinImagen = Container(
      color: ColoresApp.separador,
      alignment: Alignment.center,
      child: Icon(Icons.photo_outlined, size: alto * 0.4, color: ColoresApp.textoSecundario),
    );
    return ExcludeSemantics(
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          height: alto,
          width: ancho,
          child: imagen == null
              ? sinImagen
              : Image.asset(
                  imagen!,
                  fit: BoxFit.cover,
                  // En las miniaturas de las listas se decodifica más pequeña
                  // (el doble del recuadro, para que el recorte no pierda
                  // nitidez) en vez de a 1024 px, para no gastar memoria.
                  cacheWidth: ancho == null ? null : (ancho! * 2 * MediaQuery.devicePixelRatioOf(context)).round(),
                  // Mientras carga, el recuadro gris en vez de un hueco en blanco.
                  frameBuilder: (_, hijo, fotograma, sincrona) =>
                      fotograma == null && !sincrona ? const ColoredBox(color: ColoresApp.separador) : hijo,
                  errorBuilder: (_, _, _) => sinImagen,
                ),
        ),
      ),
    );
  }
}
