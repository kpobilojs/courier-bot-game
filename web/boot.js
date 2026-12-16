// The boot screen: the title, the bar and the 'try again' this page shows
// while the engine loads, and the code that takes it away once the game
// has drawn.
//
// A file rather than an inline <script> in index.html, because a Chrome
// extension page runs under script-src 'self' 'wasm-unsafe-eval' and
// Manifest V3 has no 'unsafe-inline' to grant. Inline, Chrome blocks it,
// nothing calls the Flutter loader, and the player is left looking at
// "Loading…" for ever. That is what 0.1.2 shipped as, and
// tool/build_extension.sh now fails the build rather than let it happen
// again. The website has no such policy, which is why the site was fine
// and only the extension was dead.
  (function () {
    var boot = document.getElementById('boot');
    var note = document.getElementById('boot-note');
    var fill = document.getElementById('boot-fill');
    var bar = document.getElementById('boot-bar');
    var done = false;

    function say(text, withReload) {
      if (done) return;
      note.textContent = text;
      if (withReload && !document.getElementById('boot-reload')) {
        var b = document.createElement('button');
        b.id = 'boot-reload';
        b.textContent = 'Try again';
        b.onclick = function () { location.reload(); };
        boot.appendChild(b);
      }
    }

    function start() {
      var s = document.createElement('script');
      s.src = 'flutter_bootstrap.js';
      s.async = true;
      document.body.appendChild(s);
    }

    // A real percentage was tried and rejected on measurement.
    //
    // The page can only count bytes it fetches itself, and Flutter then
    // fetches the same files again: skwasm is loaded through
    // WebAssembly.instantiateStreaming, and that second request goes to the
    // network rather than the cache. Measured on a throttled link, the
    // engine came down twice -- 10.32 MB against 5.16. Doubling the download
    // for somebody on a slow connection is precisely the harm this screen
    // exists to soften, so the percentage is not worth its price.
    //
    // What is free and true: the browser reports each engine file as it
    // lands. Two coarse steps, no extra bytes, and never a number that is
    // making it up.
    var engine = ['main.dart.wasm', 'canvaskit/skwasm.wasm', 'main.dart.js'];
    var arrived = 0;
    try {
      new PerformanceObserver(function (list) {
        var moved = false;
        list.getEntries().forEach(function (e) {
          for (var i = 0; i < engine.length; i++) {
            if (e.name.indexOf(engine[i]) >= 0 && e.decodedBodySize > 100000) {
              arrived++;
              moved = true;
            }
          }
        });
        if (moved && !done) {
          bar.classList.add('measured');
          // Two of the three names ever appear in one build, so the second
          // arrival is the last one.
          fill.style.width = Math.min(100, arrived * 50) + '%';
          note.textContent = arrived >= 2 ? 'Starting…' : 'Engine loading…';
        }
      }).observe({ type: 'resource', buffered: true });
    } catch (e) { /* older browser: the sweep stays */ }

    var slow = setTimeout(function () {
      say('Still loading. The first visit downloads about 5 MB.');
    }, 8000);
    var stalled = setTimeout(function () {
      say('This is taking longer than it should. The download may have been cut short.', true);
    }, 45000);

    function fail() { say('Could not finish loading the game.', true); }
    window.addEventListener('error', function (e) {
      if (e && e.target && e.target !== window) fail();
    }, true);
    window.addEventListener('unhandledrejection', fail);

    function ready() {
      if (done) return;
      done = true;
      clearTimeout(slow);
      clearTimeout(stalled);
      boot.style.opacity = '0';
      setTimeout(function () { boot.hidden = true; }, 260);
    }

    // The game takes this down itself, from Dart, after its first frame.
    //
    // It used to come down when a flutter-view appeared in the DOM, and that
    // is not when the game appears: main() mounts the binding, then reads
    // preferences and decodes forty-two level files, and only then calls
    // runApp. The bar vanished and the player watched an empty background
    // for the rest of it -- which is the exact "is this broken?" this screen
    // exists to answer.
    //
    // If the game never gets there, nothing removes this, which is right:
    // the timers below still put a "try again" in front of the player.
    window.courierBooted = ready;

    start();
  })();
