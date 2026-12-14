import { createWorker } from 'tesseract.js';
import { speechService } from './speechService';
import { historyService } from './historyService';

class OcrService {
  constructor() {
    this.worker = null;
    this.isInitializing = false;
    this.isProcessing = false;
  }

  async getWorker() {
    if (this.worker) return this.worker;
    if (this.isInitializing) {
      while (this.isInitializing) {
        await new Promise((r) => setTimeout(r, 100));
      }
      return this.worker;
    }

    this.isInitializing = true;
    try {
      // OEM 1 = LSTM only (most accurate engine in Tesseract v5)
      this.worker = await createWorker('eng', 1, {
        logger: () => {}, // suppress progress logs
      });
      // PSM 3 = auto page segmentation (best for mixed content: docs, signs, labels)
      // Set DPI to avoid Tesseract's "Invalid resolution 0 dpi" fallback to 70dpi
      await this.worker.setParameters({
        tessedit_pageseg_mode: '3',
        user_defined_dpi: '150',
      });
    } catch (e) {
      console.error('Tesseract worker init failed:', e);
      this.worker = null;
    } finally {
      this.isInitializing = false;
    }
    return this.worker;
  }

  /**
   * Upscale and convert to grayscale for better OCR accuracy.
   * We do NOT apply aggressive contrast stretch — it destroys bright (white paper) areas.
   * Instead we just upscale and desaturate, which is enough for Tesseract LSTM.
   */
  preprocessCanvas(sourceCanvas) {
    const srcW = sourceCanvas.width || 640;
    const srcH = sourceCanvas.height || 480;

    // Target ~1600px wide. Scale up if smaller, leave alone if already big enough.
    const scale = srcW < 1200 ? Math.min(3, Math.ceil(1600 / srcW)) : 1;
    const dstW = Math.round(srcW * scale);
    const dstH = Math.round(srcH * scale);

    const dst = document.createElement('canvas');
    dst.width = dstW;
    dst.height = dstH;
    const ctx = dst.getContext('2d');

    // Use imageSmoothingQuality high so text stays sharp when upscaling
    ctx.imageSmoothingEnabled = true;
    ctx.imageSmoothingQuality = 'high';
    ctx.drawImage(sourceCanvas, 0, 0, dstW, dstH);

    // Convert to grayscale — improves OCR for colour images
    const imageData = ctx.getImageData(0, 0, dstW, dstH);
    const d = imageData.data;
    for (let i = 0; i < d.length; i += 4) {
      // Luminance-weighted grayscale
      const g = Math.round(0.299 * d[i] + 0.587 * d[i + 1] + 0.114 * d[i + 2]);
      d[i] = g;
      d[i + 1] = g;
      d[i + 2] = g;
      // alpha unchanged
    }
    ctx.putImageData(imageData, 0, 0);

    return dst;
  }

  async readTextFromCanvas(canvasElement) {
    if (this.isProcessing) {
      await speechService.speak('Still reading. Please wait.');
      return;
    }
    this.isProcessing = true;

    try {
      await speechService.speak('Reading text. Please hold steady.');

      const worker = await this.getWorker();
      if (!worker) {
        await speechService.speak(
          'Text reading engine could not load. Please check your internet connection and try again.'
        );
        return;
      }

      // Pre-process: upscale + grayscale
      const processed = this.preprocessCanvas(canvasElement);

      const { data } = await worker.recognize(processed);
      const rawText = (data?.text ?? '').trim();

      if (!rawText || rawText.length < 3) {
        await speechService.speak(
          'No text found. Try moving closer to the text, make sure the lighting is good, and hold very steady.'
        );
        return;
      }

      // Clean up for speech:
      // - Collapse tabs and multiple spaces into one space
      // - Turn multiple blank lines (paragraph break) into a short spoken pause (...) 
      // - Turn single newlines (line wrap) into a space
      const cleaned = rawText
        .replace(/\r\n/g, '\n')
        .replace(/[ \t]+/g, ' ')
        .replace(/\n{2,}/g, ' ... ')
        .replace(/\n/g, ' ')
        .replace(/ {2,}/g, ' ')
        .trim();

      historyService.addItem({
        type: 'ocr',
        title: 'Text Recognition',
        content: cleaned,
      });

      // Read the text as-is — no prefix like "Recognized text:"
      await speechService.speak(cleaned);
      return cleaned;
    } catch (e) {
      console.error('OCR error:', e);
      await speechService.speak('Something went wrong while reading text. Please try again.');
    } finally {
      this.isProcessing = false;
    }
  }

  async terminate() {
    if (this.worker) {
      try { await this.worker.terminate(); } catch (_) {}
      this.worker = null;
    }
  }
}

export const ocrService = new OcrService();
