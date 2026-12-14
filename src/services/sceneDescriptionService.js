import { objectDetectionService } from './objectDetectionService';
import { speechService } from './speechService';
import { historyService } from './historyService';

const FURNITURE   = new Set(['chair', 'couch', 'sofa', 'bed', 'dining table', 'bench', 'desk']);
const ELECTRONICS = new Set(['tv', 'laptop', 'keyboard', 'mouse', 'remote', 'cell phone', 'monitor']);
const KITCHEN     = new Set(['refrigerator', 'microwave', 'oven', 'sink', 'toaster', 'cup', 'bottle', 'bowl', 'fork', 'knife', 'spoon']);
const OUTDOOR     = new Set(['car', 'truck', 'bus', 'bicycle', 'motorcycle', 'traffic light', 'stop sign', 'potted plant']);

class SceneDescriptionService {
  constructor() {
    this.isDescribing = false;
  }

  joinList(items) {
    if (items.length === 0) return '';
    if (items.length === 1) return items[0];
    if (items.length === 2) return `${items[0]} and ${items[1]}`;
    return `${items.slice(0, -1).join(', ')}, and ${items[items.length - 1]}`;
  }

  label(d) {
    return `${d.article} ${d.class}`;
  }

  guessContext(classes) {
    let furniture = 0, electronics = 0, kitchen = 0, outdoor = 0;
    for (const c of classes) {
      if (FURNITURE.has(c))   furniture++;
      if (ELECTRONICS.has(c)) electronics++;
      if (KITCHEN.has(c))     kitchen++;
      if (OUTDOOR.has(c))     outdoor++;
    }
    if (outdoor >= 2)                       return 'You appear to be outdoors.';
    if (kitchen >= 2)                       return 'You appear to be in a kitchen.';
    if (furniture >= 1 && electronics >= 1) return 'You appear to be in a living room or office.';
    if (furniture >= 2)                     return 'You appear to be in a room with furniture.';
    return '';
  }

  async describeScene(videoElement, colorCanvas) {
    if (this.isDescribing) {
      await speechService.speak('Still observing. Please wait a moment.');
      return;
    }
    this.isDescribing = true;
    try {
      await speechService.speak('Looking at your surroundings. Please hold the camera steady.');

      const detections = await objectDetectionService.detectForScene(videoElement, colorCanvas);

      if (!detections || detections.length === 0) {
        const msg = 'Nothing clearly visible. Try better lighting or hold the camera steadier.';
        await speechService.speak(msg);
        historyService.addItem({ type: 'scene_description', title: 'Scene Description', content: msg });
        return;
      }

      const people  = detections.filter((d) => d.class === 'person');
      const objects = detections.filter((d) => d.class !== 'person');
      const left    = objects.filter((d) => d.spatial === 'on your left');
      const center  = objects.filter((d) => d.spatial === 'in front of you');
      const right   = objects.filter((d) => d.spatial === 'on your right');

      const contextLine = this.guessContext(objects.map((d) => d.class));
      const sentences   = [];

      if (contextLine) sentences.push(contextLine);

      if (people.length === 1) {
        sentences.push(`There is one person ${people[0].spatial}.`);
      } else if (people.length > 1) {
        const byPos = {};
        for (const p of people) byPos[p.spatial] = (byPos[p.spatial] || 0) + 1;
        const bits = Object.entries(byPos).map(([pos, n]) => `${n} ${pos}`);
        sentences.push(`There are ${people.length} people: ${this.joinList(bits)}.`);
      }

      if (center.length > 0) sentences.push(`Directly in front of you: ${this.joinList(center.map((d) => this.label(d)))}.`);
      if (left.length > 0)   sentences.push(`To your left: ${this.joinList(left.map((d) => this.label(d)))}.`);
      if (right.length > 0)  sentences.push(`To your right: ${this.joinList(right.map((d) => this.label(d)))}.`);

      if (sentences.length === 0) {
        sentences.push(`I can see ${this.joinList(detections.map((d) => this.label(d)))}.`);
      }

      const description = sentences.join(' ');
      historyService.addItem({ type: 'scene_description', title: 'Scene Description', content: description });
      await speechService.speak(description);
      return description;
    } catch (e) {
      console.error('[Scene] describeScene error:', e);
      await speechService.speak('Could not describe the scene. Please try again.');
    } finally {
      this.isDescribing = false;
    }
  }
}

export const sceneDescriptionService = new SceneDescriptionService();
