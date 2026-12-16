// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Courier Bot';

  @override
  String get appTagline => 'Programmez le robot. Livrez le colis.';

  @override
  String get offlineFooter =>
      'La progression est enregistrée sur cet appareil. Le jeu fonctionne hors ligne.';

  @override
  String get language => 'Langue';

  @override
  String progressCount(int done, int total) {
    return '⁦$done / $total⁩';
  }

  @override
  String get tagSolved => 'Résolu';

  @override
  String get tagNotSolved => 'Non résolu';

  @override
  String tagSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count cases',
      one: '$count case',
    );
    return '$_temp0';
  }

  @override
  String tagProcedure(int count) {
    return 'P1 ×$count';
  }

  @override
  String get opensTomorrow => 'Ouvre demain';

  @override
  String opensInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Ouvre dans $days jours',
      one: 'Ouvre dans $days jour',
    );
    return '$_temp0';
  }

  @override
  String levelCardSolved(int number, String title) {
    return 'Niveau $number, $title. Résolu.';
  }

  @override
  String levelCardNotSolved(int number, String title) {
    return 'Niveau $number, $title. Non résolu.';
  }

  @override
  String levelCardLocked(int number, String title, String opens) {
    return 'Niveau $number, $title. Verrouillé. $opens.';
  }

  @override
  String get consentTitle => 'Nous aider à repérer les niveaux peu clairs ?';

  @override
  String get consentBody =>
      'Le jeu aimerait envoyer quelques statistiques anonymes : quels niveaux sont commencés, terminés ou ratés, et combien sont ouverts. Elles aident à repérer les niveaux peu clairs. Rien dans ces statistiques ne dit qui vous êtes, et rien n\'est envoyé sans votre autorisation.';

  @override
  String get consentAllow => 'Autoriser';

  @override
  String get consentDecline => 'Non merci';

  @override
  String get about => 'À propos';

  @override
  String aboutVersion(String version) {
    return 'Version $version';
  }

  @override
  String get aboutPrivacy => 'Confidentialité';

  @override
  String get aboutPrivacyCounts =>
      'Le jeu envoie quelques statistiques anonymes pour aider à repérer les niveaux peu clairs.';

  @override
  String get aboutCountsOn => 'Statistiques anonymes : activées';

  @override
  String get aboutCountsOff => 'Statistiques anonymes : désactivées';

  @override
  String get aboutCountsOffDetail =>
      'Le jeu n\'envoie rien. Activez cette option pour envoyer quelques statistiques anonymes qui aident à repérer les niveaux peu clairs.';

  @override
  String get aboutContact => 'Questions, problèmes ou idées';

  @override
  String get aboutLicences => 'Licences';

  @override
  String aboutPublisher(String publisher) {
    return 'Publié par ⁨$publisher⁩';
  }

  @override
  String get aboutOpensNewTab => 'S\'ouvre dans un nouvel onglet.';

  @override
  String get aboutOpensMail => 'Ouvre votre application de messagerie.';

  @override
  String get backToList => 'Retour à la liste des niveaux';

  @override
  String levelOfCount(int number, int count) {
    return 'Niveau $number sur $count';
  }

  @override
  String get sectionMainShort => 'PRINCIPAL';

  @override
  String get sectionMain => 'Principal';

  @override
  String get sectionProcedure1 => 'Procédure 1';

  @override
  String slotOfSection(int index, String section) {
    return 'Case $index de $section';
  }

  @override
  String slotWithCommand(int index, String command) {
    return 'Case $index, $command';
  }

  @override
  String slotStoppedHere(String command) {
    return '$command — arrêté ici';
  }

  @override
  String slotEmpty(int index) {
    return 'Case $index, vide';
  }

  @override
  String slotEmptyTooltip(int index) {
    return 'Case vide $index';
  }

  @override
  String slotRunningNow(String slot) {
    return '$slot, en cours d\'exécution';
  }

  @override
  String slotFailedHere(String slot) {
    return '$slot, échec ici';
  }

  @override
  String get replaceWith => 'Remplacer par';

  @override
  String get insertBefore => 'Insérer avant';

  @override
  String get insertAfter => 'Insérer après';

  @override
  String get deleteThisCommand => 'Supprimer cette commande';

  @override
  String sectionFull(String section) {
    return '$section est pleine — modifiez une case ou libérez-en une.';
  }

  @override
  String get callP1Explainer =>
      'Appeler P1 exécute toute la ligne P1, à chaque fois.';

  @override
  String programSlotsUsed(String section, int used, int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      used,
      locale: localeName,
      other: '$used cases utilisées sur $limit',
      one: '$used case utilisée sur $limit',
    );
    return '$section : $_temp0';
  }

  @override
  String addCommand(String command) {
    return 'Ajouter $command';
  }

  @override
  String clearSection(String section) {
    return 'Vider $section';
  }

  @override
  String objective(String instruction) {
    return 'Objectif : $instruction';
  }

  @override
  String get hintHidden => 'Indice masqué. Activez-le pour le lire.';

  @override
  String get hint => 'Indice';

  @override
  String get stuckSemantics => 'Bloqué ? Un indice est disponible ci-dessous.';

  @override
  String get stuckText => 'Bloqué ? Il y a un indice pour ce niveau.';

  @override
  String get deliveryComplete => 'Livraison effectuée';

  @override
  String deliveryCompleteSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Livraison effectuée. $count commandes, c\'est le programme le plus court possible.',
      one:
          'Livraison effectuée. $count commande, c\'est le programme le plus court possible.',
    );
    return '$_temp0';
  }

  @override
  String completionShortest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count commandes, impossible de faire plus court.',
      one: '$count commande, impossible de faire plus court.',
    );
    return '$_temp0';
  }

  @override
  String get savingProgress => 'Enregistrement…';

  @override
  String get saveFailed =>
      'Impossible d\'enregistrer la progression sur cet appareil.';

  @override
  String get reviewInvite =>
      'Courier Bot vous plaît ? Une note aide d\'autres joueurs à le découvrir.';

  @override
  String get reviewInviteRate => 'Noter';

  @override
  String get reviewInviteRateHint =>
      'Ouvre la page de la boutique dans un nouvel onglet.';

  @override
  String get reviewInviteDismiss => 'Non merci';

  @override
  String get run => 'Exécuter';

  @override
  String get runAgain => 'Relancer';

  @override
  String get resume => 'Reprendre';

  @override
  String get stop => 'Arrêter';

  @override
  String get next => 'Suivant';

  @override
  String get done => 'Terminé';

  @override
  String get stepBack => 'Reculer d\'une commande';

  @override
  String get stepForward => 'Avancer d\'une commande';

  @override
  String playbackSpeed(String speed) {
    return 'Vitesse : $speed';
  }

  @override
  String playbackSpeedTap(String speed) {
    return 'Vitesse $speed, touchez pour changer';
  }

  @override
  String get speedSlow => 'Lente';

  @override
  String get speedNormal => 'Normale';

  @override
  String get speedFast => 'Rapide';

  @override
  String get commandForward => 'Avancer';

  @override
  String get commandLeft => 'Gauche';

  @override
  String get commandRight => 'Droite';

  @override
  String get commandAction => 'Prendre / Poser';

  @override
  String get commandProcedure1 => 'Appeler P1';

  @override
  String get statusDemo =>
      'Regardez une livraison. Touchez l\'écran pour prendre la main.';

  @override
  String get statusRunning => 'Exécution…';

  @override
  String get statusPausedStopped =>
      'En pause. Avancez pas à pas, modifiez ou relancez.';

  @override
  String get statusNeedsProcedure =>
      'Ajoutez au moins une commande à la Procédure 1.';

  @override
  String statusPausedOnStep(int step, int total) {
    return 'En pause à l\'étape $step sur $total.';
  }

  @override
  String get statusEmpty =>
      'Touchez une commande ci-dessous pour commencer le programme.';

  @override
  String get statusReady => 'Appuyez sur Exécuter pour lancer le programme.';

  @override
  String get outcomeCompleted => 'Livraison effectuée !';

  @override
  String get outcomeBlocked =>
      'Bloqué : un mur ou le bord du plateau est devant.';

  @override
  String get outcomeInvalidAction =>
      'Rien à prendre ni à poser sur cette case.';

  @override
  String get outcomeObjectiveNotMet =>
      'Le programme s\'est terminé avant la livraison du colis.';

  @override
  String get outcomeCarriedInLoop =>
      'Le robot a tourné en boucle sans jamais être déposé.';

  @override
  String get levelTitleStarter014 => 'Tout ce que vous avez';

  @override
  String get levelLineStarter014 =>
      'Le même bloc de quatre pas fait trois des tronçons — tournez entre les appels pour le viser.';

  @override
  String get levelTitleStarter015 => 'Sol glissant';

  @override
  String get levelLineStarter015 =>
      'Les dalles claires sont de la glace. Entrez dessus et le robot continue jusqu\'à ce que la glace s\'arrête.';

  @override
  String get levelTitleStarter016 => 'S\'arrêter à temps';

  @override
  String get levelLineStarter016 =>
      'Une glissade ne finit que là où finit la glace, ou contre un mur. Prévoyez où vous atterrissez.';

  @override
  String get levelTitleStarter017 => 'Deux directions';

  @override
  String get levelLineStarter017 =>
      'La glace garde la direction que vous lui apportez. Prenez un champ vers le bas et un en travers.';

  @override
  String get levelTitleStarter018 => 'Choisissez votre voie';

  @override
  String get levelLineStarter018 =>
      'Deux voies de glace, côte à côte. Une seule dépose le robot là où il faut.';

  @override
  String get levelTitleStarter019 => 'Le tour de la patinoire';

  @override
  String get levelLineStarter019 =>
      'Une glissade et un virage font tout le tour. La glace donne à chaque tronçon une longueur différente.';

  @override
  String get levelTitleStarter020 => 'Glace en zigzag';

  @override
  String get levelLineStarter020 =>
      'Trouvez le pas qui traverse une plaque et vous aligne sur la suivante, puis réutilisez-le.';

  @override
  String get levelTitleStarter021 => 'La longue patinoire';

  @override
  String get levelLineStarter021 =>
      'Trois tours font le tour de la cour. Rentrer de là coûte une commande de plus.';

  @override
  String get levelTitleStarter022 => 'Mauvaise voie';

  @override
  String get levelLineStarter022 =>
      'L\'un de ces champs vous dépose là où vous voulez être. L\'autre non.';

  @override
  String get levelTitleStarter023 => 'Distance de freinage';

  @override
  String get levelLineStarter023 =>
      'Le mur est là où la glissade s\'arrête. Choisissez lequel.';

  @override
  String get levelTitleStarter024 => 'Patinoire et rebelote';

  @override
  String get levelLineStarter024 =>
      'Un pas qui traverse un champ et vous aligne sur le suivant.';

  @override
  String get levelTitleStarter025 => 'Tapis roulant';

  @override
  String get levelLineStarter025 =>
      'Un tapis emporte le robot à sa façon. Il ne le tourne pas : le robot voyage face à la direction par laquelle il est monté.';

  @override
  String get levelTitleStarter026 => 'Tapis en virage';

  @override
  String get levelLineStarter026 =>
      'Les tapis peuvent tourner. Le robot non : il est déposé au bout face à la direction exacte par laquelle il est monté.';

  @override
  String get levelTitleStarter027 => 'Le dépôt';

  @override
  String get levelLineStarter027 =>
      'De la glace sur deux côtés, un tapis sur le troisième, et un pas qui convient aux trois.';

  @override
  String get levelTitleStarter028 => 'Le long côté';

  @override
  String get levelLineStarter028 =>
      'Le tapis longe un côté de la cour. Le parcourir à pied coûte plus que ce que vous avez.';

  @override
  String get levelTitleStarter029 => 'Embranchement';

  @override
  String get levelLineStarter029 =>
      'Deux tapis partent d\'ici. Montez dans le bon sens et aucun virage ne sera nécessaire au bout.';

  @override
  String get levelTitleStarter030 => 'Trajet gratuit';

  @override
  String get levelLineStarter030 =>
      'Un côté de la cour est un tapis. Le pas que vous répétez n\'a que les autres à couvrir.';

  @override
  String get levelTitleStarter031 => 'Deux étages';

  @override
  String get levelLineStarter031 =>
      'Un tapis alimente le suivant. Montez au bon endroit et les deux travaillent pour vous.';

  @override
  String get levelTitleStarter032 => 'Passage de relais';

  @override
  String get levelLineStarter032 =>
      'La glissade finit sur le tapis, et vous y montez de côté. Vous en descendez toujours de côté.';

  @override
  String get levelTitleStarter033 => 'La traversée';

  @override
  String get levelLineStarter033 =>
      'Le mur barre la cour sur toute sa largeur. Le tapis est le seul passage.';

  @override
  String get levelTitleStarter034 => 'Réaménagement de la cour';

  @override
  String get levelLineStarter034 =>
      'Un tapis d\'un côté, une patinoire de l\'autre, et un pas qui convient aux deux.';

  @override
  String get levelTitleStarter035 => 'Pop';

  @override
  String get levelLineStarter035 =>
      'Le ballon n\'est pas un mur. Heurtez-le, il éclate ; le pas suivant passe au travers.';

  @override
  String get levelTitleStarter036 => 'Par-derrière';

  @override
  String get levelLineStarter036 =>
      'L\'éclater n\'est que la moitié du travail. La plateforme n\'est pas dans ce couloir.';

  @override
  String get levelTitleStarter037 => 'Deux ballons';

  @override
  String get levelLineStarter037 =>
      'Chacun coûte une commande avant de coûter la moindre distance.';

  @override
  String get levelTitleStarter038 => 'Éclater depuis la glace';

  @override
  String get levelLineStarter038 =>
      'La glace porte le robot jusqu\'au ballon et le renvoie. Il suffit que cela arrive une fois.';

  @override
  String get levelTitleStarter039 => 'Quai de chargement';

  @override
  String get levelLineStarter039 =>
      'Il y a un tapis de l\'autre côté. Et il va dans votre sens.';

  @override
  String get levelTitleStarter040 => 'Pop, pop';

  @override
  String get levelLineStarter040 =>
      'Heurter, traverser. Les deux mêmes commandes ouvrent l\'un ou l\'autre ballon.';

  @override
  String get levelTitleStarter041 => 'Autour et au travers';

  @override
  String get levelLineStarter041 =>
      'Deux ballons, un coin entre eux, et un pas qui ne couvre qu\'une partie du chemin.';

  @override
  String get levelTitleStarter042 => 'À travers la cour';

  @override
  String get levelLineStarter042 =>
      'De la glace, un tapis et un ballon entre le robot et la plateforme.';

  @override
  String get levelTitleStarter043 => 'Le frein';

  @override
  String get levelLineStarter043 =>
      'Le tapis s\'arrête là où est le ballon. C\'est son seul frein, et il ne sert qu\'une fois.';

  @override
  String get levelTitleStarter044 => 'Deux fois de suite';

  @override
  String get levelLineStarter044 =>
      'Tourner, éclater, avancer. Les trois mêmes commandes couvrent une case ici et cinq sur la glace.';

  @override
  String get levelTitleStarter045 => 'Le plateau tournant';

  @override
  String get levelLineStarter045 =>
      'Le plateau au bout de la voie tourne le robot à son arrivée. Ne dépensez pas de virage à vous.';

  @override
  String get levelTitleStarter046 => 'Un virage que vous gardez';

  @override
  String get levelLineStarter046 =>
      'Tourner vous-même coûte une commande. Le second coin, le plateau le fait pour rien.';

  @override
  String get levelTitleStarter047 => 'Zig, puis zag';

  @override
  String get levelLineStarter047 =>
      'Un plateau tourne à droite et le suivant à gauche, si bien que tout le zigzag va vers l\'avant.';

  @override
  String get levelTitleStarter048 => 'Le même plateau deux fois';

  @override
  String get levelLineStarter048 =>
      'Ce plateau est la seule entrée et la seule sortie du milieu, et il tourne quelle que soit la direction que vous lui apportez.';

  @override
  String get levelTitleStarter049 => 'La glissade tourne';

  @override
  String get levelLineStarter049 =>
      'La glace garde la direction que vous lui avez apportée. Seule la patinoire qui finit sur un plateau vous tourne.';

  @override
  String get levelTitleStarter050 => 'Autour de l\'anneau';

  @override
  String get levelLineStarter050 =>
      'Les plateaux d\'angle rendent le bloc tourné, si bien qu\'un même corps parcourt un côté différent à chaque appel.';

  @override
  String get levelTitleStarter001 => 'Première livraison';

  @override
  String get levelLineStarter001 =>
      'Allez jusqu\'au colis orange. « Prendre / Poser » le ramasse et le dépose sur la plateforme verte.';

  @override
  String get levelTitleStarter002 => 'Au coin';

  @override
  String get levelLineStarter002 =>
      'Prenez le colis orange. Tournez à droite au coin, puis posez-le sur la plateforme verte.';

  @override
  String get levelTitleStarter003 => 'Le chemin long';

  @override
  String get levelLineStarter003 =>
      'Chaque virage est une commande. La route qui paraît la plus courte n\'est pas toujours le programme le plus court.';

  @override
  String get levelTitleStarter004 => 'Comptez-les';

  @override
  String get levelLineStarter004 =>
      'Il n\'y a de place que pour quelques commandes. Dépensez-les là où elles vous mènent le plus loin.';

  @override
  String get levelTitleStarter005 => 'Contourner';

  @override
  String get levelLineStarter005 =>
      'La route directe est bloquée. Servez-vous des virages pour contourner le mur.';

  @override
  String get levelTitleStarter006 => 'Deux portes';

  @override
  String get levelLineStarter006 =>
      'Deux trouées dans le mur, et une seule est sur votre chemin.';

  @override
  String get levelTitleStarter007 => 'Route réutilisable';

  @override
  String get levelLineStarter007 =>
      'Le principal n\'a que 5 cases. Mettez deux « Avancer » dans la Procédure 1, puis appelez P1 trois fois.';

  @override
  String get levelTitleStarter008 => 'Deux rues';

  @override
  String get levelLineStarter008 =>
      'Réutilisez la même procédure de deux pas avant et après le virage.';

  @override
  String get levelTitleStarter009 => 'Le tour du pâté';

  @override
  String get levelLineStarter009 =>
      'Un seul segment réutilisable peut porter le colis sur trois côtés du pâté de maisons.';

  @override
  String get levelTitleStarter010 => 'Marche d\'escalier';

  @override
  String get levelLineStarter010 =>
      'Trouvez un pas de quatre commandes qui finit dans la direction où il a commencé, puis répétez-le trois fois.';

  @override
  String get levelTitleStarter011 => 'Couloirs égaux';

  @override
  String get levelLineStarter011 =>
      'Chaque couloir ouvert a la même longueur. Réutilisez une procédure à travers les virages.';

  @override
  String get levelTitleStarter012 => 'Zigzags';

  @override
  String get levelLineStarter012 =>
      'Chaque long couloir fait deux cases. Comprimez la route à travers les zigzags.';

  @override
  String get levelTitleStarter013 => 'D\'un coin à l\'autre';

  @override
  String get levelLineStarter013 =>
      'Le pas qui vous fait passer un coin vous les fait tous passer.';
}
