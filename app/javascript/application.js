// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"
import "cable"
import { OverlayManager } from "es/overlay_manager"

// Singleton overlay stack must clear across Turbo navigations (DOM nodes are replaced).
document.addEventListener("turbo:before-cache", () => OverlayManager.clear())
document.addEventListener("turbo:before-render", () => OverlayManager.clear())
document.addEventListener("turbo:visit", () => OverlayManager.clear())
