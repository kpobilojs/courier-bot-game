// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get appTitle => 'Courier Bot';

  @override
  String get appTagline => 'Programe o robô. Entregue a encomenda.';

  @override
  String get offlineFooter =>
      'O progresso é guardado neste dispositivo. O jogo funciona sem internet.';

  @override
  String get language => 'Idioma';

  @override
  String progressCount(int done, int total) {
    return '⁦$done / $total⁩';
  }

  @override
  String get tagSolved => 'Resolvido';

  @override
  String get tagNotSolved => 'Por resolver';

  @override
  String tagSlots(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count espaços',
      one: '$count espaço',
    );
    return '$_temp0';
  }

  @override
  String tagProcedure(int count) {
    return 'P1 ×$count';
  }

  @override
  String get opensTomorrow => 'Abre amanhã';

  @override
  String opensInDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Abre em $days dias',
      one: 'Abre em $days dia',
    );
    return '$_temp0';
  }

  @override
  String levelCardSolved(int number, String title) {
    return 'Nível $number, $title. Resolvido.';
  }

  @override
  String levelCardNotSolved(int number, String title) {
    return 'Nível $number, $title. Por resolver.';
  }

  @override
  String levelCardLocked(int number, String title, String opens) {
    return 'Nível $number, $title. Bloqueado. $opens.';
  }

  @override
  String get consentTitle => 'Quer ajudar a encontrar os níveis pouco claros?';

  @override
  String get consentBody =>
      'O jogo gostaria de enviar algumas contagens anónimas: que níveis são iniciados, concluídos ou falhados, e quantos estão abertos. Ajudam a encontrar os níveis pouco claros. Nada nelas diz quem é, e nada é enviado a menos que o permita.';

  @override
  String get consentAllow => 'Permitir';

  @override
  String get consentDecline => 'Não, obrigado';

  @override
  String get about => 'Sobre';

  @override
  String aboutVersion(String version) {
    return 'Versão $version';
  }

  @override
  String get aboutPrivacy => 'Privacidade';

  @override
  String get aboutPrivacyCounts =>
      'O jogo envia algumas contagens anónimas para ajudar a encontrar níveis pouco claros.';

  @override
  String get aboutCountsOn => 'Contagens anónimas: ligadas';

  @override
  String get aboutCountsOff => 'Contagens anónimas: desligadas';

  @override
  String get aboutCountsOffDetail =>
      'O jogo não envia nada. Ligue esta opção para enviar algumas contagens anónimas que ajudam a encontrar níveis pouco claros.';

  @override
  String get aboutContact => 'Dúvidas, problemas ou ideias';

  @override
  String get aboutLicences => 'Licenças';

  @override
  String aboutPublisher(String publisher) {
    return 'Publicado por ⁨$publisher⁩';
  }

  @override
  String get aboutOpensNewTab => 'Abre num novo separador.';

  @override
  String get aboutOpensMail => 'Abre a sua aplicação de e-mail.';

  @override
  String get backToList => 'Voltar à lista de níveis';

  @override
  String levelOfCount(int number, int count) {
    return 'Nível $number de $count';
  }

  @override
  String get sectionMainShort => 'PRINCIPAL';

  @override
  String get sectionMain => 'Principal';

  @override
  String get sectionProcedure1 => 'Procedimento 1';

  @override
  String slotOfSection(int index, String section) {
    return 'Espaço $index de $section';
  }

  @override
  String slotWithCommand(int index, String command) {
    return 'Espaço $index, $command';
  }

  @override
  String slotStoppedHere(String command) {
    return '$command — parou aqui';
  }

  @override
  String slotEmpty(int index) {
    return 'Espaço $index, vazio';
  }

  @override
  String slotEmptyTooltip(int index) {
    return 'Espaço vazio $index';
  }

  @override
  String slotRunningNow(String slot) {
    return '$slot, a executar agora';
  }

  @override
  String slotFailedHere(String slot) {
    return '$slot, falhou aqui';
  }

  @override
  String get replaceWith => 'Substituir por';

  @override
  String get insertBefore => 'Inserir antes';

  @override
  String get insertAfter => 'Inserir depois';

  @override
  String get deleteThisCommand => 'Eliminar este comando';

  @override
  String sectionFull(String section) {
    return '$section está cheio — altere um espaço ou liberte um.';
  }

  @override
  String get callP1Explainer => 'Chamar P1 executa toda a linha P1, sempre.';

  @override
  String programSlotsUsed(String section, int used, int limit) {
    String _temp0 = intl.Intl.pluralLogic(
      limit,
      locale: localeName,
      other: '$used de $limit espaços ocupados',
      one: '$used de $limit espaço ocupado',
    );
    return '$section: $_temp0';
  }

  @override
  String addCommand(String command) {
    return 'Adicionar $command';
  }

  @override
  String clearSection(String section) {
    return 'Limpar $section';
  }

  @override
  String objective(String instruction) {
    return 'Objetivo: $instruction';
  }

  @override
  String get hintHidden => 'Dica escondida. Ative para a ler.';

  @override
  String get hint => 'Dica';

  @override
  String get stuckSemantics => 'Preso? Há uma dica em baixo.';

  @override
  String get stuckText => 'Preso? Há uma dica para este nível.';

  @override
  String get deliveryComplete => 'Entrega concluída';

  @override
  String deliveryCompleteSemantics(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          'Entrega concluída. $count comandos, o programa mais curto possível.',
      one: 'Entrega concluída. $count comando, o programa mais curto possível.',
    );
    return '$_temp0';
  }

  @override
  String completionShortest(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count comandos — não há programa mais curto.',
      one: '$count comando — não há programa mais curto.',
    );
    return '$_temp0';
  }

  @override
  String get savingProgress => 'A guardar…';

  @override
  String get saveFailed =>
      'Não foi possível guardar o progresso neste dispositivo.';

  @override
  String get reviewInvite =>
      'Está a gostar do Courier Bot? Uma avaliação ajuda outros jogadores a encontrá-lo.';

  @override
  String get reviewInviteRate => 'Avaliar';

  @override
  String get reviewInviteRateHint =>
      'Abre a página da loja num novo separador.';

  @override
  String get reviewInviteDismiss => 'Não, obrigado';

  @override
  String get run => 'Executar';

  @override
  String get runAgain => 'Executar de novo';

  @override
  String get resume => 'Continuar';

  @override
  String get stop => 'Parar';

  @override
  String get next => 'Seguinte';

  @override
  String get done => 'Concluído';

  @override
  String get stepBack => 'Recuar um comando';

  @override
  String get stepForward => 'Avançar um comando';

  @override
  String playbackSpeed(String speed) {
    return 'Velocidade: $speed';
  }

  @override
  String playbackSpeedTap(String speed) {
    return 'Velocidade $speed, toque para mudar';
  }

  @override
  String get speedSlow => 'Lenta';

  @override
  String get speedNormal => 'Normal';

  @override
  String get speedFast => 'Rápida';

  @override
  String get commandForward => 'Avançar';

  @override
  String get commandLeft => 'Esquerda';

  @override
  String get commandRight => 'Direita';

  @override
  String get commandAction => 'Pegar / Largar';

  @override
  String get commandProcedure1 => 'Chamar P1';

  @override
  String get statusDemo =>
      'Veja uma entrega. Toque no ecrã para assumir o controlo.';

  @override
  String get statusRunning => 'A executar…';

  @override
  String get statusPausedStopped =>
      'Em pausa. Avance passo a passo, edite ou execute de novo.';

  @override
  String get statusNeedsProcedure =>
      'Adicione pelo menos um comando ao Procedimento 1.';

  @override
  String statusPausedOnStep(int step, int total) {
    return 'Em pausa no passo $step de $total.';
  }

  @override
  String get statusEmpty =>
      'Toque num comando em baixo para começar o programa.';

  @override
  String get statusReady => 'Prima Executar para correr o programa.';

  @override
  String get outcomeCompleted => 'Entrega concluída!';

  @override
  String get outcomeBlocked =>
      'Bloqueado: há uma parede ou o limite do tabuleiro à frente.';

  @override
  String get outcomeInvalidAction =>
      'Nada para pegar nem onde largar nesta casa.';

  @override
  String get outcomeObjectiveNotMet =>
      'O programa terminou antes de a encomenda ser entregue.';

  @override
  String get outcomeCarriedInLoop =>
      'O robô andou às voltas e nunca foi pousado.';

  @override
  String get levelTitleStarter014 => 'Tudo o que tem';

  @override
  String get levelLineStarter014 =>
      'O mesmo bloco de quatro passos faz três dos troços — vire entre as chamadas para o apontar.';

  @override
  String get levelTitleStarter015 => 'Chão escorregadio';

  @override
  String get levelLineStarter015 =>
      'As placas claras são gelo. Entre nelas e o robô continua até o gelo acabar.';

  @override
  String get levelTitleStarter016 => 'Parar a tempo';

  @override
  String get levelLineStarter016 =>
      'Uma derrapagem só acaba onde o gelo acaba, ou numa parede. Calcule onde vai parar.';

  @override
  String get levelTitleStarter017 => 'Duas direções';

  @override
  String get levelLineStarter017 =>
      'O gelo mantém a direção com que lá entrou. Use um campo a descer e outro ao través.';

  @override
  String get levelTitleStarter018 => 'Escolha a faixa';

  @override
  String get levelLineStarter018 =>
      'Duas faixas de gelo, lado a lado. Só uma deixa o robô onde é preciso.';

  @override
  String get levelTitleStarter019 => 'Volta ao ringue';

  @override
  String get levelLineStarter019 =>
      'Uma derrapagem e uma viragem são a volta inteira. O gelo dá a cada troço um comprimento diferente.';

  @override
  String get levelTitleStarter020 => 'Gelo em ziguezague';

  @override
  String get levelLineStarter020 =>
      'Encontre o passo que atravessa uma placa e o alinha com a seguinte, e reutilize-o.';

  @override
  String get levelTitleStarter021 => 'O ringue longo';

  @override
  String get levelLineStarter021 =>
      'Três voltas dão a volta ao pátio. Voltar a casa de lá custa mais um comando.';

  @override
  String get levelTitleStarter022 => 'Faixa errada';

  @override
  String get levelLineStarter022 =>
      'Um destes campos deixa-o onde quer estar. O outro não.';

  @override
  String get levelTitleStarter023 => 'Distância de travagem';

  @override
  String get levelLineStarter023 =>
      'A parede é onde a derrapagem acaba. Escolha qual.';

  @override
  String get levelTitleStarter024 => 'Ringue e repetir';

  @override
  String get levelLineStarter024 =>
      'Um passo que atravessa um campo e o alinha com o seguinte.';

  @override
  String get levelTitleStarter025 => 'Tapete rolante';

  @override
  String get levelLineStarter025 =>
      'Um tapete leva o robô à maneira dele. Não o vira: o robô viaja virado para onde entrou.';

  @override
  String get levelTitleStarter026 => 'Tapete em curva';

  @override
  String get levelLineStarter026 =>
      'Os tapetes podem virar. O robô não: é largado no fim virado exatamente para onde entrou.';

  @override
  String get levelTitleStarter027 => 'O depósito';

  @override
  String get levelLineStarter027 =>
      'Gelo de dois lados, um tapete no terceiro, e um passo que serve para os três.';

  @override
  String get levelTitleStarter028 => 'O lado longo';

  @override
  String get levelLineStarter028 =>
      'O tapete corre por um lado do pátio. Percorrê-lo a pé custa mais do que tem.';

  @override
  String get levelTitleStarter029 => 'Entroncamento';

  @override
  String get levelLineStarter029 =>
      'Daqui saem dois tapetes. Entre virado para o lado certo e não precisa de virar no fim.';

  @override
  String get levelTitleStarter030 => 'Boleia grátis';

  @override
  String get levelLineStarter030 =>
      'Um lado do pátio é um tapete. O passo que repetir só tem de cobrir os outros.';

  @override
  String get levelTitleStarter031 => 'Duas etapas';

  @override
  String get levelLineStarter031 =>
      'Um tapete alimenta o seguinte. Entre no sítio certo e os dois trabalham para si.';

  @override
  String get levelTitleStarter032 => 'Passagem';

  @override
  String get levelLineStarter032 =>
      'A derrapagem acaba no tapete, e entra de lado. Sai dele ainda virado assim.';

  @override
  String get levelTitleStarter033 => 'A travessia';

  @override
  String get levelLineStarter033 =>
      'A parede atravessa o pátio a toda a largura. O tapete é a única passagem.';

  @override
  String get levelTitleStarter034 => 'Mudança no pátio';

  @override
  String get levelLineStarter034 =>
      'Um tapete de um lado, um ringue do outro, e um passo que serve para ambos.';

  @override
  String get levelTitleStarter035 => 'Pum';

  @override
  String get levelLineStarter035 =>
      'O balão não é uma parede. Bata nele e rebenta; o passo seguinte passa através.';

  @override
  String get levelTitleStarter036 => 'Por trás';

  @override
  String get levelLineStarter036 =>
      'Rebentá-lo é só metade. A plataforma não é neste corredor.';

  @override
  String get levelTitleStarter037 => 'Dois balões';

  @override
  String get levelLineStarter037 =>
      'Cada um custa um comando antes de custar qualquer distância.';

  @override
  String get levelTitleStarter038 => 'Rebentar a partir do gelo';

  @override
  String get levelLineStarter038 =>
      'O gelo leva o robô até ao balão e atira-o de volta. Só tem de acontecer uma vez.';

  @override
  String get levelTitleStarter039 => 'Cais de carga';

  @override
  String get levelLineStarter039 =>
      'Há um tapete do outro lado. E vai na sua direção.';

  @override
  String get levelTitleStarter040 => 'Pum, pum';

  @override
  String get levelLineStarter040 =>
      'Bater, passar. Os mesmos dois comandos abrem qualquer dos balões.';

  @override
  String get levelTitleStarter041 => 'À volta e através';

  @override
  String get levelLineStarter041 =>
      'Dois balões, um canto entre eles, e um passo que só cobre parte do caminho.';

  @override
  String get levelTitleStarter042 => 'Pelo pátio';

  @override
  String get levelLineStarter042 =>
      'Gelo, um tapete e um balão entre o robô e a plataforma.';

  @override
  String get levelTitleStarter043 => 'O travão';

  @override
  String get levelLineStarter043 =>
      'O tapete para onde está o balão. É o único travão que tem, e funciona uma vez.';

  @override
  String get levelTitleStarter044 => 'Duas vezes seguidas';

  @override
  String get levelLineStarter044 =>
      'Virar, rebentar, avançar. Os mesmos três comandos cobrem uma casa aqui e cinco pelo gelo.';

  @override
  String get levelTitleStarter045 => 'A placa giratória';

  @override
  String get levelLineStarter045 =>
      'A placa no fim da faixa vira o robô ao chegar. Não gaste uma viragem sua.';

  @override
  String get levelTitleStarter046 => 'Uma viragem que fica sua';

  @override
  String get levelLineStarter046 =>
      'Virar por si custa um comando. O segundo canto a placa faz de graça.';

  @override
  String get levelTitleStarter047 => 'Zigue, depois zague';

  @override
  String get levelLineStarter047 =>
      'Uma placa vira à direita e a seguinte à esquerda, por isso todo o ziguezague vai em frente.';

  @override
  String get levelTitleStarter048 => 'A mesma placa duas vezes';

  @override
  String get levelLineStarter048 =>
      'Essa placa é a única entrada e saída do meio, e vira seja qual for a direção que lhe leve.';

  @override
  String get levelTitleStarter049 => 'A derrapagem vira';

  @override
  String get levelLineStarter049 =>
      'O gelo mantém a direção com que lá entrou. Só o ringue que acaba numa placa o vira.';

  @override
  String get levelTitleStarter050 => 'À volta do anel';

  @override
  String get levelLineStarter050 =>
      'As placas dos cantos devolvem o bloco rodado, por isso o mesmo corpo percorre um lado diferente em cada chamada.';

  @override
  String get levelTitleStarter001 => 'Primeira entrega';

  @override
  String get levelLineStarter001 =>
      'Vá até à encomenda laranja. «Pegar / Largar» apanha-a e descarrega-a na plataforma verde.';

  @override
  String get levelTitleStarter002 => 'Dobre a esquina';

  @override
  String get levelLineStarter002 =>
      'Pegue na encomenda laranja. Vire à direita na esquina e largue-a na plataforma verde.';

  @override
  String get levelTitleStarter003 => 'O caminho longo';

  @override
  String get levelLineStarter003 =>
      'Cada viragem é um comando. A rota que parece mais curta nem sempre é o programa mais curto.';

  @override
  String get levelTitleStarter004 => 'Conte-os';

  @override
  String get levelLineStarter004 =>
      'Só cabem alguns comandos. Gaste-os onde o levem mais longe.';

  @override
  String get levelTitleStarter005 => 'Contornar';

  @override
  String get levelLineStarter005 =>
      'A rota direta está bloqueada. Use viragens para levar a encomenda à volta da parede.';

  @override
  String get levelTitleStarter006 => 'Duas portas';

  @override
  String get levelLineStarter006 =>
      'Há duas aberturas na parede, e só uma fica no seu caminho.';

  @override
  String get levelTitleStarter007 => 'Rota reutilizável';

  @override
  String get levelLineStarter007 =>
      'O principal só tem 5 espaços. Ponha dois «Avançar» no Procedimento 1 e chame P1 três vezes.';

  @override
  String get levelTitleStarter008 => 'Duas ruas';

  @override
  String get levelLineStarter008 =>
      'Reutilize o mesmo procedimento de dois passos antes e depois da viragem.';

  @override
  String get levelTitleStarter009 => 'À volta do quarteirão';

  @override
  String get levelLineStarter009 =>
      'Um único troço reutilizável leva a encomenda por três lados do quarteirão.';

  @override
  String get levelTitleStarter010 => 'Degrau';

  @override
  String get levelLineStarter010 =>
      'Encontre um passo de quatro comandos que acabe virado para onde começou e repita-o três vezes.';

  @override
  String get levelTitleStarter011 => 'Corredores iguais';

  @override
  String get levelLineStarter011 =>
      'Todos os corredores abertos têm o mesmo comprimento. Reutilize um procedimento ao longo das viragens.';

  @override
  String get levelTitleStarter012 => 'Ziguezagues';

  @override
  String get levelLineStarter012 =>
      'Cada corredor longo são duas casas. Comprima a rota pelos ziguezagues.';

  @override
  String get levelTitleStarter013 => 'De canto a canto';

  @override
  String get levelLineStarter013 =>
      'O passo que o leva por um canto leva-o por todos.';
}
