import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'notificaciones_test_utils.dart';
import 'package:punto_de_venta/features/corte_caja/application/ports/outbound/corte_caja_gateway.dart';
import 'package:punto_de_venta/features/corte_caja/application/services/gestion_corte_caja.dart';
import 'package:punto_de_venta/features/corte_caja/domain/corte_caja.dart';
import 'package:punto_de_venta/features/corte_caja/infrastructure/adapters/inbound/flutter/corte_caja_page.dart';
import 'package:punto_de_venta/features/corte_caja/infrastructure/adapters/inbound/flutter/corte_caja_widgets.dart';
import 'package:punto_de_venta/features/corte_caja/infrastructure/adapters/inbound/flutter/corte_realizado_page.dart';
import 'package:punto_de_venta/features/corte_caja/infrastructure/adapters/inbound/flutter/detalle_movimientos_page.dart';
import 'package:punto_de_venta/features/corte_caja/infrastructure/adapters/inbound/flutter/historial_cortes_page.dart';

class FakeCorteCajaGateway implements CorteCajaGateway {
  CorteCaja? corteActivo;
  int abrirCorteLlamadas = 0;
  int cerrarCorteLlamadas = 0;
  int consultasCorteActivo = 0;

  @override
  Future<CorteCaja> abrirCorte({
    required int sucursalId,
    required double montoInicial,
  }) async {
    abrirCorteLlamadas++;
    corteActivo = CorteCaja(
      id: 42,
      cajaId: 1,
      sucursalId: sucursalId,
      sucursalNombre: 'Centro',
      usuarioId: 10,
      usuarioNombre: 'María López',
      fechaHoraApertura: DateTime(2026, 10, 1, 9, 0),
      cerrado: false,
      montoInicial: montoInicial,
      totalVentas: 0.0,
      totalAnticipos: 0.0,
      totalLiquidaciones: 0.0,
      totalCancelaciones: 0.0,
      ventasEfectivo: DesgloseMetodoPago(
        totalVentas: 0,
        anticipos: 0,
        liquidaciones: 0,
        cancelaciones: 0,
        subtotalNeto: 0,
        montoInicial: montoInicial,
        totalEsperado: montoInicial,
      ),
      ventasTarjeta: const DesgloseMetodoPago(
        totalVentas: 0,
        anticipos: 0,
        liquidaciones: 0,
        cancelaciones: 0,
        subtotalNeto: 0,
        montoInicial: 0,
        totalEsperado: 0,
      ),
      cancelacionesPedidos: const SeccionCancelaciones(
        totalCancelaciones: 0,
        cancelacionesEfectivo: 0,
        cancelacionesTarjeta: 0,
        detalles: [],
      ),
      totalEfectivo: montoInicial,
      totalTarjeta: 0.0,
      totalEstimado: montoInicial,
      productos: const [],
    );
    return corteActivo!;
  }

  @override
  Future<CorteCaja?> obtenerCorteActivo(int sucursalId) async {
    consultasCorteActivo++;
    return corteActivo;
  }

  @override
  Future<CorteCaja> cerrarCorte({
    required int corteId,
    required double totalReal,
  }) async {
    cerrarCorteLlamadas++;
    final actual = corteActivo!;
    final cerrado = CorteCaja(
      id: actual.id,
      cajaId: actual.cajaId,
      sucursalId: actual.sucursalId,
      sucursalNombre: actual.sucursalNombre,
      usuarioId: actual.usuarioId,
      usuarioNombre: actual.usuarioNombre,
      fechaHoraApertura: actual.fechaHoraApertura,
      fechaHoraCierre: DateTime(2026, 10, 1, 18, 0),
      cerrado: true,
      montoInicial: actual.montoInicial,
      totalVentas: actual.totalVentas,
      totalAnticipos: actual.totalAnticipos,
      totalLiquidaciones: actual.totalLiquidaciones,
      totalCancelaciones: actual.totalCancelaciones,
      ventasEfectivo: actual.ventasEfectivo,
      ventasTarjeta: actual.ventasTarjeta,
      cancelacionesPedidos: actual.cancelacionesPedidos,
      totalEfectivo: actual.totalEfectivo,
      totalTarjeta: actual.totalTarjeta,
      totalEstimado: actual.totalEstimado,
      totalReal: totalReal,
      diferencia: totalReal - actual.efectivoEsperado,
      productos: actual.productos,
    );
    corteActivo = null;
    return cerrado;
  }

  @override
  Future<CorteCaja> consultarCorte(int corteId) async => corteActivo!;

  @override
  Future<List<ResumenCorteCaja>> listarHistorial(
    int sucursalId, {
    int page = 0,
    int size = 20,
  }) async => [];
}

/// Historial con dos cortes cerrados; el detalle tarda hasta que se complete.
class _HistorialFalso extends FakeCorteCajaGateway {
  final respuesta = Completer<CorteCaja>();
  final consultas = <int>[];

  @override
  Future<List<ResumenCorteCaja>> listarHistorial(
    int sucursalId, {
    int page = 0,
    int size = 20,
  }) async => [
    for (final (id, real) in [(9, 994.0), (5, 1240.0)])
      ResumenCorteCaja(
        id: id,
        cajaId: 1,
        sucursalId: sucursalId,
        usuarioId: 5,
        usuarioNombre: 'María López',
        fechaHoraApertura: DateTime(2026, 11, 15, 9),
        fechaHoraCierre: DateTime(2026, 11, 16, 19, 50),
        cerrado: true,
        montoInicial: 200,
        totalVentas: 1000,
        totalEstimado: 994,
        totalReal: real,
        diferencia: real - 994,
      ),
  ];

  @override
  Future<CorteCaja> consultarCorte(int corteId) {
    consultas.add(corteId);
    return respuesta.future;
  }
}

CorteCaja _crearCorteEjemplo() => CorteCaja(
  id: 41,
  cajaId: 1,
  sucursalId: 1,
  sucursalNombre: 'Centro',
  usuarioId: 5,
  usuarioNombre: 'María López',
  fechaHoraApertura: DateTime(2026, 10, 1, 8, 30),
  cerrado: false,
  montoInicial: 200.0,
  totalVentas: 1800.0,
  totalAnticipos: 500.0,
  totalLiquidaciones: 900.0,
  totalCancelaciones: 100.0,
  ventasEfectivo: const DesgloseMetodoPago(
    totalVentas: 1200.0,
    anticipos: 300.0,
    liquidaciones: 500.0,
    cancelaciones: 100.0,
    subtotalNeto: 1900.0,
    montoInicial: 200.0,
    totalEsperado: 2100.0,
  ),
  ventasTarjeta: const DesgloseMetodoPago(
    totalVentas: 600.0,
    anticipos: 200.0,
    liquidaciones: 400.0,
    cancelaciones: 0.0,
    subtotalNeto: 1200.0,
    montoInicial: 0.0,
    totalEsperado: 1200.0,
  ),
  cancelacionesPedidos: SeccionCancelaciones(
    totalCancelaciones: 100.0,
    cancelacionesEfectivo: 100.0,
    cancelacionesTarjeta: 0.0,
    detalles: [
      CancelacionPedido(
        pedidoId: 18,
        folio: 'P-018',
        monto: 100.0,
        metodoPago: 'EFECTIVO',
        tipoPago: 'ANTICIPO',
        fechaHora: DateTime(2026, 10, 1, 14, 0),
      ),
    ],
  ),
  totalEfectivo: 2100.0,
  totalTarjeta: 1200.0,
  totalEstimado: 3300.0,
  productos: const [
    ProductoVendido(
      idProducto: 1,
      nombre: 'Maceta mediana',
      cantidad: 8,
      precioUnitario: 120.0,
      subtotal: 960.0,
      metodoPago: 'TARJETA',
    ),
    ProductoVendido(
      idProducto: 2,
      nombre: 'Jabonero',
      cantidad: 8,
      precioUnitario: 85.0,
      subtotal: 680.0,
    ),
  ],
  pedidos: const [
    PedidoCorte(
      id: 12,
      folio: 'P-012',
      total: 175,
      pagado: 150,
      saldo: 25,
      pagos: [
        PagoPedidoCorte(
          tipoPago: 'ANTICIPO',
          metodoPago: 'EFECTIVO',
          monto: 150,
        ),
      ],
      productos: [
        ProductoPedidoCorte(nombre: 'Tequilero', cantidad: 5, subtotal: 175),
      ],
    ),
  ],
);

void main() {
  group('Corte de caja - Dominio y Caso de uso', () {
    test('Calcula el total neto y efectivo esperado adecuadamente', () {
      final corte = _crearCorteEjemplo();
      expect(corte.totalNetoDia, 3100.0);
      expect(corte.efectivoEsperado, 2100.0);
    });

    test('Validaciones de montos no negativos en GestionCorteCaja', () async {
      final fake = FakeCorteCajaGateway();
      final gestion = GestionCorteCaja(fake);

      expect(
        () => gestion.abrirCorte(sucursalId: 1, montoInicial: -10),
        throwsA(isA<CorteCajaFailure>()),
      );

      expect(
        () => gestion.cerrarCorte(corteId: 1, totalReal: -5),
        throwsA(isA<CorteCajaFailure>()),
      );

      expect(
        () => gestion.cerrarCorte(corteId: 1, totalReal: 0),
        throwsA(isA<CorteCajaFailure>()),
      );
    });
  });

  group('Corte de caja - Widgets', () {
    testWidgetsConNotificaciones(
      'Un cobro avisado recarga la caja sin borrar el efectivo contado',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fake = FakeCorteCajaGateway();
        await fake.abrirCorte(sucursalId: 1, montoInicial: 100);
        final cobros = ValueNotifier<int>(0);
        addTearDown(cobros.dispose);

        await tester.pumpWidget(
          MaterialApp(
            home: CorteCajaPage(
              gestion: GestionCorteCaja(fake),
              sucursalId: 1,
              sucursalNombre: 'Centro',
              esPropietario: true,
              actualizar: cobros,
            ),
          ),
        );
        await tester.pumpAndSettle();
        Finder contado(String texto) => find.byWidgetPredicate(
          (w) => w is TextField && w.controller?.text == texto,
        );
        expect(fake.consultasCorteActivo, 1);
        expect(contado(''), findsOneWidget);

        // Anticipo en otra pantalla: actualiza el esperado y mantiene el campo vacío sin autocompletar.
        await fake.abrirCorte(sucursalId: 1, montoInicial: 250);
        cobros.value++;
        await tester.pump();
        expect(
          find.byType(CircularProgressIndicator),
          findsNothing,
          reason: 'recarga sin quitar lo que se ve',
        );
        await tester.pumpAndSettle();
        expect(fake.consultasCorteActivo, 2);
        expect(contado(''), findsOneWidget);

        // Lo que escribió el cajero se respeta en la siguiente recarga.
        await tester.enterText(contado(''), '300');
        await fake.abrirCorte(sucursalId: 1, montoInicial: 400);
        cobros.value++;
        await tester.pumpAndSettle();
        expect(fake.consultasCorteActivo, 3);
        expect(contado('300'), findsOneWidget);
      },
    );

    testWidgetsConNotificaciones(
      'Muestra pantalla de apertura cuando la caja está cerrada',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fake = FakeCorteCajaGateway()..corteActivo = null;
        final gestion = GestionCorteCaja(fake);
        var ventasRegistradas = 0;

        await tester.pumpWidget(
          MaterialApp(
            home: CorteCajaPage(
              gestion: gestion,
              sucursalId: 1,
              sucursalNombre: 'Centro',
              esPropietario: true,
              onRegistrarVenta: (_) async {
                ventasRegistradas++;
                return true;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Caja cerrada'), findsOneWidget);
        expect(find.text('Abrir turno de caja'), findsOneWidget);
        expect(find.text('Registrar venta'), findsNothing);

        // Abre el turno
        final botonAbrir = find.text('Abrir turno de caja');
        await tester.ensureVisible(botonAbrir);
        await tester.tap(botonAbrir);
        await tester.pumpAndSettle();

        expect(fake.abrirCorteLlamadas, 1);
        expect(find.text('Corte de caja'), findsOneWidget);
        final accesoVentas = find.text('Registrar venta');
        await tester.ensureVisible(accesoVentas);
        await tester.tap(accesoVentas);
        await tester.pumpAndSettle();

        expect(ventasRegistradas, 1);
        expect(fake.consultasCorteActivo, 2);
      },
    );

    testWidgetsConNotificaciones(
      'Muestra resumen del día, revisión de efectivo y badge de diferencia en corte activo',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final fake = FakeCorteCajaGateway()..corteActivo = _crearCorteEjemplo();
        final gestion = GestionCorteCaja(fake);

        await tester.pumpWidget(
          MaterialApp(
            home: CorteCajaPage(
              gestion: gestion,
              sucursalId: 1,
              sucursalNombre: 'Centro',
              esPropietario: true,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Corte de caja'), findsOneWidget);
        expect(find.text('Resumen del día'), findsOneWidget);
        expect(find.text('Revisión de efectivo'), findsOneWidget);
        expect(find.text('Fondo inicial'), findsOneWidget);
        expect(find.text('Efectivo esperado'), findsOneWidget);

        final botonCorte = find.text('Realizar corte');
        await tester.ensureVisible(botonCorte);
        expect(botonCorte, findsOneWidget);

        // Inicia vacío (placeholder 0.00) sin autocompletar el efectivo esperado
        final campoContado = find.byType(TextField);
        expect(tester.widget<TextField>(campoContado).controller?.text, '');
        expect(find.text('Faltante: -\$2,100.00'), findsOneWidget);

        // No permite cerrar el corte si el efectivo contado es 0.00
        await tester.tap(botonCorte);
        await tester.pumpAndSettle();
        expect(fake.cerrarCorteLlamadas, 0);
        expect(
          find.text(
            'El efectivo contado debe ser mayor a \$0.00 para cerrar el corte.',
          ),
          findsWidgets,
        );

        // Al capturar el efectivo contado coincidente, marca sin diferencia
        await tester.enterText(campoContado, '2100.00');
        await tester.pumpAndSettle();
        expect(find.text('Sin diferencia - \$0.00'), findsOneWidget);
      },
    );

    testWidgetsConNotificaciones(
      'el empleado registra ventas desde su caja (HU-05)',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        var abiertas = 0;
        final fake = FakeCorteCajaGateway()..corteActivo = _crearCorteEjemplo();
        await tester.pumpWidget(
          MaterialApp(
            home: CorteCajaPage(
              gestion: GestionCorteCaja(fake),
              sucursalId: 1,
              sucursalNombre: 'Centro',
              esPropietario: false,
              onRegistrarVenta: (_) async {
                abiertas++;
                return false;
              },
            ),
          ),
        );
        await tester.pumpAndSettle();

        final boton = find.text('Registrar venta');
        expect(boton, findsOneWidget);
        await tester.ensureVisible(boton);
        await tester.pumpAndSettle();
        await tester.tap(boton);
        await tester.pumpAndSettle();
        expect(abiertas, 1);
      },
    );

    testWidgetsConNotificaciones(
      'el historial de cortes es visible para propietario y empleado',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        Future<void> abrir({
          required bool propietario,
          CorteCaja? corte,
        }) async {
          final fake = FakeCorteCajaGateway()..corteActivo = corte;
          await tester.pumpWidget(
            MaterialApp(
              home: CorteCajaPage(
                key: UniqueKey(),
                gestion: GestionCorteCaja(fake),
                sucursalId: 1,
                sucursalNombre: 'Centro',
                esPropietario: propietario,
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        // Caja cerrada y abierta: tanto empleado como propietario ven el acceso al historial.
        await abrir(propietario: false);
        expect(find.text('Historial de cortes'), findsOneWidget);
        await abrir(propietario: false, corte: _crearCorteEjemplo());
        expect(find.text('Historial de cortes'), findsOneWidget);
        expect(find.text('Realizar corte'), findsOneWidget);

        await abrir(propietario: true);
        expect(find.text('Historial de cortes'), findsOneWidget);
        await abrir(propietario: true, corte: _crearCorteEjemplo());
        expect(find.text('Historial de cortes'), findsOneWidget);
      },
    );

    testWidgetsConNotificaciones(
      'DetalleMovimientosPage muestra productos y alerta de cancelación',
      (tester) async {
        // Ancho de teléfono: detecta desbordes en las tarjetas de pedidos.
        tester.view.physicalSize = const Size(360, 2400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        final corte = _crearCorteEjemplo();

        await tester.pumpWidget(
          MaterialApp(
            home: DetalleMovimientosPage(corte: corte, esPropietario: true),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Detalle del día'), findsOneWidget);
        expect(find.text('Productos vendidos'), findsOneWidget);
        expect(find.text('Maceta mediana'), findsOneWidget);
        // El producto del pedido no se mezcla con las ventas directas.
        expect(find.text('Jabonero'), findsNothing);
        // Cada producto muestra cómo se cobró.
        Finder etiquetaDe(String producto, String metodo) => find.descendant(
          of: find
              .ancestor(of: find.text(producto), matching: find.byType(Row))
              .first,
          matching: find.text(metodo),
        );
        expect(etiquetaDe('Maceta mediana', 'Tarjeta'), findsOneWidget);
        expect(find.text('Pedidos del turno'), findsOneWidget);
        expect(find.text('P-012'), findsOneWidget);
        expect(find.text('5× Tequilero'), findsOneWidget);
        expect(find.text('Valor del pedido'), findsOneWidget);
        expect(find.text('Resta por cobrar'), findsOneWidget);
        expect(find.text('\$25.00'), findsOneWidget);
        expect(find.text('Anticipo'), findsOneWidget);
        expect(find.text('Efectivo'), findsWidgets);
        expect(find.text('Pedido P-018 cancelado'), findsOneWidget);
        expect(
          find.text('Descontado automáticamente del corte'),
          findsOneWidget,
        );
        expect(find.text('Volver al resumen'), findsOneWidget);
      },
    );

    testWidgetsConNotificaciones(
      'CorteRealizadoPage muestra el respaldo contable del corte',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final corte = _crearCorteEjemplo();

        await tester.pumpWidget(
          MaterialApp(
            home: CorteRealizadoPage(corte: corte, esPropietario: true),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Corte realizado'), findsOneWidget);
        expect(find.text('Tu respaldo contable está listo'), findsOneWidget);
        expect(find.text('Ventas directas'), findsOneWidget);
        expect(find.text('Anticipos de pedidos'), findsOneWidget);
        expect(find.text('Liquidaciones de pedidos'), findsOneWidget);
        expect(find.text('Cancelaciones'), findsOneWidget);
        expect(find.text('Efectivo neto'), findsOneWidget);
        expect(find.text('Tarjeta'), findsOneWidget);
        expect(find.text('Volver a caja'), findsOneWidget);
      },
    );

    testWidgetsConNotificaciones(
      'HistorialCortesPage abre el corte sin oscurecer la pantalla',
      (tester) async {
        tester.view.physicalSize = const Size(800, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final gateway = _HistorialFalso();

        await tester.pumpWidget(
          MaterialApp(
            home: HistorialCortesPage(
              gestion: GestionCorteCaja(gateway),
              sucursalId: 1,
              sucursalNombre: 'Centro',
              esPropietario: true,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('C-000009'), findsOneWidget);
        final barreras = find.byType(ModalBarrier).evaluate().length;

        await tester.tap(find.text('C-000009'));
        await tester.pump();
        // Sin diálogo encima: no hay otra barrera que oscurezca la pantalla y
        // el indicador va dentro de la tarjeta tocada.
        expect(find.byType(ModalBarrier).evaluate().length, barreras);
        expect(find.byType(CircularProgressIndicator), findsOneWidget);
        expect(find.text('Historial de cortes'), findsOneWidget);

        // Mientras se abre, otro toque se ignora.
        await tester.tap(find.text('C-000005'));
        await tester.pump();
        expect(gateway.consultas, [9]);

        gateway.respuesta.complete(_crearCorteEjemplo());
        await tester.pumpAndSettle();
        expect(find.text('Corte realizado'), findsOneWidget);
      },
    );

    testWidgetsConNotificaciones(
      'el bloque del turno avisa si sigue abierto de un día anterior',
      (tester) async {
        Future<void> mostrar(CorteCaja? corte, DateTime ahora) =>
            tester.pumpWidget(
              MaterialApp(
                home: Scaffold(
                  body: CorteTurnoInfo(
                    corte: corte,
                    responsable: 'María López',
                    ahora: ahora,
                  ),
                ),
              ),
            );
        final corte = _crearCorteEjemplo(); // abierto el 1 oct 2026 8:30

        await mostrar(corte, DateTime(2026, 10, 1, 17));
        expect(find.text('TURNO ACTUAL'), findsOneWidget);
        expect(find.text('Turno abierto: 01 oct 2026 08:30'), findsOneWidget);
        expect(find.text('Responsable: María López'), findsOneWidget);
        expect(find.textContaining('sigue abierto'), findsNothing);

        await mostrar(corte, DateTime(2026, 10, 2, 9));
        expect(find.textContaining('desde ayer'), findsOneWidget);

        await mostrar(corte, DateTime(2026, 10, 8, 9));
        expect(find.textContaining('desde hace 7 días'), findsOneWidget);

        // Sin turno: la fecha de hoy.
        await mostrar(null, DateTime(2026, 11, 24, 9));
        expect(find.text('Hoy, 24 nov 2026'), findsOneWidget);
        expect(find.text('Responsable: María López'), findsOneWidget);
        expect(find.textContaining('sigue abierto'), findsNothing);
      },
    );

    test('textoSucursal no repite la palabra Sucursal', () {
      expect(textoSucursal('Centro'), 'Sucursal Centro');
      expect(textoSucursal('Sucursal Lindavista'), 'Sucursal Lindavista');
    });
  });
}
