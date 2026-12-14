import React from 'react';
import { Mic, MicOff } from 'lucide-react';

export default function ListeningVisualizer({
  isListening,
  recognizedText,
  lastCommandLabel,
  voiceError,
  onToggle,
}) {

  return (
    <section
      aria-label="Voice Assistant Status"
      style={{
        backgroundColor: 'var(--surface-color)',
        border: `3px solid ${isListening ? 'var(--primary-color)' : '#666666'}`,
        borderRadius: 'var(--border-radius)',
        padding: '24px 16px',
        textAlign: 'center',
        display: 'flex',
        flexDirection: 'column',
        alignItems: 'center',
        gap: '14px',
        width: '100%',
      }}
    >
      <button
        type="button"
        onClick={onToggle}
        aria-label={isListening ? 'Stop listening' : 'Start listening'}
        style={{
          width: '84px',
          height: '84px',
          borderRadius: '50%',
          backgroundColor: isListening ? 'var(--primary-color)' : '#333333',
          color: isListening ? '#000000' : '#ffffff',
          border: 'none',
          display: 'flex',
          alignItems: 'center',
          justifyContent: 'center',
          cursor: 'pointer',
          boxShadow: isListening ? '0 0 24px rgba(255, 215, 0, 0.6)' : 'none',
          transition: 'all 0.3s ease',
          animation: isListening ? 'pulse-mic 1.6s ease-in-out infinite' : 'none',
        }}
      >
        {isListening ? <Mic size={44} /> : <MicOff size={44} />}
      </button>

      <div>
        <p
          aria-live="polite"
          style={{
            fontSize: '1.35rem',
            fontWeight: 'bold',
            color: isListening ? 'var(--primary-color)' : '#cccccc',
            marginBottom: '4px',
          }}
        >
          {isListening ? 'Listening for commands...' : 'Microphone Paused (Tap to activate)'}
        </p>
        <p
          aria-live="polite"
          style={{
            fontSize: '1.1rem',
            color: 'var(--accent-color)',
            minHeight: '1.6rem',
            wordBreak: 'break-word',
          }}
        >
          {recognizedText ? `Heard: "${recognizedText}"` : 'Say "Help" to hear available commands'}
        </p>
        {lastCommandLabel ? (
          <p
            aria-live="polite"
            style={{
              marginTop: '6px',
              fontSize: '1.05rem',
              color: 'var(--success-color)',
              fontWeight: 'bold',
            }}
          >
            Reacting: {lastCommandLabel}
          </p>
        ) : null}
        {voiceError ? (
          <p role="alert" style={{ marginTop: '6px', color: 'var(--danger-color)' }}>
            {voiceError}
          </p>
        ) : null}
      </div>
    </section>
  );
}

