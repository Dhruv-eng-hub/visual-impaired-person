import React from 'react';
import { PIPELINE_STAGES } from '../pipeline/commandProcessor';

const STEPS = [
  { id: PIPELINE_STAGES.STT, label: 'Speech-to-Text' },
  { id: PIPELINE_STAGES.INTENT, label: 'Intent' },
  { id: PIPELINE_STAGES.COMMAND, label: 'Command Processor' },
  { id: PIPELINE_STAGES.CAMERA, label: 'Camera' },
  { id: PIPELINE_STAGES.CAPTURE, label: 'Image Capture' },
  { id: PIPELINE_STAGES.AI, label: 'AI Engine' },
  { id: PIPELINE_STAGES.TTS, label: 'Text-to-Speech' },
  { id: PIPELINE_STAGES.HISTORY, label: 'History (JSON)' },
];

export default function ArchitectureFlow({ stage }) {
  return (
    <section
      aria-label="System pipeline matching the voice assistant architecture"
      className="architecture-flow"
    >
      <p className="architecture-flow-title">Voice → Camera / AI → Speech</p>
      <ol className="architecture-flow-list">
        {STEPS.map((step) => {
          const active = stage === step.id;
          return (
            <li
              key={step.id}
              className={active ? 'architecture-step active' : 'architecture-step'}
              aria-current={active ? 'step' : undefined}
            >
              {step.label}
            </li>
          );
        })}
      </ol>
    </section>
  );
}
