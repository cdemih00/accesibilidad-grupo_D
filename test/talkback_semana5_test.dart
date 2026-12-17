import 'dart:ui' show Tristate;

import 'package:emprestapp/datos/datos_app.dart';
import 'package:emprestapp/datos/modelos.dart';
import 'package:emprestapp/pantallas/p1_crear_cuenta.dart';
import 'package:emprestapp/pantallas/p3_buscar_material.dart';
import 'package:emprestapp/pantallas/p4_detalle_material.dart';
import 'package:emprestapp/pantallas/p5_conversacion.dart';
import 'package:emprestapp/pantallas/p7_publicar_material.dart';
import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';

import 'utilidades.dart';

/// Los problemas que salieron en las pruebas con TalkBack en un Samsung
/// Galaxy A35 (recorrido 2 el 30/11 y recorridos 1 y 3 el 16/12) y que ya
/// están corregidos.
void main() {
  comprobarBotones();
  comprobarPasos();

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

/// Prueba del 16/12: la barra de abajo decía «Publicar, Botón» pero TalkBack
/// no podía activarla. Todo lo que TalkBack anuncia como botón tiene que
/// poder pulsarse desde TalkBack, en todas las pantallas.
void comprobarBotones() {
  for (final MapEntry(key: nombre, value: crearPantalla) in pantallasDeLaApp.entries) {
    testWidgets('$nombre · todo lo que se anuncia como botón se puede activar con TalkBack', (tester) async {
      usarPantallaDeMovil(tester);
      final semantica = tester.ensureSemantics();
      final datos = datosConSesion();
      await tester.pumpWidget(appDePrueba(datos, crearPantalla(datos)));
      await tester.pumpAndSettle();

      final sinAccion = find.semantics
          .byPredicate((nodo) {
            final d = nodo.getSemanticsData();
            return d.flagsCollection.isButton && !d.hasAction(SemanticsAction.tap) && d.flagsCollection.isEnabled != Tristate.isFalse;
          })
          .evaluate()
          .map((nodo) => nodo.label)
          .toList();
      expect(sinAccion, isEmpty, reason: 'Botones que TalkBack no puede activar: $sinAccion');
      semantica.dispose();
    });
  }
}

/// Prueba del 16/12 (recorridos 1 y 3): al cambiar de paso el foco se perdía
/// (en Publicar acababa fuera de la aplicación) y el error del correo se
/// repetía a mitad de escribir.
void comprobarPasos() {
  bool tieneElFoco(WidgetTester tester, String texto) =>
      tester.getSemantics(find.text(texto)).getSemanticsData().flagsCollection.isFocused == Tristate.isTrue;

  testWidgets('P1 · El error del correo no se repite mientras se escribe', (tester) async {
    usarPantallaDeMovil(tester, alto: 2000);
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(appDePrueba(DatosApp(), const PantallaCrearCuenta()));
    await tester.tap(boton('Enviar código'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe tu correo de la universidad.'), findsOneWidget);

    // Al escribir se quita el error y no vuelve con las letras siguientes,
    // aunque la contraseña siga con el suyo. En el móvil, el 17/12, volvía a
    // salir desde la segunda letra porque el formulario lo comprobaba todo.
    for (final escrito in ['p', 'pe', 'pepe@', 'pepe@gmail.com']) {
      await tester.enterText(campo('Correo de la universidad'), escrito);
      await tester.pumpAndSettle();
      expect(find.text('Escribe tu correo de la universidad.'), findsNothing);
      expect(find.textContaining('Ese correo no es de la universidad'), findsNothing);
      expect(anunciosTalkBack().where((a) => a.contains('correo')), isEmpty);
    }

    // Se vuelve a comprobar al pulsar el botón.
    await tester.tap(boton('Enviar código'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Ese correo no es de la universidad'), findsOneWidget);
    semantica.dispose();
  });

  testWidgets('P1 · Al pasar al paso del código, el foco va a su título', (tester) async {
    usarPantallaDeMovil(tester, alto: 2000);
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(appDePrueba(DatosApp(), const PantallaCrearCuenta()));
    await tester.enterText(campo('Correo de la universidad'), 'maria@estudiantes.unileon.es');
    await tester.enterText(campo('Contraseña'), 'contrasena123');
    await tester.tap(boton('Enviar código'));
    await tester.pumpAndSettle();
    expect(tieneElFoco(tester, 'Paso 2 de 2: código de verificación'), isTrue);

    await tester.tap(boton('Cambiar el correo'));
    await tester.pumpAndSettle();
    expect(tieneElFoco(tester, 'Paso 1 de 2: tus datos'), isTrue);
    semantica.dispose();
  });

  testWidgets('P7 · Al entrar no se anuncia el paso y al cambiar de paso el foco va a su título', (tester) async {
    usarPantallaDeMovil(tester, alto: 2000);
    final semantica = tester.ensureSemantics();
    await tester.pumpWidget(appDePrueba(datosConSesion(), const PantallaPublicarMaterial()));
    await tester.pumpAndSettle();
    // Antes "Paso 1 de 3: Fotos" se leía al entrar, antes que el título.
    expect(anunciosTalkBack(), isEmpty);
    expect(tester.getSemantics(find.text('Paso 1 de 3: Fotos')), isSemantics(isHeader: true));

    await tester.tap(boton('Hacer foto'));
    await tester.pumpAndSettle();
    await tester.enterText(campo('Qué se ve en la foto 1'), 'Auriculares negros encima de una mesa');
    await tester.tap(boton('Siguiente'));
    await tester.pumpAndSettle();
    expect(tieneElFoco(tester, 'Paso 2 de 3: Descripción'), isTrue);

    await tester.tap(boton('Anterior'));
    await tester.pumpAndSettle();
    expect(tieneElFoco(tester, 'Paso 1 de 3: Fotos'), isTrue);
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
