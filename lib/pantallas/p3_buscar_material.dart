import 'package:flutter/material.dart';

import '../datos/datos_app.dart';
import '../datos/modelos.dart';
import '../tema/colores.dart';
import '../tema/tema.dart';
import '../widgets/anuncio_lector.dart';
import '../widgets/barra_opciones.dart';
import '../widgets/barra_superior.dart';
import '../widgets/campo_texto.dart';
import '../widgets/estado_vacio.dart';
import '../widgets/tarjeta_anuncio.dart';

/// P3 · Buscar material: catálogo con buscador y filtros (recorrido 2, RF3).
///
/// Cada resultado enseña el nombre, una frase de para qué sirve (R2), el tipo
/// y el estado escrito con su icono (R6). El número de resultados se anuncia
/// con TalkBack cada vez que cambia. Los filtros y lo escrito se conservan al
/// volver de una ficha (4.1).
///
/// Al entrar, TalkBack lee primero el título. Antes leía "8 materiales
/// encontrados" y "Contraído" antes que el título, porque el contador y el
/// desplegable de filtros (ExpansionTile) eran live regions que hablaban
/// nada más aparecer (prueba con TalkBack de la semana 5). Ahora:
/// - El número de resultados solo se anuncia después de buscar o filtrar.
///   El anuncio va sobre toda la pantalla y no sobre el contador, porque con
///   los filtros abiertos el contador queda fuera de la pantalla y TalkBack no
///   lee los cambios de lo que no se ve.
/// - El botón de filtros dice "Contraído" o "Expandido" al pasar por él y al
///   pulsarlo (TalkBack de Samsung no lee el estado "expanded" de Android 16,
///   así que va escrito, como hace el ExpansionTile de Flutter).
class PantallaBuscarMaterial extends StatefulWidget {
  const PantallaBuscarMaterial({super.key});

  @override
  State<PantallaBuscarMaterial> createState() => _PantallaBuscarMaterialState();
}

class _PantallaBuscarMaterialState extends State<PantallaBuscarMaterial> {
  final _busqueda = TextEditingController();
  final _tipos = <TipoCesion>{};
  Categoria? _categoria;
  bool _soloDisponibles = false;
  bool _filtrosAbiertos = false;

  /// Lo que dice TalkBack al abrir o cerrar los filtros. Vacío al entrar.
  String _anuncioFiltros = '';

  /// Si ya se ha buscado o filtrado algo. Hasta entonces TalkBack no anuncia
  /// el número de resultados (se puede leer igualmente pasando por él).
  bool _anunciarResultados = false;

  int get _filtrosActivos => _tipos.length + (_categoria == null ? 0 : 1) + (_soloDisponibles ? 1 : 0);

  /// Cambia la búsqueda o los filtros y vuelve a calcular los resultados.
  void _cambiar(VoidCallback cambio) {
    setState(() {
      cambio();
      _anunciarResultados = true;
    });
  }

  void _abrirOCerrarFiltros() {
    setState(() {
      _filtrosAbiertos = !_filtrosAbiertos;
      _anuncioFiltros = _estadoFiltros;
    });
  }

  String get _estadoFiltros => _filtrosAbiertos ? 'Expandido' : 'Contraído';

  void _quitarFiltros() {
    _cambiar(() {
      _tipos.clear();
      _categoria = null;
      _soloDisponibles = false;
      _busqueda.clear();
    });
  }

  /// Los resultados ya se actualizan al escribir; "Buscar" además cierra el
  /// teclado para que se vea la lista entera.
  void _buscar() {
    FocusScope.of(context).unfocus();
    _cambiar(() {});
  }

  @override
  void dispose() {
    _busqueda.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textos = Theme.of(context).textTheme;
    final resultados = DatosScope.of(context).buscar(
      texto: _busqueda.text,
      tipos: _tipos,
      categoria: _categoria,
      soloDisponibles: _soloDisponibles,
    );
    final cuantos = resultados.length;
    final textoResultados = switch (cuantos) {
      0 => 'No hay materiales con esa búsqueda',
      1 => '1 material encontrado',
      _ => '$cuantos materiales encontrados',
    };

    return Scaffold(
      appBar: barraSuperior(context, 'Buscar material'),
      bottomNavigationBar: const BarraOpciones(actual: SeccionBarra.buscar),
      body: AnuncioLector(
        texto: _anunciarResultados ? textoResultados : '',
        child: ListView(
          padding: const EdgeInsets.all(Espacio.m),
          children: [
            CampoTexto(
              etiqueta: '¿Qué buscas?',
              controlador: _busqueda,
              pista: 'Calculadora, cámara, libro...',
              accionTeclado: TextInputAction.search,
              alCambiar: (_) => _cambiar(() {}),
              alEnviar: (_) => _buscar(),
              alLado: FilledButton.icon(onPressed: _buscar, icon: const Icon(Icons.search), label: const Text('Buscar')),
            ),
            const SizedBox(height: Espacio.m),
            Card(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Botón que abre y cierra los filtros. TalkBack dice si está
                  // "Contraído" o "Expandido" al pasar por él (la pista va al
                  // final) y lo anuncia al pulsarlo. MergeSemantics junta la
                  // pista con el ListTile en un solo elemento.
                  AnuncioLector(
                    texto: _anuncioFiltros,
                    child: MergeSemantics(
                      child: Semantics(
                        button: true,
                        hint: _estadoFiltros,
                        child: ListTile(
                          title: const Text('Filtros'),
                          // La etiqueta explica para qué sirve el control (4.4).
                          subtitle: Text(
                            'Por tipo, categoría y disponibilidad. '
                            '${_filtrosActivos == 0 ? 'Ninguno activo' : 'Activos: $_filtrosActivos'}',
                          ),
                          trailing: Icon(
                            _filtrosAbiertos ? Icons.expand_less : Icons.expand_more,
                            color: _filtrosAbiertos ? ColoresApp.azul : ColoresApp.texto,
                          ),
                          onTap: _abrirOCerrarFiltros,
                        ),
                      ),
                    ),
                  ),
                  if (_filtrosAbiertos)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(Espacio.m, 0, Espacio.m, Espacio.m),
                      child: _filtros(),
                    ),
                ],
              ),
            ),
            const SizedBox(height: Espacio.l),
            Text(textoResultados, style: textos.titleSmall),
            const SizedBox(height: Espacio.s),
            if (cuantos == 0)
              EstadoVacio(
                icono: Icons.search_off,
                texto: 'Prueba con otra palabra o quita algún filtro.',
                textoBoton: 'Quitar filtros',
                iconoBoton: Icons.filter_alt_off,
                alPulsar: _quitarFiltros,
              )
            else
              for (final anuncio in resultados)
                Padding(
                  padding: const EdgeInsets.only(bottom: Espacio.m),
                  child: TarjetaAnuncio(anuncio: anuncio),
                ),
          ],
        ),
      ),
    );
  }

  /// Los filtros de tipo, categoría y disponibilidad (dentro del desplegable).
  Widget _filtros() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _TituloFiltro('Tipo'),
        Wrap(
          spacing: Espacio.s,
          runSpacing: Espacio.s,
          children: [
            for (final tipo in TipoCesion.values)
              FilterChip(
                label: Text(tipo.texto),
                selected: _tipos.contains(tipo),
                onSelected: (marcado) => _cambiar(() {
                  if (marcado) {
                    _tipos.add(tipo);
                  } else {
                    _tipos.remove(tipo);
                  }
                }),
              ),
          ],
        ),
        const _TituloFiltro('Categoría'),
        Wrap(
          spacing: Espacio.s,
          runSpacing: Espacio.s,
          children: [
            for (final categoria in Categoria.values)
              ChoiceChip(
                label: Text(categoria.texto),
                selected: _categoria == categoria,
                onSelected: (marcado) => _cambiar(() => _categoria = marcado ? categoria : null),
              ),
          ],
        ),
        const _TituloFiltro('Disponibilidad'),
        FilterChip(
          label: const Text('Solo los disponibles'),
          selected: _soloDisponibles,
          onSelected: (marcado) => _cambiar(() => _soloDisponibles = marcado),
        ),
        if (_filtrosActivos > 0) ...[
          const SizedBox(height: Espacio.m),
          OutlinedButton.icon(
            onPressed: _quitarFiltros,
            icon: const Icon(Icons.filter_alt_off),
            label: const Text('Quitar filtros'),
          ),
        ],
      ],
    );
  }
}

class _TituloFiltro extends StatelessWidget {
  const _TituloFiltro(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: Espacio.m, bottom: Espacio.s),
      child: Semantics(
        header: true,
        headingLevel: 2,
        container: true,
        child: Text(texto, style: Theme.of(context).textTheme.titleSmall),
      ),
    );
  }
}
