import React, {
  useEffect,
  useRef,
  useState,
  useImperativeHandle,
  forwardRef,
  useCallback,
} from 'react';
import { SwitchCamera, X, RefreshCw, Eye, EyeOff } from 'lucide-react';
import { speechService } from '../services/speechService';
import { ocrService } from '../services/ocrService';
import { objectDetectionService } from '../services/objectDetectionService';
import { sceneDescriptionService } from '../services/sceneDescriptionService';

// ── Bounding-box drawing ─────────────────────────────────────────────────────
const BOX_COLORS = [
  '#ffd700', '#00e5ff', '#00e676', '#ff6d00',
  '#e040fb', '#ff5252', '#40c4ff', '#b2ff59',
];

function getBoxColor(index) {
  return BOX_COLORS[index % BOX_COLORS.length];
}

function drawDetections(canvas, video, detections) {
  if (!canvas || !video) return;
  const W = video.videoWidth  || 640;
  const H = video.videoHeight || 480;
  canvas.width  = W;
  canvas.height = H;
  const ctx = canvas.getContext('2d');
  ctx.clearRect(0, 0, W, H);

  detections.forEach((d, i) => {
    const [x, y, w, h] = d.bbox;
    const color = getBoxColor(i);

    // Semi-transparent fill
    ctx.fillStyle = `${color}22`;
    ctx.fillRect(x, y, w, h);

    // Bold border
    ctx.strokeStyle = color;
    ctx.lineWidth = 3;
    ctx.strokeRect(x, y, w, h);

    // Corner accents
    const cs = Math.min(w, h, 24);
    ctx.lineWidth = 5;
    [[x, y], [x + w, y], [x, y + h], [x + w, y + h]].forEach(([cx, cy], ci) => {
      ctx.beginPath();
      const hSign = ci % 2 === 0 ? 1 : -1;
      const vSign = ci < 2 ? 1 : -1;
      ctx.moveTo(cx + hSign * cs, cy);
      ctx.lineTo(cx, cy);
      ctx.lineTo(cx, cy + vSign * cs);
      ctx.stroke();
    });

    // Label background
    const labelParts = [
      d.color ? d.color : '',
      d.size   ? d.size  : '',
      d.class,
      `${d.percentage}%`,
    ].filter(Boolean);
    const label = labelParts.join(' ');
    const subLabel = d.spatial;

    ctx.font = 'bold 15px system-ui, sans-serif';
    const labelW  = Math.max(ctx.measureText(label).width, ctx.measureText(subLabel).width) + 14;
    const labelH  = 42;
    const labelX  = Math.min(x, W - labelW - 2);
    const labelY  = y > labelH + 4 ? y - labelH - 4 : y + h + 4;

    // Pill background
    ctx.fillStyle = color;
    ctx.beginPath();
    ctx.roundRect(labelX, labelY, labelW, labelH, 6);
    ctx.fill();

    // Text
    ctx.fillStyle = '#000';
    ctx.fillText(label,    labelX + 7, labelY + 15);
    ctx.font = '12px system-ui, sans-serif';
    ctx.fillText(subLabel, labelX + 7, labelY + 32);
  });
}

// ── Component ────────────────────────────────────────────────────────────────
const CameraView = forwardRef(({ onClose, onReady }, ref) => {
  const videoRef        = useRef(null);
  const canvasRef       = useRef(null);
  const streamRef       = useRef(null);
  const readyNotified   = useRef(false);
  const onReadyRef      = useRef(onReady);
  onReadyRef.current    = onReady;

  // Live detection loop refs
  const liveLoopRef     = useRef(null);   // requestAnimationFrame id
  const liveActiveRef   = useRef(false);  // flag read inside the loop

  const [facingMode,    setFacingMode]    = useState('environment');
  const [isProcessing,  setIsProcessing]  = useState(false);
  const [statusMessage, setStatusMessage] = useState('Point camera at text or objects.');
  const [liveMode,      setLiveMode]      = useState(false);

  // ── Camera setup ─────────────────────────────────────────────────────────
  useEffect(() => {
    let cancelled = false;
    readyNotified.current = false;

    async function setupCamera() {
      if (streamRef.current) {
        streamRef.current.getTracks().forEach((t) => t.stop());
        streamRef.current = null;
      }
      try {
        const stream = await navigator.mediaDevices.getUserMedia({
          video: { facingMode: { ideal: facingMode }, width: { ideal: 1280 }, height: { ideal: 720 } },
          audio: false,
        });
        if (cancelled) { stream.getTracks().forEach((t) => t.stop()); return; }
        streamRef.current = stream;
        const video = videoRef.current;
        if (!video) return;
        video.srcObject = stream;
        await video.play().catch(() => {});
        const markReady = () => {
          if (readyNotified.current || video.videoWidth < 2) return;
          readyNotified.current = true;
          onReadyRef.current?.();
        };
        if (video.readyState >= 2) markReady();
        else video.onloadeddata = markReady;
      } catch (err) {
        console.error('Camera error:', err);
        speechService.speak('Could not access the camera. Please allow camera permissions.');
        setStatusMessage('Camera error. Please grant camera permission.');
      }
    }

    setupCamera();
    return () => {
      cancelled = true;
      if (streamRef.current) { streamRef.current.getTracks().forEach((t) => t.stop()); streamRef.current = null; }
    };
  }, [facingMode]);

  // ── Expose methods ───────────────────────────────────────────────────────
  useImperativeHandle(ref, () => ({
    handleReadText:           () => performReadText(),
    handleIdentifyObjects:    () => performIdentifyObjects(),
    handleDescribeSurroundings: () => performDescribeSurroundings(),
    handleTakePicture:        () => performTakePicture(),
  }));

  // ── Helpers ──────────────────────────────────────────────────────────────
  const waitForFrame = async () => {
    const video = videoRef.current;
    if (!video) return false;
    for (let i = 0; i < 20; i++) {
      if (video.readyState >= 3 && video.videoWidth > 10 && !video.paused) return true;
      await new Promise((r) => setTimeout(r, 50));
    }
    return (video.videoWidth || 0) > 10;
  };

  /** Draw the current video frame onto an offscreen canvas and return it. */
  const captureCanvas = () => {
    const video = videoRef.current;
    if (!video || !video.videoWidth) return null;
    const c = document.createElement('canvas');
    c.width  = video.videoWidth;
    c.height = video.videoHeight;
    c.getContext('2d').drawImage(video, 0, 0);
    return c;
  };

  // ── Live detection loop ──────────────────────────────────────────────────
  // Track when we last spoke to avoid flooding TTS
  const lastSpokeRef    = useRef(0);
  const lastObjectsRef  = useRef('');   // serialized key to detect changes
  const SPEAK_INTERVAL  = 2000;        // ms between announcements

  const stopLiveLoop = useCallback(() => {
    liveActiveRef.current = false;
    if (liveLoopRef.current) {
      cancelAnimationFrame(liveLoopRef.current);
      liveLoopRef.current = null;
    }
    // Clear overlay
    const canvas = canvasRef.current;
    if (canvas) canvas.getContext('2d').clearRect(0, 0, canvas.width, canvas.height);
    setLiveMode(false);
    setStatusMessage('Point camera at text or objects.');
  }, []);

  const startLiveLoop = useCallback(() => {
    if (liveActiveRef.current) return;
    liveActiveRef.current = true;
    setLiveMode(true);
    setStatusMessage('Live detection active — scanning…');
    speechService.speak('Live detection started.');

    let frameCount = 0;
    const DETECT_EVERY = 8; // run model every N animation frames (~7 fps on 60 Hz)

    const loop = async () => {
      if (!liveActiveRef.current) return;

      frameCount++;
      if (frameCount % DETECT_EVERY === 0) {
        const video = videoRef.current;
        if (video && video.readyState >= 3 && video.videoWidth > 10) {
          const colorCanvas = captureCanvas();
          const detections  = await objectDetectionService.detectLive(video, colorCanvas);

          drawDetections(canvasRef.current, video, detections);

          // Speak if objects changed or enough time passed
          const key = detections.map((d) => `${d.class}_${d.spatial}`).sort().join(',');
          const now = Date.now();
          if (
            detections.length > 0 &&
            (key !== lastObjectsRef.current || now - lastSpokeRef.current > SPEAK_INTERVAL)
          ) {
            lastObjectsRef.current = key;
            lastSpokeRef.current   = now;

            const phrases = detections.map((d) => d.spokenText);
            const sentence =
              phrases.length === 1
                ? `I see ${phrases[0]}.`
                : `I see ${phrases.slice(0, -1).join(', ')}, and ${phrases[phrases.length - 1]}.`;

            // Fire-and-forget so TTS doesn't block the loop
            speechService.speak(sentence);
          } else if (detections.length === 0) {
            lastObjectsRef.current = '';
          }
        }
      }

      if (liveActiveRef.current) {
        liveLoopRef.current = requestAnimationFrame(loop);
      }
    };

    liveLoopRef.current = requestAnimationFrame(loop);
  }, []); // eslint-disable-line react-hooks/exhaustive-deps

  // Stop live loop when camera closes
  useEffect(() => () => stopLiveLoop(), [stopLiveLoop]);

  const toggleLiveMode = () => {
    if (liveActiveRef.current) stopLiveLoop();
    else startLiveLoop();
  };

  // ── Actions ──────────────────────────────────────────────────────────────
  const performReadText = async () => {
    stopLiveLoop();
    setIsProcessing(true);
    setStatusMessage('Capturing frame…');
    try {
      const ready = await waitForFrame();
      if (!ready) { await speechService.speak('Camera not ready. Please wait.'); return; }
      setStatusMessage('Reading text…');
      const canvas = captureCanvas();
      if (!canvas) { await speechService.speak('Could not capture a frame.'); return; }
      await ocrService.readTextFromCanvas(canvas);
    } finally {
      setIsProcessing(false);
      setStatusMessage('Point camera at text or objects.');
    }
  };

  const performIdentifyObjects = async () => {
    stopLiveLoop();
    if (!videoRef.current) return;
    setIsProcessing(true);
    setStatusMessage('Identifying objects…');
    try {
      const ready = await waitForFrame();
      if (!ready) { await speechService.speak('Camera not ready. Please wait.'); return; }
      const colorCanvas = captureCanvas();
      const results = await objectDetectionService.detectObjects(videoRef.current, colorCanvas);
      drawDetections(canvasRef.current, videoRef.current, results);
    } finally {
      setIsProcessing(false);
      setStatusMessage('Identification complete. Tap Live to keep scanning.');
    }
  };

  const performDescribeSurroundings = async () => {
    stopLiveLoop();
    if (!videoRef.current) return;
    setIsProcessing(true);
    setStatusMessage('Analysing surroundings…');
    try {
      const ready = await waitForFrame();
      if (!ready) { await speechService.speak('Camera not ready. Please wait.'); return; }
      const colorCanvas = captureCanvas();
      await sceneDescriptionService.describeScene(videoRef.current, colorCanvas);
    } finally {
      setIsProcessing(false);
      setStatusMessage('Point camera at text or objects.');
    }
  };

  const performTakePicture = async () => {
    const canvas = captureCanvas();
    if (canvas) {
      await speechService.speak('Picture captured.');
      setStatusMessage('Picture taken.');
    }
  };

  const toggleCameraFacing = () => {
    stopLiveLoop();
    setFacingMode((prev) => (prev === 'environment' ? 'user' : 'environment'));
    speechService.speak('Switching camera.');
  };

  // ── Render ────────────────────────────────────────────────────────────────
  return (
    <div
      style={{
        position: 'fixed',
        inset: 0,
        backgroundColor: '#000',
        zIndex: 900,
        display: 'flex',
        flexDirection: 'column',
      }}
    >
      {/* Top bar */}
      <div
        style={{
          padding: '12px 16px',
          display: 'flex',
          justifyContent: 'space-between',
          alignItems: 'center',
          backgroundColor: 'rgba(0,0,0,0.9)',
          zIndex: 10,
          gap: '8px',
        }}
      >
        <h2 style={{ color: 'var(--primary-color)', fontSize: '1.3rem', flex: 1 }}>Live Camera</h2>
        <div style={{ display: 'flex', gap: '8px' }}>
          {/* Live toggle */}
          <button
            type="button"
            onClick={toggleLiveMode}
            className={`btn ${liveMode ? 'btn-accent' : 'btn-secondary'}`}
            aria-label={liveMode ? 'Stop live detection' : 'Start live detection'}
            style={{ minHeight: '44px', padding: '6px 14px', fontSize: '0.9rem', gap: '6px' }}
          >
            {liveMode ? <EyeOff size={20} /> : <Eye size={20} />}
            {liveMode ? 'Stop Live' : 'Live'}
          </button>
          <button
            type="button"
            onClick={toggleCameraFacing}
            className="btn btn-secondary"
            aria-label="Switch camera"
            style={{ minHeight: '44px', padding: '6px 14px' }}
          >
            <SwitchCamera size={22} />
          </button>
          <button
            type="button"
            onClick={onClose}
            className="btn btn-danger"
            aria-label="Close camera"
            style={{ minHeight: '44px', padding: '6px 14px' }}
          >
            <X size={22} />
          </button>
        </div>
      </div>

      {/* Viewfinder */}
      <div style={{ position: 'relative', flex: 1, overflow: 'hidden' }}>
        <video
          ref={videoRef}
          autoPlay
          playsInline
          muted
          style={{ width: '100%', height: '100%', objectFit: 'cover', display: 'block' }}
        />
        <canvas
          ref={canvasRef}
          style={{
            position: 'absolute',
            inset: 0,
            width: '100%',
            height: '100%',
            pointerEvents: 'none',
          }}
        />

        {/* Status badge */}
        <div
          style={{
            position: 'absolute',
            top: '14px',
            left: '50%',
            transform: 'translateX(-50%)',
            backgroundColor: 'rgba(0,0,0,0.80)',
            border: `2px solid ${liveMode ? 'var(--accent-color)' : 'var(--primary-color)'}`,
            color: '#fff',
            padding: '8px 18px',
            borderRadius: '20px',
            fontSize: '1rem',
            fontWeight: 'bold',
            textAlign: 'center',
            maxWidth: '90%',
            whiteSpace: 'nowrap',
            overflow: 'hidden',
            textOverflow: 'ellipsis',
          }}
        >
          {liveMode && (
            <span
              style={{
                display: 'inline-block',
                width: 10,
                height: 10,
                borderRadius: '50%',
                backgroundColor: 'var(--accent-color)',
                marginRight: 8,
                animation: 'pulse-mic 1s infinite',
              }}
            />
          )}
          {statusMessage}
        </div>

        {/* Processing overlay */}
        {isProcessing && (
          <div
            style={{
              position: 'absolute',
              inset: 0,
              backgroundColor: 'rgba(0,0,0,0.55)',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              gap: '12px',
              color: 'var(--primary-color)',
              fontSize: '1.3rem',
              fontWeight: 'bold',
            }}
          >
            <RefreshCw className="animate-spin" size={34} /> Processing…
          </div>
        )}
      </div>

      {/* Button bar */}
      <div
        style={{
          padding: '12px 16px',
          backgroundColor: 'var(--surface-color)',
          display: 'grid',
          gridTemplateColumns: '1fr 1fr',
          gap: '10px',
          zIndex: 10,
        }}
      >
        <button
          type="button"
          onClick={performReadText}
          disabled={isProcessing}
          className="btn btn-primary"
          aria-label="Read Text"
        >
          Read Text
        </button>
        <button
          type="button"
          onClick={performIdentifyObjects}
          disabled={isProcessing}
          className="btn btn-accent"
          aria-label="Identify Objects"
        >
          Identify Objects
        </button>
        <button
          type="button"
          onClick={performDescribeSurroundings}
          disabled={isProcessing}
          className="btn btn-secondary"
          aria-label="Describe Surroundings"
        >
          Describe
        </button>
        <button
          type="button"
          onClick={performTakePicture}
          disabled={isProcessing}
          className="btn btn-secondary"
          aria-label="Take Picture"
        >
          Take Picture
        </button>
      </div>
    </div>
  );
});

export default CameraView;
