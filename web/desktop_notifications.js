// web/desktop_notifications.js
// Desktop notification service for web platform

class DesktopNotificationService {
  constructor() {
    this.isSupported = 'Notification' in window;
    this.permissionGranted = false;
  }

  async initialize() {
    if (!this.isSupported) {
      console.log('🔔 Desktop notifications not supported in this browser');
      return;
    }

    try {
      // Request permission
      const permission = await Notification.requestPermission();
      this.permissionGranted = permission === 'granted';
      console.log('🔔 Desktop notification permission:', permission);
    } catch (error) {
      console.error('❌ Error requesting notification permission:', error);
    }
  }

  async showNotification(title, body, icon = '/favicon.ico', tag = '') {
    if (!this.isSupported || !this.permissionGranted) {
      console.log('❌ Desktop notifications not available or permission not granted');
      return;
    }

    try {
      const notification = new Notification(title, {
        body: body,
        icon: icon,
        tag: tag,
        requireInteraction: true, // Keep notification until user interacts
        silent: false, // Play sound
        vibrate: [200, 100, 200], // Vibration pattern (if supported)
      });

      // Auto-close after 10 seconds
      setTimeout(() => {
        notification.close();
      }, 10000);

      // Handle click on notification
      notification.onclick = function() {
        window.focus();
        notification.close();
      };

      console.log('🔔 Desktop notification shown:', title);
    } catch (error) {
      console.error('❌ Error showing desktop notification:', error);
    }
  }

  isNotificationSupported() {
    return this.isSupported;
  }

  isPermissionGranted() {
    return this.permissionGranted;
  }
}

// Create global instance
window.desktopNotificationService = new DesktopNotificationService();

// Initialize when page loads
document.addEventListener('DOMContentLoaded', () => {
  window.desktopNotificationService.initialize();
});
