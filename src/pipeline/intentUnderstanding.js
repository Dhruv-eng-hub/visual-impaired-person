import { parseVoiceCommand } from '../constants/commands';

/**
 * Intent Understanding Module
 * Turns Speech-to-Text output into a command intent.
 */
export function understandIntent(transcript) {
  const text = (transcript || '').trim();
  if (!text) return null;
  return parseVoiceCommand(text);
}
