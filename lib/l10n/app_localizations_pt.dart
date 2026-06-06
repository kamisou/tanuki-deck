// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get commonCancel => 'Cancelar';

  @override
  String get commonDelete => 'Excluir';

  @override
  String get commonContinue => 'Continuar';

  @override
  String get commonBack => 'Voltar';

  @override
  String get commonNext => 'Próximo';

  @override
  String get commonFinish => 'Concluir';

  @override
  String get commonSave => 'Salvar';

  @override
  String get navHome => 'Início';

  @override
  String get navLevels => 'Níveis';

  @override
  String get accountSignOut => 'Sair';

  @override
  String get accountDeleteAccount => 'Excluir conta';

  @override
  String get deleteAccountTitle => 'Excluir conta?';

  @override
  String get deleteAccountBody =>
      'Isso apaga permanentemente sua conta e todo o seu progresso de aprendizado. Esta ação não pode ser desfeita.\n\nSe você tiver uma assinatura ativa da Google Play, cancele-a separadamente na Google Play — excluir sua conta não é um reembolso e não interrompe cobranças futuras.';

  @override
  String get deleteAccountFailed =>
      'Não foi possível excluir sua conta. Tente novamente.';

  @override
  String get dashboardLoadError =>
      'Não foi possível carregar seu painel. Verifique sua conexão e tente novamente.';

  @override
  String get dashboardStreakAlive => 'Mantenha a sequência viva';

  @override
  String get dashboardStreakBuild => 'Comece sua sequência hoje';

  @override
  String get dashboardReviewsReady => 'REVISÕES PRONTAS';

  @override
  String get dashboardAllCaughtUp => 'TUDO EM DIA';

  @override
  String get dashboardItemsDueNow => 'itens para revisar agora';

  @override
  String get dashboardNoReviewsDue =>
      'Nenhuma revisão pendente — volte em breve.';

  @override
  String get dashboardStartSession => 'Iniciar sessão';

  @override
  String get dashboardLessonsUnlocked => 'lições desbloqueadas';

  @override
  String dashboardToLevel(int level) {
    return 'Nível $level';
  }

  @override
  String get dashboardGuruEveryItem => 'Atinja Guru em cada item';

  @override
  String get dashboardYourCollection => 'SUA COLEÇÃO';

  @override
  String dashboardItemsCount(int total) {
    return '$total itens';
  }

  @override
  String get dashboardCompleteLessonToStart =>
      'Conclua uma lição para começar sua coleção.';

  @override
  String get dashboardThisWeek => 'ESTA SEMANA';

  @override
  String dashboardWeekReviews(int count) {
    return '$count revisões';
  }

  @override
  String dashboardUnlockLevel(int level) {
    return 'Desbloqueie o nível $level e além';
  }

  @override
  String dashboardFreeLevels(int maxFree) {
    return 'Os níveis 1–$maxFree são gratuitos. Assine para continuar.';
  }

  @override
  String get lessonsTitle => 'Lições';

  @override
  String get lessonsNoneAvailable => 'Nenhuma lição disponível no momento.';

  @override
  String get lessonsNewKanji => 'NOVO KANJI';

  @override
  String get lessonsNewVocabulary => 'NOVO VOCABULÁRIO';

  @override
  String get lessonsSaveFailed =>
      'Não foi possível salvar suas lições. Verifique sua conexão e toque em Concluir novamente.';

  @override
  String get lessonsSaved =>
      'Lições adicionadas! Elas aparecerão nas revisões em breve.';

  @override
  String get lessonsDetailMeaning => 'SIGNIFICADO';

  @override
  String get lessonsDetailReading => 'LEITURA';

  @override
  String get lessonsQuizMeaningAndReading =>
      'Você será testado em significado e leitura.';

  @override
  String get lessonsQuizMeaning => 'Você será testado em significado.';

  @override
  String reviewsLeft(int count) {
    return '$count restantes';
  }

  @override
  String get reviewsTaskMeaning => 'Significado';

  @override
  String get reviewsTaskReading => 'Leitura';

  @override
  String get reviewsAnswerLabel => 'RESPOSTA';

  @override
  String get reviewsHintReturnsLater =>
      'O item retorna mais tarde nesta sessão · ↵ para continuar';

  @override
  String get reviewsHintCorrect => 'Correto · ↵ para continuar';

  @override
  String get reviewsHintCheck => 'Pressione ↵ para verificar';

  @override
  String get reviewsFieldHintReading => 'leitura — kana ou rōmaji';

  @override
  String get reviewsFieldHintMeaning => 'significado em português';

  @override
  String get reviewsGradingLabel => 'Tanuki está avaliando sua resposta…';

  @override
  String get reviewsSummaryComplete => 'Sessão concluída';

  @override
  String reviewsSummaryStats(int count, int pct) {
    return '$count itens · $pct% de acerto';
  }

  @override
  String get reviewsBackToHome => 'Voltar ao início';

  @override
  String get levelsTitle => 'Níveis';

  @override
  String get levelsLoadError =>
      'Não foi possível carregar seus níveis. Verifique sua conexão e tente novamente.';

  @override
  String levelsLevel(int level) {
    return 'Nível $level';
  }

  @override
  String get levelsTagCurrent => 'ATUAL';

  @override
  String levelsGuruProgress(int gurued, int total) {
    return '$gurued de $total itens em Guru';
  }

  @override
  String get levelsSectionKanji => 'KANJI';

  @override
  String get levelsSectionVocabulary => 'VOCABULÁRIO';

  @override
  String get levelsHideLocked => 'Ocultar bloqueados';

  @override
  String levelsLockedCount(int count) {
    return '$count bloqueados';
  }

  @override
  String get levelsProSubtitle =>
      'Tanuki Pro · desbloqueie todos os níveis de kanji e vocabulário';

  @override
  String levelsCompletedSubtitle(int count) {
    return 'Concluído · todos os $count kanji em Guru';
  }

  @override
  String levelsUnlockSubtitle(int level) {
    return 'Atinja Guru em todos os kanji do nível $level para desbloquear';
  }

  @override
  String get levelsCompletePrevious => 'Conclua o nível anterior';

  @override
  String get levelsAndMore => 'Eu ouço um farfalhar...';

  @override
  String get levelsAndMoreSubtitle =>
      'Tanuki Pro · mais kanji e vocabulário estão sendo vasculhados! Fique atento!';

  @override
  String get levelsEmptyTitle => 'Nenhum nível ainda';

  @override
  String get levelsEmptyBody =>
      'O catálogo de kanji e vocabulário está a caminho. Volte em breve para começar a aprender.';

  @override
  String get paywallTitle => 'Seja Premium';

  @override
  String get paywallLoadError =>
      'Não foi possível carregar os detalhes da assinatura. Verifique sua conexão e tente novamente.';

  @override
  String get paywallHeadline => 'Aprenda o idioma inteiro';

  @override
  String get paywallBody =>
      'Os níveis 1–3 são gratuitos. Assine para desbloquear todos os níveis, com significados avaliados por IA que aceitam suas próprias palavras.';

  @override
  String get paywallPricesError =>
      'Não foi possível carregar os preços dos planos. Verifique sua conexão e tente novamente.';

  @override
  String get paywallPlanMonthly => 'Mensal';

  @override
  String get paywallPlanYearly => 'Anual';

  @override
  String paywallPerMonth(String price) {
    return '$price / mês';
  }

  @override
  String paywallPerYear(String price) {
    return '$price / ano';
  }

  @override
  String get paywallBestValue => 'Melhor valor';

  @override
  String get paywallRestore => 'Restaurar compras';

  @override
  String paywallPurchaseFailed(String error) {
    return 'Falha na compra: $error';
  }

  @override
  String get paywallActive =>
      'Assinatura ativa — todos os níveis desbloqueados!';

  @override
  String get paywallSubscribedTitle => 'Você é assinante';

  @override
  String paywallPlanLine(String plan) {
    return 'Plano: $plan · todos os níveis desbloqueados';
  }

  @override
  String get signInSubtitle =>
      'Entre para aprender kanji e vocabulário e manter seu progresso sincronizado entre dispositivos.';

  @override
  String get signInContinueGoogle => 'Continuar com o Google';

  @override
  String get signInTerms =>
      'Ao continuar, você concorda com nossos Termos e Política de Privacidade.';

  @override
  String signInFailed(String error) {
    return 'Falha ao entrar: $error';
  }

  @override
  String get profileTitle => 'Perfil';

  @override
  String get profileAccountSection => 'CONTA';

  @override
  String get profileTanukiPro => 'Tanuki Pro';

  @override
  String get profileTanukiProSubtitle => 'Desbloqueie todos os níveis';

  @override
  String get profileReviewSettingsSection => 'AJUSTES DE REVISÃO';

  @override
  String get profileReviewSpeed => 'Velocidade de revisão';

  @override
  String profileReviewSpeedValue(int percent) {
    return '$percent% dos intervalos padrão';
  }

  @override
  String get profileReviewSpeedHint =>
      'Menor revisa os itens com mais frequência; maior os espaça.';

  @override
  String get profileLapsePenalty => 'Penalidade por erro';

  @override
  String profileLapsePenaltyValue(int factor) {
    return 'queda de $factor× estágios no Guru+';
  }

  @override
  String get profileLapsePenaltyHint =>
      'O quanto um item regride ao ser errado no Guru ou acima.';

  @override
  String get profileResetDefaults => 'Restaurar padrões';

  @override
  String get profileResetDone => 'Ajustes de revisão restaurados ao padrão.';

  @override
  String get profileLessonSettingsSection => 'AJUSTES DE LIÇÃO';

  @override
  String get profileLessonBatchSize => 'Novos por lição';

  @override
  String profileLessonBatchSizeValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count itens',
      one: '1 item',
    );
    return '$_temp0';
  }

  @override
  String get profileLessonBatchSizeHint =>
      'Quantos itens novos você aprende em um único lote de lição.';

  @override
  String get profileLessonResetDone =>
      'Ajustes de lição restaurados ao padrão.';

  @override
  String get profileNotificationsSection => 'NOTIFICAÇÕES';

  @override
  String get profileNotifications => 'Lembretes';

  @override
  String get profileNotificationsSubtitle =>
      'Receba um aviso quando houver algo para estudar';

  @override
  String get profileNotifReviews => 'Revisões prontas';

  @override
  String get profileNotifReviewsSubtitle => 'Quando houver revisões pendentes';

  @override
  String get profileNotifLessons => 'Lições esperando';

  @override
  String get profileNotifLessonsSubtitle =>
      'Quando houver novas lições disponíveis';

  @override
  String get notifReviewsTitle => 'Suas revisões estão prontas';

  @override
  String notifReviewsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count revisões estão esperando por você.',
      one: '1 revisão está esperando por você.',
    );
    return '$_temp0';
  }

  @override
  String get notifLessonsTitle => 'Novas lições aguardam';

  @override
  String notifLessonsBody(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lições estão prontas para aprender.',
      one: '1 lição está pronta para aprender.',
    );
    return '$_temp0';
  }

  @override
  String get srsApprentice => 'Aprendiz';

  @override
  String get srsGuru => 'Guru';

  @override
  String get srsMaster => 'Mestre';

  @override
  String get srsEnlightened => 'Iluminado';

  @override
  String get srsBurned => 'Queimado';

  @override
  String get subjectKanji => 'Kanji';

  @override
  String get subjectVocabulary => 'Vocabulário';

  @override
  String get studyMnemonicLabel => 'MNEMÔNICO';

  @override
  String get studyMyNoteLabel => 'MINHA NOTA';

  @override
  String get studyNoteEmpty => 'Toque para adicionar sua própria nota';

  @override
  String get studyNoteEditTitle => 'Minha nota';

  @override
  String get studyNoteHint =>
      'Mnemônicos, lembretes, qualquer coisa que ajude você a lembrar…';

  @override
  String get studyNoteSaveFailed =>
      'Não foi possível salvar sua nota. Verifique sua conexão e tente novamente.';
}
