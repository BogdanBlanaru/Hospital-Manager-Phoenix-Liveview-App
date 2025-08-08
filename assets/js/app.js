// If you want to use Phoenix channels, run `mix help phx.gen.channel`
// to get started and then uncomment the line below.
// import "./user_socket.js"

// You can include dependencies in two ways.
//
// The simplest option is to put them in assets/vendor and
// import them using relative paths:
//
//     import "../vendor/some-package.js"
//
// Alternatively, you can `npm install some-package --prefix assets` and import
// them using a path starting with the package name:
//
//     import "some-package"
//

// Include phoenix_html to handle method=PUT/DELETE in forms and buttons.
import "phoenix_html"
// Establish Phoenix Socket and LiveView configuration.
import { Socket } from "phoenix"
import { LiveSocket } from "phoenix_live_view"
import { Socket } from "phoenix"
import { LiveSocket } from "phoenix_live_view"
import topbar from "../vendor/topbar"

// --- Configuration Constants ---
const LIVE_SOCKET_LONG_POLL_MS = 2500;
const TOPBAR_SHOW_DELAY_MS = 300;

// --- TabAnimation Hook Constants ---
const PULSE_DURATION_MS = 2000;
const PULSE_STAGGER_DELAY_MS = 200;
const LONG_CONTENT_THRESHOLD = 100;

// --- SearchInput Hook Constants ---
const SEARCH_DEBOUNCE_MS = 300;

let csrfToken = document.querySelector("meta[name='csrf-token']").getAttribute("content")
let Hooks = {}

Hooks.TabAnimation = {
  applyPulseEffect() {
    const elementsToPulse = this.el.querySelectorAll('[data-pulse]');

    elementsToPulse.forEach((el, index) => {
      setTimeout(() => {
        el.classList.add('animate-pulse-glow');
        setTimeout(() => {
          el.classList.remove('animate-pulse-glow');
        }, PULSE_DURATION_MS);
      }, index * PULSE_STAGGER_DELAY_MS);
    });
  },

  updated() {
    this.el.classList.remove("animate-fade-in-up", "animate-slide-in-right");
    void this.el.offsetHeight;

    const hasLongContent = this.el.textContent.length > LONG_CONTENT_THRESHOLD;

    if (hasLongContent) {
      this.el.classList.add("animate-slide-in-right");
    } else {
      this.el.classList.add("animate-fade-in-up");
    }

    this.applyPulseEffect();
  },

  mounted() {
    this.el.classList.add("animate-fade-in-up");
    this.el.classList.add("custom-scrollbar");

    this.applyPulseEffect();
  }
}

// SearchInput hook for debounced search functionality
Hooks.SearchInput = {
  mounted() {
    this.handleEvent = this.handleEvent.bind(this);
    this.el.addEventListener("input", this.handleEvent);
  },

  destroyed() {
    this.el.removeEventListener("input", this.handleEvent);
  },

  handleEvent(event) {
    const query = event.target.value;
    const target = this.el.dataset.target;
    const eventName = this.el.dataset.event;

    if (!target || !eventName) {
      console.error("SearchInput hook requires data-target and data-event attributes.");
      return;
    }

    // Debounce the search to avoid too many requests
    clearTimeout(this.searchTimeout);

    this.searchTimeout = setTimeout(() => {
      this.pushEventTo(target, eventName, { query: query });
    }, SEARCH_DEBOUNCE_MS);
  }
};

// CUI Lookup hook
Hooks.CUILookup = {
  mounted() {
    this.setupCUILookup();
  },

  updated() {
    this.setupCUILookup();
  },

  destroyed() {
    // Clean up event listeners when hook is destroyed
    this.cleanupEventListeners();
  },

  setupCUILookup() {
    const cuiInput = this.el.querySelector("#cui-input-field");
    const lookupBtn = this.el.querySelector("#cui-lookup-button");

    if (lookupBtn && cuiInput) {
      // Remove any existing listeners to prevent duplicates
      this.cleanupEventListeners();

      // Store references for cleanup
      this.cuiInput = cuiInput;
      this.lookupBtn = lookupBtn;

      // Click handler
      this.clickHandler = (e) => {
        e.preventDefault();
        const cui = cuiInput.value.trim();

        if (cui) {
          lookupBtn.setAttribute("phx-value-cui", cui);
        } else {
          alert("Please enter a CUI");
        }
      };

      // Keypress handler
      this.keypressHandler = (e) => {
        if (e.key === "Enter") {
          e.preventDefault();
          lookupBtn.click();
        }
      };

      // Add event listeners
      lookupBtn.addEventListener("click", this.clickHandler);
      cuiInput.addEventListener("keypress", this.keypressHandler);
    }
  },

  cleanupEventListeners() {
    if (this.lookupBtn && this.clickHandler) {
      this.lookupBtn.removeEventListener("click", this.clickHandler);
    }
    if (this.cuiInput && this.keypressHandler) {
      this.cuiInput.removeEventListener("keypress", this.keypressHandler);
    }
  }
};

let liveSocket = new LiveSocket("/live", Socket, {
  longPollFallbackMs: LIVE_SOCKET_LONG_POLL_MS,
  params: { _csrf_token: csrfToken },
  hooks: Hooks
})

// Show progress bar on live navigation and form submits
topbar.config({ barColors: { 0: "#29d" }, shadowColor: "rgba(0, 0, 0, .3)" })
topbar.config({ barColors: { 0: "#29d" }, shadowColor: "rgba(0, 0, 0, .3)" })
window.addEventListener("phx:page-loading-start", _info => topbar.show(TOPBAR_SHOW_DELAY_MS))
window.addEventListener("phx:page-loading-stop", _info => topbar.hide())

// connect if there are any LiveViews on the page
liveSocket.connect()

// expose liveSocket on window for web console debug logs and latency simulation:
// >> liveSocket.enableDebug()
// >> liveSocket.enableLatencySim(1000)  // enabled for duration of browser session
// >> liveSocket.disableLatencySim()
window.liveSocket = liveSocket

