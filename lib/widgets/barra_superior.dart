import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../tema/tema.dart';

/// Barra de arriba de las pantallas, con su título.
///
/// Flutter deja crecer el título de la barra solo hasta un 134 % y, si no cabe
/// en una línea, lo corta con "…". Con la letra al 200 % se cortaban los
/// títulos largos, como "Detalles del material", y eso es perder contenido
/// (RNF2). Por eso aquí se mide el título antes de dibujar la barra: si no cabe
/// en una línea, baja a la siguiente y la barra crece lo justo para que se lea
/// entero. Con la letra normal la barra queda como siempre.
///
/// El título es el encabezado de nivel 1 de la pantalla. La AppBar ya lo
/// marca como encabezado, pero sin nivel, y en Android Flutter solo avisa de
/// que algo es un encabezado si tiene nivel. Sin él, TalkBack no decía
/// "Encabezado" (prueba con TalkBack de la semana 5). Por eso se quita el
/// encabezado de la AppBar y se pone aquí, con nivel y con `namesRoute`, que
/// es lo que hace que TalkBack diga el nombre de la pantalla al entrar.
AppBar barraSuperior(BuildContext context, String titulo, {List<Widget>? acciones}) {
  // El ancho que la barra deja al título: la pantalla menos la flecha de atrás
  // (si la hay) y los márgenes, igual que lo reparte la AppBar. Los botones de
  // la derecha no se descuentan, así que con [acciones] el título tiene que ser
  // corto, como "Inicio".
  final hayFlechaAtras = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
  final ancho = MediaQuery.sizeOf(context).width -
      MediaQuery.paddingOf(context).horizontal -
      (hayFlechaAtras ? kToolbarHeight : 0) -
      2 * NavigationToolbar.kMiddleSpacing;

  final medida = TextPainter(
    text: TextSpan(text: titulo, style: Theme.of(context).appBarTheme.titleTextStyle),
    // El mismo límite del 134 % que pone Flutter al título.
    textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.34),
    textDirection: Directionality.of(context),
    maxLines: 3,
  )..layout(maxWidth: math.max(0, ancho));
  final lineas = math.max(1, medida.computeLineMetrics().length);
  final altoTitulo = medida.height;
  medida.dispose();

  return AppBar(
    toolbarHeight: lineas == 1 ? null : math.max(kToolbarHeight, altoTitulo + 2 * Espacio.s),
    excludeHeaderSemantics: true,
    title: Semantics(
      // Igual que la AppBar: en iOS el nombre de la pantalla lo da el encabezado.
      namesRoute: switch (defaultTargetPlatform) {
        TargetPlatform.iOS || TargetPlatform.macOS => null,
        _ => true,
      },
      header: true,
      headingLevel: 1,
      child: Text(titulo, maxLines: lineas, softWrap: lineas > 1),
    ),
    actions: acciones,
  );
}
