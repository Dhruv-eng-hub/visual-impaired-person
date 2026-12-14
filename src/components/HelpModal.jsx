import React from 'react';
import { X, Volume2 } from 'lucide-react';
import { speechService } from '../services/speechService';

export default function HelpModal({ onClose }) {
  const commandsList = [
    { cmd: 'Open Camera', desc: 'Opens the live camera viewfinder.' },
    { cmd: 'Read Text', desc: 'Scans and reads aloud text from documents or signs.' },
    { cmd: 'Identify Objects', desc: 'Detects objects and announces their positions (left/center/right).' },
    { cmd: 'What is this?', desc: 'Identifies the primary object in camera view.' },
    { cmd: 'Describe Surroundings', desc: 'Provides a complete spoken scene description.' },
    { cmd: 'Take Picture', desc: 'Captures a photo.' },
    { cmd: 'Repeat', desc: 'Replays the last spoken message.' },
    { cmd: 'Pause / Resume', desc: 'Controls ongoing speech playback.' },
    { cmd: 'Stop', desc: 'Halts all speech and active camera processing.' },
    { cmd: 'Read History', desc: 'Reads saved results from past scans.' },
    { cmd: 'Next / Previous Result', desc: 'Navigates through your saved history.' },
    { cmd: 'Clear History', desc: 'Erases all saved history.' },
    { cmd: 'Go Back', desc: 'Returns to the previous screen.' },
    { cmd: 'Exit Application', desc: 'Safely closes the assistant.' },
  ];

  const speakHelp = () => {
    const text = commandsList.map((c) => `Say ${c.cmd} to ${c.desc}`).join('. ');
    speechService.speak(`Available voice commands: ${text}`);
  };

  return (
    <div className="modal-overlay" role="dialog" aria-modal="true" aria-label="Available Voice Commands Help">
      <div className="modal-content">
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <h2>Voice Commands Guide</h2>
          <div style={{ display: 'flex', gap: '8px' }}>
            <button
              type="button"
              onClick={speakHelp}
              className="btn btn-primary"
              style={{ minHeight: '44px', padding: '8px 12px' }}
              aria-label="Listen to all commands aloud"
            >
              <Volume2 size={20} /> Listen
            </button>
            <button
              type="button"
              onClick={onClose}
              className="btn btn-secondary"
              style={{ minHeight: '44px', padding: '8px 12px' }}
              aria-label="Close help"
            >
              <X size={20} />
            </button>
          </div>
        </div>

        <div style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
          {commandsList.map((item) => (
            <div
              key={item.cmd}
              style={{
                backgroundColor: 'rgba(255, 255, 255, 0.05)',
                padding: '14px',
                borderRadius: '12px',
                borderLeft: '4px solid var(--primary-color)',
              }}
            >
              <p style={{ color: 'var(--primary-color)', fontWeight: 'bold', fontSize: '1.2rem' }}>
                "{item.cmd}"
              </p>
              <p style={{ color: '#ffffff', fontSize: '1.05rem', marginTop: '4px' }}>{item.desc}</p>
            </div>
          ))}
        </div>
      </div>
    </div>
  );
}

