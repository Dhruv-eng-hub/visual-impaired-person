import { ObjectDetector, FilesetResolver } from '@mediapipe/tasks-vision';
import { speechService } from './speechService';
import { historyService } from './historyService';

// ── Colour sampling ──────────────────────────────────────────────────────────
const COLOR_NAMES = [
  { name: 'red',    h: [345, 360] },
  { name: 'red',    h: [0,   10]  },
  { name: 'orange', h: [10,  40]  },
  { name: 'yellow', h: [40,  70]  },
  { name: 'green',  h: [70,  160] },
  { name: 'cyan',   h: [160, 195] },
  { name: 'blue',   h: [195, 255] },
  { name: 'purple', h: [255, 310] },
  { name: 'pink',   h: [310, 345] },
];

function rgbToHsl(r, g, b) {
  r /= 255; g /= 255; b /= 255;
  const max = Math.max(r, g, b), min = Math.min(r, g, b);
  const l = (max + min) / 2;
  if (max === min) return [0, 0, l];
  const d = max - min;
  const s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
  let h;
  if (max === r)      h = ((g - b) / d + (g < b ? 6 : 0)) / 6;
  else if (max === g) h = ((b - r) / d + 2) / 6;
  else                h = ((r - g) / d + 4) / 6;
  return [h * 360, s, l];
}

function getColorName(r, g, b) {
  const [h, s, l] = rgbToHsl(r, g, b);
  if (l < 0.15) return 'black';
  if (l > 0.85) return 'white';
  if (s < 0.15) return 'grey';
  for (const { name, h: [lo, hi] } of COLOR_NAMES) {
    if (h >= lo && h < hi) return name;
  }
  return '';
}

function sampleColor(canvas, bbox) {
  try {
    const ctx = canvas.getContext('2d');
    const { originX: bx, originY: by, width: bw, height: bh } = bbox;
    const counts = {};
    const steps  = 4;
    for (let xi = 0; xi < steps; xi++) {
      for (let yi = 0; yi < steps; yi++) {
        const px = Math.round(bx + (bw / (steps + 1)) * (xi + 1));
        const py = Math.round(by + (bh / (steps + 1)) * (yi + 1));
        const [r, g, b] = ctx.getImageData(px, py, 1, 1).data;
        const name = getColorName(r, g, b);
        if (name) counts[name] = (counts[name] || 0) + 1;
      }
    }
    const entries = Object.entries(counts);
    return entries.length ? entries.sort((a, b) => b[1] - a[1])[0][0] : '';
  } catch {
    return '';
  }
}

function estimateSize(bbox, imageWidth, imageHeight) {
  const area = (bbox.width * bbox.height) / (imageWidth * imageHeight);
  if (area > 0.25) return 'large';
  if (area > 0.06) return 'medium-sized';
  return 'small';
}

function getSpatialPosition(bbox, imageWidth) {
  const cx = bbox.originX + bbox.width / 2;
  const r  = cx / imageWidth;
  if (r < 0.33) return 'on your left';
  if (r > 0.67) return 'on your right';
  return 'in front of you';
}

function getArticle(word) {
  if (!word) return 'a';
  return ['a', 'e', 'i', 'o', 'u'].includes(word[0].toLowerCase()) ? 'an' : 'a';
}

function buildSpokenText(cls, article, spatial, color) {
  const colorPart = color ? `${color} ` : '';
  return `${spatial}, ${article} ${colorPart}${cls}`;
}

function captureFrame(videoElement) {
  const w = videoElement.videoWidth  || 640;
  const h = videoElement.videoHeight || 480;
  const c = document.createElement('canvas');
  c.width  = w;
  c.height = h;
  c.getContext('2d').drawImage(videoElement, 0, 0, w, h);
  return c;
}

// ── WASM served from public/mediapipe (works in dev, LAN, and Vercel production) ──
const WASM_PATH  = '/mediapipe';
// EfficientDet-Lite0: fast, accurate, 90 COCO classes (phone, book, pen etc.)
const MODEL_URL  = 'https://storage.googleapis.com/mediapipe-models/object_detector/efficientdet_lite0/float16/1/efficientdet_lite0.tflite';

class ObjectDetectionService {
  constructor() {
    this.detector       = null;
    this.isDetecting    = false;
    this.isSceneRunning = false;
    this._loadPromise   = null;
  }

  async loadModel() {
    if (this.detector)    return this.detector;
    if (this._loadPromise) return this._loadPromise;

    this._loadPromise = (async () => {
      try {
        const vision = await FilesetResolver.forVisionTasks(WASM_PATH);

        // Try GPU first, fall back to CPU automatically
        let detector = null;
        for (const delegate of ['GPU', 'CPU']) {
          try {
            detector = await ObjectDetector.createFromOptions(vision, {
              baseOptions: { modelAssetPath: MODEL_URL, delegate },
              scoreThreshold: 0.25,   // low threshold — catch phones, pens, books
              maxResults: 20,
              runningMode: 'IMAGE',
            });
            console.log(`[ODS] MediaPipe loaded on ${delegate}`);
            break;
          } catch (e) {
            console.warn(`[ODS] ${delegate} failed, trying next:`, e.message);
          }
        }
        this.detector = detector;
      } catch (e) {
        console.error('[ODS] Model load failed completely:', e);
        this.detector = null;
      }
      return this.detector;
    })();

    return this._loadPromise;
  }

  async _detect(canvas, scoreThreshold = 0.25) {
    const detector = await this.loadModel();
    if (!detector) return [];

    const W = canvas.width  || 640;
    const H = canvas.height || 480;

    let result;
    try {
      result = detector.detect(canvas);
    } catch (e) {
      console.error('[ODS] detect() error:', e);
      return [];
    }

    if (!result?.detections?.length) return [];

    return result.detections
      .filter((d) => (d.categories?.[0]?.score ?? 0) >= scoreThreshold)
      .map((d) => {
        const bbox    = d.boundingBox;
        const cls     = d.categories[0].categoryName.toLowerCase().replace(/_/g, ' ');
        const score   = d.categories[0].score;
        const spatial = getSpatialPosition(bbox, W);
        const article = getArticle(cls);
        const size    = estimateSize(bbox, W, H);
        const color   = sampleColor(canvas, bbox);
        const spoken  = buildSpokenText(cls, article, spatial, color);

        return {
          class:      cls,
          score,
          bbox:       [bbox.originX, bbox.originY, bbox.width, bbox.height],
          spatial,
          article,
          size,
          color,
          percentage: Math.round(score * 100),
          spokenText: spoken,
        };
      });
  }

  // ── Identify Objects (one-shot) ──────────────────────────────────────────
  async detectObjects(videoElement, _colorCanvas) {
    if (this.isDetecting) {
      await speechService.speak('Still identifying. Please wait.');
      return [];
    }
    this.isDetecting = true;
    try {
      // 3 frames 150 ms apart — merge best detection per class
      const f1 = captureFrame(videoElement);
      await new Promise(r => setTimeout(r, 150));
      const f2 = captureFrame(videoElement);
      await new Promise(r => setTimeout(r, 150));
      const f3 = captureFrame(videoElement);

      const [r1, r2, r3] = await Promise.all([
        this._detect(f1),
        this._detect(f2),
        this._detect(f3),
      ]);

      const best = new Map();
      for (const det of [...r1, ...r2, ...r3]) {
        const existing = best.get(det.class);
        if (!existing || det.score > existing.score) best.set(det.class, det);
      }
      const detections = [...best.values()].sort((a, b) => b.score - a.score);

      if (detections.length === 0) {
        await speechService.speak(
          'No objects detected. Hold the camera steady with good lighting and try again.'
        );
        return [];
      }

      const phrases  = detections.map((d) => d.spokenText);
      const sentence =
        phrases.length === 1
          ? `I can see ${phrases[0]}.`
          : `I can see ${phrases.slice(0, -1).join(', ')}, and ${phrases[phrases.length - 1]}.`;

      await speechService.speak(sentence);
      historyService.addItem({
        type:    'object_detection',
        title:   'Object Detection',
        content: detections.map((d) => `${d.color ? d.color + ' ' : ''}${d.class} (${d.spatial})`).join(', '),
      });

      return detections;
    } catch (e) {
      console.error('[ODS] detectObjects error:', e);
      await speechService.speak('Could not identify objects. Please try again.');
      return [];
    } finally {
      this.isDetecting = false;
    }
  }

  // ── Live detection ───────────────────────────────────────────────────────
  async detectLive(videoElement) {
    if (!this.detector) { await this.loadModel(); }
    if (!this.detector) return [];
    try {
      return await this._detect(captureFrame(videoElement), 0.3);
    } catch {
      return [];
    }
  }

  // ── Describe Surroundings ────────────────────────────────────────────────
  async detectForScene(videoElement, colorCanvas) {
    if (this.isSceneRunning) return [];
    this.isSceneRunning = true;
    try {
      const canvas = colorCanvas || captureFrame(videoElement);
      return await this._detect(canvas, 0.25);
    } catch (e) {
      console.error('[ODS] detectForScene error:', e);
      return [];
    } finally {
      this.isSceneRunning = false;
    }
  }
}

export const objectDetectionService = new ObjectDetectionService();
