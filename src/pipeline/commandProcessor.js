import { COMMANDS } from '../constants/commands';
import { understandIntent } from './intentUnderstanding';
import { speechService } from '../services/speechService';
import { historyService } from '../services/historyService';

export const PIPELINE_STAGES = {
  STT: 'stt',
  INTENT: 'intent',
  COMMAND: 'command',
  CAMERA: 'camera',
  CAPTURE: 'capture',
  AI: 'ai',
  TTS: 'tts',
  HISTORY: 'history',
  AUDIO: 'audio',
};

export const COMMAND_LABELS = {
  [COMMANDS.OPEN_CAMERA]: 'Open Camera',
  [COMMANDS.READ_TEXT]: 'Read Text',
  [COMMANDS.IDENTIFY_OBJECTS]: 'Identify Objects',
  [COMMANDS.WHAT_IS_THIS]: 'What is this',
  [COMMANDS.DESCRIBE_SURROUNDINGS]: 'Describe Surroundings',
  [COMMANDS.TAKE_PICTURE]: 'Take Picture',
  [COMMANDS.REPEAT]: 'Repeat',
  [COMMANDS.PAUSE]: 'Pause',
  [COMMANDS.RESUME]: 'Resume',
  [COMMANDS.STOP]: 'Stop',
  [COMMANDS.HELP]: 'Help',
  [COMMANDS.READ_HISTORY]: 'Read History',
  [COMMANDS.PREVIOUS_RESULT]: 'Previous Result',
  [COMMANDS.NEXT_RESULT]: 'Next Result',
  [COMMANDS.CLEAR_HISTORY]: 'Clear History',
  [COMMANDS.GO_BACK]: 'Go Back',
  [COMMANDS.EXIT_APP]: 'Exit',
};

/**
 * Command Processor
 * Voice → STT → Intent → this module → Camera / History / TTS
 */
export function processVoiceCommand(rawText, adapters) {
  const transcript = (rawText || '').trim();
  if (!transcript) return null;

  adapters.setStage?.(PIPELINE_STAGES.INTENT);
  const intent = understandIntent(transcript);

  if (!intent) {
    adapters.setLastCommandLabel?.('Listening…');
    return null;
  }

  adapters.setStage?.(PIPELINE_STAGES.COMMAND);
  adapters.setLastCommandLabel?.(COMMAND_LABELS[intent] || intent);

  const ui = adapters.ui?.() || {};

  switch (intent) {
    case COMMANDS.OPEN_CAMERA:
      adapters.setStage?.(PIPELINE_STAGES.CAMERA);
      adapters.setIsCameraOpen?.(true);
      speechService.speak('Opening camera.');
      break;

    case COMMANDS.READ_TEXT:
      adapters.setStage?.(PIPELINE_STAGES.AI);
      adapters.runCameraAction?.('handleReadText');
      break;

    case COMMANDS.IDENTIFY_OBJECTS:
    case COMMANDS.WHAT_IS_THIS:
      adapters.setStage?.(PIPELINE_STAGES.AI);
      adapters.runCameraAction?.('handleIdentifyObjects');
      break;

    case COMMANDS.DESCRIBE_SURROUNDINGS:
      adapters.setStage?.(PIPELINE_STAGES.AI);
      adapters.runCameraAction?.('handleDescribeSurroundings');
      break;

    case COMMANDS.TAKE_PICTURE:
      adapters.setStage?.(PIPELINE_STAGES.CAPTURE);
      adapters.runCameraAction?.('handleTakePicture');
      break;

    case COMMANDS.REPEAT:
      adapters.setStage?.(PIPELINE_STAGES.TTS);
      speechService.repeat();
      break;

    case COMMANDS.PAUSE:
      speechService.pause();
      break;

    case COMMANDS.RESUME:
      speechService.resume();
      break;

    case COMMANDS.STOP:
      speechService.stop();
      break;

    case COMMANDS.HELP:
      adapters.setIsHelpOpen?.(true);
      adapters.setStage?.(PIPELINE_STAGES.TTS);
      speechService.speak(
        'Available voice commands: ' +
          'Say Open Camera. Say Read Text. Say Identify Objects or What is this. ' +
          'Say Describe Surroundings. Say Take Picture. Say Repeat. Say Pause or Resume. ' +
          'Say Stop. Say Read History, Next Result, or Previous Result. Say Go Back.'
      );
      break;

    case COMMANDS.READ_HISTORY: {
      adapters.setStage?.(PIPELINE_STAGES.HISTORY);
      adapters.setIsHistoryOpen?.(true);
      const items = historyService.getItems();
      const current = historyService.getCurrentItem();
      if (!items.length) {
        speechService.speak('History is empty. Nothing has been saved yet.');
      } else {
        speechService.speak(
          `You have ${items.length} saved results. Latest: ${historyService.getSpokenSummary(current)}`
        );
      }
      break;
    }

    case COMMANDS.PREVIOUS_RESULT: {
      adapters.setStage?.(PIPELINE_STAGES.HISTORY);
      const prev = historyService.getPreviousItem();
      if (prev) {
        speechService.speak(`Previous result: ${historyService.getSpokenSummary(prev)}`);
      } else {
        speechService.speak('You are already at the newest result.');
      }
      break;
    }

    case COMMANDS.NEXT_RESULT: {
      adapters.setStage?.(PIPELINE_STAGES.HISTORY);
      const next = historyService.getNextItem();
      if (next) {
        speechService.speak(`Next result: ${historyService.getSpokenSummary(next)}`);
      } else {
        speechService.speak('You have reached the end of history.');
      }
      break;
    }

    case COMMANDS.CLEAR_HISTORY:
      adapters.setStage?.(PIPELINE_STAGES.HISTORY);
      historyService.clearAll();
      speechService.speak('History has been successfully cleared.');
      break;

    case COMMANDS.GO_BACK:
      if (ui.isCameraOpen) {
        adapters.setIsCameraOpen?.(false);
        speechService.speak('Closing camera. Returning to home.');
      } else if (ui.isHistoryOpen) {
        adapters.setIsHistoryOpen?.(false);
        speechService.speak('Closing history.');
      } else if (ui.isSettingsOpen) {
        adapters.setIsSettingsOpen?.(false);
        speechService.speak('Closing settings.');
      } else if (ui.isHelpOpen) {
        adapters.setIsHelpOpen?.(false);
        speechService.speak('Closing help.');
      } else {
        speechService.speak('You are already on the main assistant screen.');
      }
      break;

    case COMMANDS.EXIT_APP:
      speechService.speak('Closing Vision Voice Assistant. Goodbye.');
      speechService.stopListening();
      break;

    default:
      break;
  }

  return intent;
}
