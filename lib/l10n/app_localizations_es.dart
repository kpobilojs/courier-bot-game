// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'Courier Bot';

  @override
  String get appTagline => 'Programa el robot. Entrega el paquete.';

  @override
  String get offlineFooter =>
      'El progreso se guarda en este dispositivo. El juego funciona sin conexión.';

  @override
  String get language => 'Idioma';

  @override
  String progressCount(int done, int total) {
    return '⁦$done / $total⁩';
  }

  @override
  String get tagSolved => 'Resuelto';

  @override
  String get tagNotSolved => 'Sin resolver';

  @override
  String tagSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count casillas',
      one: '$count casilla',
    );
    return '$_temp0';
  }

  @override
  String tagProcedure(int count) {
    return 'P1 ×$count';
  }

  @override
  String get opensTomorrow => 'Se abre mañana';

  @override
  String opensInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Se abre en $days días',
      one: 'Se abre en $days día',
    );
    return '$_temp0';
  }

  @override
  String levelCardSolved(int number, String title) {
    return 'Nivel $number, $title. Resuelto.';
  }

  @override
  String levelCardNotSolved(int number, String title) {
    return 'Nivel $number, $title. Sin resolver.';
  }

  @override
  String levelCardLocked(int number, String title, String opens) {
    return 'Nivel $number, $title. Bloqueado. $opens.';
  }

  @override
  String get consentTitle => '¿Nos ayudas a encontrar los niveles poco claros?';

  @override
  String get consentBody =>
      'Al juego le gustaría enviar algunos recuentos anónimos: qué niveles se empiezan, se completan o se fallan, y cuántos están abiertos. Ayudan a encontrar los niveles poco claros. Nada en ellos dice quién eres, y no se envía nada a menos que lo permitas.';

  @override
  String get consentAllow => 'Permitir';

  @override
  String get consentDecline => 'No, gracias';

  @override
  String get about => 'Acerca de';

  @override
  String aboutVersion(String version) {
    return 'Versión $version';
  }

  @override
  String get aboutPrivacy => 'Privacidad';

  @override
  String get aboutPrivacyCounts =>
      'El juego envía algunos recuentos anónimos para ayudar a encontrar niveles poco claros.';

  @override
  String get aboutCountsOn => 'Recuentos anónimos: activados';

  @override
  String get aboutCountsOff => 'Recuentos anónimos: desactivados';

  @override
  String get aboutCountsOffDetail =>
      'El juego no envía nada. Actívalo para enviar algunos recuentos anónimos que ayudan a encontrar niveles poco claros.';

  @override
  String get aboutContact => 'Preguntas, problemas o ideas';

  @override
  String get aboutLicences => 'Licencias';

  @override
  String aboutPublisher(String publisher) {
    return 'Publicado por ⁨$publisher⁩';
  }

  @override
  String get aboutOpensNewTab => 'Se abre en una pestaña nueva.';

  @override
  String get aboutOpensMail => 'Abre tu aplicación de correo.';

  @override
  String get backToList => 'Volver a la lista de niveles';

  @override
  String levelOfCount(int number, int count) {
    return 'Nivel $number de $count';
  }

  @override
  String get sectionMainShort => 'PRINCIPAL';

  @override
  String get sectionMain => 'Principal';

  @override
  String get sectionProcedure1 => 'Procedimiento 1';

  @override
  String slotOfSection(int index, String section) {
    return 'Casilla $index de $section';
  }

  @override
  String slotWithCommand(int index, String command) {
    return 'Casilla $index, $command';
  }

  @override
  String slotStoppedHere(String command) {
    return '$command: se detuvo aquí';
  }

  @override
  String slotEmpty(int index) {
    return 'Casilla $index, vacía';
  }

  @override
  String slotEmptyTooltip(int index) {
    return 'Casilla vacía $index';
  }

  @override
  String slotRunningNow(String slot) {
    return '$slot, ejecutándose ahora';
  }

  @override
  String slotFailedHere(String slot) {
    return '$slot, falló aquí';
  }

  @override
  String get replaceWith => 'Sustituir por';

  @override
  String get insertBefore => 'Insertar antes';

  @override
  String get insertAfter => 'Insertar después';

  @override
  String get deleteThisCommand => 'Eliminar esta orden';

  @override
  String sectionFull(String section) {
    return '$section está llena: cambia una casilla o libera una.';
  }

  @override
  String get callP1Explainer =>
      'Llamar a P1 ejecuta toda la fila P1, cada vez.';

  @override
  String programSlotsUsed(String section, int used, int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      limit,
      locale: localeName,
      other: '$used de $limit casillas ocupadas',
      one: '$used de $limit casilla ocupada',
    );
    return '$section: $_temp0';
  }

  @override
  String addCommand(String command) {
    return 'Añadir $command';
  }

  @override
  String clearSection(String section) {
    return 'Vaciar $section';
  }

  @override
  String objective(String instruction) {
    return 'Objetivo: $instruction';
  }

  @override
  String get hintHidden => 'Pista oculta. Actívala para leerla.';

  @override
  String get hint => 'Pista';

  @override
  String get stuckSemantics => '¿Atascado? Abajo hay una pista.';

  @override
  String get stuckText => '¿Atascado? Hay una pista para este nivel.';

  @override
  String get deliveryComplete => 'Entrega completada';

  @override
  String deliveryCompleteSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Entrega completada. $count órdenes, el programa más corto posible.',
      one: 'Entrega completada. $count orden, el programa más corto posible.',
    );
    return '$_temp0';
  }

  @override
  String completionShortest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count órdenes: no hay programa más corto.',
      one: '$count orden: no hay programa más corto.',
    );
    return '$_temp0';
  }

  @override
  String get savingProgress => 'Guardando progreso…';

  @override
  String get saveFailed =>
      'No se pudo guardar el progreso en este dispositivo.';

  @override
  String get reviewInvite =>
      '¿Te gusta Courier Bot? Una valoración ayuda a otros jugadores a encontrarlo.';

  @override
  String get reviewInviteRate => 'Valorar';

  @override
  String get reviewInviteRateHint =>
      'Abre la página de la tienda en una pestaña nueva.';

  @override
  String get reviewInviteDismiss => 'No, gracias';

  @override
  String get run => 'Ejecutar';

  @override
  String get runAgain => 'Ejecutar otra vez';

  @override
  String get resume => 'Continuar';

  @override
  String get stop => 'Parar';

  @override
  String get next => 'Siguiente';

  @override
  String get done => 'Listo';

  @override
  String get stepBack => 'Retroceder una orden';

  @override
  String get stepForward => 'Avanzar una orden';

  @override
  String playbackSpeed(String speed) {
    return 'Velocidad: $speed';
  }

  @override
  String playbackSpeedTap(String speed) {
    return 'Velocidad $speed, toca para cambiar';
  }

  @override
  String get speedSlow => 'Lenta';

  @override
  String get speedNormal => 'Normal';

  @override
  String get speedFast => 'Rápida';

  @override
  String get commandForward => 'Avanzar';

  @override
  String get commandLeft => 'Izquierda';

  @override
  String get commandRight => 'Derecha';

  @override
  String get commandAction => 'Coger / Dejar';

  @override
  String get commandProcedure1 => 'Llamar a P1';

  @override
  String get statusDemo =>
      'Mira una entrega. Toca la pantalla para tomar el control.';

  @override
  String get statusRunning => 'Ejecutando…';

  @override
  String get statusPausedStopped =>
      'En pausa. Avanza paso a paso, edítalo o ejecútalo otra vez.';

  @override
  String get statusNeedsProcedure =>
      'Añade al menos una orden al Procedimiento 1.';

  @override
  String statusPausedOnStep(int step, int total) {
    return 'En pausa en el paso $step de $total.';
  }

  @override
  String get statusEmpty => 'Toca una orden abajo para empezar el programa.';

  @override
  String get statusReady => 'Pulsa Ejecutar para lanzar el programa.';

  @override
  String get outcomeCompleted => '¡Entrega completada!';

  @override
  String get outcomeBlocked =>
      'Bloqueado: hay un muro o el borde del tablero delante.';

  @override
  String get outcomeInvalidAction =>
      'En esta casilla no hay nada que coger ni dónde dejarlo.';

  @override
  String get outcomeObjectiveNotMet =>
      'El programa terminó antes de entregar el paquete.';

  @override
  String get outcomeCarriedInLoop =>
      'El robot dio vueltas sin parar y nunca se detuvo.';

  @override
  String get levelTitleStarter014 => 'Todo lo que tienes';

  @override
  String get levelLineStarter014 =>
      'El mismo bloque de cuatro pasos cubre tres tramos: gira entre las llamadas para apuntarlo.';

  @override
  String get levelTitleStarter015 => 'Suelo resbaladizo';

  @override
  String get levelLineStarter015 =>
      'Las baldosas claras son hielo. Si entras en ellas, el robot sigue hasta que el hielo se acaba.';

  @override
  String get levelTitleStarter016 => 'Frena a tiempo';

  @override
  String get levelLineStarter016 =>
      'Un deslizamiento acaba donde acaba el hielo, o donde hay un muro. Calcula dónde caes.';

  @override
  String get levelTitleStarter017 => 'Dos direcciones';

  @override
  String get levelLineStarter017 =>
      'El hielo conserva la dirección con la que entraste. Usa un campo hacia abajo y otro a lo ancho.';

  @override
  String get levelTitleStarter018 => 'Elige carril';

  @override
  String get levelLineStarter018 =>
      'Dos carriles de hielo, uno junto al otro. Solo uno deja al robot donde hace falta.';

  @override
  String get levelTitleStarter019 => 'Vuelta a la pista';

  @override
  String get levelLineStarter019 =>
      'Un deslizamiento y un giro son la vuelta entera. El hielo hace cada tramo de un largo distinto.';

  @override
  String get levelTitleStarter020 => 'Hielo en zigzag';

  @override
  String get levelLineStarter020 =>
      'Busca el paso que cruza una placa y te alinea con la siguiente, y reutilízalo.';

  @override
  String get levelTitleStarter021 => 'La pista larga';

  @override
  String get levelLineStarter021 =>
      'Tres vueltas dan la vuelta al patio. Volver a casa desde allí cuesta una orden más.';

  @override
  String get levelTitleStarter022 => 'Carril equivocado';

  @override
  String get levelLineStarter022 =>
      'Uno de estos campos te deja donde quieres estar. El otro no.';

  @override
  String get levelTitleStarter023 => 'Distancia de frenado';

  @override
  String get levelLineStarter023 =>
      'El muro es donde acaba el deslizamiento. Elige qué muro.';

  @override
  String get levelTitleStarter024 => 'Pista y repetir';

  @override
  String get levelLineStarter024 =>
      'Un paso que cruza un campo y te alinea con el siguiente.';

  @override
  String get levelTitleStarter025 => 'Cinta transportadora';

  @override
  String get levelLineStarter025 =>
      'Una cinta lleva al robot a su manera. No lo gira: viaja mirando hacia donde entró.';

  @override
  String get levelTitleStarter026 => 'Cinta en curva';

  @override
  String get levelLineStarter026 =>
      'Las cintas pueden girar. El robot no: lo dejan al final mirando exactamente hacia donde entró.';

  @override
  String get levelTitleStarter027 => 'El depósito';

  @override
  String get levelLineStarter027 =>
      'Hielo en dos lados, una cinta en el tercero y un paso que sirve para los tres.';

  @override
  String get levelTitleStarter028 => 'El lado largo';

  @override
  String get levelLineStarter028 =>
      'La cinta recorre un lado del patio. Recorrerlo a pie cuesta más de lo que tienes.';

  @override
  String get levelTitleStarter029 => 'Bifurcación';

  @override
  String get levelLineStarter029 =>
      'De aquí salen dos cintas. Entra mirando bien y no harás falta girar al final.';

  @override
  String get levelTitleStarter030 => 'Viaje gratis';

  @override
  String get levelLineStarter030 =>
      'Un lado del patio es una cinta. El paso que repitas solo tiene que cubrir los demás.';

  @override
  String get levelTitleStarter031 => 'Dos tramos';

  @override
  String get levelLineStarter031 =>
      'Una cinta alimenta a la siguiente. Entra en el sitio justo y las dos trabajan para ti.';

  @override
  String get levelTitleStarter032 => 'Traspaso';

  @override
  String get levelLineStarter032 =>
      'El deslizamiento acaba en la cinta y subes de lado. Y de lado te bajas.';

  @override
  String get levelTitleStarter033 => 'El cruce';

  @override
  String get levelLineStarter033 =>
      'El muro atraviesa el patio a lo ancho. La cinta es la única manera de pasarlo.';

  @override
  String get levelTitleStarter034 => 'Cambio de patio';

  @override
  String get levelLineStarter034 =>
      'Una cinta por un lado, una pista de hielo por otro y un paso que sirve para ambos.';

  @override
  String get levelTitleStarter035 => 'Pum';

  @override
  String get levelLineStarter035 =>
      'El globo no es un muro. Choca con él y estalla; el paso siguiente pasa a través.';

  @override
  String get levelTitleStarter036 => 'Por detrás';

  @override
  String get levelLineStarter036 =>
      'Reventarlo es solo la mitad. La plataforma no está en ese pasillo.';

  @override
  String get levelTitleStarter037 => 'Dos globos';

  @override
  String get levelLineStarter037 =>
      'Cada uno cuesta una orden antes de costar distancia alguna.';

  @override
  String get levelTitleStarter038 => 'Reventar desde el hielo';

  @override
  String get levelLineStarter038 =>
      'El hielo lleva al robot hasta el globo y lo devuelve. Solo hace falta una vez.';

  @override
  String get levelTitleStarter039 => 'Muelle de carga';

  @override
  String get levelLineStarter039 =>
      'Hay una cinta al otro lado. Y va en tu dirección.';

  @override
  String get levelTitleStarter040 => 'Pum, pum';

  @override
  String get levelLineStarter040 =>
      'Choca y pasa. Las mismas dos órdenes abren cualquiera de los globos.';

  @override
  String get levelTitleStarter041 => 'Rodear y atravesar';

  @override
  String get levelLineStarter041 =>
      'Dos globos, una esquina entre ellos y un paso que solo cubre parte del camino.';

  @override
  String get levelTitleStarter042 => 'A través del patio';

  @override
  String get levelLineStarter042 =>
      'Hielo, una cinta y un globo entre el robot y la plataforma.';

  @override
  String get levelTitleStarter043 => 'El freno';

  @override
  String get levelLineStarter043 =>
      'La cinta se detiene donde está el globo. Es su único freno, y funciona una vez.';

  @override
  String get levelTitleStarter044 => 'Dos veces seguidas';

  @override
  String get levelLineStarter044 =>
      'Gira, revienta, avanza. Las mismas tres órdenes cubren una casilla aquí y cinco por el hielo.';

  @override
  String get levelTitleStarter045 => 'La plataforma giratoria';

  @override
  String get levelLineStarter045 =>
      'La plataforma al final del carril gira al robot cuando llega. No gastes un giro propio.';

  @override
  String get levelTitleStarter046 => 'Un giro que te guardas';

  @override
  String get levelLineStarter046 =>
      'Girar tú cuesta una orden. La segunda esquina la hace la plataforma gratis.';

  @override
  String get levelTitleStarter047 => 'Zig y luego zag';

  @override
  String get levelLineStarter047 =>
      'Una plataforma gira a la derecha y la siguiente a la izquierda, así que todo el zigzag va hacia delante.';

  @override
  String get levelTitleStarter048 => 'La misma plataforma dos veces';

  @override
  String get levelLineStarter048 =>
      'Esa plataforma es la única entrada y salida del centro, y gira con cualquier dirección que le lleves.';

  @override
  String get levelTitleStarter049 => 'El deslizamiento gira';

  @override
  String get levelLineStarter049 =>
      'El hielo conserva la dirección con la que entraste. Solo te gira la pista que acaba en una plataforma.';

  @override
  String get levelTitleStarter050 => 'Alrededor del anillo';

  @override
  String get levelLineStarter050 =>
      'Las plataformas de las esquinas devuelven el bloque girado, así que un mismo cuerpo recorre un lado distinto en cada llamada.';

  @override
  String get levelTitleStarter001 => 'Primera entrega';

  @override
  String get levelLineStarter001 =>
      'Ve hasta el paquete naranja. «Coger / Dejar» lo recoge y lo descarga en la plataforma verde.';

  @override
  String get levelTitleStarter002 => 'Dobla la esquina';

  @override
  String get levelLineStarter002 =>
      'Coge el paquete naranja. Gira a la derecha en la esquina y déjalo en la plataforma verde.';

  @override
  String get levelTitleStarter003 => 'El camino largo';

  @override
  String get levelLineStarter003 =>
      'Cada giro es una orden. La ruta que parece más corta no siempre es el programa más corto.';

  @override
  String get levelTitleStarter004 => 'Cuenta las órdenes';

  @override
  String get levelLineStarter004 =>
      'Solo caben unas cuantas órdenes. Gástalas donde te lleven más lejos.';

  @override
  String get levelTitleStarter005 => 'Rodea el muro';

  @override
  String get levelLineStarter005 =>
      'La ruta directa está bloqueada. Usa giros para llevar el paquete alrededor del muro.';

  @override
  String get levelTitleStarter006 => 'Dos puertas';

  @override
  String get levelLineStarter006 =>
      'Hay dos huecos en el muro, y solo uno te viene de camino.';

  @override
  String get levelTitleStarter007 => 'Ruta reutilizable';

  @override
  String get levelLineStarter007 =>
      'Principal solo tiene 5 casillas. Pon dos «Avanzar» en el Procedimiento 1 y llama a P1 tres veces.';

  @override
  String get levelTitleStarter008 => 'Dos calles';

  @override
  String get levelLineStarter008 =>
      'Reutiliza el mismo procedimiento de dos pasos antes y después del giro.';

  @override
  String get levelTitleStarter009 => 'Alrededor de la manzana';

  @override
  String get levelLineStarter009 =>
      'Un solo tramo reutilizable puede llevar el paquete por tres lados de la manzana.';

  @override
  String get levelTitleStarter010 => 'Escalón';

  @override
  String get levelLineStarter010 =>
      'Encuentra un paso de cuatro órdenes que acabe mirando igual que empezó y repítelo tres veces.';

  @override
  String get levelTitleStarter011 => 'Pasillos iguales';

  @override
  String get levelLineStarter011 =>
      'Todos los pasillos abiertos miden lo mismo. Reutiliza un procedimiento a lo largo de los giros.';

  @override
  String get levelTitleStarter012 => 'Zigzag';

  @override
  String get levelLineStarter012 =>
      'Cada pasillo largo son dos casillas. Comprime la ruta a través del zigzag.';

  @override
  String get levelTitleStarter013 => 'De esquina a esquina';

  @override
  String get levelLineStarter013 =>
      'El paso que te lleva por una esquina te lleva por todas.';
}
