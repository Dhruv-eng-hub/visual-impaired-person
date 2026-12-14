const STORAGE_KEY = 'vision_voice_history_v1';

class HistoryService {
  constructor() {
    this.currentIndex = 0;
  }

  getItems() {
    try {
      const data = localStorage.getItem(STORAGE_KEY);
      return data ? JSON.parse(data) : [];
    } catch (e) {
      console.error('Error reading history:', e);
      return [];
    }
  }

  addItem({ type, title, content }) {
    const items = this.getItems();
    const newItem = {
      id: Date.now(),
      type,
      title,
      content,
      timestamp: new Date().toLocaleString(),
    };
    items.unshift(newItem); // newest first
    try {
      localStorage.setItem(STORAGE_KEY, JSON.stringify(items));
    } catch (e) {
      console.error('Error saving history:', e);
    }
    this.currentIndex = 0;
    return newItem;
  }

  getCurrentItem() {
    const items = this.getItems();
    if (items.length === 0) return null;
    if (this.currentIndex < 0 || this.currentIndex >= items.length) {
      this.currentIndex = 0;
    }
    return items[this.currentIndex];
  }

  getNextItem() {
    const items = this.getItems();
    if (items.length === 0) return null;
    if (this.currentIndex < items.length - 1) {
      this.currentIndex++;
      return items[this.currentIndex];
    }
    return null; // Already at oldest item
  }

  getPreviousItem() {
    const items = this.getItems();
    if (items.length === 0) return null;
    if (this.currentIndex > 0) {
      this.currentIndex--;
      return items[this.currentIndex];
    }
    return null; // Already at newest item
  }

  clearAll() {
    try {
      localStorage.removeItem(STORAGE_KEY);
    } catch (e) {
      console.error('Error clearing history:', e);
    }
    this.currentIndex = 0;
  }

  getSpokenSummary(item) {
    if (!item) return 'No result available.';
    return `${item.title} recorded on ${item.timestamp}: ${item.content}`;
  }
}

export const historyService = new HistoryService();

