import React, { useState, useEffect } from 'react';
import { X, Trash2, ChevronLeft, ChevronRight, Volume2 } from 'lucide-react';
import { historyService } from '../services/historyService';
import { speechService } from '../services/speechService';

export default function HistoryModal({ onClose }) {
  const [items, setItems] = useState([]);
  const [selectedIndex, setSelectedIndex] = useState(0);

  useEffect(() => {
    const loaded = historyService.getItems();
    setItems(loaded);
    if (loaded.length > 0) {
      speechService.speak(
        `Showing ${loaded.length} saved results. Latest result: ${historyService.getSpokenSummary(loaded[0])}. Say Next Result or Previous Result to navigate.`
      );
    } else {
      speechService.speak('History is currently empty.');
    }
  }, []);

  const handleNext = () => {
    const next = historyService.getNextItem();
    if (next) {
      setSelectedIndex(historyService.currentIndex);
      speechService.speak(`Next result: ${historyService.getSpokenSummary(next)}`);
    } else {
      speechService.speak('You have reached the end of history.');
    }
  };

  const handlePrevious = () => {
    const prev = historyService.getPreviousItem();
    if (prev) {
      setSelectedIndex(historyService.currentIndex);
      speechService.speak(`Previous result: ${historyService.getSpokenSummary(prev)}`);
    } else {
      speechService.speak('You are already at the newest result.');
    }
  };

  const handleClear = () => {
    historyService.clearAll();
    setItems([]);
    speechService.speak('History has been successfully cleared.');
  };

  return (
    <div className="modal-overlay" role="dialog" aria-modal="true" aria-label="Saved History">
      <div className="modal-content">
        <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
          <h2>Saved History ({items.length})</h2>
          <div style={{ display: 'flex', gap: '8px' }}>
            {items.length > 0 && (
              <button
                type="button"
                onClick={handleClear}
                className="btn btn-danger"
                style={{ minHeight: '44px', padding: '8px 12px' }}
                aria-label="Clear all history"
              >
                <Trash2 size={20} /> Clear
              </button>
            )}
            <button
              type="button"
              onClick={onClose}
              className="btn btn-secondary"
              style={{ minHeight: '44px', padding: '8px 12px' }}
              aria-label="Close history modal"
            >
              <X size={20} />
            </button>
          </div>
        </div>

        {items.length === 0 ? (
          <p style={{ textAlign: 'center', margin: '30px 0', fontSize: '1.2rem' }}>
            No history saved yet. Try reading text or identifying objects!
          </p>
        ) : (
          <div style={{ display: 'flex', flexDirection: 'column', gap: '12px' }}>
            {items.map((item, idx) => {
              const isSelected = idx === selectedIndex;
              return (
                <div
                  key={item.id}
                  style={{
                    backgroundColor: isSelected ? 'rgba(255, 215, 0, 0.15)' : 'rgba(255, 255, 255, 0.05)',
                    border: `2px solid ${isSelected ? 'var(--primary-color)' : 'transparent'}`,
                    borderRadius: '12px',
                    padding: '16px',
                    cursor: 'pointer',
                  }}
                  onClick={() => {
                    historyService.currentIndex = idx;
                    setSelectedIndex(idx);
                    speechService.speak(historyService.getSpokenSummary(item));
                  }}
                  role="button"
                  tabIndex={0}
                  aria-label={`${item.title}: ${item.content}`}
                >
                  <div style={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
                    <h3 style={{ color: 'var(--primary-color)', fontSize: '1.2rem' }}>{item.title}</h3>
                    <span style={{ fontSize: '0.9rem', color: '#999999' }}>{item.timestamp}</span>
                  </div>
                  <p style={{ marginTop: '8px', color: '#ffffff', fontSize: '1.1rem' }}>{item.content}</p>
                </div>
              );
            })}
          </div>
        )}

        {/* Navigation buttons */}
        <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '12px', marginTop: '16px' }}>
          <button
            type="button"
            onClick={handlePrevious}
            className="btn btn-secondary"
            aria-label="Previous result. Or say Previous Result"
          >
            <ChevronLeft size={24} /> Previous
          </button>
          <button
            type="button"
            onClick={handleNext}
            className="btn btn-primary"
            aria-label="Next result. Or say Next Result"
          >
            Next <ChevronRight size={24} />
          </button>
        </div>
      </div>
    </div>
  );
}

