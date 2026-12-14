export const COMMANDS = {
  OPEN_CAMERA: 'open_camera',
  READ_TEXT: 'read_text',
  IDENTIFY_OBJECTS: 'identify_objects',
  DESCRIBE_SURROUNDINGS: 'describe_surroundings',
  REPEAT: 'repeat',
  PAUSE: 'pause',
  RESUME: 'resume',
  STOP: 'stop',
  HELP: 'help',
  READ_HISTORY: 'read_history',
  PREVIOUS_RESULT: 'previous_result',
  NEXT_RESULT: 'next_result',
  WHAT_IS_THIS: 'what_is_this',
  TAKE_PICTURE: 'take_picture',
  GO_BACK: 'go_back',
  EXIT_APP: 'exit_app',
  CLEAR_HISTORY: 'clear_history',
};

export const parseVoiceCommand = (rawText) => {
  if (!rawText) return null;
  const cleaned = rawText
    .toLowerCase()
    .replace(/[^\w\s]/g, '')
    .trim();

  // Priority Emergency Stop
  if (
    cleaned === 'stop' ||
    cleaned.includes('stop speaking') ||
    cleaned.includes('shut up') ||
    cleaned.includes('halt') ||
    cleaned === 'cancel'
  ) {
    return COMMANDS.STOP;
  }

  // Help
  if (
    cleaned === 'help' ||
    cleaned.includes('available command') ||
    cleaned.includes('what can i say') ||
    cleaned.includes('how to use') ||
    cleaned.includes('menu')
  ) {
    return COMMANDS.HELP;
  }

  // OCR / Read Text
  if (
    cleaned.includes('read text') ||
    cleaned.includes('read document') ||
    cleaned.includes('read book') ||
    cleaned.includes('scan text') ||
    cleaned.includes('read page') ||
    cleaned.includes('read signboard') ||
    cleaned.includes('read sign') ||
    cleaned.includes('read label') ||
    cleaned.includes('read this') ||
    cleaned.includes('read that') ||
    cleaned.includes('scan document') ||
    cleaned.includes('read the') ||
    cleaned === 'read'
  ) {
    return COMMANDS.READ_TEXT;
  }

  // Object Detection
  if (
    cleaned.includes('identify object') ||
    cleaned.includes('identify objects') ||
    cleaned.includes('detect object') ||
    cleaned.includes('detect objects') ||
    cleaned.includes('find objects') ||
    cleaned.includes('look for objects') ||
    cleaned.includes('see objects') ||
    cleaned.includes('object detection') ||
    cleaned.includes('scan objects') ||
    cleaned.includes('what objects') ||
    cleaned.includes('show objects') ||
    cleaned.includes('what can you see') ||
    cleaned.includes('what do you see') ||
    cleaned.includes('scan for objects') ||
    cleaned.includes('look for') ||
    cleaned.includes('find things') ||
    cleaned.includes('what things') ||
    cleaned.includes('show me objects') ||
    cleaned === 'objects' ||
    cleaned === 'identify' ||
    cleaned === 'detect' ||
    cleaned === 'scan'
  ) {
    return COMMANDS.IDENTIFY_OBJECTS;
  }

  // "What is this?"
  if (
    cleaned.includes('what is this') ||
    cleaned.includes('whats this') ||
    cleaned.includes('what is that') ||
    cleaned.includes('whats that') ||
    cleaned.includes('what am i looking at') ||
    cleaned.includes('tell me what this is') ||
    cleaned.includes('what do you see')
  ) {
    return COMMANDS.WHAT_IS_THIS;
  }

  // Scene Description
  if (
    cleaned.includes('describe surrounding') ||
    cleaned.includes('describe surroundings') ||
    cleaned.includes('describe scene') ||
    cleaned.includes('describe environment') ||
    cleaned.includes('describe room') ||
    cleaned.includes('describe the room') ||
    cleaned.includes('describe my surroundings') ||
    cleaned.includes('what is around me') ||
    cleaned.includes("what's around me") ||
    cleaned.includes('what is in this room') ||
    cleaned.includes('look around') ||
    cleaned.includes('scan surroundings') ||
    cleaned === 'describe'
  ) {
    return COMMANDS.DESCRIBE_SURROUNDINGS;
  }

  // Camera Navigation & Capture
  if (
    cleaned.includes('open camera') ||
    cleaned.includes('start camera') ||
    cleaned.includes('launch camera') ||
    cleaned.includes('turn on camera') ||
    cleaned === 'camera'
  ) {
    return COMMANDS.OPEN_CAMERA;
  }

  if (
    cleaned.includes('take picture') ||
    cleaned.includes('capture photo') ||
    cleaned.includes('take photo') ||
    cleaned.includes('snap') ||
    cleaned === 'capture'
  ) {
    return COMMANDS.TAKE_PICTURE;
  }

  // Playback Controls
  if (
    cleaned === 'repeat' ||
    cleaned.includes('repeat result') ||
    cleaned.includes('say again') ||
    cleaned.includes('repeat last')
  ) {
    return COMMANDS.REPEAT;
  }

  if (cleaned === 'pause' || cleaned.includes('pause speech')) {
    return COMMANDS.PAUSE;
  }

  if (cleaned === 'resume' || cleaned.includes('resume speech') || cleaned === 'continue') {
    return COMMANDS.RESUME;
  }

  // History Navigation
  if (
    cleaned.includes('read history') ||
    cleaned.includes('view history') ||
    cleaned.includes('show history') ||
    cleaned.includes('open history') ||
    cleaned === 'history'
  ) {
    return COMMANDS.READ_HISTORY;
  }

  if (
    cleaned.includes('previous result') ||
    cleaned.includes('go to previous') ||
    cleaned.includes('earlier result') ||
    cleaned === 'previous'
  ) {
    return COMMANDS.PREVIOUS_RESULT;
  }

  if (
    cleaned.includes('next result') ||
    cleaned.includes('go to next') ||
    cleaned.includes('following result') ||
    cleaned === 'next'
  ) {
    return COMMANDS.NEXT_RESULT;
  }

  if (
    cleaned.includes('clear history') ||
    cleaned.includes('delete history') ||
    cleaned.includes('erase history')
  ) {
    return COMMANDS.CLEAR_HISTORY;
  }

  // App Navigation
  if (cleaned.includes('go back') || cleaned === 'back' || cleaned.includes('return')) {
    return COMMANDS.GO_BACK;
  }

  if (
    cleaned.includes('exit application') ||
    cleaned.includes('close application') ||
    cleaned.includes('exit app') ||
    cleaned.includes('close app') ||
    cleaned === 'exit' ||
    cleaned === 'quit'
  ) {
    return COMMANDS.EXIT_APP;
  }

  return null;
};

