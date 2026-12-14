enum AppCommand {
  openCamera,
  readText,
  identifyObjects,
  describeSurroundings,
  repeat,
  pause,
  resume,
  stop,
  help,
  readHistory,
  previousResult,
  nextResult,
  whatIsThis,
  takePicture,
  goBack,
  exitApp,
  clearHistory,
  unknown,
}

class VoiceCommandParser {
  static AppCommand parse(String rawText) {
    final cleaned = rawText
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s]'), '')
        .trim();

    if (cleaned.isEmpty) return AppCommand.unknown;

    // Emergency / Priority Stop commands
    if (cleaned == 'stop' ||
        cleaned.contains('stop speaking') ||
        cleaned.contains('shut up') ||
        cleaned.contains('halt') ||
        cleaned == 'cancel') {
      return AppCommand.stop;
    }

    // Help
    if (cleaned == 'help' ||
        cleaned.contains('available commands') ||
        cleaned.contains('what can i say') ||
        cleaned.contains('how to use') ||
        cleaned.contains('menu')) {
      return AppCommand.help;
    }

    // OCR / Text Reading
    if (cleaned.contains('read text') ||
        cleaned.contains('read document') ||
        cleaned.contains('read book') ||
        cleaned.contains('scan text') ||
        cleaned.contains('read page') ||
        cleaned.contains('read signboard') ||
        cleaned == 'read') {
      return AppCommand.readText;
    }

    // Object Identification
    if (cleaned.contains('identify object') ||
        cleaned.contains('identify objects') ||
        cleaned.contains('detect object') ||
        cleaned.contains('detect objects') ||
        cleaned.contains('find objects') ||
        cleaned.contains('look for objects')) {
      return AppCommand.identifyObjects;
    }

    // "What is this?" shorthand for real-time target identification
    if (cleaned.contains('what is this') ||
        cleaned.contains("what's this") ||
        cleaned.contains('what is that') ||
        cleaned.contains("what's that") ||
        cleaned.contains('what am i looking at')) {
      return AppCommand.whatIsThis;
    }

    // Scene Description
    if (cleaned.contains('describe surrounding') ||
        cleaned.contains('describe surroundings') ||
        cleaned.contains('describe scene') ||
        cleaned.contains('describe environment') ||
        cleaned.contains('describe room') ||
        cleaned.contains('what is around me')) {
      return AppCommand.describeSurroundings;
    }

    // Camera Navigation & Capture
    if (cleaned.contains('open camera') ||
        cleaned.contains('start camera') ||
        cleaned.contains('launch camera') ||
        cleaned == 'camera') {
      return AppCommand.openCamera;
    }

    if (cleaned.contains('take picture') ||
        cleaned.contains('capture photo') ||
        cleaned.contains('take photo') ||
        cleaned.contains('snap') ||
        cleaned == 'capture') {
      return AppCommand.takePicture;
    }

    // Audio Playback Controls
    if (cleaned == 'repeat' ||
        cleaned.contains('repeat result') ||
        cleaned.contains('say again') ||
        cleaned.contains('repeat last')) {
      return AppCommand.repeat;
    }

    if (cleaned == 'pause' || cleaned.contains('pause speech')) {
      return AppCommand.pause;
    }

    if (cleaned == 'resume' || cleaned.contains('resume speech') || cleaned == 'continue') {
      return AppCommand.resume;
    }

    // History Retrieval and Navigation
    if (cleaned.contains('read history') ||
        cleaned.contains('view history') ||
        cleaned.contains('show history') ||
        cleaned.contains('open history') ||
        cleaned == 'history') {
      return AppCommand.readHistory;
    }

    if (cleaned.contains('previous result') ||
        cleaned.contains('previous') ||
        cleaned.contains('go to previous') ||
        cleaned.contains('earlier result')) {
      return AppCommand.previousResult;
    }

    if (cleaned.contains('next result') ||
        cleaned.contains('next') ||
        cleaned.contains('go to next') ||
        cleaned.contains('following result')) {
      return AppCommand.nextResult;
    }

    if (cleaned.contains('clear history') ||
        cleaned.contains('delete history') ||
        cleaned.contains('erase history')) {
      return AppCommand.clearHistory;
    }

    // App Navigation & Exit
    if (cleaned.contains('go back') || cleaned == 'back' || cleaned.contains('return')) {
      return AppCommand.goBack;
    }

    if (cleaned.contains('exit application') ||
        cleaned.contains('close application') ||
        cleaned.contains('exit app') ||
        cleaned.contains('close app') ||
        cleaned == 'exit' ||
        cleaned == 'quit') {
      return AppCommand.exitApp;
    }

    return AppCommand.unknown;
  }
}

