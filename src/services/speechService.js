class SpeechService {
  constructor() {
    this.recognition = null;
    this.synthesis = typeof window !== 'undefined' ? window.speechSynthesis : null;
    this.isListening = false;
    this.isSpeaking = false;
    this.shouldListen = false;
    this.starting = false;
    this.pausedForSpeech = false;
    this.audioUnlocked = false;
    this.lastSpokenText = '';
    this.speechRate = 1.0;
    this.speechPitch = 1.0;
    this.speechVolume = 1.0;
    this.language = 'en-US';
    this.selectedVoice = null;
    this.speakQueue = Promise.resolve();
    this.watchdogId = null;
    this.restartTimer = null;
    this.interimTimer = null;
    this.lastInterim = '';
    this.ignoreUntil = 0;
    this.SpeechRecognitionCtor =
      typeof window !== 'undefined'
        ? window.SpeechRecognition || window.webkitSpeechRecognition
        : null;

    this.onCommandCallback = null;
    this.onInterimCallback = null;
    this.onListeningChangeCallback = null;
    this.onErrorCallback = null;
    this.onSpeakingChangeCallback = null;

    this.initVoices();
    this.startWatchdog();
  }

  initVoices() {
    if (!this.synthesis) return;

    const pickVoice = () => {
      const voices = this.synthesis.getVoices();
      if (!voices.length) return;

      // Prefer high-quality neural / natural voices first (Google, Microsoft, Apple)
      const qualityKeywords = ['google', 'neural', 'natural', 'enhanced', 'premium', 'wavenet', 'studio', 'aria', 'jenny', 'guy'];
      const isQuality = (v) => qualityKeywords.some((k) => v.name.toLowerCase().includes(k));

      this.selectedVoice =
        // Best: en-US quality voice
        voices.find((v) => v.lang === 'en-US' && isQuality(v)) ||
        // Google US English (Chrome on Android/Desktop)
        voices.find((v) => v.name === 'Google US English') ||
        // Google UK English Female
        voices.find((v) => v.name === 'Google UK English Female') ||
        // Microsoft natural voices (Edge / Windows)
        voices.find((v) => v.lang === 'en-US' && v.name.toLowerCase().includes('microsoft')) ||
        // Any en-US voice
        voices.find((v) => v.lang === 'en-US') ||
        // Fallback: any English voice
        voices.find((v) => v.lang.toLowerCase().startsWith('en')) ||
        voices[0];
    };

    pickVoice();
    if (typeof this.synthesis.addEventListener === 'function') {
      this.synthesis.addEventListener('voiceschanged', pickVoice);
    } else {
      this.synthesis.onvoiceschanged = pickVoice;
    }
  }

  startWatchdog() {
    if (!this.synthesis || this.watchdogId) return;
    this.watchdogId = window.setInterval(() => {
      if (this.synthesis.speaking && !this.synthesis.paused) {
        try {
          this.synthesis.pause();
          this.synthesis.resume();
        } catch (e) {
          /* ignore */
        }
      }
    }, 14000);
  }

  notifyListening(active) {
    this.isListening = active;
    if (this.onListeningChangeCallback) this.onListeningChangeCallback(active);
  }

  ensureRecognition() {
    if (this.recognition) return this.recognition;
    if (!this.SpeechRecognitionCtor) return null;

    const recognition = new this.SpeechRecognitionCtor();
    recognition.continuous = true;
    recognition.interimResults = true;
    recognition.maxAlternatives = 5;
    recognition.lang = this.language;

    recognition.onstart = () => {
      this.starting = false;
      if (this.shouldListen) this.notifyListening(true);
    };

    recognition.onresult = (event) => {
      if (this.pausedForSpeech || Date.now() < this.ignoreUntil) return;

      let interimTranscript = '';
      let finalTranscript = '';

      for (let i = event.resultIndex; i < event.results.length; i++) {
        if (event.results[i].isFinal) {
          // Pick the best alternative: prefer one that matches a known command keyword
          const alts = Array.from({ length: event.results[i].length }, (_, j) =>
            event.results[i][j].transcript
          );
          const commandKeywords = [
            'read text', 'read document', 'identify objects', 'identify', 'detect objects',
            'describe surroundings', 'describe', 'open camera', 'take picture', 'take photo',
            'what is this', 'what is that', 'help', 'stop', 'pause', 'resume', 'repeat',
            'go back', 'history', 'next', 'previous', 'exit', 'quit'
          ];
          const bestAlt = alts.find((t) =>
            commandKeywords.some((k) => t.toLowerCase().includes(k))
          ) || alts[0];
          finalTranscript += bestAlt;
        } else {
          interimTranscript += event.results[i][0].transcript;
        }
      }

      if (interimTranscript) {
        this.lastInterim = interimTranscript.trim();
        if (this.onInterimCallback) this.onInterimCallback(this.lastInterim);
        this.armInterimCommit();
      }

      if (finalTranscript.trim()) {
        this.commitTranscript(finalTranscript.trim());
      }
    };

    recognition.onerror = (event) => {
      this.starting = false;
      const error = event.error;

      if (error === 'not-allowed' || error === 'service-not-allowed') {
        this.shouldListen = false;
        this.notifyListening(false);
        if (this.onErrorCallback) {
          this.onErrorCallback('Microphone permission is blocked. Allow the mic, then tap Start.');
        }
        return;
      }

      if (error === 'network') {
        if (this.onErrorCallback) {
          this.onErrorCallback('Voice needs internet (Chrome speech). Check Wi-Fi, then keep talking.');
        }
      }
    };

    recognition.onend = () => {
      this.starting = false;
      if (!this.shouldListen || this.pausedForSpeech) return;
      this.scheduleRestart(280);
    };

    this.recognition = recognition;
    return recognition;
  }

  armInterimCommit() {
    if (this.interimTimer) window.clearTimeout(this.interimTimer);
    this.interimTimer = window.setTimeout(() => {
      this.interimTimer = null;
      if (this.lastInterim) this.commitTranscript(this.lastInterim);
    }, 850);
  }

  commitTranscript(text) {
    if (this.interimTimer) {
      window.clearTimeout(this.interimTimer);
      this.interimTimer = null;
    }
    this.lastInterim = '';

    const trimmed = (text || '').trim();
    if (!trimmed) return;
    if (this.pausedForSpeech || Date.now() < this.ignoreUntil) return;

    const isStop = /\b(stop|cancel|halt|shut up|stop speaking)\b/i.test(trimmed);
    if (this.isSpeaking && !isStop) return;

    if (this.onInterimCallback) this.onInterimCallback(trimmed);
    if (this.onCommandCallback) this.onCommandCallback(trimmed);
  }

  scheduleRestart(delayMs) {
    if (!this.shouldListen || this.pausedForSpeech) return;
    if (this.restartTimer) window.clearTimeout(this.restartTimer);
    this.restartTimer = window.setTimeout(() => {
      this.restartTimer = null;
      this._startRecognition();
    }, delayMs);
  }

  _startRecognition() {
    if (!this.shouldListen || this.pausedForSpeech || this.starting) return;

    const recognition = this.ensureRecognition();
    if (!recognition) {
      this.notifyListening(false);
      if (this.onErrorCallback) {
        this.onErrorCallback('Voice commands need Chrome or Edge on this device.');
      }
      return;
    }

    this.starting = true;
    try {
      recognition.lang = this.language;
      recognition.start();
    } catch (e) {
      this.starting = false;
      const message = String(e?.message || e);
      if (message.includes('already started')) return;
      this.scheduleRestart(500);
    }
  }

  pauseRecognitionForSpeech() {
    this.pausedForSpeech = true;
    if (this.restartTimer) {
      window.clearTimeout(this.restartTimer);
      this.restartTimer = null;
    }
    if (this.interimTimer) {
      window.clearTimeout(this.interimTimer);
      this.interimTimer = null;
    }
    if (this.recognition) {
      try {
        this.recognition.stop();
      } catch (e) {
        /* ignore */
      }
    }
  }

  resumeRecognitionAfterSpeech() {
    this.pausedForSpeech = false;
    this.ignoreUntil = Date.now() + 350;
    if (this.shouldListen) this.scheduleRestart(250);
  }

  async unlockAudio() {
    if (!this.synthesis) return;
    this.audioUnlocked = true;
    try {
      const warm = new SpeechSynthesisUtterance(' ');
      warm.volume = 0;
      this.synthesis.speak(warm);
      this.synthesis.cancel();
    } catch (e) {
      /* ignore */
    }
  }

  async requestMicrophone() {
    if (!this.SpeechRecognitionCtor) {
      if (this.onErrorCallback) {
        this.onErrorCallback('Voice commands need Chrome or Edge on this device.');
      }
      return false;
    }

    if (!navigator.mediaDevices?.getUserMedia) return true;

    try {
      if (navigator.permissions?.query) {
        try {
          const status = await navigator.permissions.query({ name: 'microphone' });
          if (status.state === 'denied') {
            if (this.onErrorCallback) {
              this.onErrorCallback('Please allow microphone access so I can hear your commands.');
            }
            return false;
          }
          if (status.state === 'granted') return true;
        } catch (e) {
          /* Firefox / some Chromium builds reject microphone permission query */
        }
      }

      const stream = await navigator.mediaDevices.getUserMedia({
        audio: { echoCancellation: true, noiseSuppression: true },
      });
      await new Promise((r) => window.setTimeout(r, 120));
      stream.getTracks().forEach((track) => track.stop());
      await new Promise((r) => window.setTimeout(r, 220));
      return true;
    } catch (e) {
      if (this.onErrorCallback) {
        this.onErrorCallback('Please allow microphone access so I can hear your commands.');
      }
      return false;
    }
  }

  startListening() {
    this.shouldListen = true;
    this.pausedForSpeech = false;
    this.notifyListening(true);
    this._startRecognition();
  }

  stopListening() {
    this.shouldListen = false;
    this.starting = false;
    this.pausedForSpeech = false;
    if (this.restartTimer) {
      window.clearTimeout(this.restartTimer);
      this.restartTimer = null;
    }
    if (this.interimTimer) {
      window.clearTimeout(this.interimTimer);
      this.interimTimer = null;
    }
    if (this.recognition) {
      try {
        this.recognition.onend = null;
        this.recognition.stop();
      } catch (e) {
        /* ignore */
      }
      this.recognition = null;
    }
    this.notifyListening(false);
  }

  speak(text, saveForRepeat = true) {
    if (!text || !this.synthesis) return Promise.resolve();

    this.speakQueue = this.speakQueue.then(
      () => this._speakOnce(text, saveForRepeat),
      () => this._speakOnce(text, saveForRepeat)
    );
    return this.speakQueue;
  }

  _speakOnce(text, saveForRepeat) {
    return new Promise((resolve) => {
      this.isSpeaking = true;
      if (this.onSpeakingChangeCallback) this.onSpeakingChangeCallback(true);
      this.pauseRecognitionForSpeech();

      if (saveForRepeat) this.lastSpokenText = text;

      try {
        this.synthesis.cancel();
      } catch (e) {
        /* ignore */
      }

      const utterance = new SpeechSynthesisUtterance(text);
      utterance.rate = this.speechRate;
      utterance.pitch = this.speechPitch;
      utterance.volume = this.speechVolume;
      utterance.lang = this.language;
      if (this.selectedVoice) utterance.voice = this.selectedVoice;

      let finished = false;
      let safetyTimer = null;
      const finish = () => {
        if (finished) return;
        finished = true;
        if (safetyTimer) window.clearTimeout(safetyTimer);
        this.isSpeaking = false;
        if (this.onSpeakingChangeCallback) this.onSpeakingChangeCallback(false);
        this.resumeRecognitionAfterSpeech();
        resolve();
      };

      utterance.onend = finish;
      utterance.onerror = () => finish();

      window.setTimeout(() => {
        try {
          this.synthesis.speak(utterance);
          if (this.synthesis.paused) this.synthesis.resume();
        } catch (e) {
          finish();
        }
      }, 40);

      // ~150ms per character at normal speech rate; floor 10 s, cap 5 min
      const estimatedMs = Math.min(300000, Math.max(10000, text.length * 150 + 3000));
      safetyTimer = window.setTimeout(finish, estimatedMs);
    });
  }

  stop() {
    try {
      if (this.synthesis) this.synthesis.cancel();
    } catch (e) {
      /* ignore */
    }
    this.isSpeaking = false;
    this.resumeRecognitionAfterSpeech();
  }

  pause() {
    if (this.synthesis) this.synthesis.pause();
  }

  resume() {
    if (this.synthesis && this.synthesis.paused) {
      this.synthesis.resume();
    } else if (this.lastSpokenText) {
      this.speak(this.lastSpokenText, false);
    }
  }

  repeat() {
    if (this.lastSpokenText) {
      this.speak(this.lastSpokenText, false);
    } else {
      this.speak('There is no previous result to repeat.');
    }
  }

  setLanguage(lang) {
    this.language = lang || 'en-US';
    if (this.recognition) this.recognition.lang = this.language;
    this.initVoices();
  }

  setRate(rate) {
    this.speechRate = rate;
  }

  setPitch(pitch) {
    this.speechPitch = pitch;
  }

  setVolume(volume) {
    this.speechVolume = volume;
  }
}

export const speechService = new SpeechService();
