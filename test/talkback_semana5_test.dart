import 'package:emprestapp/datos/modelos.dart';
import 'package:emprestapp/pantallas/p3_buscar_material.dart';
import 'package:emprestapp/pantallas/p4_detalle_material.dart';
import 'package:emprestapp/pantallas/p5_conversacion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utilidades.dart';

/// Los cuatro problemas que salieron en la primera prueba con TalkBack de la
/// semana 5 (recorrido 2 en un Samsung Galaxy A35) y que ya están corregidos.
void main() {
  testWidgets('P3 · Al entrar no se anuncia nada; el número de resultados se anuncia al buscar', (tester) async {
    usarPantallaDeMovil(tester);
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(appDePrueba(datosConSesion(), const PantallaBuscarMaterial()));
    await tester.pumpAndSettle();
    // Antes se oía "8 materiales encontrados" y "Contraído" antes del título.
    expect(anunciosTalkBack(), isEmpty);

    await tester.enterText(campo('¿Qué buscas?'), 'camara');
    await tester.pumpAndSettle();
    expect(anunciosTalkBack(), ['1 material encontrado']);
    semantica.dispose();
  });

  testWidgets('P3 · El botón de filtros dice si está contraído o expandido', (tester) async {
    usarPantallaDeMovil(tester);
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(appDePrueba(datosConSesion(), const PantallaBuscarMaterial()));
    expect(
      tester.getSemantics(find.text('Filtros')),
      isSemantics(isButton: true, hint: 'Contraído', hasTapAction: true),
    );

    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();
    expect(tester.getSemantics(find.text('Filtros')), isSemantics(hint: 'Expandido'));
    expect(find.widgetWithText(FilterChip, 'Préstamo gratuito'), findsOneWidget);
    expect(anunciosTalkBack(), ['Expandido']);

    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();
    expect(anunciosTalkBack(), ['Contraído']);
    semantica.dispose();
  });

  testWidgets('P3 · Con los filtros abiertos también se anuncia el número de resultados', (tester) async {
    usarPantallaDeMovil(tester);
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(appDePrueba(datosConSesion(), const PantallaBuscarMaterial()));
    await tester.tap(find.text('Filtros'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilterChip, 'Préstamo gratuito'));
    await tester.pumpAndSettle();

    // El contador queda fuera de la pantalla, pero el anuncio no: está sobre
    // toda la pantalla y no dentro de la lista (en el móvil, TalkBack no leía
    // el cambio cuando el anuncio estaba en el contador).
    final anuncio = find.semantics.byLabel(RegExp(r'^\d+ materiales encontrados$'));
    expect(anuncio, findsOneWidget);
    expect(anuncio.evaluate().single.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
    expect(anuncio.evaluate().single.getSemanticsData().flagsCollection.isHidden, isFalse);
    semantica.dispose();
  });

  testWidgets('P5 · Al enviar una respuesta rápida se anuncia y el foco se queda en el botón', (tester) async {
    usarPantallaDeMovil(tester);
    final semantica = tester.ensureSemantics();
    final datos = datosConSesion();
    await tester.pumpWidget(appDePrueba(datos, PantallaConversacion(conversacion: datos.conversaciones.first)));
    await tester.pumpAndSettle();
    expect(anunciosTalkBack(), isEmpty);
    final nodoAntes = tester.getSemantics(boton('¿Dónde quedamos?')).id;

    await tester.tap(boton('¿Dónde quedamos?'));
    await tester.pumpAndSettle();
    expect(anunciosTalkBack(), ['Mensaje enviado: ¿Dónde quedamos?']);
    // Sigue siendo el mismo elemento para TalkBack, así que no pierde el foco.
    // Antes la lista volvía a crear los botones y el foco saltaba a
    // "¿Sigue disponible?".
    expect(tester.getSemantics(boton('¿Dónde quedamos?')).id, nodoAntes);

    // Si se manda otra vez lo mismo, el anuncio se vacía un momento para que
    // TalkBack lo vuelva a leer.
    await tester.tap(boton('¿Dónde quedamos?'));
    await tester.pump();
    expect(anunciosTalkBack(), isEmpty);
    await tester.pumpAndSettle();
    expect(anunciosTalkBack(), ['Mensaje enviado: ¿Dónde quedamos?']);
    semantica.dispose();
  });

  testWidgets('P5 · El mensaje automático de la reserva se ve pero TalkBack no lo repite', (tester) async {
    usarPantallaDeMovil(tester);
    final semantica = tester.ensureSemantics();
    final datos = datosConSesion();
    final anuncio = datos.catalogo.firstWhere((a) => a.estado == EstadoMaterial.disponible);
    datos.reservar(anuncio);
    await tester.pumpWidget(appDePrueba(datos, PantallaConversacion(conversacion: datos.conversacionDe(anuncio))));
    await tester.pumpAndSettle();

    expect(find.textContaining('Reserva confirmada: '), findsOneWidget);
    expect(find.semantics.byLabel(RegExp('Reserva confirmada: ')), findsNothing);
    // La tarjeta de arriba sigue diciendo que la reserva está confirmada.
    expect(find.semantics.byLabel(RegExp('^Reserva confirmada\n')), findsOneWidget);
    semantica.dispose();
  });

  testWidgets('P6 · El fondo del diálogo dice qué cierra', (tester) async {
    usarPantallaDeMovil(tester);
    final semantica = tester.ensureSemantics();
    final datos = datosConSesion();
    await tester.pumpWidget(appDePrueba(datos, PantallaDetalleMaterial(anuncio: datos.catalogo.first)));
    await tester.tap(boton('Reservar'));
    await tester.pumpAndSettle();

    expect(find.bySemanticsLabel('Cerrar el resumen sin reservar'), findsOneWidget);
    semantica.dispose();
  });

  // Problema 5: TalkBack no decía "Encabezado". En Android, Flutter solo marca
  // algo como encabezado si tiene nivel (headingLevel); con header: true solo,
  // el nivel queda en 0 y TalkBack no se entera.
  for (final MapEntry(key: nombre, value: crearPantalla) in pantallasDeLaApp.entries) {
    testWidgets('$nombre · todos los encabezados tienen nivel y el título es el de nivel 1', (tester) async {
      usarPantallaDeMovil(tester);
      final semantica = tester.ensureSemantics();
      final datos = datosConSesion();
      await tester.pumpWidget(appDePrueba(datos, crearPantalla(datos)));
      await tester.pumpAndSettle();

      final encabezados = find.semantics
          .byPredicate((nodo) => nodo.getSemanticsData().flagsCollection.isHeader)
          .evaluate()
          .map((nodo) => (nodo.label, nodo.getSemanticsData().headingLevel))
          .toList();
      expect(encabezados, isNotEmpty);
      expect(encabezados.where((e) => e.$2 == 0), isEmpty, reason: 'Encabezados sin nivel: $encabezados');
      expect(encabezados.where((e) => e.$2 == 1), isNotEmpty, reason: 'Falta el título de nivel 1: $encabezados');
      semantica.dispose();
    });
  }

  testWidgets('P4 · Título de nivel 1, nombre de nivel 2 y apartados de nivel 3', (tester) async {
    // Más alta para que se dibujen todos los apartados de la ficha.
    usarPantallaDeMovil(tester, alto: 2000);
    final semantica = tester.ensureSemantics();
    final datos = datosConSesion();
    final anuncio = datos.catalogo.first;
    await tester.pumpWidget(appDePrueba(datos, PantallaDetalleMaterial(anuncio: anuncio)));
    await tester.pumpAndSettle();

    int nivel(String texto) => tester.getSemantics(find.text(texto)).getSemanticsData().headingLevel;
    expect(nivel('Detalles del material'), 1);
    expect(nivel(anuncio.nombre), 2);
    expect(nivel('Para qué sirve'), 3);
    expect(nivel('Condiciones'), 3);
    semantica.dispose();
  });
}

/// Lo que TalkBack leería por su cuenta, sin que nadie lo toque: las live
/// regions que tienen algo escrito.
List<String> anunciosTalkBack() => find.semantics
    .byPredicate((nodo) => nodo.getSemanticsData().flagsCollection.isLiveRegion && nodo.label.isNotEmpty)
    .evaluate()
    .map((nodo) => nodo.label)
    .toList();
