// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Courier Bot';

  @override
  String get appTagline => 'Programmiere den Roboter. Liefere das Paket.';

  @override
  String get offlineFooter =>
      'Der Fortschritt wird auf diesem Gerät gespeichert. Das Spiel läuft offline.';

  @override
  String get language => 'Sprache';

  @override
  String progressCount(int done, int total) {
    return '⁦$done / $total⁩';
  }

  @override
  String get tagSolved => 'Gelöst';

  @override
  String get tagNotSolved => 'Ungelöst';

  @override
  String tagSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Slots',
      one: '$count Slot',
    );
    return '$_temp0';
  }

  @override
  String tagProcedure(int count) {
    return 'P1 ×$count';
  }

  @override
  String get opensTomorrow => 'Öffnet morgen';

  @override
  String opensInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Öffnet in $days Tagen',
      one: 'Öffnet in $days Tag',
    );
    return '$_temp0';
  }

  @override
  String levelCardSolved(int number, String title) {
    return 'Level $number, $title. Gelöst.';
  }

  @override
  String levelCardNotSolved(int number, String title) {
    return 'Level $number, $title. Ungelöst.';
  }

  @override
  String levelCardLocked(int number, String title, String opens) {
    return 'Level $number, $title. Gesperrt. $opens.';
  }

  @override
  String get consentTitle => 'Hilfst du, unklare Level zu finden?';

  @override
  String get consentBody =>
      'Das Spiel würde gern ein paar anonyme Statistiken senden: welche Level begonnen, geschafft oder nicht geschafft wurden und wie viele offen sind. Sie helfen, unklare Level zu finden. Nichts darin verrät, wer du bist, und ohne deine Erlaubnis wird nichts gesendet.';

  @override
  String get consentAllow => 'Erlauben';

  @override
  String get consentDecline => 'Nein, danke';

  @override
  String get about => 'Über das Spiel';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutPrivacy => 'Datenschutz';

  @override
  String get aboutPrivacyCounts =>
      'Das Spiel sendet ein paar anonyme Statistiken, damit sich unklare Level finden lassen.';

  @override
  String get aboutCountsOn => 'Anonyme Statistiken: an';

  @override
  String get aboutCountsOff => 'Anonyme Statistiken: aus';

  @override
  String get aboutCountsOffDetail =>
      'Das Spiel sendet nichts. Schalte das ein, um ein paar anonyme Statistiken zu senden, die helfen, unklare Level zu finden.';

  @override
  String get aboutContact => 'Fragen, Probleme oder Ideen';

  @override
  String get aboutLicences => 'Lizenzen';

  @override
  String aboutPublisher(String publisher) {
    return 'Herausgegeben von ⁨$publisher⁩';
  }

  @override
  String get aboutOpensNewTab => 'Öffnet sich in einem neuen Tab.';

  @override
  String get aboutOpensMail => 'Öffnet deine E-Mail-App.';

  @override
  String get backToList => 'Zurück zur Levelliste';

  @override
  String levelOfCount(int number, int count) {
    return 'Level $number von $count';
  }

  @override
  String get sectionMainShort => 'HAUPT';

  @override
  String get sectionMain => 'Hauptprogramm';

  @override
  String get sectionProcedure1 => 'Prozedur 1';

  @override
  String slotOfSection(int index, String section) {
    return '$section, Slot $index';
  }

  @override
  String slotWithCommand(int index, String command) {
    return 'Slot $index, $command';
  }

  @override
  String slotStoppedHere(String command) {
    return '$command — hier gestoppt';
  }

  @override
  String slotEmpty(int index) {
    return 'Slot $index, leer';
  }

  @override
  String slotEmptyTooltip(int index) {
    return 'Leerer Slot $index';
  }

  @override
  String slotRunningNow(String slot) {
    return '$slot, läuft gerade';
  }

  @override
  String slotFailedHere(String slot) {
    return '$slot, hier fehlgeschlagen';
  }

  @override
  String get replaceWith => 'Ersetzen durch';

  @override
  String get insertBefore => 'Davor einfügen';

  @override
  String get insertAfter => 'Danach einfügen';

  @override
  String get deleteThisCommand => 'Diesen Befehl löschen';

  @override
  String sectionFull(String section) {
    return '$section ist voll — ändere einen Slot oder mache einen frei.';
  }

  @override
  String get callP1Explainer =>
      '„P1 aufrufen“ führt jedes Mal die ganze P1-Zeile aus.';

  @override
  String programSlotsUsed(String section, int used, int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      limit,
      locale: localeName,
      other: '$used von $limit Slots belegt',
      one: '$used von $limit Slot belegt',
    );
    return '$section: $_temp0';
  }

  @override
  String addCommand(String command) {
    return '$command hinzufügen';
  }

  @override
  String clearSection(String section) {
    return '$section leeren';
  }

  @override
  String objective(String instruction) {
    return 'Ziel: $instruction';
  }

  @override
  String get hintHidden => 'Tipp, verborgen. Zum Lesen aktivieren.';

  @override
  String get hint => 'Tipp';

  @override
  String get stuckSemantics => 'Steckst du fest? Unten gibt es einen Tipp.';

  @override
  String get stuckText =>
      'Steckst du fest? Für dieses Level gibt es einen Tipp.';

  @override
  String get deliveryComplete => 'Zugestellt';

  @override
  String deliveryCompleteSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Zugestellt. $count Befehle — das ist das kürzestmögliche Programm.',
      one: 'Zugestellt. $count Befehl — das ist das kürzestmögliche Programm.',
    );
    return '$_temp0';
  }

  @override
  String completionShortest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count Befehle — kürzer geht es nicht.',
      one: '$count Befehl — kürzer geht es nicht.',
    );
    return '$_temp0';
  }

  @override
  String get savingProgress => 'Wird gespeichert …';

  @override
  String get saveFailed =>
      'Der Fortschritt konnte auf diesem Gerät nicht gespeichert werden.';

  @override
  String get reviewInvite =>
      'Gefällt dir Courier Bot? Eine Bewertung hilft anderen, das Spiel zu finden.';

  @override
  String get reviewInviteRate => 'Bewerten';

  @override
  String get reviewInviteRateHint =>
      'Öffnet die Store-Seite in einem neuen Tab.';

  @override
  String get reviewInviteDismiss => 'Nein, danke';

  @override
  String get run => 'Start';

  @override
  String get runAgain => 'Neu starten';

  @override
  String get resume => 'Fortsetzen';

  @override
  String get stop => 'Stopp';

  @override
  String get next => 'Weiter';

  @override
  String get done => 'Fertig';

  @override
  String get stepBack => 'Einen Befehl zurück';

  @override
  String get stepForward => 'Einen Befehl vor';

  @override
  String playbackSpeed(String speed) {
    return 'Geschwindigkeit: $speed';
  }

  @override
  String playbackSpeedTap(String speed) {
    return 'Geschwindigkeit $speed, zum Ändern tippen';
  }

  @override
  String get speedSlow => 'Langsam';

  @override
  String get speedNormal => 'Normal';

  @override
  String get speedFast => 'Schnell';

  @override
  String get commandForward => 'Vorwärts';

  @override
  String get commandLeft => 'Links';

  @override
  String get commandRight => 'Rechts';

  @override
  String get commandAction => 'Aufnehmen / Absetzen';

  @override
  String get commandProcedure1 => 'P1 aufrufen';

  @override
  String get statusDemo =>
      'Sieh dir eine Zustellung an. Berühre den Bildschirm, um zu übernehmen.';

  @override
  String get statusRunning => 'Läuft …';

  @override
  String get statusPausedStopped =>
      'Pausiert. Geh Schritt für Schritt durch, ändere es, oder starte neu.';

  @override
  String get statusNeedsProcedure =>
      'Füge Prozedur 1 mindestens einen Befehl hinzu.';

  @override
  String statusPausedOnStep(int step, int total) {
    return 'Pausiert bei Schritt $step von $total.';
  }

  @override
  String get statusEmpty =>
      'Tippe unten auf einen Befehl, um das Programm zu beginnen.';

  @override
  String get statusReady => 'Drücke Start, um das Programm auszuführen.';

  @override
  String get outcomeCompleted => 'Paket zugestellt!';

  @override
  String get outcomeBlocked =>
      'Blockiert: vorn ist eine Wand oder der Spielfeldrand.';

  @override
  String get outcomeInvalidAction =>
      'Auf diesem Feld gibt es nichts aufzunehmen und nichts abzusetzen.';

  @override
  String get outcomeObjectiveNotMet =>
      'Das Programm endete, bevor das Paket zugestellt war.';

  @override
  String get outcomeCarriedInLoop =>
      'Der Roboter wurde im Kreis getragen und nie abgesetzt.';

  @override
  String get levelTitleStarter014 => 'Alles, was du hast';

  @override
  String get levelLineStarter014 =>
      'Derselbe Block aus vier Schritten erledigt drei der Abschnitte — dreh dich zwischen den Aufrufen, um ihn auszurichten.';

  @override
  String get levelTitleStarter015 => 'Glatter Boden';

  @override
  String get levelLineStarter015 =>
      'Die hellen Felder sind Eis. Fährst du darauf, rutscht der Roboter weiter, bis das Eis endet.';

  @override
  String get levelTitleStarter016 => 'Rechtzeitig halten';

  @override
  String get levelLineStarter016 =>
      'Eine Rutschpartie endet nur dort, wo das Eis endet, oder an einer Wand. Plane, wo du zum Stehen kommst.';

  @override
  String get levelTitleStarter017 => 'Zwei Richtungen';

  @override
  String get levelLineStarter017 =>
      'Eis behält die Richtung, mit der du daraufgefahren bist. Nimm die eine Fläche nach unten und die andere quer.';

  @override
  String get levelTitleStarter018 => 'Wähle die Spur';

  @override
  String get levelLineStarter018 =>
      'Zwei Eisspuren nebeneinander. Nur eine davon setzt den Roboter dort ab, wo er hin soll.';

  @override
  String get levelTitleStarter019 => 'Einmal um die Eisbahn';

  @override
  String get levelLineStarter019 =>
      'Eine Rutschpartie und eine Drehung sind die ganze Runde. Das Eis macht jeden Abschnitt unterschiedlich lang.';

  @override
  String get levelTitleStarter020 => 'Zickzack auf dem Eis';

  @override
  String get levelLineStarter020 =>
      'Finde den Schritt, der eine Fläche überquert und dich für die nächste ausrichtet, und verwende ihn wieder.';

  @override
  String get levelTitleStarter021 => 'Die lange Eisbahn';

  @override
  String get levelLineStarter021 =>
      'Drei Runden führen einmal um den Hof. Von dort nach Hause zu kommen kostet einen Befehl mehr.';

  @override
  String get levelTitleStarter022 => 'Falsche Spur';

  @override
  String get levelLineStarter022 =>
      'Eine dieser Flächen setzt dich dort ab, wo du hinwillst. Die andere nicht.';

  @override
  String get levelTitleStarter023 => 'Bremsweg';

  @override
  String get levelLineStarter023 =>
      'Die Wand ist dort, wo die Rutschpartie endet. Wähle, welche Wand.';

  @override
  String get levelTitleStarter024 => 'Eisbahn und noch mal';

  @override
  String get levelLineStarter024 =>
      'Ein Schritt, der eine Fläche überquert und dich für die nächste ausrichtet.';

  @override
  String get levelTitleStarter025 => 'Förderband';

  @override
  String get levelLineStarter025 =>
      'Ein Förderband trägt den Roboter in seine eigene Richtung. Drehen tut es ihn nicht: Er fährt so, wie er aufgefahren ist.';

  @override
  String get levelTitleStarter026 => 'Band mit Kurve';

  @override
  String get levelLineStarter026 =>
      'Bänder können Kurven machen. Der Roboter nicht: Am Ende wird er genau so abgesetzt, wie er aufgefahren ist.';

  @override
  String get levelTitleStarter027 => 'Das Depot';

  @override
  String get levelLineStarter027 =>
      'Eis an zwei Seiten, ein Band an der dritten — und ein Schritt, der auf alle drei passt.';

  @override
  String get levelTitleStarter028 => 'Die lange Seite';

  @override
  String get levelLineStarter028 =>
      'Das Band läuft an einer Seite des Hofes entlang. Diese Seite zu Fuß zu nehmen kostet mehr, als du hast.';

  @override
  String get levelTitleStarter029 => 'Abzweigung';

  @override
  String get levelLineStarter029 =>
      'Von hier gehen zwei Bänder ab. Fahr in der richtigen Richtung auf, dann brauchst du am Ende keine Drehung.';

  @override
  String get levelTitleStarter030 => 'Freie Fahrt';

  @override
  String get levelLineStarter030 =>
      'Eine Seite des Hofes ist ein Band. Der Schritt, den du wiederholst, muss nur die übrigen zurücklegen.';

  @override
  String get levelTitleStarter031 => 'Zwei Stufen';

  @override
  String get levelLineStarter031 =>
      'Ein Band übergibt an das nächste. Fahr an der richtigen Stelle auf, dann arbeiten beide für dich.';

  @override
  String get levelTitleStarter032 => 'Übergabe';

  @override
  String get levelLineStarter032 =>
      'Die Rutschpartie endet auf dem Band, und du fährst seitlich auf. Genauso seitlich kommst du wieder herunter.';

  @override
  String get levelTitleStarter033 => 'Der Übergang';

  @override
  String get levelLineStarter033 =>
      'Die Wand zieht sich über die ganze Breite des Hofes. Das Band ist der einzige Weg hinüber.';

  @override
  String get levelTitleStarter034 => 'Umbau im Hof';

  @override
  String get levelLineStarter034 =>
      'Ein Band an der einen Seite, eine Eisbahn an der anderen — und ein Schritt, der auf beide passt.';

  @override
  String get levelTitleStarter035 => 'Peng';

  @override
  String get levelLineStarter035 =>
      'Der Ballon ist keine Wand. Stoß dagegen, und er platzt; der nächste Schritt geht hindurch.';

  @override
  String get levelTitleStarter036 => 'Von hinten herum';

  @override
  String get levelLineStarter036 =>
      'Ihn platzen zu lassen ist nur die halbe Sache. Die Abladestelle liegt nicht in diesem Korridor.';

  @override
  String get levelTitleStarter037 => 'Zwei Ballons';

  @override
  String get levelLineStarter037 =>
      'Jeder kostet einen Befehl, noch bevor er irgendeine Strecke kostet.';

  @override
  String get levelTitleStarter038 => 'Vom Eis aus platzen lassen';

  @override
  String get levelLineStarter038 =>
      'Das Eis trägt den Roboter zum Ballon und wirft ihn zurück. Das muss nur ein einziges Mal passieren.';

  @override
  String get levelTitleStarter039 => 'Die Laderampe';

  @override
  String get levelLineStarter039 =>
      'Auf der anderen Seite gibt es ein Band. Und es läuft in deine Richtung.';

  @override
  String get levelTitleStarter040 => 'Peng, peng';

  @override
  String get levelLineStarter040 =>
      'Anstoßen, hindurch. Dieselben zwei Befehle öffnen jeden der beiden Ballons.';

  @override
  String get levelTitleStarter041 => 'Herum und hindurch';

  @override
  String get levelLineStarter041 =>
      'Zwei Ballons, eine Ecke dazwischen und ein Schritt, der nur einen Teil des Weges zurücklegt.';

  @override
  String get levelTitleStarter042 => 'Quer über den Hof';

  @override
  String get levelLineStarter042 =>
      'Eis, ein Band und ein Ballon zwischen dem Roboter und der Abladestelle.';

  @override
  String get levelTitleStarter043 => 'Die Bremse';

  @override
  String get levelLineStarter043 =>
      'Das Band hält dort, wo der Ballon ist. Das ist seine einzige Bremse, und sie wirkt genau einmal.';

  @override
  String get levelTitleStarter044 => 'Zweimal hintereinander';

  @override
  String get levelLineStarter044 =>
      'Drehen, platzen lassen, fahren. Dieselben drei Befehle legen hier ein Feld zurück und auf dem Eis fünf.';

  @override
  String get levelTitleStarter045 => 'Die Drehplatte';

  @override
  String get levelLineStarter045 =>
      'Die Platte am Ende der Spur dreht den Roboter, sobald er ankommt. Gib keine eigene Drehung dafür aus.';

  @override
  String get levelTitleStarter046 => 'Eine Drehung bleibt an dir';

  @override
  String get levelLineStarter046 =>
      'Selbst zu drehen kostet einen Befehl. Die zweite Ecke übernimmt die Platte umsonst.';

  @override
  String get levelTitleStarter047 => 'Erst hin, dann her';

  @override
  String get levelLineStarter047 =>
      'Eine Platte dreht nach rechts, die nächste nach links — deshalb geht der ganze Zickzack nur vorwärts.';

  @override
  String get levelTitleStarter048 => 'Dieselbe Platte zweimal';

  @override
  String get levelLineStarter048 =>
      'Diese eine Platte ist der einzige Weg in die Mitte und wieder hinaus, und sie dreht jede Richtung, mit der du ankommst.';

  @override
  String get levelTitleStarter049 => 'Die Rutschpartie dreht dich';

  @override
  String get levelLineStarter049 =>
      'Eis behält die Richtung, mit der du angekommen bist. Nur die Eisbahn, die auf einer Platte endet, dreht dich.';

  @override
  String get levelTitleStarter050 => 'Rund um den Ring';

  @override
  String get levelLineStarter050 =>
      'Die Platten in den Ecken geben den Block gedreht zurück, deshalb läuft derselbe Rumpf bei jedem Aufruf eine andere Seite ab.';

  @override
  String get levelTitleStarter001 => 'Erste Zustellung';

  @override
  String get levelLineStarter001 =>
      'Fahr zum orangefarbenen Paket. „Aufnehmen / Absetzen“ nimmt es auf und lädt es an der grünen Abladestelle ab.';

  @override
  String get levelTitleStarter002 => 'Um die Ecke';

  @override
  String get levelLineStarter002 =>
      'Nimm das orangefarbene Paket auf. Bieg an der Ecke nach rechts ab und setze es an der grünen Abladestelle ab.';

  @override
  String get levelTitleStarter003 => 'Der lange Weg';

  @override
  String get levelLineStarter003 =>
      'Jede Drehung ist ein Befehl. Der Weg, der am kürzesten aussieht, ist nicht immer das kürzeste Programm.';

  @override
  String get levelTitleStarter004 => 'Zähl sie ab';

  @override
  String get levelLineStarter004 =>
      'Es passen nur so viele Befehle hinein. Gib sie dort aus, wo sie dich am weitesten bringen.';

  @override
  String get levelTitleStarter005 => 'Drumherum';

  @override
  String get levelLineStarter005 =>
      'Der direkte Weg ist versperrt. Führe das Paket mit Drehungen um die Wand herum.';

  @override
  String get levelTitleStarter006 => 'Zwei Türen';

  @override
  String get levelLineStarter006 =>
      'Zwei Lücken in der Wand, und nur eine davon liegt auf deinem Weg.';

  @override
  String get levelTitleStarter007 => 'Wiederverwendbarer Weg';

  @override
  String get levelLineStarter007 =>
      'Das Hauptprogramm hat nur 5 Slots. Leg zwei „Vorwärts“ in Prozedur 1 und rufe P1 dreimal auf.';

  @override
  String get levelTitleStarter008 => 'Zwei Straßen';

  @override
  String get levelLineStarter008 =>
      'Verwende dieselbe Prozedur aus zwei Schritten vor und nach der Drehung.';

  @override
  String get levelTitleStarter009 => 'Um den Häuserblock';

  @override
  String get levelLineStarter009 =>
      'Ein einziger wiederverwendbarer Abschnitt trägt das Paket um drei Seiten des Blocks.';

  @override
  String get levelTitleStarter010 => 'Treppenstufe';

  @override
  String get levelLineStarter010 =>
      'Finde einen Schritt aus vier Befehlen, der so endet, wie er begonnen hat, und verwende ihn dreimal.';

  @override
  String get levelTitleStarter011 => 'Gleich lange Korridore';

  @override
  String get levelLineStarter011 =>
      'Jeder offene Korridor ist gleich lang. Verwende durch die Drehungen hindurch eine einzige Prozedur.';

  @override
  String get levelTitleStarter012 => 'Serpentinen';

  @override
  String get levelLineStarter012 =>
      'Jeder lange Korridor ist zwei Felder lang. Verdichte den Weg durch die Serpentinen.';

  @override
  String get levelTitleStarter013 => 'Von Ecke zu Ecke';

  @override
  String get levelLineStarter013 =>
      'Der Schritt, der dich um eine Ecke bringt, bringt dich um alle.';
}
