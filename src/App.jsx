import React, { useState, useEffect, useRef, useCallback } from 'react';
import {
  BookOpen,
  Eye,
  Sun,
  Camera,
  History,
  Settings,
  HelpCircle,
  Square,
  Mic,
} from 'lucide-react';
import ListeningVisualizer from './components/ListeningVisualizer';
import CameraView from './components/CameraView';
import HistoryModal from './components/HistoryModal';
import SettingsModal from './components/SettingsModal';
import HelpModal from './components/HelpModal';
import { speechService } from './services/speechService';
import { objectDetectionService } from './services/objectDetectionService';
import { processVoiceCommand } from './pipeline/commandProcessor';

export default function App() {
  const [sessionStarted, setSessionStarted] = useState(false);
  const [isListening, setIsListening] = useState(false);
  const [recognizedText, setRecognizedText] = useState('');
  const [lastCommandLabel, setLastCommandLabel] = useState('');
  const [voiceError, setVoiceError] = useState('');
  const [isCameraOpen, setIsCameraOpen] = useState(false);
  const [isHistoryOpen, setIsHistoryOpen] = useState(false);
  const [isSettingsOpen, setIsSettingsOpen] = useState(false);
  const [isHelpOpen, setIsHelpOpen] = useState(false);
  const cameraRef = useRef(null);
  const pendingCameraAction = useRef(null);
  const lastHandledRef = useRef({ text: '', at: 0 });
  const uiRef = useRef({
    isCameraOpen: false,
    isHistoryOpen: false,
    isSettingsOpen: false,
    isHelpOpen: false,
  });

  uiRef.current = {
    isCameraOpen,
    isHistoryOpen,
    isSettingsOpen,
    isHelpOpen,
  };

  const openCameraThen = useCallback((actionName) => {
    pendingCameraAction.current = actionName || null;
    setIsCameraOpen(true);
  }, []);

  const runCameraAction = useCallback((actionName) => {
    if (uiRef.current.isCameraOpen) {
      cameraRef.current?.[actionName]?.();
    } else {
      openCameraThen(actionName);
    }
  }, [openCameraThen]);

  const handleVoiceCommand = useCallback(
    (rawText) => {
      const normalized = (rawText || '').trim();
      if (!normalized) return;

      const now = Date.now();
      if (
        lastHandledRef.current.text === normalized.toLowerCase() &&
        now - lastHandledRef.current.at < 800
      ) {
        return;
      }
      lastHandledRef.current = { text: normalized.toLowerCase(), at: now };

      setRecognizedText(normalized);
      processVoiceCommand(normalized, {
        setLastCommandLabel,
        setIsCameraOpen,
        setIsHistoryOpen,
        setIsSettingsOpen,
        setIsHelpOpen,
        runCameraAction,
      });
    },
    [runCameraAction]
  );

  useEffect(() => {
    speechService.onListeningChangeCallback = (listening) => {
      setIsListening(listening);
    };
    speechService.onInterimCallback = (text) => {
      setRecognizedText(text);
    };
    speechService.onCommandCallback = (rawText) => {
      handleVoiceCommand(rawText);
    };
    speechService.onErrorCallback = (message) => {
      setVoiceError(message);
    };
    speechService.onSpeakingChangeCallback = () => {};

    return () => {
      speechService.onCommandCallback = null;
      speechService.onInterimCallback = null;
      speechService.onListeningChangeCallback = null;
      speechService.onErrorCallback = null;
      speechService.onSpeakingChangeCallback = null;
    };
  }, [handleVoiceCommand]);

  const startAssistant = async () => {
    setVoiceError('');
    await speechService.unlockAudio();
    // Preload detection model in background so first scan is instant
    objectDetectionService.loadModel();
    const micOk = await speechService.requestMicrophone();
    setSessionStarted(true);
    if (micOk) {
      await speechService.speak(
        'Welcome. I will listen after this. Say Help, Open Camera, or Read Text.'
      );
      speechService.startListening();
    } else {
      await speechService.speak(
        'Microphone is blocked. Please allow microphone access in the browser, then tap the microphone button.'
      );
    }
  };

  const speakHelp = () => {
    handleVoiceCommand('help');
  };

  const toggleListening = async () => {
    if (speechService.shouldListen) {
      speechService.stopListening();
      return;
    }
    await speechService.requestMicrophone();
    speechService.startListening();
  };

  const handleCameraReady = () => {
    const action = pendingCameraAction.current;
    pendingCameraAction.current = null;
    if (action) {
      // Retry until cameraRef is populated (up to 10 × 100 ms = 1 s)
      let attempts = 0;
      const tryAction = () => {
        if (cameraRef.current?.[action]) {
          cameraRef.current[action]();
        } else if (attempts < 10) {
          attempts++;
          window.setTimeout(tryAction, 100);
        }
      };
      window.setTimeout(tryAction, 100);
    }
  };

  if (!sessionStarted) {
    return (
      <main className="app-container start-gate">
        <h1>Vision Voice Assistant</h1>
        <p style={{ textAlign: 'center', maxWidth: '28rem' }}>
          Tap once so the browser can play speech and use your microphone. Then I will listen
          and react to your commands.
        </p>
        <button
          type="button"
          className="btn btn-primary start-gate-btn"
          onClick={startAssistant}
          aria-label="Start Vision Voice Assistant. Tap to enable microphone and speech."
        >
          <Mic size={40} />
          Tap to start listening
        </button>
        {voiceError ? (
          <p role="alert" style={{ color: 'var(--danger-color)', textAlign: 'center' }}>
            {voiceError}
          </p>
        ) : null}
      </main>
    );
  }

  return (
    <main className="app-container">
      <header
        style={{
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          padding: '8px 0',
          borderBottom: '2px solid rgba(255, 215, 0, 0.3)',
        }}
      >
        <h1>Vision Voice</h1>
        <div style={{ display: 'flex', gap: '8px' }}>
          <button
            type="button"
            onClick={speakHelp}
            className="btn btn-secondary"
            style={{ minHeight: '48px', padding: '8px 14px' }}
            aria-label="Help and available voice commands"
          >
            <HelpCircle size={24} />
          </button>
          <button
            type="button"
            onClick={() => speechService.stop()}
            className="btn btn-danger"
            style={{ minHeight: '48px', padding: '8px 14px' }}
            aria-label="Emergency Stop speech output"
          >
            <Square size={22} />
          </button>
        </div>
      </header>

      <ListeningVisualizer
        isListening={isListening}
        recognizedText={recognizedText}
        lastCommandLabel={lastCommandLabel}
        voiceError={voiceError}
        onToggle={toggleListening}
      />

      <section
        aria-label="Features"
        style={{ display: 'flex', flexDirection: 'column', gap: '14px', flex: 1 }}
      >
        <button
          type="button"
          onClick={() => openCameraThen('handleReadText')}
          className="card"
          aria-label="Read Text: Scan documents and signs aloud. Or say Read Text"
        >
          <div
            style={{
              padding: '12px',
              borderRadius: '50%',
              backgroundColor: 'rgba(255, 215, 0, 0.2)',
              color: 'var(--primary-color)',
            }}
          >
            <BookOpen size={36} />
          </div>
          <div>
            <h2>Read Text</h2>
            <p>Scan books, documents, notices, labels, or signs.</p>
            <span style={{ fontSize: '0.95rem', color: 'var(--primary-color)', fontWeight: 'bold' }}>
              Say: "Read Text"
            </span>
          </div>
        </button>

        <button
          type="button"
          onClick={() => openCameraThen('handleIdentifyObjects')}
          className="card"
          aria-label="Identify Objects: Detect objects with left, centre, and right positions. Or say Identify Objects"
        >
          <div
            style={{
              padding: '12px',
              borderRadius: '50%',
              backgroundColor: 'rgba(0, 229, 255, 0.2)',
              color: 'var(--accent-color)',
            }}
          >
            <Eye size={36} />
          </div>
          <div>
            <h2>Identify Objects</h2>
            <p>Detect nearby objects with left, center, and right orientation.</p>
            <span style={{ fontSize: '0.95rem', color: 'var(--accent-color)', fontWeight: 'bold' }}>
              Say: "Identify Objects" or "What is this?"
            </span>
          </div>
        </button>

        <button
          type="button"
          onClick={() => openCameraThen('handleDescribeSurroundings')}
          className="card"
          aria-label="Describe Surroundings: Synthesizes a scene description. Or say Describe Surroundings"
        >
          <div
            style={{
              padding: '12px',
              borderRadius: '50%',
              backgroundColor: 'rgba(0, 230, 118, 0.2)',
              color: 'var(--success-color)',
            }}
          >
            <Sun size={36} />
          </div>
          <div>
            <h2>Describe Surroundings</h2>
            <p>Hear a spoken topological description of the room.</p>
            <span style={{ fontSize: '0.95rem', color: 'var(--success-color)', fontWeight: 'bold' }}>
              Say: "Describe Surroundings"
            </span>
          </div>
        </button>

        <button
          type="button"
          onClick={() => {
            pendingCameraAction.current = null;
            setIsCameraOpen(true);
            speechService.speak('Opening camera.');
          }}
          className="card"
          aria-label="Open Camera: View live viewfinder. Or say Open Camera"
        >
          <div
            style={{
              padding: '12px',
              borderRadius: '50%',
              backgroundColor: 'rgba(255, 171, 0, 0.2)',
              color: '#ffab00',
            }}
          >
            <Camera size={36} />
          </div>
          <div>
            <h2>Open Camera</h2>
            <p>Direct camera viewfinder with voice controls.</p>
            <span style={{ fontSize: '0.95rem', color: '#ffab00', fontWeight: 'bold' }}>
              Say: "Open Camera"
            </span>
          </div>
        </button>

        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '14px' }}>
          <button
            type="button"
            onClick={() => setIsHistoryOpen(true)}
            className="btn btn-secondary"
            aria-label="Saved History. Or say Read History"
          >
            <History size={24} /> History
          </button>
          <button
            type="button"
            onClick={() => setIsSettingsOpen(true)}
            className="btn btn-secondary"
            aria-label="Settings. Adjust voice rate and pitch"
          >
            <Settings size={24} /> Settings
          </button>
        </div>
      </section>

      {isCameraOpen && (
        <CameraView
          ref={cameraRef}
          onClose={() => setIsCameraOpen(false)}
          onReady={handleCameraReady}
        />
      )}

      {isHistoryOpen && <HistoryModal onClose={() => setIsHistoryOpen(false)} />}
      {isSettingsOpen && <SettingsModal onClose={() => setIsSettingsOpen(false)} />}
      {isHelpOpen && <HelpModal onClose={() => setIsHelpOpen(false)} />}
    </main>
  );
}
