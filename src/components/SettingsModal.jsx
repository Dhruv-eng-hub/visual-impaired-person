import React, { useState } from 'react';
import { X, Volume2 } from 'lucide-react';
import { speechService } from '../services/speechService';

export default function SettingsModal({ onClose }) {
  const [rate,   setRate]   = useState(speechService.speechRate);
  const [pitch,  setPitch]  = useState(speechService.speechPitch);
  const [volume, setVolume] = useState(speechService.speechVolume);
  const [lang,   setLang]   = useState(speechService.language);

  const handleRateChange = (e) => {
    const val = parseFloat(e.target.value);
    setRate(val);
    speechService.setRate(val);
  };
  const handleRateEnd = () => {
    speechService.speak(`Speech speed set to ${Math.round(rate * 100)} percent.`);
  };

  const handlePitchChange = (e) => {
    const val = parseFloat(e.target.value);
    setPitch(val);
    speechService.setPitch(val);
  };
  const handlePitchEnd = () => {
    speechService.speak(`Voice pitch set to ${Math.round(pitch * 100)} percent.`);
  };

  const handleVolumeChange = (e) => {
    const val = parseFloat(e.target.value);
    setVolume(val);
    speechService.setVolume(val);
  };
  const handleVolumeEnd = () => {
    speechService.speak(`Volume set to ${Math.round(volume * 100)} percent.`);
  };

  const handleLangChange = (e) => {
    const val = e.target.value;
    setLang(val);
    speechService.setLanguage(val);
    speechService.speak(`Language set to ${val}.`);
  };

  return (
    <div className="modal-overlay" role="dialog" aria-modal="true" aria-label="Speech and Accessibility Settings">
      <div className="modal-content">
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <h2>Speech Settings</h2>
          <button
            type="button"
            onClick={onClose}
            className="btn btn-secondary"
            style={{ minHeight: '44px', padding: '8px 12px' }}
            aria-label="Close settings"
          >
            <X size={20} />
          </button>
        </div>

        {/* Language */}
        <div>
          <label htmlFor="lang-select" style={{ fontSize: '1.2rem', fontWeight: 'bold', display: 'block', marginBottom: '8px' }}>
            Speech Language
          </label>
          <select
            id="lang-select"
            value={lang}
            onChange={handleLangChange}
            style={{
              width: '100%', padding: '14px', fontSize: '1.2rem',
              backgroundColor: 'var(--surface-color)', color: '#ffffff',
              border: '2px solid var(--primary-color)', borderRadius: '12px',
            }}
          >
            <option value="en-US">English (United States)</option>
            <option value="kn-IN">Kannada (India)</option>
            <option value="ta-IN">Tamil (India)</option>
            <option value="te-IN">Telugu (India)</option>
            <option value="ml-IN">Malayalam (India)</option>
          </select>
        </div>

        {/* Speed */}
        <div>
          <label htmlFor="rate-range" style={{ fontSize: '1.2rem', fontWeight: 'bold', display: 'block', marginBottom: '8px' }}>
            Speech Speed: {Math.round(rate * 100)}%
          </label>
          <input
            id="rate-range" type="range" min="0.5" max="1.5" step="0.1"
            value={rate} onChange={handleRateChange}
            onMouseUp={handleRateEnd} onTouchEnd={handleRateEnd}
            style={{ width: '100%', height: '32px', accentColor: 'var(--primary-color)' }}
          />
        </div>

        {/* Pitch */}
        <div>
          <label htmlFor="pitch-range" style={{ fontSize: '1.2rem', fontWeight: 'bold', display: 'block', marginBottom: '8px' }}>
            Voice Pitch: {Math.round(pitch * 100)}%
          </label>
          <input
            id="pitch-range" type="range" min="0.5" max="1.5" step="0.1"
            value={pitch} onChange={handlePitchChange}
            onMouseUp={handlePitchEnd} onTouchEnd={handlePitchEnd}
            style={{ width: '100%', height: '32px', accentColor: 'var(--accent-color)' }}
          />
        </div>

        {/* Volume */}
        <div>
          <label htmlFor="vol-range" style={{ fontSize: '1.2rem', fontWeight: 'bold', display: 'block', marginBottom: '8px' }}>
            Speech Volume: {Math.round(volume * 100)}%
          </label>
          <input
            id="vol-range" type="range" min="0.2" max="1.0" step="0.1"
            value={volume} onChange={handleVolumeChange}
            onMouseUp={handleVolumeEnd} onTouchEnd={handleVolumeEnd}
            style={{ width: '100%', height: '32px', accentColor: 'var(--success-color)' }}
          />
        </div>

        {/* Test */}
        <button
          type="button"
          onClick={() => speechService.speak('This is a test of your Vision Voice Assistant settings.')}
          className="btn btn-primary"
          style={{ marginTop: '12px' }}
        >
          <Volume2 size={24} /> Test Voice Settings
        </button>
      </div>
    </div>
  );
}
